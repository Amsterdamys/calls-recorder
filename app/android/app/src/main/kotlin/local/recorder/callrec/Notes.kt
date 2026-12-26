package local.recorder.callrec

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.ServiceConnection
import android.media.AudioManager
import android.os.BatteryManager
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Message
import android.os.Messenger
import android.os.PowerManager
import android.os.SystemClock
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.concurrent.CompletableFuture
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException

/**
 * The notes of the calls: topic, summary, facts, to-dos and open questions, one small file per
 * call next to the recordings, and the queue that writes them out of the transcripts. The
 * model works in [NotesService], one call at a time, never during a call and never at the same
 * time as the speech model.
 */
object Notes {
    private const val TAG = "CallRecNotes"
    private const val HOT = 450
    val dir: File get() = File(Prefs.DIR, ".notes")
    private fun file(key: String) = File(dir, "$key.json")
    private fun cfg(c: Context) = Prefs.sp(c)
    fun enabled(c: Context) = cfg(c).getBoolean("notes", false)

    @Volatile private var worker: Thread? = null
    @Volatile private var current = ""
    @Volatile private var progress = 0f
    @Volatile private var lastScan = 0L
    @Volatile private var waiting = 0
    @Volatile private var missing = 0
    @Volatile private var stop = false
    @Volatile private var pause = false
    @Volatile private var notBefore = 0L
    private val batch = BatchProgress()
    @Volatile private var left = 0L
    @Volatile private var size = 0L
    private val wanted = LinkedHashSet<String>()
    /** The calls that wait for their notes, the one being read now included. */
    @Volatile private var queue: List<String> = emptyList()

    val busy get() = worker != null

    /** The speech model has work: end after the call that is being read now. */
    fun pause() { pause = true }

    fun json(c: Context): JSONObject = JSONObject()
        .put("enabled", enabled(c)).put("model", NotesModel.json(c)).put("unsupported", !NotesModel.fits(c) || cfg(c).getBoolean("notesBroken", false))
        .put("current", current).put("overall", (if (current.isEmpty()) 0f else batch.at(left, size, progress)).toDouble())
        .put("waiting", waiting).put("missing", missing)
        .put("queue", JSONArray(if (queue.isNotEmpty() && soon(c)) queue else emptyList<String>()))

    /** Whether the calls in the queue are taken one after another now, and not at some later time. */
    private fun soon(c: Context) = NotesModel.ready(c) && NotesModel.fits(c) && !cfg(c).getBoolean("notesBroken", false) &&
        SystemClock.elapsedRealtime() >= notBefore && !resting(c)

    /** The transcript of [key] has just been written: will its notes follow at once? */
    fun expect(c: Context, key: String): Boolean {
        next(c)
        return key in queue && soon(c)
    }

    @Volatile private var topics: Pair<String, String> = "" to "{}"

    /** The calls that have notes, by key, each with its topic; an empty topic when there is nothing to note. */
    fun index(): String {
        val files = (dir.listFiles() ?: emptyArray()).filter { it.name.endsWith(".json") }
        val stamp = files.size.toString() + ":" + files.sumOf { it.lastModified() + it.length() }
        topics.let { if (it.first == stamp) return it.second }
        val out = JSONObject()
        for (f in files) try { out.put(f.name.removeSuffix(".json"), JSONObject(f.readText()).optString("topic")) } catch (_: Throwable) { }
        return out.toString().also { topics = stamp to it }
    }

    fun read(key: String): String? = file(key).takeIf { it.isFile }?.readText()

    /** The recording was deleted, or its transcript is written anew: the notes go. */
    fun forget(key: String) {
        file(key).delete()
        synchronized(wanted) { wanted.remove(key) }
        queue = queue - key
    }

    /** The user asked for this call, or with an empty [key] for every call that has a transcript and no notes. */
    fun request(c: Context, key: String) {
        synchronized(wanted) {
            if (key.isNotEmpty()) { file(key).delete(); wanted += key } else wanted += transcripts().keys.filter { !file(it).isFile }
        }
        cfg(c).edit().remove("notesBroken").remove("notesTrying").apply()
        notBefore = 0L
        if (worker != null) next(c)
        kick(c, now = true)
    }

    fun setEnabled(c: Context, on: Boolean) {
        val e = cfg(c).edit().putBoolean("notes", on).remove("notesBroken").remove("notesTrying")
        if (on && !cfg(c).contains("notesSince")) e.putLong("notesSince", System.currentTimeMillis())
        e.apply()
        next(c)
        if (on) kick(c, now = true)
    }

    fun deleteModel(c: Context) { stop = true; NotesModel.delete(c) }

    /** Transcripts with something in them, newest first. */
    private fun transcripts(): Map<String, File> = (Transcripts.dir.listFiles() ?: emptyArray())
        .filter { it.name.endsWith(".json") && it.length() >= 96 }.sortedByDescending { it.name }.associateBy { it.name.removeSuffix(".json") }

    /** The next call: what the user asked for first, then calls whose transcript came after notes were turned on. */
    private fun next(c: Context): Pair<String, File>? {
        val all = transcripts()
        val asked = synchronized(wanted) { wanted.retainAll(all.keys); wanted.toList() }
        val since = cfg(c).getLong("notesSince", Long.MAX_VALUE)
        val fresh = if (enabled(c)) all.filter { (k, f) -> !file(k).isFile && f.lastModified() >= since && k !in asked }.keys.toList() else emptyList()
        missing = all.keys.count { !file(it).isFile }
        waiting = asked.size + fresh.size
        queue = asked + fresh
        left = (asked + fresh).sumOf { all.getValue(it).length() }
        val key = asked.firstOrNull() ?: fresh.firstOrNull() ?: return null
        return key to all.getValue(key)
    }

    private fun inCall(c: Context) = c.getSystemService(AudioManager::class.java).mode == AudioManager.MODE_IN_CALL

    /** The battery's temperature in tenths of a degree. A phone on a wireless charger is warm before the work begins. */
    private fun batteryAt(c: Context) = c.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        ?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) ?: 0

    /** Not now: the speech model is at work, or the phone needs its rest. */
    private fun mustWait(c: Context) = Transcripts.busy || resting(c)

    /** A call, a hot phone, or a phone that is saving its battery. */
    private fun resting(c: Context): Boolean {
        val pm = c.getSystemService(PowerManager::class.java)
        return inCall(c) || batteryAt(c) >= HOT || pm.currentThermalStatus >= PowerManager.THERMAL_STATUS_SEVERE ||
            (pm.isPowerSaveMode && synchronized(wanted) { wanted.isEmpty() })
    }

    /** Called by the guard every few seconds and by the app; looks for work at most every 15 seconds. */
    fun kick(c: Context, now: Boolean = false) {
        val t = System.currentTimeMillis()
        if (!now && t - lastScan < 15000) return
        lastScan = t
        if (worker != null || !NotesModel.ready(c) || SystemClock.elapsedRealtime() < notBefore) return
        val app = c.applicationContext
        if (next(app) == null || cfg(app).getBoolean("notesBroken", false) || !NotesModel.fits(app) || mustWait(app)) return
        synchronized(this) {
            if (worker != null) return
            stop = false; pause = false
            worker = Thread({
                try { Awake.during(app, "notes") { work(app) } } catch (t: Throwable) { Log.w(TAG, "work", t) }
                current = ""; progress = 0f; size = 0
                batch.reset()
                worker = null
                // It stopped early for a new recording: that one does not wait for the next look around.
                if (pause) Transcripts.kick(app, now = true)
            }, "callrec-notes").also { it.start() }
        }
    }

    private class Stopped : Exception()
    private class Died : Exception()
    private class NotNotes : Exception()

    /** The connection to the process of the model. Closing it ends that process. */
    private class Model(private val c: Context) : ServiceConnection, AutoCloseable {
        private val bound = CompletableFuture<Messenger>()
        @Volatile private var answer: CompletableFuture<Bundle>? = null
        @Volatile private var dead = false
        private val back = Messenger(Handler(Looper.getMainLooper()) { answer?.complete(it.data); true })

        init { c.bindService(Intent(c, NotesService::class.java), this, Context.BIND_AUTO_CREATE) }

        override fun onServiceConnected(n: ComponentName, b: IBinder) { bound.complete(Messenger(b)) }
        override fun onServiceDisconnected(n: ComponentName) { dead = true }

        fun ask(prompt: String, schema: String, gpu: Boolean): String {
            val a = CompletableFuture<Bundle>().also { answer = it }
            val to = bound.get(20, TimeUnit.SECONDS)
            to.send(Message.obtain().apply {
                data = Bundle().apply {
                    putString("model", NotesModel.file(c).absolutePath); putString("prompt", prompt); putString("schema", schema); putBoolean("gpu", gpu)
                }
                replyTo = back
            })
            // Time the phone spends asleep does not count.
            val until = SystemClock.uptimeMillis() + 10 * 60_000L
            while (true) {
                try {
                    val b = a.get(500, TimeUnit.MILLISECONDS)
                    b.getString("error")?.let { throw IllegalStateException(it) }
                    return b.getString("text").orEmpty()
                } catch (_: TimeoutException) {
                    if (dead) throw Died()
                    // A call needs the phone more than the notes do; the same call is taken again later.
                    if (stop || inCall(c)) throw Stopped()
                    if (SystemClock.uptimeMillis() > until) throw IllegalStateException("no answer")
                }
            }
        }

        override fun close() { try { c.unbindService(this) } catch (_: Throwable) { } }
    }

    private fun work(c: Context) {
        var model: Model? = null
        try {
            while (!stop && !pause && !mustWait(c)) {
                val (key, f) = next(c) ?: return
                progress = 0f; size = f.length(); current = key
                val lines = JSONObject(f.readText()).optJSONArray("lines")
                val said = NotesText.lines((0 until (lines?.length() ?: 0)).map { i -> lines!!.getJSONObject(i).let { it.optInt("who") to it.optString("text") } })
                if (NotesText.tooShort(said)) { save(key, JSONObject()); finished(key); Ready.announce(c, key, ""); continue }
                val gpu = !cfg(c).getBoolean("notesCpu", false)
                val parts = NotesText.parts(said)
                val steps = if (parts.size > 1) parts.size + 1 else 1
                try {
                    val m = model ?: Model(c).also { model = it }
                    val done = parts.mapIndexed { i, p ->
                        val answer = NotesText.parse(m.ask(NotesText.prompt(p), NotesText.SCHEMA, gpu)) ?: throw NotNotes()
                        progress = (i + 1f) / steps
                        answer
                    }
                    val notes = NotesText.merge(done)
                    if (done.size > 1) NotesText.parse(m.ask(NotesText.joinPrompt(done.map { it.optString("summary") }), NotesText.JOIN_SCHEMA, gpu))?.let {
                        notes.put("topic", it.getString("topic")).put("summary", it.getString("summary"))
                    }
                    save(key, notes)
                    cfg(c).edit().remove("notesTrying").apply()
                    finished(key)
                    Ready.announce(c, key, notes.optString("topic"))
                } catch (_: Stopped) {
                    return
                } catch (_: NotNotes) {
                    Log.w(TAG, "notes: the answer was not usable")
                    save(key, null); finished(key); Ready.announce(c, key, "")
                } catch (t: Throwable) {
                    Log.w(TAG, "notes: ${t.javaClass.simpleName} ${t.message}, gpu=$gpu")
                    if (t is Died && endedForMemory(c)) {
                        // The phone needed the memory for something else: the same call again, later.
                        notBefore = SystemClock.elapsedRealtime() + 15 * 60_000L
                        val times = cfg(c).getInt("notesTrying", 0) + 1
                        cfg(c).edit().putInt("notesTrying", times).putBoolean("notesBroken", times >= 4).apply()
                        return
                    }
                    model?.close(); model = null
                    // A graphics driver the library does not get along with: from now on the processor does it.
                    if (gpu) { cfg(c).edit().putBoolean("notesCpu", true).apply(); continue }
                    val times = cfg(c).getInt("notesTrying", 0) + 1
                    cfg(c).edit().putInt("notesTrying", times).apply()
                    save(key, null); finished(key); Ready.announce(c, key, "")
                    if (times >= 3) { cfg(c).edit().putBoolean("notesBroken", true).apply(); return }
                }
            }
        } finally {
            model?.close()
        }
    }

    /** Why the process of the model ended, as Android wrote it down. */
    private fun endedForMemory(c: Context): Boolean {
        Thread.sleep(500)
        val last = c.getSystemService(ActivityManager::class.java).getHistoricalProcessExitReasons(c.packageName, 0, 5)
            .firstOrNull { it.processName.endsWith(":notes") } ?: return false
        Log.i(TAG, "the model's process ended: reason ${last.reason}, ${last.description}")
        return last.reason == ApplicationExitInfo.REASON_LOW_MEMORY ||
            (last.reason == ApplicationExitInfo.REASON_SIGNALED && last.status == 9) || last.reason == ApplicationExitInfo.REASON_OTHER
    }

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

    /** [notes] without a topic: there was nothing to note. Null: it did not work. */
    private fun save(key: String, notes: JSONObject?) {
        val o = (notes ?: JSONObject().put("failed", true)).put("v", 1).put("model", NotesModel.id)
        dir.mkdirs()
        val tmp = File(dir, "$key.tmp")
        tmp.writeText(o.toString())
        tmp.renameTo(file(key))
    }
}
