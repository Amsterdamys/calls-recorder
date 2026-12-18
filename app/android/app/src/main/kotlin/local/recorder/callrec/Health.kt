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
    data class State(val armed: Boolean, val code: String, val title: String, val detail: String, val helper: JSONObject?)

    fun compute(c: Context): State {
        val st = HelperClient.status()
        if (!Prefs.enabled(c)) return State(false, "off", "Recording is off", "Turn it on to record calls.", st)
        if (!HelperClient.shizukuInstalled(c)) return State(false, "shizuku_missing", "Shizuku is not installed", "The helper that gives access to call audio is missing.", st)
        if (!HelperClient.shizukuRunning()) return State(false, "shizuku_stopped", "Shizuku is not running", "It stops when the phone restarts. Open Shizuku and start it.", st)
        if (!HelperClient.hasPermission()) return State(false, "shizuku_permission", "Shizuku access not granted", "Allow Call Recorder to use Shizuku.", st)
        if (st == null) return State(false, "helper_down", "Recorder is starting", "Connecting to the recording helper…", null)
        val boot = st.optString("bootError")
        if (boot.isNotEmpty()) return State(false, "helper_error", "Recorder failed to start", boot, st)
        if (st.has("checkOk") && !st.optBoolean("checkOk")) return State(false, "check_failed", "Call audio is not available", st.optString("checkDetail"), st)
        if (!st.has("checkOk")) return State(false, "checking", "Checking call audio", "Running the first self-check…", st)
        return State(true, "armed", "Ready to record", "Every call is recorded automatically.", st)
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
