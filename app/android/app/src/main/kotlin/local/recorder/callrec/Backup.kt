package local.recorder.callrec

import android.content.Context
import android.net.Uri
import org.json.JSONObject
import java.io.File
import java.io.InputStream
import java.io.OutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

/**
 * Everything the user has in the app as one ZIP file: the recordings, what is known about each
 * call (who, which way, the star) and the transcripts. Reading such a file back only adds what
 * the phone does not have yet; it never changes or deletes anything that is already there.
 */
object Backup {
    const val MARK = "CallRecorder-backup.txt"
    private const val RECORDINGS = "recordings/"
    private const val META = "meta/"
    private const val TEXTS = "transcripts/"
    private const val NOTES = "notes/"
    private val keyRe = Regex("""^\d{4}-\d{2}-\d{2} \d{2}\.\d{2}\.\d{2}$""")
    private val fileRe = Regex("""^(\d{4}-\d{2}-\d{2} \d{2}\.\d{2}\.\d{2})[^/\\]*\.(m4a|aac)$""")
    private const val SMALL = 8 * 1024 * 1024

    class NotABackup : Exception("not a backup")

    class Result(var added: Int = 0, var skipped: Int = 0)

    /** The key of a recording, the date and time its file name begins with. Null for any other file. */
    fun keyOf(name: String): String? = fileRe.find(name)?.groupValues?.get(1)

    /**
     * [meta] is what is known about each call, as stored, by key. [texts] are the transcript
     * files, named `<key>.json`, and [notes] the notes of the calls, named the same. [progress] is called after each recording with how many are done.
     */
    fun write(out: OutputStream, recordings: List<File>, meta: Map<String, String>, texts: List<File>, notes: List<File> = emptyList(), progress: (Int) -> Unit = {}) {
        ZipOutputStream(out.buffered(1 shl 16)).use { zip ->
            zip.putNextEntry(ZipEntry(MARK))
            zip.write("Call Recorder backup, format 1\n".toByteArray())
            zip.closeEntry()
            for ((key, value) in meta) {
                if (!keyRe.matches(key)) continue
                zip.putNextEntry(ZipEntry("$META$key.json"))
                zip.write(value.toByteArray())
                zip.closeEntry()
            }
            for ((folder, f) in texts.map { TEXTS to it } + notes.map { NOTES to it }) {
                if (!keyRe.matches(f.name.removeSuffix(".json")) || !f.isFile) continue
                zip.putNextEntry(ZipEntry(folder + f.name))
                f.inputStream().use { it.copyTo(zip) }
                zip.closeEntry()
            }
            // Audio is compressed already: packing it again only costs time.
            zip.setLevel(0)
            var done = 0
            for (f in recordings) {
                if (keyOf(f.name) != null && f.isFile) {
                    zip.putNextEntry(ZipEntry(RECORDINGS + f.name).apply { time = f.lastModified() })
                    f.inputStream().use { it.copyTo(zip, 1 shl 16) }
                    zip.closeEntry()
                }
                progress(++done)
            }
        }
    }

    /**
     * Adds to [dir] every recording of the backup whose call is not there yet, and to [textDir]
     * the transcripts that are missing, to [notesDir] the notes. [putMeta] is called for calls nothing is known about yet.
     * A file that is not one of this app's backups is refused before anything is written.
     */
    fun read(
        input: InputStream, dir: File, textDir: File,
        hasMeta: (String) -> Boolean, putMeta: (String, String) -> Unit, notesDir: File? = null, progress: (Int) -> Unit = {},
    ): Result {
        val r = Result()
        val have = (dir.list() ?: emptyArray()).mapNotNull { keyOf(it) }.toMutableSet()
        var marked = false
        ZipInputStream(input.buffered(1 shl 16)).use { zip ->
            while (true) {
                val e = zip.nextEntry ?: break
                val name = e.name
                if (!marked) {
                    // The mark is the first entry of every backup this app writes.
                    if (name != MARK) throw NotABackup()
                    marked = true
                    continue
                }
                if (e.isDirectory) continue
                when {
                    name.startsWith(RECORDINGS) -> {
                        // Only the last part of the name is used, and only when it is a recording's name.
                        val file = name.substring(RECORDINGS.length)
                        val key = keyOf(file)
                        if (key == null) continue
                        if (key in have) { r.skipped++; progress(r.added + r.skipped); continue }
                        dir.mkdirs()
                        val part = File(dir, "$file.part")
                        try {
                            part.outputStream().use { zip.copyTo(it, 1 shl 16) }
                            if (!part.renameTo(File(dir, file))) throw java.io.IOException("cannot save $file")
                        } finally {
                            part.delete()
                        }
                        if (e.time > 0) File(dir, file).setLastModified(e.time)
                        have += key
                        r.added++
                        progress(r.added + r.skipped)
                    }
                    name.startsWith(META) -> {
                        val key = name.substring(META.length).removeSuffix(".json")
                        if (keyRe.matches(key) && !hasMeta(key)) putMeta(key, small(zip))
                    }
                    name.startsWith(TEXTS) || name.startsWith(NOTES) -> {
                        val file = name.substringAfter('/')
                        val to = (if (name.startsWith(TEXTS)) textDir else notesDir) ?: continue
                        val target = File(to, file)
                        if (keyRe.matches(file.removeSuffix(".json")) && file.endsWith(".json") && !target.exists()) {
                            to.mkdirs()
                            target.writeText(small(zip))
                        }
                    }
                }
            }
        }
        if (!marked) throw NotABackup()
        return r
    }

    private fun small(zip: InputStream): String {
        val bytes = zip.readNBytes(SMALL + 1)
        if (bytes.size > SMALL) throw java.io.IOException("entry too large")
        return String(bytes)
    }
}

/** The backup or the restore that is running now, and how the last one ended. */
object BackupJob {
    @Volatile private var kind = ""
    @Volatile private var done = 0
    @Volatile private var total = 0
    @Volatile private var result: JSONObject? = null

    val textDir: File get() = File(Prefs.DIR, ".transcripts")
    private fun meta(c: Context) = c.getSharedPreferences("meta", Context.MODE_PRIVATE)

    fun json(c: Context): JSONObject = JSONObject()
        .put("running", kind).put("done", done).put("total", total)
        .put("lastMs", Prefs.sp(c).getLong("lastBackupMs", 0L))
        .put("result", result ?: JSONObject.NULL)

    /** The app has shown how the last job ended. */
    fun seen() { result = null }

    fun backup(c: Context, to: Uri) = run(c, "backup") {
        val files = (File(Prefs.DIR).listFiles() ?: emptyArray()).filter { Backup.keyOf(it.name) != null }.sortedBy { it.name }
        total = files.size
        val known = meta(c).all.mapNotNull { (k, v) -> (v as? String)?.let { k to it } }.toMap()
        val texts = (textDir.listFiles() ?: emptyArray()).toList()
        try {
            val out = c.contentResolver.openOutputStream(to, "wt") ?: throw java.io.IOException("cannot open the file")
            Backup.write(out, files, known, texts, (Notes.dir.listFiles() ?: emptyArray()).toList()) { done = it }
        } catch (t: Throwable) {
            // Half a backup is worse than none: it looks like one.
            try { android.provider.DocumentsContract.deleteDocument(c.contentResolver, to) } catch (_: Throwable) { }
            throw t
        }
        Prefs.sp(c).edit().putLong("lastBackupMs", System.currentTimeMillis()).apply()
        JSONObject().put("count", files.size)
    }

    fun restore(c: Context, from: Uri) = run(c, "restore") {
        val input = c.contentResolver.openInputStream(from) ?: throw java.io.IOException("cannot open the file")
        val sp = meta(c)
        val r = Backup.read(input, File(Prefs.DIR), textDir, { sp.contains(it) }, { k, v -> sp.edit().putString(k, v).apply() }, Notes.dir) { done = it }
        JSONObject().put("added", r.added).put("skipped", r.skipped)
    }

    @Suppress("UNUSED_PARAMETER")
    private fun run(c: Context, what: String, job: () -> JSONObject) {
        synchronized(this) {
            if (kind.isNotEmpty()) return
            kind = what; done = 0; total = 0; result = null
        }
        Thread({
            val r = try {
                job().put("ok", true)
            } catch (_: Backup.NotABackup) {
                JSONObject().put("ok", false).put("why", "notBackup")
            } catch (t: Throwable) {
                android.util.Log.w("CallRecBackup", what, t)
                JSONObject().put("ok", false).put("why", "failed")
            }
            result = r.put("kind", what)
            kind = ""
        }, "callrec-$what").start()
    }
}
