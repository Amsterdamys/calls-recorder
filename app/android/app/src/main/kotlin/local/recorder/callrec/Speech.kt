package local.recorder.callrec

import android.content.Context
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.util.Log
import com.k2fsa.sherpa.onnx.FeatureConfig
import com.k2fsa.sherpa.onnx.OfflineModelConfig
import com.k2fsa.sherpa.onnx.OfflineRecognizer
import com.k2fsa.sherpa.onnx.OfflineRecognizerConfig
import com.k2fsa.sherpa.onnx.OfflineTransducerModelConfig
import com.k2fsa.sherpa.onnx.SileroVadModelConfig
import com.k2fsa.sherpa.onnx.Vad
import com.k2fsa.sherpa.onnx.VadModelConfig
import org.json.JSONObject
import java.io.File
import java.io.RandomAccessFile
import java.net.HttpURLConnection
import java.net.URL
import java.nio.ByteOrder
import java.security.MessageDigest

/**
 * The speech model that writes the transcripts. It is not part of the app: it is downloaded
 * once, when the user turns transcripts on, and from then on everything runs on the phone.
 *
 * NVIDIA Parakeet TDT 0.6b v3, as packaged for sherpa-onnx. Of the models tried on English,
 * Serbian and Russian speech at telephone quality it was the most accurate and the fastest.
 *
 * The files come from one fixed revision of the model's repository and each is checked against
 * its SHA-256, so every phone gets exactly the files that were tested. (The same model as one
 * archive on GitHub is smaller, but that archive is rebuilt upstream now and then, which
 * changes its bytes.)
 */
object SpeechModel {
    private const val TAG = "CallRecSpeech"
    const val NAME = "parakeet-v3"
    /** As shown to the user: the maker, the name and the version. */
    const val TITLE = "NVIDIA Parakeet TDT 0.6B v3"
    private const val SOURCE =
        "https://huggingface.co/csukuangfj/sherpa-onnx-nemo-parakeet-tdt-0.6b-v3-int8/resolve/1b9656b62082e659d631466eedad15e7fa75b2e0/"

    private class Part(val name: String, val size: Long, val sha256: String)

    private val FILES = listOf(
        Part("tokens.txt", 93939, "d58544679ea4bc6ac563d1f545eb7d474bd6cfa467f0a6e2c1dc1c7d37e3c35d"),
        Part("joiner.int8.onnx", 6355277, "cbd02f3696e9944970111fb439d9c3fd365a80374565f13f2b9c7007d253fc98"),
        Part("decoder.int8.onnx", 11845274, "0222a86147299d4dee90edf95b6d13827edb42ad8b7c9cf0b2582f030937c0b5"),
        Part("encoder.int8.onnx", 653312901, "75746d7d8c3c386eb12e4a853f97bc821c577f2635aba078777ed3466c5dfd2f"),
    )
    val SIZE = FILES.sumOf { it.size }

    @Volatile private var job = ""      // "", "downloading", "checking"
    @Volatile private var done = 0L
    @Volatile private var failed = ""   // "", "network", "space", "damaged"
    @Volatile private var stop = false

    fun dir(c: Context) = File(c.filesDir, "speech/$NAME")
    private fun part(c: Context, p: Part) = File(dir(c), p.name + ".part")
    fun ready(c: Context) = FILES.all { File(dir(c), it.name).length() == it.size }
    val busy get() = job.isNotEmpty()

    /** What has arrived so far, finished files and the one in progress. */
    private fun have(c: Context) = FILES.sumOf { p -> File(dir(c), p.name).length().takeIf { it == p.size } ?: part(c, p).length() }

    fun json(c: Context): JSONObject = JSONObject()
        .put("state", if (job.isNotEmpty()) job else if (ready(c)) "ready" else if (failed.isNotEmpty()) "failed" else "missing")
        .put("name", TITLE).put("why", failed).put("done", done).put("total", SIZE)

    @Synchronized
    fun start(c: Context) {
        if (job.isNotEmpty() || ready(c)) return
        job = "downloading"; failed = ""; stop = false
        val app = c.applicationContext
        done = have(app)
        Thread({
            try {
                fetch(app)
            } catch (t: Throwable) {
                Log.w(TAG, "model", t)
                if (!stop && failed.isEmpty()) failed = "network"
            }
            job = ""
            Transcripts.kick(app, now = true)
        }, "callrec-model").start()
    }

    /** Stops the download; what has arrived is kept and the next start goes on from there. */
    fun cancel() { stop = true }

    fun delete(c: Context) {
        if (job.isNotEmpty()) return
        dir(c).deleteRecursively(); failed = ""; done = 0
    }


    private fun fetch(c: Context) {
        dir(c).mkdirs()
        if (c.filesDir.usableSpace < SIZE - have(c) + 50_000_000L) { failed = "space"; return }
        for (p in FILES) {
            val target = File(dir(c), p.name)
            if (target.length() == p.size) continue
            target.delete()
            val part = part(c, p)
            if (part.length() > p.size) part.delete()
            var tries = 0
            while (part.length() < p.size && !stop) {
                try {
                    download(p, part)
                    tries = 0
                } catch (e: java.io.IOException) {
                    if (++tries > 5) throw e
                    Thread.sleep(3000L * tries)
                }
            }
            if (stop) return
            job = "checking"
            if (part.length() != p.size || sha256(part) != p.sha256) {
                part.delete(); done = have(c); failed = "damaged"; return
            }
            if (!part.renameTo(target)) { failed = "space"; return }
            job = "downloading"
        }
    }

    private fun download(p: Part, part: File) {
        val have = part.length()
        val con = URL(SOURCE + p.name).openConnection() as HttpURLConnection
        con.connectTimeout = 20000; con.readTimeout = 30000
        con.setRequestProperty("User-Agent", "CallRecorder")
        if (have > 0) con.setRequestProperty("Range", "bytes=$have-")
        try {
            val code = con.responseCode
            if (code != 200 && code != 206) throw java.io.IOException("HTTP $code")
            RandomAccessFile(part, "rw").use { f ->
                // A server that ignores the range sends the whole file again.
                if (code == 200) { f.setLength(0); done -= have } else f.seek(have)
                con.inputStream.use { input ->
                    val buf = ByteArray(1 shl 16)
                    while (!stop) {
                        val n = input.read(buf)
                        if (n < 0) break
                        f.write(buf, 0, n)
                        done += n
                    }
                }
            }
        } finally {
            con.disconnect()
        }
    }

    private fun sha256(f: File): String {
        val md = MessageDigest.getInstance("SHA-256")
        f.inputStream().use { input ->
            val buf = ByteArray(1 shl 16)
            while (true) {
                val n = input.read(buf)
                if (n < 0) break
                md.update(buf, 0, n)
            }
        }
        return md.digest().joinToString("") { "%02x".format(it) }
    }
}

/** One stretch of speech in a call: when it starts, how long it is, and what was said. */
class Line(val t: Long, val d: Long, val text: String)

/** Turns what the model heard in one stretch of speech into sentences, each with its own time. */
object Lines {
    /**
     * [tokens] are the pieces of words the model wrote, a piece that begins a word starting
     * with a space; [times] says for each when it was said, in seconds from the start of the
     * stretch, which begins [startMs] into the call and is [lengthMs] long. A new line starts
     * after a full stop, a question mark or an exclamation mark, and after [maxMs] without one.
     */
    fun split(tokens: Array<String>, times: FloatArray, startMs: Long, lengthMs: Long, maxMs: Long = 15000): List<Line> {
        val whole = tokens.joinToString("").trim()
        if (whole.isEmpty()) return emptyList()
        if (tokens.size != times.size) return listOf(Line(startMs, lengthMs, whole))
        val out = ArrayList<Line>()
        val text = StringBuilder()
        var from = -1L
        fun close(until: Long) {
            val line = text.toString().trim()
            if (line.isNotEmpty()) out += Line(startMs + from, (until - from).coerceAtLeast(300), line)
            text.setLength(0); from = -1
        }
        for (i in tokens.indices) {
            val at = (times[i] * 1000).toLong()
            val wordStart = tokens[i].startsWith(" ")
            if (wordStart && from >= 0) {
                val ended = text.isNotEmpty() && text.last() in ".?!"
                if (ended || at - from > maxMs) close(at)
            }
            if (from < 0) from = at
            text.append(tokens[i])
        }
        close(lengthMs.coerceAtLeast(from + 300))
        return out
    }
}

/**
 * Tells a tone from a voice. A busy signal, a beep or the tones of the keypad pass for speech
 * with the part that looks for voices, and the speech model then writes a word for each beep
 * ("Yeah. Yeah. Yeah."). A tone has nearly all of its energy at one or two fixed pitches; a
 * voice, over a stretch of speech, never does.
 */
object Tone {
    private const val N = 1024
    private val window = FloatArray(N) { (0.5 - 0.5 * Math.cos(2 * Math.PI * it / (N - 1))).toFloat() }

    /** Of a busy signal this was 0.94; of the stretches of speech it was tried on, 0.29 to 0.68. */
    const val LIMIT = 0.85f

    fun isTone(sound: FloatArray) = share(sound) >= LIMIT

    /** The share of the sound's energy that sits in its two strongest narrow peaks. */
    fun share(sound: FloatArray): Float {
        if (sound.size < N) return 0f
        val power = DoubleArray(N / 2 + 1)
        val re = DoubleArray(N)
        val im = DoubleArray(N)
        var at = 0
        while (at + N <= sound.size) {
            for (k in 0 until N) { re[k] = (sound[at + k] * window[k]).toDouble(); im[k] = 0.0 }
            fft(re, im)
            for (k in power.indices) power[k] += re[k] * re[k] + im[k] * im[k]
            at += N / 2
        }
        // Hum below the voice is neither.
        for (k in 0 until 3) power[k] = 0.0
        val total = power.sum()
        if (total <= 0.0) return 0f
        var peaks = 0.0
        repeat(2) {
            var top = 0
            for (k in power.indices) if (power[k] > power[top]) top = k
            for (k in maxOf(0, top - 2)..minOf(power.size - 1, top + 2)) { peaks += power[k]; power[k] = 0.0 }
        }
        return (peaks / total).toFloat()
    }

    /** In place, for a length that is a power of two. */
    private fun fft(re: DoubleArray, im: DoubleArray) {
        val n = re.size
        var j = 0
        for (i in 1 until n) {
            var bit = n shr 1
            while (j and bit != 0) { j = j xor bit; bit = bit shr 1 }
            j = j xor bit
            if (i < j) {
                val r = re[i]; re[i] = re[j]; re[j] = r
                val m = im[i]; im[i] = im[j]; im[j] = m
            }
        }
        var len = 2
        while (len <= n) {
            val angle = -2 * Math.PI / len
            val wr = Math.cos(angle)
            val wi = Math.sin(angle)
            var i = 0
            while (i < n) {
                var cr = 1.0
                var ci = 0.0
                for (k in 0 until len / 2) {
                    val a = i + k
                    val b = a + len / 2
                    val xr = re[b] * cr - im[b] * ci
                    val xi = re[b] * ci + im[b] * cr
                    re[b] = re[a] - xr; im[b] = im[a] - xi
                    re[a] += xr; im[a] += xi
                    val next = cr * wr - ci * wi
                    ci = cr * wi + ci * wr
                    cr = next
                }
                i += len
            }
            len = len shl 1
        }
    }
}

/**
 * Brings quiet speech up before the phone looks for where somebody speaks. On a call one side
 * is often many times fainter than the other, and without this a faint speaker was left out
 * of the transcript altogether. The level is followed window by window: up at once, down slowly.
 */
class Leveler(window: Int, rate: Int) {
    private val keep = Math.exp(-(window.toDouble() / rate) / RELEASE_S).toFloat()
    private var level = 0f

    fun apply(w: FloatArray) {
        var sum = 0f
        for (v in w) sum += v * v
        val rms = Math.sqrt((sum / w.size).toDouble()).toFloat()
        level = maxOf(rms, level * keep)
        val gain = (TARGET / maxOf(level, FLOOR)).coerceIn(1f, MAX_GAIN)
        if (gain == 1f) return
        for (i in w.indices) w[i] = (w[i] * gain).coerceIn(-1f, 1f)
    }

    private companion object {
        const val RELEASE_S = 0.5
        const val TARGET = 0.1f
        const val FLOOR = 0.0015f
        const val MAX_GAIN = 40f
    }
}

/** Decodes a recording to what the speech model takes: one channel, 16000 samples a second. */
object AudioDecoder {
    const val RATE = 16000

    /** How long [samples] of sound are, in milliseconds. */
    fun ms(samples: Long): Long = samples * 1000 / RATE

    /**
     * Calls [sink] with the sound of [file] piece by piece, until the end or until [alive]
     * says no. Two channels are mixed into one.
     */
    fun decode(file: File, alive: () -> Boolean, sink: (FloatArray, Int) -> Unit) {
        val ex = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            ex.setDataSource(file.absolutePath)
            val track = (0 until ex.trackCount).firstOrNull { ex.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true }
                ?: throw java.io.IOException("no audio in ${file.name}")
            ex.selectTrack(track)
            val format = ex.getTrackFormat(track)
            codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            codec.configure(format, null, null, 0)
            codec.start()
            var rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            val info = MediaCodec.BufferInfo()
            val down = Downsampler()
            var inputDone = false
            while (alive()) {
                if (!inputDone) {
                    val i = codec.dequeueInputBuffer(10000)
                    if (i >= 0) {
                        val n = ex.readSampleData(codec.getInputBuffer(i)!!, 0)
                        if (n < 0) {
                            codec.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM); inputDone = true
                        } else {
                            codec.queueInputBuffer(i, 0, n, ex.sampleTime, 0); ex.advance()
                        }
                    }
                }
                val o = codec.dequeueOutputBuffer(info, 10000)
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    rate = codec.outputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    channels = codec.outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                } else if (o >= 0) {
                    if (info.size > 0) {
                        val pcm = codec.getOutputBuffer(o)!!.order(ByteOrder.nativeOrder()).asShortBuffer()
                        val frames = info.size / 2 / channels
                        val out = FloatArray(frames * RATE / rate + 2)
                        var n = 0
                        for (f in 0 until frames) {
                            var sum = 0
                            for (ch in 0 until channels) sum += pcm.get(f * channels + ch)
                            n = down.push(sum / (channels * 32768f), rate, out, n)
                        }
                        if (n > 0) sink(out, n)
                    }
                    codec.releaseOutputBuffer(o, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                }
            }
        } finally {
            try { codec?.stop() } catch (_: Throwable) { }
            try { codec?.release() } catch (_: Throwable) { }
            ex.release()
        }
    }

    /**
     * From any higher rate down to [RATE]: each output sample is the mean of the input samples
     * that fall into its time. The mean is also the filter that keeps high sounds from folding
     * down into the speech.
     */
    class Downsampler {
        private var sum = 0f
        private var count = 0
        private var phase = 0

        /** Takes one input sample; returns the new fill of [out]. */
        fun push(sample: Float, rate: Int, out: FloatArray, at: Int): Int {
            sum += sample; count++
            phase += RATE
            if (phase < rate) return at
            phase -= rate
            out[at] = sum / count
            sum = 0f; count = 0
            return at + 1
        }
    }
}

/** The loaded speech model. Loading takes seconds and a lot of memory, so it is released after use. */
class Recognizer(c: Context) : AutoCloseable {
    private val rec: OfflineRecognizer
    private val vadConfig: VadModelConfig

    init {
        val d = SpeechModel.dir(c)
        // Half the cores: a transcript is not worth a phone that stutters.
        val threads = (Runtime.getRuntime().availableProcessors() / 2).coerceIn(2, 4)
        rec = OfflineRecognizer(
            null,
            OfflineRecognizerConfig(
                featConfig = FeatureConfig(sampleRate = AudioDecoder.RATE, featureDim = 80),
                modelConfig = OfflineModelConfig(
                    transducer = OfflineTransducerModelConfig(
                        encoder = File(d, "encoder.int8.onnx").path, decoder = File(d, "decoder.int8.onnx").path, joiner = File(d, "joiner.int8.onnx").path,
                    ),
                    tokens = File(d, "tokens.txt").path, modelType = "nemo_transducer", numThreads = threads, provider = "cpu",
                ),
            ),
        )
        // The small model that finds where somebody speaks comes with the app.
        val vad = File(c.filesDir, "speech/silero_vad.onnx")
        if (!vad.isFile || vad.length() == 0L) {
            vad.parentFile?.mkdirs()
            c.assets.open("silero_vad.onnx").use { input -> vad.outputStream().use { input.copyTo(it) } }
        }
        vadConfig = VadModelConfig(
            sileroVadModelConfig = SileroVadModelConfig(
                model = vad.path, threshold = 0.5f, minSilenceDuration = 0.4f, minSpeechDuration = 0.25f, windowSize = WINDOW, maxSpeechDuration = 20f,
            ),
            sampleRate = AudioDecoder.RATE, numThreads = 1,
        )
    }

    /**
     * Writes down what is said in [file]. [progress] gets the milliseconds of sound done so
     * far. Returns null when [alive] said no before the end.
     */
    fun transcribe(file: File, alive: () -> Boolean, progress: (Long) -> Unit): List<Line>? {
        val lines = ArrayList<Line>()
        val vad = Vad(null, vadConfig)
        try {
            val window = FloatArray(WINDOW)
            val leveler = Leveler(WINDOW, AudioDecoder.RATE)
            var fill = 0
            var heard = 0L
            fun drain() {
                while (!vad.empty()) {
                    val seg = vad.front()
                    vad.pop()
                    if (Tone.isTone(seg.samples)) continue
                    val stream = rec.createStream()
                    try {
                        stream.acceptWaveform(seg.samples, AudioDecoder.RATE)
                        rec.decode(stream)
                        val r = rec.getResult(stream)
                        lines += Lines.split(r.tokens, r.timestamps, AudioDecoder.ms(seg.start.toLong()), AudioDecoder.ms(seg.samples.size.toLong()))
                    } finally {
                        stream.release()
                    }
                }
            }
            AudioDecoder.decode(file, alive) { samples, n ->
                var i = 0
                while (i < n) {
                    val take = minOf(WINDOW - fill, n - i)
                    System.arraycopy(samples, i, window, fill, take)
                    fill += take; i += take
                    if (fill == WINDOW) {
                        leveler.apply(window)
                        vad.acceptWaveform(window.copyOf())
                        fill = 0
                        drain()
                    }
                }
                heard += n
                progress(heard * 1000 / AudioDecoder.RATE)
            }
            if (!alive()) return null
            vad.flush()
            drain()
            return lines
        } finally {
            vad.release()
        }
    }

    override fun close() = rec.release()

    private companion object {
        const val WINDOW = 512
    }
}
