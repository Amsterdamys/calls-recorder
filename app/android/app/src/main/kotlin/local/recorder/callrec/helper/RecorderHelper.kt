package local.recorder.callrec.helper

import android.content.Context
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.SystemClock
import android.telephony.TelephonyManager
import android.util.Log
import local.recorder.callrec.IRecorder
import org.json.JSONObject
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs
import kotlin.math.max
import kotlin.system.exitProcess

/**
 * Runs as the shell user (started through Shizuku), independent of the app process.
 * It watches for calls by itself and records them, so a killed app does not stop recording.
 */
class RecorderHelper : IRecorder.Stub {

    constructor() : super() { boot() }

    @Suppress("UNUSED_PARAMETER")
    constructor(context: Context) : super() { boot() }

    private val lock = Any()
    private val startedAt = System.currentTimeMillis()
    private lateinit var ctx: FakeContext
    private var audioManager: AudioManager? = null
    private var telephony: TelephonyManager? = null

    @Volatile private var enabled = true
    @Volatile private var stereo = false
    @Volatile private var bitrate = 64000
    @Volatile private var dir = DEFAULT_DIR
    @Volatile private var confirmVibe = true
    @Volatile private var appPkg = "local.recorder.callrec"
    private val runner = java.util.concurrent.Executors.newSingleThreadExecutor()

    /** Runs a shell command without blocking audio capture. */
    private fun sh(vararg cmd: String) {
        runner.execute {
            try {
                val p = ProcessBuilder(*cmd).redirectErrorStream(true).start()
                p.inputStream.use { it.readBytes() }
                p.waitFor()
            } catch (t: Throwable) {
                Log.w(TAG, "sh ${cmd.firstOrNull()}", t)
            }
        }
    }

    private fun vibrate(vararg ms: Int) {
        if (ms.size == 1) sh("cmd", "vibrator_manager", "synced", "-f", "oneshot", ms[0].toString())
        else sh("cmd", "vibrator_manager", "synced", "-f", "waveform", *ms.map { it.toString() }.toTypedArray())
    }

    /** The phone may freeze the app in the background; a broadcast wakes its guard service. */
    private fun wakeApp() {
        sh("am", "broadcast", "-f", "0x10000020", "-a", "$appPkg.WAKE", "-n", "$appPkg/.BootReceiver")
    }

    @Volatile private var session: Session? = null
    @Volatile private var lastResult: JSONObject? = null
    @Volatile private var lastError: String? = null
    @Volatile private var bootError: String? = null
    @Volatile private var inCall = false
    @Volatile private var audioMode = -1
    @Volatile private var checkOk: Boolean? = null
    @Volatile private var checkDetail = ""
    @Volatile private var checkAt = 0L

    private fun boot() {
        try {
            ctx = FakeContext.create()
            audioManager = try {
                AudioManager::class.java.getDeclaredConstructor(Context::class.java)
                    .apply { isAccessible = true }.newInstance(ctx)
            } catch (t: Throwable) {
                ctx.baseContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            }
            telephony = try {
                TelephonyManager::class.java.getDeclaredConstructor(Context::class.java)
                    .apply { isAccessible = true }.newInstance(ctx)
            } catch (t: Throwable) { null }
        } catch (t: Throwable) {
            bootError = "boot: $t"
            Log.e(TAG, "boot failed", t)
        }
        Thread({ recoverLeftovers() }, "callrec-recover").start()
        Thread({ monitor() }, "callrec-monitor").start()
    }

    // ---- call detection -------------------------------------------------------------------

    private fun detectCall(): Boolean {
        var result = false
        try {
            val m = audioManager?.mode ?: -1
            audioMode = m
            if (m == AudioManager.MODE_IN_CALL) result = true
        } catch (t: Throwable) { lastError = "mode: $t" }
        if (!result) {
            try {
                @Suppress("DEPRECATION")
                if (telephony?.callState == TelephonyManager.CALL_STATE_OFFHOOK) result = true
            } catch (_: Throwable) { }
        }
        return result
    }

    private var lastStart = 0L

    private fun monitor() {
        var idleTicks = 0
        while (true) {
            try {
                val now = detectCall()
                inCall = now
                if (now) {
                    idleTicks = 0
                    val dead = session
                    if (dead != null && !dead.isAlive && SystemClock.elapsedRealtime() - lastStart > 2000) session = null
                    if (enabled && session == null) synchronized(lock) {
                        lastStart = SystemClock.elapsedRealtime()
                        if (session == null) session = Session().also { it.start() }
                    }
                } else if (session != null && ++idleTicks >= 2) {
                    val s = session
                    s?.finish()
                    s?.join(15000)
                    session = null
                    idleTicks = 0
                }
            } catch (t: Throwable) {
                lastError = "monitor: $t"
            }
            try { Thread.sleep(400) } catch (_: InterruptedException) { }
        }
    }

    // ---- capture ----------------------------------------------------------------------------

    private fun openRecord(): AudioRecord {
        val min = AudioRecord.getMinBufferSize(RATE, AudioFormat.CHANNEL_IN_STEREO, AudioFormat.ENCODING_PCM_16BIT)
        return AudioRecord.Builder()
            .setContext(ctx)
            .setAudioSource(SOURCE_VOICE_CALL)
            .setAudioFormat(
                AudioFormat.Builder().setSampleRate(RATE)
                    .setChannelMask(AudioFormat.CHANNEL_IN_STEREO)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT).build()
            )
            .setBufferSizeInBytes(max(min * 4, RATE * 4))
            .build()
    }

    private inner class Session : Thread("callrec-session") {
        @Volatile private var stop = false
        val started = System.currentTimeMillis()
        private val startedUp = SystemClock.elapsedRealtime()
        val base: String = SimpleDateFormat("yyyy-MM-dd HH.mm.ss", Locale.US).format(Date(started))
        @Volatile var file: File? = null
        @Volatile var capturing = false
        @Volatile var lastAudioUp = 0L
        @Volatile var hadA = false
        @Volatile var hadB = false
        @Volatile var peakA = 0
        @Volatile var peakB = 0
        @Volatile var frames = 0L
        @Volatile var reopens = 0
        @Volatile var error: String? = null
        val outStereo = stereo
        val outBitrate = bitrate

        fun finish() { stop = true }
        fun elapsedMs() = SystemClock.elapsedRealtime() - startedUp
        fun silentMs() = SystemClock.elapsedRealtime() - (if (lastAudioUp == 0L) startedUp else lastAudioUp)

        override fun run() {
            var rec: AudioRecord? = null
            var codec: MediaCodec? = null
            var out: BufferedOutputStream? = null
            val d = File(dir)
            val aac = File(d, "$base.aac")
            try {
                d.mkdirs()
                file = aac
                out = BufferedOutputStream(FileOutputStream(aac), 16384)
                val channels = if (outStereo) 2 else 1
                val fmt = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, RATE, channels).apply {
                    setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
                    setInteger(MediaFormat.KEY_BIT_RATE, outBitrate * channels)
                    setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 16384)
                }
                codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
                codec.configure(fmt, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
                codec.start()

                rec = openRecord()
                rec.startRecording()
                if (rec.recordingState != AudioRecord.RECORDSTATE_RECORDING) throw IllegalStateException("call stream did not start")
                capturing = true

                val inBuf = ShortArray(960 * 2) // 20 ms stereo
                val pcm = ByteBuffer.allocate(960 * 2 * 2).order(ByteOrder.LITTLE_ENDIAN)
                val info = MediaCodec.BufferInfo()
                var lastFlush = SystemClock.elapsedRealtime()
                var lastReopen = SystemClock.elapsedRealtime()
                var winA = 0
                var winB = 0
                var winAt = SystemClock.elapsedRealtime()
                var lastWake = 0L
                var confirmed = false
                var warnings = 0

                while (!stop) {
                    val n = rec!!.read(inBuf, 0, inBuf.size)
                    val nowUp = SystemClock.elapsedRealtime()
                    if (n <= 0) {
                        error = "read=$n"
                        if (nowUp - lastReopen > 2000) {
                            lastReopen = nowUp
                            rec = reopen(rec)
                        } else sleep(50)
                        continue
                    }
                    pcm.clear()
                    var i = 0
                    while (i + 1 < n) {
                        val a = inBuf[i].toInt()
                        val b = inBuf[i + 1].toInt()
                        val aa = abs(a)
                        val ab = abs(b)
                        if (aa > winA) winA = aa
                        if (ab > winB) winB = ab
                        if (outStereo) {
                            pcm.putShort(a.toShort()); pcm.putShort(b.toShort())
                        } else {
                            val m = a + b
                            pcm.putShort((if (m > 32767) 32767 else if (m < -32768) -32768 else m).toShort())
                        }
                        i += 2
                    }
                    if (winA > NOISE_FLOOR) { hadA = true; lastAudioUp = nowUp }
                    if (winB > NOISE_FLOOR) { hadB = true; lastAudioUp = nowUp }
                    if (nowUp - winAt >= 500) { peakA = winA; peakB = winB; winA = 0; winB = 0; winAt = nowUp }

                    // Signals that do not depend on the app or the screen.
                    if (nowUp - lastWake > 4000) { lastWake = nowUp; wakeApp() }
                    val healthy = (hadA || hadB) && silentMs() < 5000
                    if (healthy) {
                        if (!confirmed) { confirmed = true; if (confirmVibe) vibrate(120) }
                        if (warnings > 0) { warnings = 0; vibrate(80) }
                    } else {
                        val el = elapsedMs()
                        if ((warnings == 0 && el > 5000) || (warnings == 1 && el > 20000 && !confirmed)) {
                            warnings++
                            vibrate(0, 350, 150, 350, 150, 350)
                        }
                    }

                    pcm.flip()
                    feed(codec, pcm, frames)
                    frames += n / 2
                    drain(codec, info, out, channels, false)

                    if (nowUp - lastFlush > 1000) { out.flush(); lastFlush = nowUp }
                    // The stream is open but delivers digital silence: try reopening it.
                    if (silentMs() > 6000 && nowUp - lastReopen > 6000) {
                        lastReopen = nowUp
                        rec = reopen(rec)
                    }
                }
                // end of stream
                try {
                    val idx = codec.dequeueInputBuffer(200000)
                    if (idx >= 0) codec.queueInputBuffer(idx, 0, 0, frames * 1000000L / RATE, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                    drain(codec, info, out, channels, true)
                } catch (t: Throwable) { Log.w(TAG, "eos", t) }
            } catch (t: Throwable) {
                error = t.toString()
                lastError = "session: $t"
                Log.e(TAG, "session failed", t)
            } finally {
                capturing = false
                try { rec?.stop() } catch (_: Throwable) { }
                try { rec?.release() } catch (_: Throwable) { }
                try { codec?.stop() } catch (_: Throwable) { }
                try { codec?.release() } catch (_: Throwable) { }
                try { out?.flush(); out?.close() } catch (_: Throwable) { }
            }
            val finalFile = finalize(aac)
            lastResult = JSONObject().apply {
                put("startedAt", started)
                put("endedAt", System.currentTimeMillis())
                put("durationMs", frames * 1000L / RATE)
                put("file", finalFile?.absolutePath ?: "")
                put("hadAudio", hadA || hadB)
                put("bothSides", hadA && hadB)
                put("ok", finalFile != null && frames > 0 && (hadA || hadB))
                put("error", error ?: "")
            }
            wakeApp()
        }

        private fun reopen(old: AudioRecord?): AudioRecord {
            reopens++
            try { old?.stop() } catch (_: Throwable) { }
            try { old?.release() } catch (_: Throwable) { }
            val r = openRecord()
            r.startRecording()
            return r
        }

        fun json(): JSONObject = JSONObject().apply {
            put("startedAt", started)
            put("elapsedMs", elapsedMs())
            put("capturing", capturing)
            put("recordedMs", frames * 1000L / RATE)
            put("silentMs", silentMs())
            put("hadAudio", hadA || hadB)
            put("bothSides", hadA && hadB)
            put("peakA", peakA)
            put("peakB", peakB)
            put("reopens", reopens)
            put("file", file?.absolutePath ?: "")
            put("error", error ?: "")
        }
    }

    private fun feed(codec: MediaCodec, pcm: ByteBuffer, framesSoFar: Long) {
        var guard = 0
        while (pcm.hasRemaining() && guard++ < 50) {
            val idx = codec.dequeueInputBuffer(20000)
            if (idx < 0) continue
            val ib = codec.getInputBuffer(idx) ?: continue
            ib.clear()
            val size = minOf(ib.remaining(), pcm.remaining())
            val limit = pcm.limit()
            pcm.limit(pcm.position() + size)
            ib.put(pcm)
            pcm.limit(limit)
            codec.queueInputBuffer(idx, 0, size, framesSoFar * 1000000L / RATE, 0)
        }
    }

    private fun drain(codec: MediaCodec, info: MediaCodec.BufferInfo, out: BufferedOutputStream, channels: Int, toEnd: Boolean) {
        val header = ByteArray(7)
        var waited = 0
        while (true) {
            val idx = codec.dequeueOutputBuffer(info, if (toEnd) 20000 else 0)
            if (idx >= 0) {
                if (info.size > 0 && (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                    val ob = codec.getOutputBuffer(idx)
                    if (ob != null) {
                        val data = ByteArray(info.size)
                        ob.position(info.offset)
                        ob.get(data)
                        adts(header, info.size + 7, channels)
                        out.write(header)
                        out.write(data)
                    }
                }
                codec.releaseOutputBuffer(idx, false)
                if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) return
            } else if (idx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                continue
            } else {
                if (!toEnd || ++waited > 100) return
            }
        }
    }

    private fun adts(h: ByteArray, len: Int, channels: Int) {
        val profile = 2 // AAC LC
        val freq = 3 // 48000
        h[0] = 0xFF.toByte()
        h[1] = 0xF1.toByte()
        h[2] = (((profile - 1) shl 6) + (freq shl 2) + (channels shr 2)).toByte()
        h[3] = (((channels and 3) shl 6) + (len shr 11)).toByte()
        h[4] = ((len and 0x7FF) shr 3).toByte()
        h[5] = (((len and 7) shl 5) + 0x1F).toByte()
        h[6] = 0xFC.toByte()
    }

    /** Turns the crash-safe .aac stream into a seekable .m4a. Keeps the .aac if that fails. */
    private fun finalize(aac: File): File? {
        if (!aac.exists()) return null
        if (aac.length() < 64) { aac.delete(); return null }
        val m4a = File(aac.parentFile, aac.name.removeSuffix(".aac") + ".m4a")
        val tmp = File(aac.parentFile, aac.name.removeSuffix(".aac") + ".m4a.tmp")
        var ex: MediaExtractor? = null
        var mux: MediaMuxer? = null
        try {
            ex = MediaExtractor()
            ex.setDataSource(aac.absolutePath)
            if (ex.trackCount < 1) throw IllegalStateException("no track")
            val fmt = ex.getTrackFormat(0)
            ex.selectTrack(0)
            mux = MediaMuxer(tmp.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val track = mux.addTrack(fmt)
            mux.start()
            val bb = ByteBuffer.allocate(256 * 1024)
            val info = MediaCodec.BufferInfo()
            var count = 0
            while (true) {
                val n = ex.readSampleData(bb, 0)
                if (n < 0) break
                info.set(0, n, ex.sampleTime, MediaCodec.BUFFER_FLAG_KEY_FRAME)
                mux.writeSampleData(track, bb, info)
                count++
                ex.advance()
            }
            mux.stop()
            mux.release(); mux = null
            ex.release(); ex = null
            if (count == 0 || tmp.length() < 64) throw IllegalStateException("empty output")
            if (!tmp.renameTo(m4a)) throw IllegalStateException("rename failed")
            aac.delete()
            return m4a
        } catch (t: Throwable) {
            lastError = "finalize: $t"
            Log.w(TAG, "finalize failed", t)
            try { mux?.release() } catch (_: Throwable) { }
            try { ex?.release() } catch (_: Throwable) { }
            tmp.delete()
            return aac
        }
    }

    /** After a crash or kill mid-call the .aac is still valid: finish it. */
    private fun recoverLeftovers() {
        try {
            Thread.sleep(3000)
            val current = session?.file?.name
            File(dir).listFiles()?.forEach { f ->
                if (f.name.endsWith(".m4a.tmp")) f.delete()
                else if (f.name.endsWith(".aac") && f.name != current && session == null) finalize(f)
            }
        } catch (t: Throwable) {
            Log.w(TAG, "recover", t)
        }
    }

    // ---- binder -------------------------------------------------------------------------------

    override fun destroy() { exitProcess(0) }

    override fun status(): String {
        val s = session
        return JSONObject().apply {
            put("pid", android.os.Process.myPid())
            put("uid", android.os.Process.myUid())
            put("helperStartedAt", startedAt)
            put("now", System.currentTimeMillis())
            put("enabled", enabled)
            put("inCall", inCall)
            put("audioMode", audioMode)
            put("recording", s != null && s.capturing)
            if (s != null) put("session", s.json())
            lastResult?.let { put("lastResult", it) }
            put("lastError", lastError ?: "")
            put("bootError", bootError ?: "")
            checkOk?.let { put("checkOk", it) }
            put("checkDetail", checkDetail)
            put("checkAt", checkAt)
            put("dir", dir)
        }.toString()
    }

    override fun configure(json: String) {
        try {
            val o = JSONObject(json)
            enabled = o.optBoolean("enabled", enabled)
            stereo = o.optBoolean("stereo", stereo)
            bitrate = o.optInt("bitrate", bitrate).coerceIn(24000, 192000)
            dir = o.optString("dir", dir).ifEmpty { DEFAULT_DIR }
            confirmVibe = o.optBoolean("confirmVibe", confirmVibe)
            appPkg = o.optString("pkg", appPkg).ifEmpty { appPkg }
        } catch (t: Throwable) {
            lastError = "configure: $t"
        }
    }

    /** Proves the call stream can be opened. full=true also starts it for a moment. */
    override fun selfCheck(full: Boolean): String {
        var ok = false
        var detail = ""
        synchronized(lock) {
            val s = session
            if (s != null) {
                ok = s.capturing
                detail = if (ok) "recording" else "session not capturing"
            } else {
                var rec: AudioRecord? = null
                try {
                    if (bootError != null) throw IllegalStateException(bootError)
                    rec = openRecord()
                    if (rec.state != AudioRecord.STATE_INITIALIZED) throw IllegalStateException("stream not initialised")
                    if (full) {
                        rec.startRecording()
                        if (rec.recordingState != AudioRecord.RECORDSTATE_RECORDING) throw IllegalStateException("stream did not start")
                        val buf = ShortArray(1920)
                        val n = rec.read(buf, 0, buf.size)
                        if (n < 0) throw IllegalStateException("read=$n")
                    }
                    val d = File(dir)
                    d.mkdirs()
                    if (!d.isDirectory || !d.canWrite()) throw IllegalStateException("cannot write to $dir")
                    if (d.usableSpace < 50L * 1024 * 1024) throw IllegalStateException("storage almost full")
                    ok = true
                    detail = "ok"
                } catch (t: Throwable) {
                    detail = t.message ?: t.toString()
                } finally {
                    try { rec?.stop() } catch (_: Throwable) { }
                    try { rec?.release() } catch (_: Throwable) { }
                }
            }
        }
        checkOk = ok
        checkDetail = detail
        checkAt = System.currentTimeMillis()
        return JSONObject().put("ok", ok).put("detail", detail).toString()
    }

    companion object {
        const val TAG = "CallRecHelper"
        const val RATE = 48000
        const val SOURCE_VOICE_CALL = 4
        const val NOISE_FLOOR = 8
        const val DEFAULT_DIR = "/storage/emulated/0/Recordings/CallRecorder"
    }
}
