package local.recorder.callrec

import android.content.Context
import android.util.Log
import org.json.JSONObject
import java.io.File
import java.io.RandomAccessFile
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest

/**
 * A model the app downloads once, when the user asks for it, and then runs on the phone.
 *
 * The files come from one fixed revision of the model's repository and each is checked against
 * its SHA-256, so every phone gets exactly the files that were tested. They lie in the app's
 * own storage under [folder], and [title] is the maker, the name and the version for the user.
 */
abstract class DownloadedModel(
    val id: String, val title: String, private val folder: String, private val source: String, private val files: List<Part>,
) {
    class Part(val name: String, val size: Long, val sha256: String)

    val size = files.sumOf { it.size }

    /** Called when a download has ended, well or not. */
    protected abstract fun onDone(c: Context)

    @Volatile private var job = ""      // "", "downloading", "checking"
    @Volatile private var done = 0L
    @Volatile private var failed = ""   // "", "network", "space", "damaged"
    @Volatile private var stop = false

    fun dir(c: Context) = File(c.filesDir, "$folder/$id")
    private fun part(c: Context, p: Part) = File(dir(c), p.name + ".part")
    fun ready(c: Context) = files.all { File(dir(c), it.name).length() == it.size }
    val busy get() = job.isNotEmpty()

    /** What has arrived so far, finished files and the one in progress. */
    private fun have(c: Context) = files.sumOf { p -> File(dir(c), p.name).length().takeIf { it == p.size } ?: part(c, p).length() }

    fun json(c: Context): JSONObject = JSONObject()
        .put("state", if (job.isNotEmpty()) job else if (ready(c)) "ready" else if (failed.isNotEmpty()) "failed" else "missing")
        .put("name", title).put("why", failed).put("done", done).put("total", size)

    @Synchronized
    fun start(c: Context) {
        if (job.isNotEmpty() || ready(c)) return
        job = "downloading"; failed = ""; stop = false
        val app = c.applicationContext
        done = have(app)
        Thread({
            try {
                Awake.during(app, "download") { fetch(app) }
            } catch (t: Throwable) {
                Log.w("CallRecModel", id, t)
                if (!stop && failed.isEmpty()) failed = "network"
            }
            job = ""
            onDone(app)
        }, "callrec-model").start()
    }

    /** Stops the download; what has arrived is kept and the next start goes on from there. */
    fun cancel() { stop = true }

    fun delete(c: Context) {
        if (job.isNotEmpty()) return
        dir(c).deleteRecursively(); failed = ""; done = 0
    }

    private fun fetch(c: Context) {
        dir(c).mkdirs()
        if (c.filesDir.usableSpace < size - have(c) + 50_000_000L) { failed = "space"; return }
        for (p in files) {
            val target = File(dir(c), p.name)
            if (target.length() == p.size) continue
            target.delete()
            val part = part(c, p)
            if (part.length() > p.size) part.delete()
            var tries = 0
            while (part.length() < p.size && !stop) {
                try {
                    download(p, part)
                    tries = 0
                } catch (e: java.io.IOException) {
                    if (++tries > 5) throw e
                    Thread.sleep(3000L * tries)
                }
            }
            if (stop) return
            job = "checking"
            if (part.length() != p.size || sha256(part) != p.sha256) {
                part.delete(); done = have(c); failed = "damaged"; return
            }
            if (!part.renameTo(target)) { failed = "space"; return }
            job = "downloading"
        }
    }

    private fun download(p: Part, part: File) {
        val have = part.length()
        val con = URL(source + p.name).openConnection() as HttpURLConnection
        con.connectTimeout = 20000; con.readTimeout = 30000
        con.setRequestProperty("User-Agent", "CallRecorder")
        if (have > 0) con.setRequestProperty("Range", "bytes=$have-")
        try {
            val code = con.responseCode
            if (code != 200 && code != 206) throw java.io.IOException("HTTP $code")
            RandomAccessFile(part, "rw").use { f ->
                // A server that ignores the range sends the whole file again.
                if (code == 200) { f.setLength(0); done -= have } else f.seek(have)
                con.inputStream.use { input ->
                    val buf = ByteArray(1 shl 16)
                    while (!stop) {
                        val n = input.read(buf)
                        if (n < 0) break
                        f.write(buf, 0, n)
                        done += n
                    }
                }
            }
        } finally {
            con.disconnect()
        }
    }

    private fun sha256(f: File): String {
        val md = MessageDigest.getInstance("SHA-256")
        f.inputStream().use { input ->
            val buf = ByteArray(1 shl 16)
            while (true) {
                val n = input.read(buf)
                if (n < 0) break
                md.update(buf, 0, n)
            }
        }
        return md.digest().joinToString("") { "%02x".format(it) }
    }
}
