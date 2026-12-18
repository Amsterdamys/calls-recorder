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

    private val tickR = Runnable { tick() }
    private val modeListener = AudioManager.OnModeChangedListener { kick() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        am = getSystemService(AudioManager::class.java)
        nm = getSystemService(NotificationManager::class.java)
        badge = Badge(this)
        channels()
        val n = statusNotification("Call Recorder", "Starting…", R.drawable.ic_stat_armed)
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
        handler.postDelayed(tickR, delay)
    }

    private fun evaluate(): Long {
        val now = SystemClock.elapsedRealtime()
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
        if (enabled && !h.armed) {
            if (notArmedSince == 0L) notArmedSince = now
            val grace = if (now - createdUp < 120000) 60000L else 10000L
            if (!armAlertShown && now - notArmedSince > grace) {
                armAlertShown = true
                alert(ID_ARM, "Calls are NOT being recorded", h.title + ". " + h.detail)
            }
        } else {
            notArmedSince = 0L
            if (armAlertShown) { armAlertShown = false; nm.cancel(ID_ARM) }
        }

        // --- during a call ---
        var statusTitle = if (h.armed) "Ready to record calls" else if (!enabled) "Recording is off" else "NOT ARMED · " + h.title
        var statusText = if (h.armed) "Every call is recorded automatically" else h.detail
        var icon = if (h.armed || !enabled) R.drawable.ic_stat_armed else R.drawable.ic_stat_warn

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
                    alert(ID_CALL, "This call is NOT being recorded", if (st == null) h.title else "No audio is arriving from the call.")
                    // A live helper vibrates by itself; this covers the case where it is gone.
                    if (st == null) buzz(longArrayOf(0, 350, 150, 350, 150, 350))
                    beep()
                }
                val recMs = s?.optLong("recordedMs") ?: 0L
                val bad = !ok && elapsed > 4000
                val label = if (ok) "REC " + clock(recMs) else if (bad) "NOT RECORDING" else "REC …"
                statusTitle = if (bad) "This call is NOT being recorded" else "Recording call · " + clock(recMs)
                statusText = if (bad) "No audio is arriving from the call" else "Saved automatically when the call ends"
                icon = if (bad) R.drawable.ic_stat_warn else R.drawable.ic_stat_rec
                if (Prefs.badge(this)) main.post { badge.show(label, bad) }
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
                    if (Prefs.savedNotice(this)) note(ID_SAVED, "Call recorded · " + clock(r.optLong("durationMs")), if (r.optBoolean("bothSides")) "Both sides captured" else "Saved")
                } else {
                    alert(ID_SAVED, "Call was NOT recorded", r.optString("error").ifEmpty { "No audio was captured." })
                }
            } else if (now - pendingResultSince > 25000) {
                pendingResultSince = 0L
                alert(ID_SAVED, "Call was NOT recorded", h.title)
            }
        }

        postStatus(statusTitle, statusText, icon, now)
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

    private fun channels() {
        nm.createNotificationChannel(NotificationChannel(CH_STATUS, "Recorder status", NotificationManager.IMPORTANCE_LOW).apply {
            description = "Always-visible status of the call recorder"; setShowBadge(false)
        })
        nm.createNotificationChannel(NotificationChannel(CH_ALERT, "Not recording alerts", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "Loud warning when calls are not being recorded"
            enableVibration(true); vibrationPattern = longArrayOf(0, 350, 150, 350)
        })
        nm.createNotificationChannel(NotificationChannel(CH_SAVED, "Call saved", NotificationManager.IMPORTANCE_LOW).apply {
            description = "Confirmation after each recorded call"; setShowBadge(false)
        })
    }

    private fun open(): PendingIntent = PendingIntent.getActivity(
        this, 0, Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )

    private fun statusNotification(title: String, text: String, icon: Int): Notification =
        Notification.Builder(this, CH_STATUS).setSmallIcon(icon).setContentTitle(title).setContentText(text)
            .setOngoing(true).setOnlyAlertOnce(true).setShowWhen(false).setContentIntent(open())
            .setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
            .setColor(if (icon == R.drawable.ic_stat_warn) 0xFFC62828.toInt() else 0xFF2E7D6B.toInt()).build()

    private fun postStatus(title: String, text: String, icon: Int, now: Long) {
        val key = "$title|$text|$icon"
        // Re-post regularly: Android lets the user swipe the status away, it must come back.
        if (key == lastStatusText && now - lastStatusPost < 30000) return
        lastStatusText = key; lastStatusPost = now
        try { nm.notify(ID_STATUS, statusNotification(title, text, icon)) } catch (_: Throwable) { }
    }

    private fun alert(id: Int, title: String, text: String) {
        try {
            nm.notify(id, Notification.Builder(this, CH_ALERT).setSmallIcon(R.drawable.ic_stat_warn).setContentTitle(title)
                .setContentText(text).setStyle(Notification.BigTextStyle().bigText(text)).setColor(0xFFC62828.toInt())
                .setContentIntent(open()).setAutoCancel(true).setCategory(Notification.CATEGORY_ALARM).build())
        } catch (_: Throwable) { }
    }

    private fun note(id: Int, title: String, text: String) {
        try {
            nm.notify(id, Notification.Builder(this, CH_SAVED).setSmallIcon(R.drawable.ic_stat_armed).setContentTitle(title)
                .setContentText(text).setContentIntent(open()).setAutoCancel(true).setTimeoutAfter(60000).build())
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

        fun start(c: Context) {
            try {
                c.startForegroundService(Intent(c, GuardService::class.java))
            } catch (t: Throwable) {
                Log.w(TAG, "start failed", t)
            }
        }
    }
}
