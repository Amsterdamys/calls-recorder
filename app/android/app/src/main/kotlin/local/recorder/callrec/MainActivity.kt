package local.recorder.callrec

import android.Manifest
import android.app.NotificationManager
import android.content.Intent
import android.graphics.Color
import android.media.AudioManager
import android.net.Uri
import android.os.Build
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
        // Edge to edge: the app draws behind the phone's two bars, which are then see-through.
        // Left alone, the bars were black bands, and on the top one the clock and the battery
        // were drawn in a dark colour that could not be read.
        window.setDecorFitsSystemWindows(false)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        window.isNavigationBarContrastEnforced = false
        HelperClient.init(this)
        GuardService.start(this)
        take(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        take(intent)
    }

    /** The "Call recorded" notification names the call to show. */
    private fun take(intent: Intent?) {
        val start = intent?.getLongExtra(EXTRA_OPEN, 0L) ?: 0L
        if (start > 0) { openPage = intent?.getBooleanExtra(EXTRA_PAGE, false) == true; openStart = start; intent?.removeExtra(EXTRA_OPEN) }
    }

    override fun onStart() {
        super.onStart()
        visible = true
        current = this
        Link.returned(this)
    }

    override fun onStop() {
        visible = false
        if (current === this) current = null
        Link.leaving(this)
        super.onStop()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "callrec").also { channel = it }
        ch.setMethodCallHandler { call, result ->
            // Answers by itself, when Android has the file.
            if (call.method == "installUpdate") Update.install(this, call.argument<String>("path"), result)
            else io.execute {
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
            .also { if (it) call.argument<String>("key")!!.let { k -> Transcripts.forget(k); Notes.forget(k); Ready.seen(this, k) } }
        "star" -> { RecordingIndex.star(this, call.argument<String>("key")!!, call.argument<Boolean>("star")!!); true }
        "setPref" -> {
            if (call.argument<String>("key") == "text") Transcripts.setEnabled(this, call.argument<Any>("value") == true)
            else if (call.argument<String>("key") == "notes") Notes.setEnabled(this, call.argument<Any>("value") == true)
            else Prefs.set(this, call.argument<String>("key")!!, call.argument<Any>("value"))
            HelperClient.pushConfig()
            GuardService.start(this)
            true
        }
        "selfCheck" -> (HelperClient.selfCheck(true)?.also { if (!it.optBoolean("ok")) it.put("detail", t(Health.reason(it.optString("detail")))) }
            ?: JSONObject().put("ok", false).put("detail", t(R.string.l_not_connected))).toString()
        "fix" -> { main.post { fix(call.argument<String>("what")!!) }; true }
        "pairStart" -> {
            // The code is typed into a notification, so that has to be allowed first.
            if (!getSystemService(NotificationManager::class.java).areNotificationsEnabled()) main.post { fix("notifications") }
            Link.pairStart(this); true
        }
        "pairStop" -> { Link.pairStop(this); true }
        "pairSubmit" -> { Link.pairSubmit(this, call.argument<String>("code") ?: "", call.argument<Int>("port") ?: 0); true }
        "linkStart" -> { Link.startAsync(this); true }
        "dial" -> dial(call.argument<String>("number") ?: "")
        "lang" -> Lang.current(this)
        "opened" -> { openStart = 0L; true }
        "backupPick" -> { main.post { pickBackup(true, call.argument<String>("name") ?: "CallRecorder backup.zip") }; true }
        "restorePick" -> { main.post { pickBackup(false, "") }; true }
        "backupSeen" -> { BackupJob.seen(); true }
        "texts" -> Transcripts.index()
        "transcript" -> Transcripts.read(call.argument<String>("key")!!)
        "transcribe" -> { Transcripts.request(this, call.argument<String>("key") ?: ""); true }
        "seen" -> { Ready.seen(this, call.argument<String>("key")!!); true }
        "searchText" -> Transcripts.search(call.argument<String>("query") ?: "")
        "speechStart" -> { SpeechModel.start(this); true }
        "speechCancel" -> { SpeechModel.cancel(); true }
        "speechDelete" -> { SpeechModel.delete(this); true }
        "topics" -> Notes.index()
        "notes" -> Notes.read(call.argument<String>("key")!!)
        "notesDo" -> { Notes.request(this, call.argument<String>("key") ?: ""); true }
        "notesStart" -> { NotesModel.start(this); true }
        "notesCancel" -> { NotesModel.cancel(); true }
        "notesDelete" -> { Notes.deleteModel(this); true }
        else -> throw IllegalArgumentException(call.method)
    }

    private fun state(): String {
        HelperClient.ensure()
        val h = Health.compute(this)
        val am = getSystemService(AudioManager::class.java)
        return JSONObject()
            .put("armed", h.armed).put("code", h.code).put("title", h.title).put("detail", h.detail).put("kind", h.kind)
            .put("open", openStart).put("openPage", openPage).put("sdk", Build.VERSION.SDK_INT)
            .put("helper", h.helper?.let { st ->
                // A copy: the guard reads the same object. The reason goes to the page in the user's words.
                if (st.has("checkOk") && !st.optBoolean("checkOk")) JSONObject(st.toString()).put("checkDetail", t(Health.reason(st.optString("checkDetail")))) else st
            } ?: JSONObject.NULL)
            .put("inCall", am.mode == AudioManager.MODE_IN_CALL)
            .put("guard", GuardService.running)
            .put("link", Link.json(this))
            .put("perms", Health.perms(this))
            .put("prefs", Prefs.json(this))
            .put("backup", BackupJob.json(this))
            .put("text", Transcripts.json(this))
            .put("notes", Notes.json(this))
            .put("ready", Ready.json(this))
            .put("dir", Prefs.DIR)
            .put("lang", Lang.pref(this))
            .put("langNow", Lang.current(this))
            .put("maker", Build.MANUFACTURER.orEmpty().lowercase())
            .put("version", BuildConfig.VERSION_NAME + " (" + BuildConfig.VERSION_CODE + ")")
            .toString()
    }

    /** The phone's own dialog: where to save the backup, or which file to read one from. */
    /**
     * The page where the phone's maker lets an app start by itself and stay in the background.
     * Only pages that were seen to exist are tried (Honor's own, and the same under Huawei's
     * name); on any other phone, and when the phone refuses, the app's own settings page opens.
     */
    private fun openAutoLaunch(pkg: android.net.Uri) {
        val pages = listOf(
            "com.hihonor.systemmanager" to "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.hihonor.systemmanager" to "com.hihonor.systemmanager.appcontrol.activity.StartupAppControlActivity",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.appcontrol.activity.StartupAppControlActivity",
        )
        for ((p, cls) in pages) {
            try {
                startActivity(Intent().setClassName(p, cls).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return
            } catch (_: Throwable) {
            }
        }
        startActivity(settingsPage(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg))
    }

    private fun pickBackup(save: Boolean, name: String) {
        val intent = if (save) {
            Intent(Intent.ACTION_CREATE_DOCUMENT).setType("application/zip").putExtra(Intent.EXTRA_TITLE, name)
        } else {
            // Some file apps do not know a ZIP by its type, so every file can be picked; a file
            // that is not a backup is refused when it is read.
            Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*")
                .putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/zip", "application/x-zip-compressed", "application/octet-stream"))
        }
        try {
            startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), if (save) PICK_SAVE else PICK_OPEN)
        } catch (_: Throwable) {
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) return
        if (requestCode == PICK_SAVE) BackupJob.backup(this, uri)
        if (requestCode == PICK_OPEN) BackupJob.restore(this, uri)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        // The pairing notification could not be shown before notifications were allowed.
        if (Link.pairingActive) Link.pairStart(this)
    }

    /**
     * A page of the phone's Settings, opened as a task of its own. Opened inside this app's task
     * it would sit on top of the app: the app's icon and its notifications would then lead to
     * that Settings page, or to a second copy of the app, and not back to where the user was.
     * Back from the page returns here.
     */
    private fun settingsPage(action: String, data: Uri? = null): Intent =
        Intent(action, data).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)

    private fun openDeveloperOptions() {
        try {
            // The extras make the Settings app scroll to the Wireless debugging row and highlight it,
            // where that is supported. Phones read the row's name from one place or the other.
            val row = "toggle_adb_wireless"
            startActivity(
                settingsPage(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)
                    .putExtra(":settings:fragment_args_key", row)
                    .putExtra(":settings:show_fragment_args", Bundle().apply { putString(":settings:fragment_args_key", row) })
            )
        } catch (_: Throwable) {
            startActivity(settingsPage(Settings.ACTION_DEVICE_INFO_SETTINGS))
        }
    }

    companion object {
        const val EXTRA_OPEN = "openStart"
        /** With [EXTRA_OPEN]: show the page of the call, with its text, and not the player. */
        const val EXTRA_PAGE = "openPage"
        private const val PICK_SAVE = 41
        private const val PICK_OPEN = 42

        /** True while the app's own screen is in front. */
        @Volatile var visible = false

        /** Start time of the call that a notification asked to show, 0 when none. */
        @Volatile var openStart = 0L
        @Volatile var openPage = false

        /** The screen in front, for Android's question whether to update. */
        var current: MainActivity? = null
        private var channel: MethodChannel? = null

        /** Android did not replace the app with the update it was handed: the user said no ([aborted]), or it could not. */
        fun updateEnded(aborted: Boolean) { channel?.invokeMethod("updateEnded", aborted) }
    }

    /**
     * Opens the phone's own dialler with [number] typed in; the user presses the call button there.
     * So the app needs no permission to make calls, and a slip of the finger calls nobody.
     */
    private fun dial(number: String): Boolean = try {
        startActivity(Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", number, null)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (_: android.content.ActivityNotFoundException) {
        false
    }

    private fun fix(what: String) {
        val pkg = Uri.parse("package:$packageName")
        try {
            when (what) {
                "notifications" -> {
                    // After two refusals Android no longer shows its question, and asking again does
                    // nothing: then the switch on the app's notification page is the only way.
                    val sp = Prefs.sp(this)
                    if (sp.getBoolean("askedNotifications", false) && !shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)) {
                        startActivity(settingsPage(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
                    } else {
                        sp.edit().putBoolean("askedNotifications", true).apply()
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
                    }
                }
                "callLog" -> requestPermissions(arrayOf(Manifest.permission.READ_CALL_LOG), 2)
                "overlay" -> startActivity(settingsPage(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, pkg))
                "allFiles" -> startActivity(settingsPage(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, pkg))
                // A dialog over this app, not a page: it stays in this task.
                "battery" -> startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, pkg))
                "appSettings" -> startActivity(settingsPage(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg))
                "autoLaunch" -> openAutoLaunch(pkg)
                "aboutPhone" -> { Link.guideArm(this); startActivity(settingsPage(Settings.ACTION_DEVICE_INFO_SETTINGS)) }
                "wifi" -> { Link.guideArm(this); startActivity(settingsPage(Settings.ACTION_WIFI_SETTINGS)) }
                "wirelessDebugging" -> {
                    // After the first connection the app can flip the switch itself.
                    if (Link.wirelessDebugging(this) == false && Link.enableWirelessDebugging(this)) return
                    Link.guideArm(this)
                    openDeveloperOptions()
                }
                "developerOptions" -> { Link.guideArm(this); openDeveloperOptions() }
                "guard" -> GuardService.start(this)
            }
        } catch (_: Throwable) {
            try { startActivity(settingsPage(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg)) } catch (_: Throwable) { }
        }
    }
}
