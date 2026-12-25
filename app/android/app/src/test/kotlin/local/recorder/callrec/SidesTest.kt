package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.abs
import kotlin.math.sin

class SidesTest {
    @Test fun `two voices are apart, the same mix in both channels is not`() {
        assertTrue(Sides.apart(5.0, 7.0, 12.0))
        assertTrue("one of them silent", Sides.apart(5.0, 0.0, 5.0))
        assertFalse(Sides.apart(5.0, 5.0, 0.0))
        assertFalse("the same, a little louder on one side", Sides.apart(5.0, 6.0, 0.05))
        assertFalse(Sides.apart(0.0, 0.0, 0.0))
    }

    @Test fun `a faint echo of the other person is not a voice of its own`() {
        // Levels of the user's call of 2026-12-25: -85 dB on one side while the other spoke at -25.
        val echo = FloatArray(100) { 0.00006f }
        val loud = FloatArray(100) { 0.056f }
        assertFalse(Sides.spoken(echo, loud, 32))
        assertTrue(Sides.spoken(loud, echo, 32))
        assertFalse("40 dB under the other", Sides.spoken(FloatArray(100) { 0.002f }, FloatArray(100) { 0.2f }, 32))
        assertTrue("both at once", Sides.spoken(FloatArray(100) { 0.03f }, loud, 32))
        assertTrue("a word within a long stretch", Sides.spoken(FloatArray(100) { if (it in 40..50) 0.1f else 0f }, loud, 32))
        assertTrue("a quiet speaker, the other silent", Sides.spoken(FloatArray(100) { 0.003f }, FloatArray(100), 32))
    }

    @Test fun `a long stretch with a handful of words is suspicious`() {
        assertTrue(Sparse.suspicious(6, 14.3f))
        assertTrue(Sparse.suspicious(0, 6.5f))
        assertFalse(Sparse.suspicious(24, 14.3f))
        assertFalse("short ones are left alone", Sparse.suspicious(1, 3f))
    }

    @Test fun `it is cut where it is quietest`() {
        val sound = FloatArray(160000) { if (it in 70000..76000) 0f else sin(it * 0.1).toFloat() }
        assertTrue(abs(Sparse.cut(sound, 16000) - 73000) < 2000)
    }

    @Test fun `the notes are told who speaks when that is known`() {
        assertEquals(listOf("Me: Hello. How much is it?", "Other: 180 euros.", "Me: Okay."),
            NotesText.lines(listOf(1 to "Hello.", 1 to "How much is it?", 2 to "180 euros.", 1 to "Okay.")))
        assertEquals(listOf("Hello.", "180 euros."), NotesText.lines(listOf(0 to "Hello.", 0 to "180 euros.")))
        assertTrue(NotesText.prompt("Me: Dobar dan, da li je stan slobodan?\nOther: Jeste.").let { "Me is the owner" in it && "Serbian" in it })
        assertTrue("no speaker names" in NotesText.prompt("Dobar dan. Jeste."))
        assertTrue(NotesText.tooShort(List(6) { "Other: Hi." }))
    }
}
