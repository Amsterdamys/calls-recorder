package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Test

/** The user is told in plain words why recording is not possible. */
class ReasonTest {
    @Test fun `a full phone, a closed folder and missing audio are told apart`() {
        assertEquals(R.string.h_why_storage, Health.reason("storage almost full"))
        assertEquals(R.string.h_why_folder, Health.reason("cannot write to /storage/emulated/0/Recordings/CallRecorder"))
        for (raw in listOf("stream did not start", "stream not initialised", "read=-38", "session not capturing", ""))
            assertEquals(raw, R.string.h_why_audio, Health.reason(raw))
    }
}
