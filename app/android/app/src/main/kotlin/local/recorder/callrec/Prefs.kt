package local.recorder.callrec

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject

object Prefs {
    const val DIR = "/storage/emulated/0/Recordings/CallRecorder"

    fun sp(c: Context): SharedPreferences = c.getSharedPreferences("cfg", Context.MODE_PRIVATE)

    fun enabled(c: Context) = sp(c).getBoolean("enabled", true)
    /** Each voice in a channel of its own: without it a transcript cannot tell who spoke. */
    fun stereo(c: Context) = sp(c).getBoolean("stereo", true)
    fun quality(c: Context) = sp(c).getInt("quality", 64)
    fun badge(c: Context) = sp(c).getBoolean("badge", true)
    fun confirmVibe(c: Context) = sp(c).getBoolean("confirmVibe", true)
    fun savedNotice(c: Context) = sp(c).getBoolean("savedNotice", true)
    fun autoDeleteDays(c: Context) = sp(c).getInt("autoDeleteDays", 0)

    fun set(c: Context, key: String, value: Any?) {
        val e = sp(c).edit()
        when (value) {
            is Boolean -> e.putBoolean(key, value)
            is Int -> e.putInt(key, value)
            is String -> e.putString(key, value)
        }
        e.apply()
    }

    fun json(c: Context): JSONObject = JSONObject()
        .put("enabled", enabled(c)).put("stereo", stereo(c)).put("quality", quality(c))
        .put("badge", badge(c)).put("confirmVibe", confirmVibe(c)).put("savedNotice", savedNotice(c)).put("autoDeleteDays", autoDeleteDays(c))
        // Updates: whether the app looks by itself, when it last got an answer, and which version it asked about when.
        .put("autoUpdate", sp(c).getBoolean("autoUpdate", true)).put("updateCheckedAt", sp(c).getString("updateCheckedAt", ""))
        .put("updateOffered", sp(c).getString("updateOffered", ""))
        // The update code that leads to the updates that are not public, and whether its reminder on the list was closed.
        .put("updateCode", sp(c).getString("updateCode", "")).put("updateCodeHintClosed", sp(c).getBoolean("updateCodeHintClosed", false))
        // What the user said on the Setup page: the test call was skipped, the phone was told not to close the app.
        .put("testSkipped", sp(c).getBoolean("testSkipped", false)).put("keepDone", sp(c).getBoolean("keepDone", false))
        // The steps after recording works that the user chose to leave for later.
        .put("keepSkipped", sp(c).getBoolean("keepSkipped", false)).put("textSkipped", sp(c).getBoolean("textSkipped", false))
        .put("notesSkipped", sp(c).getBoolean("notesSkipped", false))

    fun helperConfig(c: Context): String = JSONObject()
        .put("enabled", enabled(c)).put("stereo", stereo(c))
        .put("bitrate", quality(c) * 1000).put("dir", DIR)
        .put("confirmVibe", confirmVibe(c)).put("pkg", c.packageName).toString()
}
