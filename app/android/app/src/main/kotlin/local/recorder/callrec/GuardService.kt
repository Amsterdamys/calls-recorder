package local.recorder.callrec

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import android.os.VibrationAttributes
import android.provider.Settings
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log

/**
 * Always-on guard. The helper does the recording; this service keeps the helper connected,
 * shows whether the next call will be recorded, and makes noise when it will not.
 */
class GuardService : Service() {
    private lateinit var thread: HandlerThread
    private lateinit var handler: Handler
    private val main = Handler(Looper.getMainLooper())
    private lateinit var am: AudioManager
    private lateinit var nm: NotificationManager
    private lateinit var badge: Badge
    private val createdUp = SystemClock.elapsedRealtime()

    private var notArmedSince = 0L
    private var armAlertShown = false
    private var callSeen = false
    private var callStartUp = 0L
    private var callStartWall = 0L
    private var callWarnings = 0
    private var callOkOnce = false
    private var pendingResultSince = 0L
    private var pendingCallStart = 0L
    private var lastCheckUp = 0L
    private var lastStatusText = ""
    private var lastStatusPost = 0L
    private var channelsLang = ""

    private val tickR = Runnable { tick() }
    private val modeListener = AudioManager.OnModeChangedListener { kick() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        am = getSystemService(AudioManager::class.java)
        nm = getSystemService(NotificationManager::class.java)
        badge = Badge(this)
        channels()
        val n = statusNotification("Call Recorder", t(R.string.g_starting), R.drawable.ic_stat_armed, R.color.neutral)
        try {
            startForeground(ID_STATUS, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } catch (t: Throwable) {
            Log.w(TAG, "startForeground", t)
        }
        HelperClient.init(this)
        thread = HandlerThread("callrec-guard").also { it.start() }
        handler = Handler(thread.looper)
        try { am.addOnModeChangedListener(mainExecutor, modeListener) } catch (_: Throwable) { }
        watchdogAlarm()
        running = true
        kick()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        kick()
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        try { am.removeOnModeChangedListener(modeListener) } catch (_: Throwable) { }
        main.post { badge.hide() }
        thread.quitSafely()
        super.onDestroy()
    }

    private fun kick() {
        handler.removeCallbacks(tickR)
        handler.post(tickR)
    }

    private fun tick() {
        handler.removeCallbacks(tickR)
        var delay = 5000L
        try {
            delay = evaluate()
        } catch (t: Throwable) {
            Log.w(TAG, "tick", t)
        }
        // A call that has just been saved gets its transcript without the app being opened.
        // One that has been saved this moment is taken at once, the rest is looked at now and then.
        val saved = last?.helper?.optJSONObject("lastResult")?.optLong("endedAt") ?: 0L
        val fresh = saved != lastSaved
        lastSaved = saved
        try { Transcripts.kick(this, now = fresh); Notes.kick(this) } catch (t: Throwable) { Log.w(TAG, "transcripts", t) }
        handler.postDelayed(tickR, delay)
    }

    private fun evaluate(): Long {
        val now = SystemClock.elapsedRealtime()
        if (channelsLang != Lang.current(this)) channels()
        Link.guideTick(this)
        HelperClient.ensure()
        val inCall = am.mode == AudioManager.MODE_IN_CALL
        if (HelperClient.connected() && !inCall && (lastCheckUp == 0L || now - lastCheckUp > CHECK_EVERY)) {
            lastCheckUp = now
            HelperClient.pushConfig()
            HelperClient.selfCheck(false)
        }
        val h = Health.compute(this)
        val st = h.helper
        val enabled = Prefs.enabled(this)
        last = h

        // --- armed / not armed ---
        // Someone who is still doing the first setup knows that nothing is recorded yet: no alarm
        // then, it would only get in the way of the notification for the pairing code.
        val settingUp = h.code == "not_paired" && !Link.everPaired(this)
        if (enabled && !h.armed && !settingUp) {
            if (notArmedSince == 0L) notArmedSince = now
            val grace = if (now - createdUp < 120000) 60000L else 10000L
            if (!armAlertShown && now - notArmedSince > grace) {
                armAlertShown = true
                // The cause goes into the title: the text under it is cut after one line.
                when (h.kind) {
                    "wifi" -> alert(ID_ARM, t(R.string.g_alert_wifi), h.detail, t(R.string.g_open_wifi), settings(Settings.ACTION_WIFI_SETTINGS))
                    "debugging" -> alert(ID_ARM, t(R.string.g_alert_debugging), h.detail, t(R.string.g_open_app), open())
                    "trust" -> alert(ID_ARM, t(R.string.g_alert_trust), h.detail, t(R.string.g_open_app), open())
                    else -> alert(ID_ARM, t(R.string.g_not_recording_t), h.title + ". " + h.detail, t(R.string.g_open_app), open())
                }
            }
        } else {
            notArmedSince = 0L
            if (armAlertShown) { armAlertShown = false; nm.cancel(ID_ARM) }
        }

        // --- during a call ---
        var statusTitle = when {
            h.armed -> t(R.string.g_ready_t)
            !enabled || settingUp -> h.title
            else -> t(R.string.g_not_armed)
        }
        // While the warning is up it says why; the status under it does not repeat that.
        var statusText = when {
            h.armed -> t(R.string.g_ready_d)
            !enabled || settingUp -> h.detail
            armAlertShown -> h.title
            else -> h.title + ". " + h.detail
        }
        var icon = if (h.armed || !enabled || settingUp) R.drawable.ic_stat_armed else R.drawable.ic_stat_warn

        if (inCall) {
            if (!callSeen) {
                callSeen = true; callStartUp = now; callStartWall = System.currentTimeMillis()
                callWarnings = 0; callOkOnce = false
            }
            val s = st?.optJSONObject("session")
            val ok = st?.optBoolean("recording") == true && s != null && s.optBoolean("hadAudio") && s.optLong("silentMs") < 5000
            val elapsed = now - callStartUp
            if (enabled) {
                if (ok) {
                    if (callWarnings > 0) { callWarnings = 0; nm.cancel(ID_CALL) }
                    callOkOnce = true
                } else if ((callWarnings == 0 && elapsed > 4000) || (callWarnings == 1 && elapsed > 20000 && !callOkOnce)) {
                    callWarnings++
                    alert(ID_CALL, t(R.string.g_call_not_recorded), if (st == null) h.title else t(R.string.g_no_audio))
                    // A live helper vibrates by itself; this covers the case where it is gone.
                    if (st == null) buzz(longArrayOf(0, 350, 150, 350, 150, 350))
                    beep()
                }
                val recMs = s?.optLong("recordedMs") ?: 0L
                val bad = !ok && elapsed > 4000
                val label = if (ok) "REC " + clock(recMs) else if (bad) t(R.string.g_badge_not_recording) else "REC …"
                statusTitle = if (bad) t(R.string.g_call_not_recorded) else t(R.string.g_recording_t, clock(recMs))
                statusText = if (bad) t(R.string.g_no_audio) else t(R.string.g_recording_d)
                icon = if (bad) R.drawable.ic_stat_warn else R.drawable.ic_stat_rec
                // Not over the app's own screen: there the panel at the top says the same.
                if (Prefs.badge(this) && !MainActivity.visible) main.post { badge.show(label, bad) } else main.post { badge.hide() }
            }
        } else if (callSeen) {
            callSeen = false
            main.post { badge.hide() }
            nm.cancel(ID_CALL)
            if (enabled) { pendingResultSince = now; pendingCallStart = callStartWall }
        }

        // --- after the call: prove it was saved ---
        if (pendingResultSince != 0L) {
            val r = st?.optJSONObject("lastResult")
            if (r != null && r.optLong("startedAt") >= pendingCallStart - 6000) {
                pendingResultSince = 0L
                if (r.optBoolean("ok")) {
                    // The first recorded call is the last step of the setup.
                    Prefs.sp(this).edit().putBoolean("callOk", true).apply()
                    if (Prefs.savedNotice(this)) note(
                        ID_SAVED, t(R.string.g_saved_t, clock(r.optLong("durationMs"))),
                        if (r.optBoolean("bothSides")) t(R.string.g_saved_both) else t(R.string.g_saved), r.optLong("startedAt")
                    )
                } else {
                    alert(ID_SAVED, t(R.string.g_not_saved_t), r.optString("error").let { t(if (it.isEmpty()) R.string.g_no_audio_captured else Health.reason(it)) })
                }
            } else if (now - pendingResultSince > 25000) {
                pendingResultSince = 0L
                alert(ID_SAVED, t(R.string.g_not_saved_t), h.title)
            }
        }

        // Green says that recording works, and nothing else is green.
        val color = when {
            icon == R.drawable.ic_stat_warn -> R.color.alert
            icon == R.drawable.ic_stat_rec || h.armed -> R.color.brand
            else -> R.color.neutral
        }
        postStatus(statusTitle, statusText, icon, color, now)
        return when {
            inCall || pendingResultSince != 0L -> 1000L
            enabled && !h.armed -> 2500L
            else -> 5000L
        }
    }

    private fun clock(ms: Long): String {
        val s = ms / 1000
        return if (s >= 3600) "%d:%02d:%02d".format(s / 3600, s / 60 % 60, s % 60) else "%d:%02d".format(s / 60, s % 60)
    }

    // ---- notifications ------------------------------------------------------------------------

    /** Also called when the language changes: creating a channel again renames it. */
    private fun channels() {
        channelsLang = Lang.current(this)
        nm.createNotificationChannel(NotificationChannel(CH_STATUS, t(R.string.ch_status), NotificationManager.IMPORTANCE_LOW).apply {
            description = t(R.string.ch_status_d); setShowBadge(false)
        })
        nm.createNotificationChannel(NotificationChannel(CH_ALERT, t(R.string.ch_alert), NotificationManager.IMPORTANCE_HIGH).apply {
            description = t(R.string.ch_alert_d)
            enableVibration(true); vibrationPattern = longArrayOf(0, 350, 150, 350)
        })
        nm.createNotificationChannel(NotificationChannel(CH_SAVED, t(R.string.ch_saved), NotificationManager.IMPORTANCE_LOW).apply {
            description = t(R.string.ch_saved_d); setShowBadge(false)
        })
    }

    private fun open(): PendingIntent = PendingIntent.getActivity(
        this, 0, Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )

    private fun statusNotification(title: String, text: String, icon: Int, color: Int): Notification =
        Notification.Builder(this, CH_STATUS).setSmallIcon(icon).setContentTitle(title).setContentText(text)
            .setOngoing(true).setOnlyAlertOnce(true).setShowWhen(false).setContentIntent(open())
            .setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
            .setColor(getColor(color)).build()

    private fun postStatus(title: String, text: String, icon: Int, color: Int, now: Long) {
        val key = "$title|$text|$icon|$color"
        // Re-post regularly: Android lets the user swipe the status away, it must come back.
        if (key == lastStatusText && now - lastStatusPost < 30000) return
        lastStatusText = key; lastStatusPost = now
        try { nm.notify(ID_STATUS, statusNotification(title, text, icon, color)) } catch (_: Throwable) { }
    }

    /** A page of the phone's settings, as the target of a button in a notification. */
    private fun settings(action: String): PendingIntent = PendingIntent.getActivity(
        this, 3, Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )

    private fun alert(id: Int, title: String, text: String, action: String? = null, target: PendingIntent? = null) {
        try {
            // Its own group: folded in with the status, the button that removes the cause is not visible.
            val b = Notification.Builder(this, CH_ALERT).setGroup("alert").setSmallIcon(R.drawable.ic_stat_warn).setContentTitle(title)
                .setContentText(text).setStyle(Notification.BigTextStyle().bigText(text)).setColor(getColor(R.color.alert))
                .setContentIntent(open()).setAutoCancel(true).setCategory(Notification.CATEGORY_ALARM)
            if (action != null && target != null) b.addAction(Notification.Action.Builder(null, action, target).build())
            nm.notify(id, b.build())
        } catch (_: Throwable) { }
    }

    /** [openStart] is the start of the call to show when the notification is tapped. */
    private fun note(id: Int, title: String, text: String, openStart: Long = 0L) {
        try {
            val target = if (openStart <= 0L) open() else PendingIntent.getActivity(
                this, 2,
                Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                    .putExtra(MainActivity.EXTRA_OPEN, openStart),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            // Its own group: folded in with the status notification, a tap would open the app
            // without saying which call to show.
            nm.notify(id, Notification.Builder(this, CH_SAVED).setSmallIcon(R.drawable.ic_stat_armed).setColor(getColor(R.color.brand)).setContentTitle(title)
                .setContentText(text).setContentIntent(target).setAutoCancel(true).setTimeoutAfter(60000).setGroup("saved").build())
        } catch (_: Throwable) { }
    }

    private fun buzz(pattern: LongArray) {
        try {
            val v = getSystemService(Vibrator::class.java)
            val attrs = VibrationAttributes.Builder().setUsage(VibrationAttributes.USAGE_ALARM).build()
            v.vibrate(VibrationEffect.createWaveform(pattern, -1), attrs)
        } catch (_: Throwable) { }
    }

    /** A short tone in the earpiece, heard only by the user. */
    private fun beep() {
        try {
            val tg = ToneGenerator(AudioManager.STREAM_VOICE_CALL, 70)
            tg.startTone(ToneGenerator.TONE_PROP_BEEP2, 500)
            main.postDelayed({ try { tg.release() } catch (_: Throwable) { } }, 1200)
        } catch (_: Throwable) { }
    }

    private fun watchdogAlarm() {
        try {
            val pi = PendingIntent.getBroadcast(this, 1, Intent(this, BootReceiver::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            getSystemService(AlarmManager::class.java).setInexactRepeating(
                AlarmManager.ELAPSED_REALTIME_WAKEUP, SystemClock.elapsedRealtime() + 15 * 60000L, 15 * 60000L, pi
            )
        } catch (_: Throwable) { }
    }

    companion object {
        private const val TAG = "CallRecGuard"
        private const val CH_STATUS = "status"
        private const val CH_ALERT = "alert"
        private const val CH_SAVED = "saved"
        private const val ID_STATUS = 1
        private const val ID_ARM = 2
        private const val ID_CALL = 3
        private const val ID_SAVED = 4
        private const val CHECK_EVERY = 10 * 60000L

        @Volatile var running = false
        @Volatile var last: Health.State? = null
    private var lastSaved = 0L

        fun start(c: Context) {
            try {
                c.startForegroundService(Intent(c, GuardService::class.java))
            } catch (t: Throwable) {
                Log.w(TAG, "start failed", t)
            }
        }
    }
}
