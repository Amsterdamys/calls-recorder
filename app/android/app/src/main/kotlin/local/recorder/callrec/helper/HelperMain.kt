package local.recorder.callrec.helper

import android.os.Looper
import android.system.Os
import android.util.Log
import local.recorder.callrec.Wire
import kotlin.system.exitProcess

/**
 * Entry point of the recording helper. The app starts it through its ADB connection:
 *
 *     CALLREC_TOKEN=<token> CLASSPATH=<apk> app_process /system/bin --nice-name=callrec_helper \
 *         local.recorder.callrec.helper.HelperMain <port>
 *
 * It then answers the app on the loopback port and keeps running after the ADB connection,
 * and the app itself, are gone.
 */
object HelperMain {
    private const val TAG = "CallRecHelper"

    @JvmStatic
    fun main(args: Array<String>) {
        try {
            // Leave the ADB shell's session, so closing that connection cannot take us down.
            try { Os.setsid() } catch (_: Throwable) { }
            val port = args.firstOrNull()?.toIntOrNull() ?: throw IllegalArgumentException("port missing")
            val token = System.getenv("CALLREC_TOKEN").orEmpty()
            require(token.length >= 16) { "token missing" }
            if (Looper.getMainLooper() == null) Looper.prepareMainLooper()

            // Listen before anything else: a second helper on the same port must fail here.
            lateinit var helper: RecorderHelper
            val server = Wire.Server(port, token) { cmd, arg ->
                when (cmd) {
                    "status" -> helper.status()
                    "configure" -> { helper.configure(arg); "ok" }
                    "selfCheck" -> helper.selfCheck(arg == "full")
                    "destroy" -> { Thread { Thread.sleep(200); helper.destroy() }.start(); "ok" }
                    else -> ""
                }
            }
            helper = RecorderHelper().also { it.boot() }
            server.start()
            Log.i(TAG, "helper listening on $port, pid ${android.os.Process.myPid()}")
            Looper.loop()
        } catch (t: Throwable) {
            Log.e(TAG, "helper failed to start", t)
            exitProcess(1)
        }
    }
}
