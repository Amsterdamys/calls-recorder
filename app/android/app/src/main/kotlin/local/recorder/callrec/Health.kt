package local.recorder.callrec

import android.Manifest
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Environment
import android.os.PowerManager
import android.provider.Settings
import org.json.JSONObject

/** One place that decides whether the next call will be recorded, and if not, why. */
object Health {
    /** [kind] says what would fix a recorder that is down: "wifi", "debugging", "trust" or "other". */
    data class State(val armed: Boolean, val code: String, val title: String, val detail: String, val helper: JSONObject?, val kind: String = "")

    /** What the recorder reports about a failed check is technical and English; this is the text for the user. */
    fun reason(raw: String): Int = when {
        // First: the path in this one has the word "storage" in it.
        "cannot write" in raw -> R.string.h_why_folder
        "storage" in raw || "ENOSPC" in raw -> R.string.h_why_storage
        else -> R.string.h_why_audio
    }

    fun compute(c: Context): State {
        val st = HelperClient.status()
        if (!Prefs.enabled(c)) return State(false, "off", c.t(R.string.h_off_t), c.t(R.string.h_off_d), st)
        if (st == null) {
            if (!Link.paired(c)) {
                // Never set up is one thing; a phone that dropped the pairing later is a failure.
                return if (Link.everPaired(c)) State(false, "not_paired", c.t(R.string.h_repair_t), c.t(R.string.h_repair_d), null, "trust")
                else State(false, "not_paired", c.t(R.string.h_setup_t), c.t(R.string.h_setup_d), null)
            }
            val why = if (Link.starting) "" else Link.startError.ifEmpty { Link.blocker(c).orEmpty() }
            if (why.isEmpty()) return State(false, "starting", c.t(R.string.h_starting_t), c.t(R.string.h_starting_d), null)
            val kind = if (Link.startError.isNotEmpty()) Link.startErrorKind else Link.blockerKind(c).orEmpty()
            return State(false, "helper_down", c.t(R.string.h_down_t), why, null, kind.ifEmpty { "other" })
        }
        val boot = st.optString("bootError")
        if (boot.isNotEmpty()) return State(false, "helper_error", c.t(R.string.h_error_t), c.t(reason(boot)), st)
        if (st.has("checkOk") && !st.optBoolean("checkOk")) return State(false, "check_failed", c.t(R.string.h_check_t), c.t(reason(st.optString("checkDetail"))), st)
        if (!st.has("checkOk")) return State(false, "checking", c.t(R.string.h_checking_t), c.t(R.string.h_checking_d), st)
        return State(true, "armed", c.t(R.string.h_armed_t), c.t(R.string.h_armed_d), st)
    }

    fun perms(c: Context): JSONObject {
        val nm = c.getSystemService(NotificationManager::class.java)
        val pm = c.getSystemService(PowerManager::class.java)
        return JSONObject()
            .put("notifications", nm.areNotificationsEnabled())
            .put("callLog", c.checkSelfPermission(Manifest.permission.READ_CALL_LOG) == PackageManager.PERMISSION_GRANTED)
            .put("overlay", Settings.canDrawOverlays(c))
            .put("allFiles", Environment.isExternalStorageManager())
            .put("battery", pm.isIgnoringBatteryOptimizations(c.packageName))
    }
}
