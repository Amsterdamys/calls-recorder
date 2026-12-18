package local.recorder.callrec

import android.Manifest
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        HelperClient.init(this)
        GuardService.start(this)
    }

    private var askedShizuku = false

    override fun onResume() {
        super.onResume()
        // First run: ask for Shizuku access straight away, it is the one thing recording depends on.
        main.postDelayed({
            if (!askedShizuku && HelperClient.shizukuRunning() && !HelperClient.hasPermission()) {
                askedShizuku = true
                HelperClient.requestPermission()
            }
        }, 800)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "callrec").setMethodCallHandler { call, result ->
            io.execute {
                try {
                    val r = handle(call)
                    main.post { result.success(r) }
                } catch (t: Throwable) {
                    main.post { result.error("error", t.toString(), null) }
                }
            }
        }
    }

    private fun handle(call: MethodCall): Any? = when (call.method) {
        "state" -> state()
        "recordings" -> RecordingIndex.list(this).toString()
        "delete" -> RecordingIndex.delete(this, call.argument<String>("path")!!, call.argument<String>("key")!!)
        "star" -> { RecordingIndex.star(this, call.argument<String>("key")!!, call.argument<Boolean>("star")!!); true }
        "setPref" -> {
            Prefs.set(this, call.argument<String>("key")!!, call.argument<Any>("value"))
            HelperClient.pushConfig()
            GuardService.start(this)
            true
        }
        "selfCheck" -> (HelperClient.selfCheck(true) ?: JSONObject().put("ok", false).put("detail", "Recorder is not connected")).toString()
        "fix" -> { main.post { fix(call.argument<String>("what")!!) }; true }
        else -> throw IllegalArgumentException(call.method)
    }

    private fun state(): String {
        HelperClient.ensure()
        val h = Health.compute(this)
        val am = getSystemService(AudioManager::class.java)
        return JSONObject()
            .put("armed", h.armed).put("code", h.code).put("title", h.title).put("detail", h.detail)
            .put("helper", h.helper ?: JSONObject.NULL)
            .put("inCall", am.mode == AudioManager.MODE_IN_CALL)
            .put("guard", GuardService.running)
            .put("shizuku", JSONObject()
                .put("installed", HelperClient.shizukuInstalled(this))
                .put("running", HelperClient.shizukuRunning())
                .put("permission", HelperClient.hasPermission()))
            .put("perms", Health.perms(this))
            .put("prefs", Prefs.json(this))
            .put("dir", Prefs.DIR)
            .toString()
    }

    private fun fix(what: String) {
        val pkg = Uri.parse("package:$packageName")
        try {
            when (what) {
                "notifications" -> requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
                "callLog" -> requestPermissions(arrayOf(Manifest.permission.READ_CALL_LOG), 2)
                "overlay" -> startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, pkg))
                "allFiles" -> startActivity(Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, pkg))
                "battery" -> startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, pkg))
                "appSettings" -> startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg))
                "shizukuPermission" -> HelperClient.requestPermission()
                "shizukuOpen" -> packageManager.getLaunchIntentForPackage(HelperClient.SHIZUKU_PKG)?.let { startActivity(it) }
                "guard" -> GuardService.start(this)
            }
        } catch (_: Throwable) {
            try { startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg)) } catch (_: Throwable) { }
        }
    }
}
