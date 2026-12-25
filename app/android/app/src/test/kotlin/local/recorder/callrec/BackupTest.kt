package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.file.Files
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

class BackupTest {
    private fun dir(): File = Files.createTempDirectory("backup").toFile()
    private val a = "2026-12-24 10.48.43"
    private val b = "2026-12-25 09.00.01"

    /** A phone with two recordings, one of them starred and transcribed, packed into a backup. */
    private fun backup(): ByteArray {
        val phone = dir()
        File(phone, "$a Anna Weber.m4a").writeBytes(ByteArray(70000) { (it % 251).toByte() })
        File(phone, "$b.aac").writeBytes(byteArrayOf(1, 2, 3))
        File(phone, "notes.txt").writeText("not a recording")
        val texts = File(phone, ".transcripts").apply { mkdirs() }
        File(texts, "$a.json").writeText("""{"lines":[]}""")
        val notes = File(phone, ".notes").apply { mkdirs() }
        File(notes, "$a.json").writeText("""{"topic":"Invoice"}""")
        val out = ByteArrayOutputStream()
        var last = 0
        Backup.write(out, phone.listFiles()!!.filter { it.isFile }, mapOf(a to """{"star":true,"name":"Anna Weber"}""", "junk" to "{}"), texts.listFiles()!!.toList(), notes.listFiles()!!.toList()) { last = it }
        assertEquals(3, last)
        return out.toByteArray()
    }

    @Test fun `a backup read on an empty phone brings back every recording with its star and transcript`() {
        val phone = dir()
        val texts = File(phone, ".transcripts")
        val meta = HashMap<String, String>()
        val r = Backup.read(ByteArrayInputStream(backup()), phone, texts, { it in meta }, { k, v -> meta[k] = v }, File(phone, ".notes"))
        assertEquals(2, r.added)
        assertEquals(0, r.skipped)
        assertEquals(70000, File(phone, "$a Anna Weber.m4a").length())
        assertEquals((69999 % 251).toByte(), File(phone, "$a Anna Weber.m4a").readBytes().last())
        assertTrue(File(phone, "$b.aac").exists())
        assertFalse(File(phone, "notes.txt").exists())
        assertEquals("""{"star":true,"name":"Anna Weber"}""", meta[a])
        assertEquals(1, meta.size)
        assertEquals("""{"lines":[]}""", File(texts, "$a.json").readText())
        assertEquals("""{"topic":"Invoice"}""", File(phone, ".notes/$a.json").readText())
        assertTrue(phone.list()!!.none { it.endsWith(".part") })
    }

    @Test fun `a call that is on the phone already is left as it is, whatever its file is called now`() {
        val phone = dir()
        // The same call, renamed since: the key is the date and time, not the whole name.
        File(phone, "$a Anna.m4a").writeText("mine")
        val meta = hashMapOf(a to """{"star":false}""")
        val r = Backup.read(ByteArrayInputStream(backup()), phone, File(phone, ".transcripts"), { it in meta }, { k, v -> meta[k] = v })
        assertEquals(1, r.added)
        assertEquals(1, r.skipped)
        assertEquals("mine", File(phone, "$a Anna.m4a").readText())
        assertFalse(File(phone, "$a Anna Weber.m4a").exists())
        assertEquals("""{"star":false}""", meta[a])
    }

    @Test fun `a file that is not a backup is refused before anything is written`() {
        val zip = ByteArrayOutputStream()
        ZipOutputStream(zip).use {
            it.putNextEntry(ZipEntry("recordings/$a.m4a")); it.write(1); it.closeEntry()
        }
        for (bytes in listOf(zip.toByteArray(), "just some text".toByteArray(), ByteArray(0))) {
            val phone = dir()
            try {
                Backup.read(ByteArrayInputStream(bytes), phone, File(phone, ".transcripts"), { false }, { _, _ -> fail("wrote meta") })
                fail("accepted a file that is not a backup")
            } catch (_: Backup.NotABackup) {
            }
            assertEquals(0, phone.list()!!.size)
        }
    }

    @Test fun `names in a backup cannot reach outside the recordings folder`() {
        val zip = ByteArrayOutputStream()
        ZipOutputStream(zip).use {
            it.putNextEntry(ZipEntry(Backup.MARK)); it.closeEntry()
            for (name in listOf("recordings/../$a evil.m4a", "recordings/sub/$a.m4a", "recordings/evil.sh", "../$a.m4a", "transcripts/../../$a.json", "meta/../x.json")) {
                it.putNextEntry(ZipEntry(name)); it.write(1); it.closeEntry()
            }
        }
        val root = dir()
        val phone = File(root, "phone").apply { mkdirs() }
        val r = Backup.read(ByteArrayInputStream(zip.toByteArray()), phone, File(phone, ".transcripts"), { false }, { _, _ -> fail("wrote meta") })
        assertEquals(0, r.added)
        assertEquals(0, phone.list()!!.size)
        assertEquals(listOf("phone"), root.list()!!.toList())
    }
}
