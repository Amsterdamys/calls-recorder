package local.recorder.callrec

import android.content.Context
import android.media.AudioManager
import android.os.Process
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.Normalizer
import java.text.SimpleDateFormat
import java.util.Locale

/** Finding words in transcripts. Letters are compared without case and without their marks. */
object TextSearch {
    private val marks = Regex("\\p{Mn}+")

    /** "Šta" and "sta" are the same word to a search, and so are "Đorđe" and "djordje". */
    fun fold(s: String): String =
        marks.replace(Normalizer.normalize(s.lowercase(Locale.ROOT), Normalizer.Form.NFD), "").replace("đ", "dj").replace('ё', 'е')

    /** The lines of [lines] (their folded text) that hold every word of [query], at most [limit]. */
    fun find(lines: List<String>, query: String, limit: Int = 3): List<Int> {
        val words = fold(query).split(Regex("\\s+")).filter { it.isNotEmpty() }
        if (words.isEmpty()) return emptyList()
        val hits = ArrayList<Int>()
        for ((i, line) in lines.withIndex()) {
            if (words.all { line.contains(it) }) {
                hits += i
                if (hits.size == limit) break
            }
        }
        return hits
    }
}

/**
 * The transcripts of the calls: one small file per call, next to the recordings, and the queue
 * that writes them. One call is transcribed at a time, never during a call, and the speech
 * model is let go of as soon as the queue is empty.
 */
object Transcripts {
    private const val TAG = "CallRecText"
    private const val TRYING = "textTrying"  // "call|times in a row|times for this call"
    private const val BROKEN = "textBroken"
    val dir: File get() = BackupJob.textDir
    private fun file(key: String) = File(dir, "$key.json")
    private fun cfg(c: Context) = Prefs.sp(c)
    fun enabled(c: Context) = cfg(c).getBoolean("text", false)
    val busy get() = worker != null

    @Volatile private var worker: Thread? = null
    @Volatile private var current = ""
    @Volatile private var progress = 0f
    @Volatile private var lastScan = 0L
    /** The queue as a whole: the size of what is left in it, and of the call being written now. */
    private val batch = BatchProgress()
    @Volatile private var left = 0L
    @Volatile private var size = 0L
    /** The calls that wait for their transcript, the one being written now included. */
    @Volatile private var queue: List<String> = emptyList()
    @Volatile private var waiting = 0
    @Volatile private var missing = 0
    @Volatile private var unsupported = false
    private val wanted = LinkedHashSet<String>()

    fun json(c: Context): JSONObject = JSONObject()
        .put("enabled", enabled(c)).put("model", SpeechModel.json(c)).put("unsupported", unsupported || cfg(c).getBoolean(BROKEN, false))
        .put("current", current).put("progress", progress.toDouble())
        .put("overall", (if (current.isEmpty()) 0f else batch.at(left, size, progress)).toDouble()).put("waiting", waiting).put("missing", missing)
        .put("queue", JSONArray(queue))

    /** The calls that have a transcript, by key: "ok", "empty" when no speech was found, or "failed". */
    fun index(): String {
        val out = JSONObject()
        for (f in dir.listFiles() ?: emptyArray()) {
            if (!f.name.endsWith(".json")) continue
            // Only a transcript without lines is this short.
            val small = if (f.length() < 96) f.readText() else ""
            out.put(f.name.removeSuffix(".json"), if (small.contains("\"failed\"")) "failed" else if (small.contains("\"lines\":[]")) "empty" else "ok")
        }
        return out.toString()
    }

    fun read(key: String): String? = file(key).takeIf { it.isFile }?.readText()

    /** The recording was deleted: its transcript goes with it. */
    fun forget(key: String) {
        file(key).delete()
        synchronized(wanted) { wanted.remove(key) }
        queue = queue - key
    }

    /** The user asked for this call, or with an empty [key] for every call that has no transcript. */
    fun request(c: Context, key: String) {
        synchronized(wanted) {
            if (key.isNotEmpty()) {
                file(key).delete(); wanted += key
                // They were written out of the old text.
                Notes.forget(key)
            } else {
                wanted += recordings().keys.filter { !file(it).isFile }
            }
        }
        // While a call is being written the queue is looked at only after it: count the new ones now.
        if (worker != null) next(c, peek = true)
        kick(c, now = true)
    }

    fun setEnabled(c: Context, on: Boolean) {
        // Switching it on again is also how the user says "try once more" after it gave up.
        val e = cfg(c).edit().putBoolean("text", on).remove(BROKEN).remove(TRYING)
        // Calls from before this moment are transcribed only when asked for.
        if (on && !cfg(c).contains("textSince")) e.putLong("textSince", System.currentTimeMillis())
        e.apply()
        if (on) kick(c, now = true)
    }

    /** What is in the folder now, or null when it cannot be read. */
    private fun folder(): List<Folder.Entry>? = File(Prefs.DIR).listFiles()?.map { Folder.Entry(it.name, it.lastModified()) }

    /** Recordings that are finished, by key. */
    private fun recordings(files: List<Folder.Entry> = folder() ?: emptyList()): Map<String, File> {
        val status = HelperClient.status()
        return Folder.finished(
            files, status?.optJSONObject("session")?.optString("file") ?: "", status?.optJSONObject("lastResult")?.optString("file") ?: "",
            System.currentTimeMillis(),
        ).mapValues { File(Prefs.DIR, it.value) }
    }

    private fun startOf(key: String): Long =
        try { SimpleDateFormat("yyyy-MM-dd HH.mm.ss", Locale.US).parse(key)?.time ?: 0L } catch (_: Throwable) { 0L }

    /**
     * Looks whether there is something to transcribe and starts the work. Called by the guard
     * every few seconds and by the app; it does the look itself at most every 15 seconds.
     */
    fun kick(c: Context, now: Boolean = false) {
        val t = System.currentTimeMillis()
        if (!now && t - lastScan < 15000) return
        lastScan = t
        if (worker != null) return
        val app = c.applicationContext
        // Nothing to look for on a phone where transcripts were never set up.
        if (!SpeechModel.ready(app)) return
        if (next(app, peek = true) == null) return
        // Two models at once are too much for a phone. The transcript goes first: the notes need it.
        if (Notes.busy) { Notes.pause(); return }
        synchronized(this) {
            if (worker != null) return
            worker = Thread({
                Process.setThreadPriority(Process.THREAD_PRIORITY_BACKGROUND)
                try { Awake.during(app, "text") { work(app) } } catch (t: Throwable) { Log.w(TAG, "work", t) }
                current = ""; progress = 0f; size = 0
                batch.reset()
                worker = null
                Notes.kick(app, now = true)
            }, "callrec-text").also { it.start() }
        }
    }

    private fun inCall(c: Context) = c.getSystemService(AudioManager::class.java).mode == AudioManager.MODE_IN_CALL

    /** The next call to transcribe: what the user asked for first, then new calls, newest first. */
    private fun next(c: Context, peek: Boolean = false): Pair<String, File>? {
        val files = folder() ?: return null
        val all = recordings(files)
        val present = Folder.present(files)
        // Transcripts of calls that are gone. A call that is only not finished, or has just been renamed, is not gone.
        if (!peek) for (f in dir.listFiles() ?: emptyArray()) if (f.name.removeSuffix(".json") !in present && f.name.endsWith(".json")) {
            f.delete(); Notes.forget(f.name.removeSuffix(".json"))
        }
        val asked = synchronized(wanted) { wanted.retainAll(present); wanted.filter { it in all } }
        val since = cfg(c).getLong("textSince", Long.MAX_VALUE)
        val fresh = if (enabled(c)) all.keys.filter { !file(it).isFile && startOf(it) >= since && it !in asked } else emptyList()
        missing = all.keys.count { !file(it).isFile }
        waiting = asked.size + fresh.size
        queue = asked + fresh
        left = (asked + fresh).sumOf { all.getValue(it).length() }
        if (!SpeechModel.ready(c) || unsupported || cfg(c).getBoolean(BROKEN, false)) return null
        val key = asked.firstOrNull() ?: fresh.firstOrNull() ?: return null
        return key to all.getValue(key)
    }

    /**
     * The speech model is heavy, and on a phone with little memory Android may end the whole app
     * while it works, the guard included. That must not repeat forever: the call being
     * transcribed is written down before the work and crossed out after it, and a note that
     * is still there when the app starts again means the app did not survive it.
     * [note] is that note: the call, how many times in a row, how many for this call.
     */
    fun afterDeath(note: String, key: String): Death {
        val parts = note.split("|")
        val times = (parts.getOrNull(1)?.toIntOrNull() ?: 0)
        val same = (parts.getOrNull(2)?.toIntOrNull() ?: 0).takeIf { parts[0] == key } ?: 0
        return Death(giveUp = times >= 3, skipCall = same >= 2)
    }

    class Death(val giveUp: Boolean, val skipCall: Boolean)

    private fun note(c: Context, key: String) {
        val old = cfg(c).getString(TRYING, "")!!.split("|")
        val times = (old.getOrNull(1)?.toIntOrNull() ?: 0) + 1
        val same = if (old[0] == key) (old.getOrNull(2)?.toIntOrNull() ?: 0) + 1 else 1
        cfg(c).edit().putString(TRYING, "$key|$times|$same").commit()
    }

    private fun work(c: Context) {
        var rec: Recognizer? = null
        try {
            while (true) {
                // A call needs the processor more than a transcript does.
                if (inCall(c)) { Thread.sleep(1000); continue }
                val (key, f) = next(c) ?: return
                progress = 0f; size = f.length(); current = key
                val death = afterDeath(cfg(c).getString(TRYING, "")!!, key)
                if (death.giveUp) {
                    Log.w(TAG, "the app did not survive the speech model three times in a row: transcripts stop")
                    cfg(c).edit().putBoolean(BROKEN, true).remove(TRYING).apply()
                    return
                }
                if (death.skipCall) {
                    Log.w(TAG, "the app did not survive $key twice: skipped")
                    save(key, null)
                    finished(key)
                    continue
                }
                note(c, key)
                if (rec == null) {
                    rec = try {
                        Recognizer(c)
                    } catch (t: Throwable) {
                        // A phone the speech library has no code for.
                        Log.w(TAG, "speech library", t)
                        unsupported = true
                        cfg(c).edit().remove(TRYING).apply()
                        return
                    }
                }
                val length = RecordingIndexDuration.of(f).coerceAtLeast(1)
                val lines = try {
                    rec.transcribe(f, { !inCall(c) }) { progress = (it.toFloat() / length).coerceIn(0f, 1f) }
                } catch (t: Throwable) {
                    // Renamed after the person while it was being opened: the same call again, under its new name.
                    if (!f.exists()) { cfg(c).edit().remove(TRYING).apply(); continue }
                    Log.w(TAG, "transcribe ${f.name}", t)
                    save(key, null)
                    cfg(c).edit().remove(TRYING).apply()
                    finished(key)
                    continue
                }
                // Interrupted by a call: the same recording is taken again afterwards.
                if (lines == null) { cfg(c).edit().remove(TRYING).apply(); continue }
                val news = lines.isNotEmpty() && synchronized(wanted) { key !in wanted }
                if (news) Ready.mark(c, key)
                save(key, lines)
                cfg(c).edit().remove(TRYING).apply()
                // The notes come next. Their queue has to know it now: the row of the call goes on from here to there.
                val notesNext = Notes.expect(c, key)
                finished(key)
                if (news && !notesNext) Ready.announce(c, key, "")
            }
        } finally {
            rec?.close()
        }
    }

    /** [key] is done, well or not: it leaves the queue and counts in full. */
    private fun finished(key: String) {
        synchronized(wanted) { wanted.remove(key) }
        queue = queue - key
        // The last one: letting go of the model takes a moment, and in that moment nothing is being written.
        if (queue.isEmpty()) current = ""
        progress = 0f
        left = (left - size).coerceAtLeast(0)
        batch.finished(size)
        size = 0
    }

    private fun save(key: String, lines: List<Line>?) {
        val o = JSONObject().put("v", 1).put("model", SpeechModel.id)
        if (lines == null) {
            o.put("failed", true)
        } else {
            val a = JSONArray()
            for (l in lines) a.put(JSONObject().put("t", l.t).put("d", l.d).put("text", l.text).also { if (l.who != 0) it.put("who", l.who) })
            o.put("lines", a)
        }
        dir.mkdirs()
        val tmp = File(dir, "$key.tmp")
        tmp.writeText(o.toString())
        tmp.renameTo(file(key))
        cache = null
    }

    // ---- search -----------------------------------------------------------------------------

    private class Doc(val t: LongArray, val text: List<String>, val folded: List<String>)

    @Volatile private var cache: Map<String, Doc>? = null
    @Volatile private var cacheStamp = ""

    private fun docs(): Map<String, Doc> {
        val files = (dir.listFiles() ?: emptyArray()).filter { it.name.endsWith(".json") }
        val stamp = files.size.toString() + ":" + files.sumOf { it.lastModified() + it.length() }
        cache?.let { if (stamp == cacheStamp) return it }
        val out = HashMap<String, Doc>()
        for (f in files) {
            try {
                val lines = JSONObject(f.readText()).optJSONArray("lines") ?: continue
                val text = (0 until lines.length()).map { lines.getJSONObject(it).optString("text") }
                out[f.name.removeSuffix(".json")] = Doc(
                    LongArray(lines.length()) { lines.getJSONObject(it).optLong("t") }, text, text.map { TextSearch.fold(it) },
                )
            } catch (_: Throwable) {
            }
        }
        cache = out; cacheStamp = stamp
        return out
    }

    /** The calls in which [query] was said: for each, up to three lines with the time they start. */
    fun search(query: String): String {
        val out = JSONObject()
        if (query.isBlank()) return out.toString()
        for ((key, doc) in docs()) {
            val hits = TextSearch.find(doc.folded, query)
            if (hits.isEmpty()) continue
            val a = JSONArray()
            for (i in hits) a.put(JSONObject().put("t", doc.t[i]).put("text", doc.text[i]))
            out.put(key, a)
        }
        return out.toString()
    }
}

/** The length of a recording in milliseconds, 0 when it cannot be read. */
object RecordingIndexDuration {
    fun of(f: File): Long {
        val r = android.media.MediaMetadataRetriever()
        return try {
            r.setDataSource(f.absolutePath)
            r.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L
        } catch (_: Throwable) { 0L } finally { try { r.release() } catch (_: Throwable) { } }
    }
}
