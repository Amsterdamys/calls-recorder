package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FolderTest {
    private val now = 1_000_000L
    private val key = "2026-05-14 10.30.00"
    private val saved = "/storage/emulated/0/Recordings/CallRecorder/$key.m4a"
    private fun e(name: String, age: Long) = Folder.Entry(name, now - age)

    @Test fun `a call just saved is taken at once, also after it was renamed for the person`() {
        for (name in listOf("$key.m4a", "$key Anna Weber.m4a")) {
            val files = listOf(e(name, 500))
            assertEquals(mapOf(key to name), Folder.finished(files, "", saved, now))
            assertEquals(setOf(key), Folder.present(files))
        }
    }

    @Test fun `a new file nobody has said is finished waits, but is not gone`() {
        val files = listOf(e("$key Ana.m4a", 500), e("2026-05-13 10.00.00.m4a", 90_000))
        assertEquals(listOf("2026-05-13 10.00.00"), Folder.finished(files, "", "", now).keys.toList())
        assertTrue(key in Folder.present(files))
        assertTrue(key in Folder.finished(files, "", "", now + 4000))
    }

    @Test fun `the call being recorded is not finished, and what is no recording is passed over`() {
        val files = listOf(e("$key.aac", 9000), e(".transcripts", 9000), e("notes.txt", 9000))
        assertTrue(Folder.finished(files, saved.replace("m4a", "aac"), "", now).isEmpty())
        assertEquals(setOf(key), Folder.present(files))
    }

    @Test fun `newest first`() {
        val files = listOf(e("2026-05-12 10.00.00.m4a", 90_000), e("2026-05-14 09.00.00 A.m4a", 90_000), e("2026-05-13 10.00.00.m4a", 90_000))
        assertEquals(listOf("2026-05-14 09.00.00", "2026-05-13 10.00.00", "2026-05-12 10.00.00"), Folder.finished(files, "", "", now).keys.toList())
    }
}
