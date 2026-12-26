package local.recorder.callrec

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * The new calls whose text is ready and has not been looked at yet: their rows in the list say
 * so. There is no notification about it: it happens in the background, and whoever wants the text looks
 * into the app. Calls the user asked for by hand are not here.
 */
object Ready {
    private const val PREF = "ready"
    /** After a day a call is no news any more, looked at or not. */
    private const val KEEP = 24 * 3600_000L

    /** The marks in [json] (key to the time it became ready) that still count at [now]. */
    fun fresh(json: String, now: Long): Map<String, Long> {
        val o = try { JSONObject(json) } catch (_: Throwable) { return emptyMap() }
        return o.keys().asSequence().associateWith { o.optLong(it) }.filterValues { now - it < KEEP }
    }

    private fun all(c: Context) = fresh(Prefs.sp(c).getString(PREF, "{}")!!, System.currentTimeMillis())
    private fun store(c: Context, m: Map<String, Long>) = Prefs.sp(c).edit().putString(PREF, JSONObject(m).toString()).apply()

    fun json(c: Context) = JSONArray(all(c).keys)

    @Synchronized
    fun mark(c: Context, key: String) = store(c, all(c) + (key to System.currentTimeMillis()))

    /** The page of the call was opened, or the call was deleted. */
    @Synchronized
    fun seen(c: Context, key: String) {
        val m = all(c)
        if (key in m) store(c, m - key)
    }
}
