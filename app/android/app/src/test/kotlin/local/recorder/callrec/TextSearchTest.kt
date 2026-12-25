package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class TextSearchTest {
    private fun find(query: String, vararg lines: String) = TextSearch.find(lines.map { TextSearch.fold(it) }, query)

    @Test fun `a word is found whatever its case and its marks`() {
        assertEquals(listOf(0), find("sta", "Šta ćeš sutra?"))
        assertEquals(listOf(0), find("ŠTA", "šta ćeš sutra"))
        assertEquals(listOf(0), find("djordje", "Zvao je Đorđe"))
        assertEquals(listOf(0), find("елка", "Ёлка стоит"))
        assertEquals(listOf(1), find("Invoice", "Hello", "Bring the invoice, please"))
    }

    @Test fun `every word of the question has to be in the line, in any order`() {
        assertEquals(listOf(0), find("saturday code", "The code for Saturday is 4417", "Saturday then"))
        assertEquals(emptyList<Int>(), find("monday code", "The code for Saturday is 4417"))
    }

    @Test fun `no more lines of one call than the limit, and nothing for an empty question`() {
        assertEquals(listOf(0, 1, 2), find("a", "a", "a", "a", "a"))
        assertEquals(emptyList<Int>(), find("   ", "a"))
    }

    @Test fun `sound of any rate comes down to sixteen thousand samples a second`() {
        for (rate in listOf(48000, 44100, 16000, 8000 * 3)) {
            val d = AudioDecoder.Downsampler()
            val out = FloatArray(rate)
            var n = 0
            for (i in 0 until rate) n = d.push(0.5f, rate, out, n)
            assertEquals("$rate", 16000, n)
            assertEquals(0.5f, out[n - 1], 0.0001f)
        }
    }

    @Test fun `a stretch of speech becomes one line per sentence, each with the time it starts`() {
        val tokens = arrayOf(" Hel", "lo", " Mar", "ko", ".", " Do", " you", " have", " a", " min", "ute", "?", " Yes")
        val times = floatArrayOf(0.2f, 0.4f, 0.6f, 0.8f, 0.9f, 2.0f, 2.2f, 2.4f, 2.5f, 2.6f, 2.8f, 2.9f, 4.0f)
        val lines = Lines.split(tokens, times, 10000, 5000)
        assertEquals(listOf("Hello Marko.", "Do you have a minute?", "Yes"), lines.map { it.text })
        assertEquals(listOf(10200L, 12000L, 14000L), lines.map { it.t })
        assertEquals(listOf(1800L, 2000L, 1000L), lines.map { it.d })
    }

    @Test fun `speech without full stops is still cut into lines, and never in the middle of a word`() {
        val tokens = Array(60) { if (it % 2 == 0) " wo" else "rd" }
        val times = FloatArray(60) { it * 1f }
        val lines = Lines.split(tokens, times, 0, 60000)
        assertEquals(4, lines.size)
        for (l in lines) assertEquals("word", l.text.split(" ").toSet().single())
        assertEquals(emptyList<Line>(), Lines.split(arrayOf(" ", ""), floatArrayOf(0f, 1f), 0, 1000))
        // Times that do not fit the words: the whole text as one line.
        assertEquals("a b", Lines.split(arrayOf(" a", " b"), floatArrayOf(0f), 500, 1000).single().text)
    }

    @Test fun `a faint voice is brought up, a loud one is left alone, and nothing goes past full level`() {
        fun tone(peak: Float) = FloatArray(512) { peak * Math.sin(it * 0.3).toFloat() }
        val faint = tone(0.004f)
        Leveler(512, 16000).apply(faint)
        assertEquals(0.14f, faint.max(), 0.02f)
        val loud = tone(0.5f)
        Leveler(512, 16000).apply(loud)
        assertEquals(0.5f, loud.max(), 0.001f)
        // Right after a loud voice a faint one is raised only a little: the level comes down slowly.
        val l = Leveler(512, 16000)
        l.apply(tone(0.5f))
        val after = tone(0.004f)
        l.apply(after)
        assertEquals(0.004f, after.max(), 0.001f)
        val hiss = tone(0.0001f)
        Leveler(512, 16000).apply(hiss)
        assertEquals(0.004f, hiss.max(), 0.0005f)
    }

    @Test fun `the time of a line stays right in a long call`() {
        // An hour in: 57 600 000 samples, which times 1000 does not fit an Int.
        assertEquals(3_600_000L, AudioDecoder.ms(57_600_000L))
        assertEquals(250L, AudioDecoder.ms(4000L))
    }

    @Test fun `an app that did not survive the speech model does not try forever`() {
        fun d(note: String, key: String = "a") = Transcripts.afterDeath(note, key).let { it.giveUp to it.skipCall }
        assertEquals(false to false, d(""))
        // Died once on this call: it gets one more try.
        assertEquals(false to false, d("a|1|1"))
        // Twice on the same call: that call is skipped, the others go on.
        assertEquals(false to true, d("a|2|2"))
        assertEquals(false to false, d("a|2|2", key = "b"))
        // Three times in a row, whatever the call: transcripts stop until the user turns them on again.
        assertEquals(true to false, d("c|3|1", key = "b"))
        assertEquals(false to false, d("rubbish"))
    }

    @Test fun `a busy signal, a beep and keypad tones are told from a voice`() {
        fun wave(seconds: Double, f: (Double) -> Double) = FloatArray((seconds * 16000).toInt()) { f(it / 16000.0).toFloat() }
        fun sine(hz: Double, t: Double) = Math.sin(2 * Math.PI * hz * t)
        // The busy signal of the emulator's calls, which came out as "Yeah. Yeah. Yeah."
        assertTrue(Tone.isTone(wave(0.6) { 0.5 * sine(480.0, it) + 0.5 * sine(620.0, it) }))
        assertTrue(Tone.isTone(wave(1.0) { 0.3 * sine(425.0, it) }))
        assertTrue(Tone.isTone(wave(0.4) { 0.3 * sine(770.0, it) + 0.3 * sine(1336.0, it) }))
        // Something voice-like: a pitch that moves, with overtones, and breath noise on it.
        val noise = java.util.Random(7)
        val voice = wave(2.0) { t ->
            val pitch = 120 + 40 * Math.sin(2 * Math.PI * 1.3 * t)
            val phase = 2 * Math.PI * (120 * t - 40 / (2 * Math.PI * 1.3) * Math.cos(2 * Math.PI * 1.3 * t))
            (1..12).sumOf { h -> Math.sin(h * phase) / h } * 0.2 + noise.nextGaussian() * 0.02 + 0 * pitch
        }
        assertTrue("voice-like sound: ${Tone.share(voice)}", Tone.share(voice) < 0.7f)
        val hiss = wave(1.0) { noise.nextGaussian() * 0.1 }
        assertTrue(Tone.share(hiss) < 0.2f)
        // Too short to tell: let it through.
        assertEquals(0f, Tone.share(FloatArray(500) { 0.5f }), 0f)
    }
}
