package local.recorder.callrec

import android.content.ComponentName
import android.content.Context
import android.content.ServiceConnection
import android.content.pm.PackageManager
import android.os.IBinder
import android.os.SystemClock
import android.util.Log
import local.recorder.callrec.helper.RecorderHelper
import org.json.JSONObject
import rikka.shizuku.Shizuku

/** Connection from the app to the privileged recording helper (through Shizuku). */
object HelperClient {
    private const val TAG = "CallRecClient"
    const val SHIZUKU_PKG = "moe.shizuku.privileged.api"

    @Volatile private var recorder: IRecorder? = null
    @Volatile private var app: Context? = null
    @Volatile private var lastBind = 0L
    @Volatile var lastBindError: String = ""
    private var inited = false

    private val args by lazy {
        Shizuku.UserServiceArgs(ComponentName(BuildConfig.APPLICATION_ID, RecorderHelper::class.java.name))
            .daemon(true)
            .processNameSuffix("helper")
            .debuggable(false)
            .version(((BuildConfig.BUILD_TIME / 1000) % Int.MAX_VALUE).toInt())
    }

    private val conn = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
            if (binder != null && binder.pingBinder()) {
                recorder = IRecorder.Stub.asInterface(binder)
                pushConfig()
                Thread { selfCheck(true) }.start()
            }
        }

        override fun onServiceDisconnected(name: ComponentName?) {
            recorder = null
        }
    }

    @Synchronized
    fun init(c: Context) {
        app = c.applicationContext
        if (inited) return
        inited = true
        Shizuku.addBinderReceivedListenerSticky { ensure() }
        Shizuku.addBinderDeadListener { recorder = null }
        Shizuku.addRequestPermissionResultListener { _, _ -> ensure() }
    }

    fun shizukuInstalled(c: Context): Boolean = try {
        c.packageManager.getPackageInfo(SHIZUKU_PKG, 0); true
    } catch (_: Throwable) { false }

    fun shizukuRunning(): Boolean = try { Shizuku.pingBinder() } catch (_: Throwable) { false }

    fun hasPermission(): Boolean = try {
        Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
    } catch (_: Throwable) { false }

    fun requestPermission() {
        try { Shizuku.requestPermission(77) } catch (t: Throwable) { Log.w(TAG, "requestPermission", t) }
    }

    fun connected(): Boolean = try { recorder?.asBinder()?.pingBinder() == true } catch (_: Throwable) { false }

    /** Connects to the helper if it is possible and not done yet. Cheap to call often. */
    fun ensure() {
        if (connected()) return
        if (!shizukuRunning() || !hasPermission()) return
        val now = SystemClock.elapsedRealtime()
        if (now - lastBind < 4000) return
        lastBind = now
        try {
            Shizuku.bindUserService(args, conn)
            lastBindError = ""
        } catch (t: Throwable) {
            lastBindError = t.toString()
            Log.w(TAG, "bind failed", t)
        }
    }

    fun status(): JSONObject? {
        val r = recorder ?: return null
        return try { JSONObject(r.status()) } catch (t: Throwable) { recorder = null; null }
    }

    fun pushConfig() {
        val c = app ?: return
        try { recorder?.configure(Prefs.helperConfig(c)) } catch (_: Throwable) { }
    }

    fun selfCheck(full: Boolean): JSONObject? {
        val r = recorder ?: return null
        return try { JSONObject(r.selfCheck(full)) } catch (t: Throwable) { null }
    }
}
