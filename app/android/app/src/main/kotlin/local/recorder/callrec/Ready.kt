package local.recorder.callrec

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * The new calls whose text is ready and has not been looked at yet: their rows in the list say
 * so, and a notification does when the app is not on the screen. Calls the user asked for by hand are not here.
 */
object Ready {
    private const val PREF = "ready"
    /** After a day a call is no news any more, looked at or not. */
    private const val KEEP = 24 * 3600_000L
    @Volatile private var announced = ""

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

    fun isNew(c: Context, key: String) = key in all(c)

    /** The page of the call was opened, or the call was deleted. */
    @Synchronized
    fun seen(c: Context, key: String) {
        val m = all(c)
        if (key in m) store(c, m - key)
        if (announced == key) {
            announced = ""
            c.getSystemService(NotificationManager::class.java).cancel(GuardService.ID_SAVED)
        }
    }

    /** Takes the place of "Call recorded": the text of [key] is ready, with its [topic] when there are notes. */
    fun announce(c: Context, key: String, topic: String) {
        if (!Prefs.savedNotice(c) || !isNew(c, key)) return
        // On the screen the row of the call says it.
        if (MainActivity.visible) return
        try {
            // Reading the list is also what finds out who the call was with.
            val list = RecordingIndex.list(c)
            val call = (0 until list.length()).map { list.getJSONObject(it) }.firstOrNull { it.optString("key") == key } ?: return
            val who = call.optString("name").ifEmpty { call.optString("number") }
            val title = c.t(if (topic.isEmpty()) R.string.g_text_ready else R.string.g_notes_ready)
            val text = listOf(who, topic).filter { it.isNotEmpty() }.joinToString(" · ")
            val target = PendingIntent.getActivity(
                c, 4,
                Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                    .putExtra(MainActivity.EXTRA_OPEN, call.optLong("startMs")).putExtra(MainActivity.EXTRA_PAGE, true),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            fun base() = Notification.Builder(c, GuardService.CH_SAVED).setSmallIcon(R.drawable.ic_stat_armed)
                .setColor(c.getColor(R.color.brand)).setContentTitle(title)
            val n = base().setContentText(text).setStyle(Notification.BigTextStyle().bigText(text))
                .setContentIntent(target).setAutoCancel(true).setGroup("saved")
                // Who called and what about stays off a locked screen that hides such things.
                .setVisibility(Notification.VISIBILITY_PRIVATE).setPublicVersion(base().build())
            announced = key
            c.getSystemService(NotificationManager::class.java).notify(GuardService.ID_SAVED, n.build())
        } catch (t: Throwable) {
            Log.w("CallRecText", "ready", t)
        }
    }
}
