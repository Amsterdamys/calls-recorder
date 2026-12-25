package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class PairCodeTest {
    @Test fun `six digits are accepted as they are`() = assertEquals("482913", PairCode.clean("482913"))
    @Test fun `spaces and a dash typed between the digits are dropped`() = assertEquals("482913", PairCode.clean(" 482 913\n"))
    @Test fun `a dash between the halves is dropped`() = assertEquals("048291", PairCode.clean("048-291"))
    @Test fun `five digits are not a code`() = assertNull(PairCode.clean("48291"))
    @Test fun `seven digits are not a code`() = assertNull(PairCode.clean("4829137"))
    @Test fun `letters are not a code`() = assertNull(PairCode.clean("48a913"))
    @Test fun `empty text is not a code`() = assertNull(PairCode.clean(""))
}

class PairFailureTest {
    // What the ADB library reports when the phone rejects the code (seen on Android 15).
    @Test fun `a rejected code is reported as a wrong code`() =
        assertEquals(PairCode.Failure.WRONG_CODE, PairCode.failure(java.io.IOException("Could not exchange peer info.")))

    @Test fun `a refused connection means the code screen is closed`() =
        assertEquals(PairCode.Failure.SCREEN_CLOSED, PairCode.failure(java.net.ConnectException("Connection refused")))

    @Test fun `a refused connection wrapped in another error still means the code screen is closed`() =
        assertEquals(PairCode.Failure.SCREEN_CLOSED, PairCode.failure(java.io.IOException(java.net.ConnectException("ECONNREFUSED"))))

    @Test fun `anything else is reported as unknown`() =
        assertEquals(PairCode.Failure.OTHER, PairCode.failure(IllegalStateException("boom")))
}
