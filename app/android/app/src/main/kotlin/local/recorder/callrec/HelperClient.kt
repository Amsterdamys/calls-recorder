package local.recorder.callrec

import android.content.Context
import android.os.SystemClock
import org.json.JSONObject

/** Requests from the app to the recording helper. Never call these on the main thread. */
object HelperClient {
    @Volatile private var app: Context? = null
    @Volatile private var lastAnswer = 0L

    fun init(c: Context) {
        app = c.applicationContext
    }

    private fun call(cmd: String, arg: String = "", timeoutMs: Int = 3000): String? {
        val c = app ?: return null
        val answer = Wire.call(Link.port(c), Link.token(c), cmd, arg, timeoutMs)
        if (answer != null) lastAnswer = SystemClock.elapsedRealtime()
        return answer
    }

    private fun json(text: String?): JSONObject? = try { text?.let { JSONObject(it) } } catch (_: Throwable) { null }

    /** True when the helper answered within the last few seconds, or answers now. */
    fun connected(): Boolean =
        (lastAnswer != 0L && SystemClock.elapsedRealtime() - lastAnswer < 6000) || call("status") != null

    /** Starts the helper if it is down and that is possible. Cheap to call often. */
    fun ensure() {
        app?.let { Link.ensure(it) }
    }

    fun status(): JSONObject? = json(call("status"))

    fun pushConfig() {
        val c = app ?: return
        call("configure", Prefs.helperConfig(c))
    }

    fun selfCheck(full: Boolean): JSONObject? = json(call("selfCheck", if (full) "full" else "", 10000))
}
