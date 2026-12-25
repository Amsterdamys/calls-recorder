package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class BatchProgressTest {
    @Test fun `three calls make one progress from 0 to 1`() {
        val b = BatchProgress()
        val sizes = longArrayOf(100, 300, 100)
        var left = 500L
        val seen = ArrayList<Float>()
        for (size in sizes) {
            for (part in listOf(0f, 0.5f, 1f)) seen += b.at(left, size, part)
            left -= size
            b.finished(size)
        }
        val expected = listOf(0f, 0.1f, 0.2f, 0.2f, 0.5f, 0.8f, 0.8f, 0.9f, 1f)
        expected.zip(seen).forEach { (e, s) -> assertEquals(e, s, 0.001f) }
    }

    @Test fun `it never goes back, not when a call joins and not when one starts over`() {
        val b = BatchProgress()
        assertEquals(0.5f, b.at(100, 100, 0.5f), 0.001f)
        assertEquals(0.5f, b.at(1000, 100, 0.5f), 0.001f)
        assertEquals(0.5f, b.at(1000, 100, 0f), 0.001f)
        b.finished(100)
        assertTrue(b.at(900, 900, 0.6f) > 0.5f)
    }

    @Test fun `the next queue starts from 0`() {
        val b = BatchProgress()
        b.at(100, 100, 1f); b.finished(100); b.reset()
        assertEquals(0f, b.at(200, 200, 0f), 0.001f)
    }
}
