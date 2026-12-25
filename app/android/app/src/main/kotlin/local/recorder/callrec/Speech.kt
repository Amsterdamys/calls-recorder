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
import java.io.File
import java.nio.ByteOrder

/**
 * The speech model that writes the transcripts.
 *
 * NVIDIA Parakeet TDT 0.6b v3, as packaged for sherpa-onnx. Of the models tried on English,
 * Serbian and Russian speech at telephone quality it was the most accurate and the fastest.
 * (The same model as one archive on GitHub is smaller, but that archive is rebuilt upstream
 * now and then, which changes its bytes.)
 */
object SpeechModel : DownloadedModel(
    "parakeet-v3", "NVIDIA Parakeet TDT 0.6B v3", "speech",
    "https://huggingface.co/csukuangfj/sherpa-onnx-nemo-parakeet-tdt-0.6b-v3-int8/resolve/1b9656b62082e659d631466eedad15e7fa75b2e0/",
    listOf(
        Part("tokens.txt", 93939, "d58544679ea4bc6ac563d1f545eb7d474bd6cfa467f0a6e2c1dc1c7d37e3c35d"),
        Part("joiner.int8.onnx", 6355277, "cbd02f3696e9944970111fb439d9c3fd365a80374565f13f2b9c7007d253fc98"),
        Part("decoder.int8.onnx", 11845274, "0222a86147299d4dee90edf95b6d13827edb42ad8b7c9cf0b2582f030937c0b5"),
        Part("encoder.int8.onnx", 653312901, "75746d7d8c3c386eb12e4a853f97bc821c577f2635aba078777ed3466c5dfd2f"),
    ),
) {
    override fun onDone(c: Context) = Transcripts.kick(c, now = true)
}

/**
 * One stretch of speech in a call: when it starts, how long it is, and what was said. [who] is
 * [ME] or [OTHER] when the recording keeps the two voices apart, and 0 when it does not.
 */
class Line(val t: Long, val d: Long, val text: String, val who: Int = 0) {
    companion object { const val ME = 1; const val OTHER = 2 }
}

/** Two voices, each in a channel of its own. */
object Sides {
    /**
     * Whether two channels really hold two different sounds. [a] and [b] are their energies,
     * [difference] that of one minus the other: nothing when both hold the same mix.
     */
    fun apart(a: Double, b: Double, difference: Double) = a + b > 0 && difference > 0.1 * (a + b)

    /**
     * Whether a stretch heard in one channel was spoken there. A channel also carries a faint
     * echo of the other person, which is brought up with the rest and would be written down
     * twice. [own] and [other] are the levels of both channels, window by window ([windowMs] each).
     */
    fun spoken(own: FloatArray, other: FloatArray, windowMs: Int): Boolean {
        var ms = 0
        for (i in own.indices) if (own[i] > 0.001f && own[i] > other[i] * 0.06f) ms += windowMs
        return ms >= 200
    }
}

/**
 * When both people talk at once in a mixed recording, the model sometimes writes one sentence
 * out of a long stretch and drops the rest. Such a stretch is cut where it is quietest and tried again.
 */
object Sparse {
    /** Even slow speech has more than about one word a second. */
    fun suspicious(words: Int, seconds: Float) = seconds >= 6f && words < seconds * 0.9f

    /** The quietest fifth of a second in the middle part of [sound]. */
    fun cut(sound: FloatArray, rate: Int): Int {
        val w = rate / 5
        var best = sound.size / 2
        var least = Double.MAX_VALUE
        var i = (sound.size * 0.3).toInt()
        while (i + w < sound.size * 0.7) {
            var e = 0.0
            for (k in i until i + w) e += sound[k] * sound[k]
            if (e < least) { least = e; best = i + w / 2 }
            i += w / 4
        }
        return best
    }

    fun words(lines: List<Line>) = lines.sumOf { l -> l.text.split(' ').count { it.isNotBlank() } }
}

/** Turns what the model heard in one stretch of speech into sentences, each with its own time. */
object Lines {
    /**
     * [tokens] are the pieces of words the model wrote, a piece that begins a word starting
     * with a space; [times] says for each when it was said, in seconds from the start of the
     * stretch, which begins [startMs] into the call and is [lengthMs] long. A new line starts
     * after a full stop, a question mark or an exclamation mark, and after [maxMs] without one.
     */
    fun split(tokens: Array<String>, times: FloatArray, startMs: Long, lengthMs: Long, maxMs: Long = 15000, who: Int = 0): List<Line> {
        val whole = tokens.joinToString("").trim()
        if (whole.isEmpty()) return emptyList()
        if (tokens.size != times.size) return listOf(Line(startMs, lengthMs, whole, who))
        val out = ArrayList<Line>()
        val text = StringBuilder()
        var from = -1L
        fun close(until: Long) {
            val line = text.toString().trim()
            if (line.isNotEmpty()) out += Line(startMs + from, (until - from).coerceAtLeast(300), line, who)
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
     * says no. Two channels are mixed into one, or with [apart] handed over side by side.
     */
    fun decode(file: File, alive: () -> Boolean, apart: Boolean = false, sink: (Array<FloatArray>, Int) -> Unit) {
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
            val down = Array(if (apart) 2 else 1) { Downsampler() }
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
                        val out = Array(down.size) { FloatArray(frames * RATE / rate + 2) }
                        var n = 0
                        for (f in 0 until frames) {
                            if (apart) {
                                val at = n
                                for (side in 0..1) n = down[side].push(pcm.get(f * channels + minOf(side, channels - 1)) / 32768f, rate, out[side], at)
                            } else {
                                var sum = 0
                                for (ch in 0 until channels) sum += pcm.get(f * channels + ch)
                                n = down[0].push(sum / (channels * 32768f), rate, out[0], n)
                            }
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

    /** Whether [file] keeps the two voices apart, judged by its first three minutes. */
    fun voicesApart(file: File): Boolean {
        val ex = MediaExtractor()
        try {
            ex.setDataSource(file.absolutePath)
            if ((0 until ex.trackCount).none { i -> ex.getTrackFormat(i).let { it.containsKey(MediaFormat.KEY_CHANNEL_COUNT) && it.getInteger(MediaFormat.KEY_CHANNEL_COUNT) == 2 } }) return false
        } finally {
            ex.release()
        }
        var a = 0.0
        var b = 0.0
        var difference = 0.0
        var heard = 0L
        decode(file, { heard < 180L * RATE }, apart = true) { s, n ->
            for (i in 0 until n) {
                val x = s[0][i]
                val y = s[1][i]
                a += x * x; b += y * y; difference += (x - y) * (x - y)
            }
            heard += n
        }
        return Sides.apart(a, b, difference)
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

    /** What is said in [sound], which begins [startMs] into the call. */
    private fun hear(sound: FloatArray, startMs: Long, who: Int, depth: Int = 0): List<Line> {
        val stream = rec.createStream()
        val heard = try {
            stream.acceptWaveform(sound, AudioDecoder.RATE)
            rec.decode(stream)
            val r = rec.getResult(stream)
            Lines.split(r.tokens, r.timestamps, startMs, AudioDecoder.ms(sound.size.toLong()), who = who)
        } finally {
            stream.release()
        }
        if (depth > 2 || !Sparse.suspicious(Sparse.words(heard), sound.size.toFloat() / AudioDecoder.RATE)) return heard
        val cut = Sparse.cut(sound, AudioDecoder.RATE)
        val again = hear(sound.copyOfRange(0, cut), startMs, who, depth + 1) +
            hear(sound.copyOfRange(cut, sound.size), startMs + AudioDecoder.ms(cut.toLong()), who, depth + 1)
        return if (Sparse.words(again) > Sparse.words(heard) * 1.3) again else heard
    }

    /** One voice, or the mix of both: finds where somebody speaks in it. */
    private inner class Ear(val who: Int) : AutoCloseable {
        val vad = Vad(null, vadConfig)
        private val leveler = Leveler(WINDOW, AudioDecoder.RATE)
        private val window = FloatArray(WINDOW)
        /** How loud it was, window by window, before quiet speech was brought up. */
        var levels = FloatArray(4096)
        var count = 0

        fun take(samples: FloatArray, from: Int) {
            System.arraycopy(samples, from, window, 0, WINDOW)
            var sum = 0f
            for (v in window) sum += v * v
            if (count == levels.size) levels = levels.copyOf(count * 2)
            levels[count++] = Math.sqrt((sum / WINDOW).toDouble()).toFloat()
            leveler.apply(window)
            vad.acceptWaveform(window.copyOf())
        }

        override fun close() = vad.release()
    }

    /**
     * Writes down what is said in [file]. A recording with separate channels is heard one voice
     * at a time, so that nothing is lost when both talk at once. [progress] gets the
     * milliseconds of sound done so far. Returns null when [alive] said no before the end.
     */
    fun transcribe(file: File, alive: () -> Boolean, progress: (Long) -> Unit): List<Line>? {
        val lines = ArrayList<Line>()
        val apart = AudioDecoder.voicesApart(file)
        // The recorder writes the phone's own voice first.
        val ears = if (apart) listOf(Ear(Line.ME), Ear(Line.OTHER)) else listOf(Ear(0))
        try {
            val hold = Array(ears.size) { FloatArray(WINDOW) }
            var fill = 0
            var heard = 0L
            fun drain() {
                for ((side, ear) in ears.withIndex()) while (!ear.vad.empty()) {
                    val seg = ear.vad.front()
                    ear.vad.pop()
                    if (Tone.isTone(seg.samples)) continue
                    if (apart) {
                        val from = (seg.start / WINDOW).toInt().coerceIn(0, ear.count)
                        val to = ((seg.start + seg.samples.size) / WINDOW).toInt().coerceIn(from, ear.count)
                        if (!Sides.spoken(ear.levels.copyOfRange(from, to), ears[1 - side].levels.copyOfRange(from, to), WINDOW * 1000 / AudioDecoder.RATE)) continue
                    }
                    lines += hear(seg.samples, AudioDecoder.ms(seg.start.toLong()), ear.who)
                }
            }
            AudioDecoder.decode(file, alive, apart) { samples, n ->
                var i = 0
                while (i < n) {
                    val take = minOf(WINDOW - fill, n - i)
                    for (side in ears.indices) System.arraycopy(samples[side], i, hold[side], fill, take)
                    fill += take; i += take
                    if (fill == WINDOW) {
                        for ((side, ear) in ears.withIndex()) ear.take(hold[side], 0)
                        fill = 0
                        drain()
                    }
                }
                heard += n
                progress(heard * 1000 / AudioDecoder.RATE)
            }
            if (!alive()) return null
            for (ear in ears) ear.vad.flush()
            drain()
            return lines.sortedBy { it.t }
        } finally {
            for (ear in ears) ear.close()
        }
    }

    override fun close() = rec.release()

    private companion object {
        const val WINDOW = 512
    }
}
