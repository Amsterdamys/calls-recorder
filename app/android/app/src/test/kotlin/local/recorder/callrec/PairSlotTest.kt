package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class PairSlotTest {
    @Test fun `the code field never comes by an update of a notification without it`() {
        val s = PairSlot()
        val waiting = s.next(false)
        val code = s.next(true)
        assertNotEquals(waiting, code)
        // Found again while the field is up: the same one, so that typing is not disturbed.
        assertEquals(code, s.next(true))
        // The code is being checked, it was wrong, and the field comes back.
        assertEquals(code, s.next(false))
        assertNotEquals(code, s.next(true))
    }

    @Test fun `after all are gone the field comes as a new one`() {
        val s = PairSlot()
        val first = s.next(true)
        s.clear()
        assertNotEquals(first, s.next(true))
    }
}
