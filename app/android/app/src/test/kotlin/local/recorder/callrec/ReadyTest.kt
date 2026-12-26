package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class ReadyTest {
    @Test fun `a call is new for a day`() {
        val h = 3600_000L
        val now = 1000 * h
        assertEquals(setOf("b"), Ready.fresh("""{"a":${now - 25 * h},"b":${now - 23 * h}}""", now).keys)
        assertTrue(Ready.fresh("{}", now).isEmpty())
        assertTrue(Ready.fresh("broken", now).isEmpty())
    }
}
