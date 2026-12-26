package local.recorder.callrec

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.RemoteInput
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import io.github.muntashirakon.adb.AdbPairingRequiredException
import local.recorder.callrec.helper.HelperMain
import org.json.JSONObject
import java.net.ServerSocket
import java.security.SecureRandom
import java.util.concurrent.Executors

/**
 * The app's link to shell rights on this phone. It pairs with Wireless debugging once, and
 * after that connects on its own whenever the recording helper has to be started: after a
 * restart of the phone, after an update of the app, or when the helper is gone.
 */
object Link {
    private const val TAG = "CallRecLink"
    private const val HOST = "127.0.0.1"
    private const val CH_PAIR = "pair"
    const val KEY_CODE = "code"
    private const val WRITE_SECURE_SETTINGS = "android.permission.WRITE_SECURE_SETTINGS"
    private const val ADB_WIFI_ENABLED = "adb_wifi_enabled"
    private const val DONE = "callrec-script-done"

    private val worker = Executors.newSingleThreadExecutor { r -> Thread(r, "callrec-link") }

    // Pairing, as shown on the Connect page and in the pairing notification.
    @Volatile var pairingActive = false; private set
    @Volatile var pairPort = -1; private set
    @Volatile var pairBusy = false; private set
    @Volatile var pairError = ""; private set
    @Volatile private var pairStartedAt = 0L
    private var pairMdns: Mdns? = null

    /** Which notification of the setup is up. */
    private val slot = PairSlot()

    // Starting the helper.
    @Volatile var starting = false; private set
    @Volatile var startError = ""; private set
    /** What kind of thing [startError] is about: "wifi", "debugging", "trust" or "other". The fix differs. */
    @Volatile var startErrorKind = ""; private set
    @Volatile private var lastAttempt = 0L
    @Volatile private var failures = 0

    private class Stop(message: String, val kind: String = "other") : Exception(message)

    // ---- what the app remembers ---------------------------------------------------------------

    fun paired(c: Context) = Prefs.sp(c).getBoolean("paired", false)
    fun port(c: Context) = Prefs.sp(c).getInt("helperPort", 0)
    fun token(c: Context) = Prefs.sp(c).getString("helperToken", "").orEmpty()
    /** True once setup has been finished on this phone, even if the pairing was lost later. */
    fun everPaired(c: Context) = Prefs.sp(c).getBoolean("everPaired", false) || paired(c)
    private fun setPaired(c: Context, v: Boolean) {
        val e = Prefs.sp(c).edit().putBoolean("paired", v)
        if (v) e.putBoolean("everPaired", true)
        e.apply()
    }

    // ---- the phone's switches -----------------------------------------------------------------

    fun devOptions(c: Context): Boolean = try {
        Settings.Global.getInt(c.contentResolver, Settings.Global.DEVELOPMENT_SETTINGS_ENABLED, 0) == 1
    } catch (_: Throwable) { false }

    /** null when the phone does not let the app read the switch. */
    fun wirelessDebugging(c: Context): Boolean? = try {
        Settings.Global.getInt(c.contentResolver, ADB_WIFI_ENABLED, 0) == 1
    } catch (_: Throwable) { null }

    /** True once the app has given itself the right to flip Wireless debugging. */
    fun canToggle(c: Context) = c.checkSelfPermission(WRITE_SECURE_SETTINGS) == PackageManager.PERMISSION_GRANTED

    fun wifi(c: Context): Boolean = try {
        val cm = c.getSystemService(ConnectivityManager::class.java)
        @Suppress("DEPRECATION")
        cm.allNetworks.any { cm.getNetworkCapabilities(it)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true }
    } catch (_: Throwable) { false }

    fun enableWirelessDebugging(c: Context): Boolean {
        if (!canToggle(c)) return false
        return try {
            val cr = c.contentResolver
            Settings.Global.putInt(cr, Settings.Global.DEVELOPMENT_SETTINGS_ENABLED, 1)
            Settings.Global.putInt(cr, ADB_WIFI_ENABLED, 1)
            true
        } catch (t: Throwable) {
            Log.w(TAG, "enable wireless debugging", t)
            false
        }
    }

    /** Why the helper cannot be started right now, or null when it can be tried. */
    fun blocker(c: Context): String? = when (blockerKind(c)) {
        "wifi" -> c.t(R.string.l_no_wifi)
        "debugging" -> c.t(R.string.l_debug_off)
        else -> null
    }

    fun blockerKind(c: Context): String? = when {
        !wifi(c) -> "wifi"
        wirelessDebugging(c) == false && !canToggle(c) -> "debugging"
        else -> null
    }

    /** The step of the first setup that the user has to do now, as the Setup page counts them. */
    fun setupStep(c: Context): String {
        val debugging = wirelessDebugging(c)
        return when {
            paired(c) -> "start"
            !devOptions(c) && debugging != true -> "developer"
            !wifi(c) -> "wifi"
            debugging != true -> "debugging"
            else -> "pair"
        }
    }

    fun json(c: Context): JSONObject = JSONObject()
        .put("paired", paired(c))
        .put("everPaired", everPaired(c))
        .put("devOptions", devOptions(c))
        .put("wifi", wifi(c))
        .put("wirelessDebugging", wirelessDebugging(c) ?: JSONObject.NULL)
        .put("canToggle", canToggle(c))
        .put("pairing", JSONObject().put("active", pairingActive).put("port", pairPort).put("busy", pairBusy).put("error", pairError))
        .put("starting", starting)
        .put("startError", startError)
        .put("callOk", Prefs.sp(c).getBoolean("callOk", false))

    // ---- pairing ------------------------------------------------------------------------------

    /** Starts looking for the pairing code screen and offers a notification to type the code into. */
    @Synchronized
    fun pairStart(c: Context) {
        val app = c.applicationContext
        pairStartedAt = SystemClock.elapsedRealtime()
        if (pairingActive) { if (!MainActivity.visible) notifyPair(app); return }
        pairingActive = true
        pairPort = -1
        pairError = ""
        pairMdns = Mdns(app, Mdns.PAIRING) { p ->
            pairPort = p
            if (pairingActive) notifyPair(app, alert = p > 0)
        }.also { it.start() }
        // While the app is on the screen its own page says what to do; the notification comes
        // up when the user leaves for the phone's settings (see [leaving]).
        if (!MainActivity.visible) notifyPair(app)
    }

    @Synchronized
    fun pairStop(c: Context) {
        pairingActive = false
        pairMdns?.stop()
        pairMdns = null
        pairPort = -1
        if (!pairBusy) cancelPair(c)
    }

    /** Gives up on a pairing nobody finished, so the search does not run forever. */
    fun pairTimeout(c: Context) {
        if (pairingActive && !pairBusy && SystemClock.elapsedRealtime() - pairStartedAt > 15 * 60_000L) pairStop(c)
    }

    /** [manualPort] is for the case where the code screen could not be found automatically. */
    fun pairSubmit(c: Context, rawCode: String, manualPort: Int) {
        val app = c.applicationContext
        val code = PairCode.clean(rawCode)
        if (code == null) {
            pairError = app.t(R.string.l_code_six)
            notifyPair(app)
            return
        }
        if (pairBusy) return
        pairBusy = true
        pairError = ""
        notifyPair(app)
        worker.execute {
            var ok = false
            try {
                var port = if (manualPort > 0) manualPort else pairPort
                if (port <= 0) {
                    // The app may have been restarted while the code screen was open: look again.
                    pairStart(app)
                    val until = SystemClock.elapsedRealtime() + 6000
                    while (pairPort <= 0 && SystemClock.elapsedRealtime() < until) Thread.sleep(150)
                    port = pairPort
                }
                if (port <= 0) throw Stop(app.t(R.string.l_screen_not_found))
                Adb.get(app).pair(HOST, port, code)
                setPaired(app, true)
                ok = true
            } catch (t: Throwable) {
                Log.w(TAG, "pair", t)
                pairError = explainPair(app, t)
            } finally {
                pairBusy = false
            }
            if (ok) {
                pairStop(app)
                note(app, app.t(R.string.n_paired_t), app.t(R.string.n_paired_d), ongoing = true)
                startNow(app)
                if (startError.isEmpty()) note(app, app.t(R.string.n_connected_t), app.t(R.string.n_connected_d), timeoutMs = 120000)
                else note(app, app.t(R.string.n_paired_fail_t), startError)
            } else {
                notifyPair(app, alert = true)
            }
        }
    }

    private fun explainPair(c: Context, t: Throwable): String = if (t is Stop) t.message.orEmpty() else when (PairCode.failure(t)) {
        PairCode.Failure.WRONG_CODE -> c.t(R.string.l_wrong_code)
        PairCode.Failure.SCREEN_CLOSED -> c.t(R.string.l_screen_closed)
        PairCode.Failure.OTHER -> c.t(R.string.l_pair_failed, "${t.javaClass.simpleName}: ${t.message ?: "-"}")
    }

    // ---- starting the helper ------------------------------------------------------------------

    /** Cheap to call often. Starts the helper when it is missing or outdated and that is possible. */
    fun ensure(c: Context) {
        val app = c.applicationContext
        pairTimeout(app)
        if (!paired(app) || starting || pairBusy) return
        val st = HelperClient.status()
        val outdated = st != null && st.optLong("build") != BuildConfig.BUILD_TIME
        if (st != null && !outdated) { failures = 0; return }
        // A working helper is never replaced in the middle of a call.
        if (st != null && (st.optBoolean("inCall") || st.optBoolean("recording"))) return
        val now = SystemClock.elapsedRealtime()
        val wait = if (outdated) 10 * 60_000L else minOf(15_000L shl minOf(failures, 5), 5 * 60_000L)
        if (lastAttempt != 0L && now - lastAttempt < wait) return
        val blocked = blocker(app)
        if (blocked != null) {
            if (st == null) { startError = blocked; startErrorKind = blockerKind(app) ?: "other" }
            return
        }
        lastAttempt = now
        starting = true
        worker.execute { startNow(app) }
    }

    /** Called from the Connect page: try now, whatever the back-off says. */
    fun startAsync(c: Context) {
        val app = c.applicationContext
        if (starting) return
        starting = true
        lastAttempt = SystemClock.elapsedRealtime()
        worker.execute { startNow(app) }
    }

    private fun startNow(c: Context) {
        starting = true
        var adb: Adb? = null
        try {
            if (wirelessDebugging(c) == false && !enableWirelessDebugging(c)) {
                throw Stop(c.t(R.string.l_debug_off), "debugging")
            }
            adb = Adb.get(c)
            connect(c, adb)
            val port = ServerSocket(0).use { it.localPort }
            val token = ByteArray(16).also { SecureRandom().nextBytes(it) }.joinToString("") { "%02x".format(it) }
            Prefs.sp(c).edit().putInt("helperPort", port).putString("helperToken", token).commit()
            val out = adb.shell(script(c, port, token), DONE, 30000)
            Log.i(TAG, "start script: $out")
            var up = false
            for (i in 0 until 60) {
                if (HelperClient.status() != null) { up = true; break }
                Thread.sleep(250)
            }
            if (!up) throw Stop(c.t(R.string.l_not_started, out.replace(DONE, "").trim().takeLast(300)).trim())
            startError = ""
            startErrorKind = ""
            failures = 0
            HelperClient.pushConfig()
            HelperClient.selfCheck(true)
        } catch (t: Throwable) {
            Log.w(TAG, "start", t)
            failures++
            startError = if (t is Stop) t.message.orEmpty() else c.t(R.string.l_start_failed, t.message ?: t.javaClass.simpleName)
            startErrorKind = if (t is Stop) t.kind else "other"
        } finally {
            try { adb?.disconnect() } catch (_: Throwable) { }
            starting = false
        }
    }

    /** Finds the Wireless debugging port of this phone and connects to it. */
    private fun connect(c: Context, adb: Adb) {
        try { adb.disconnect() } catch (_: Throwable) { }
        var pairingLost = false
        var last: Throwable? = null

        fun attempt(port: Int, known: Boolean): Boolean {
            if (port <= 0) return false
            try {
                try { adb.disconnect() } catch (_: Throwable) { }
                if (adb.connect(HOST, port)) return true
            } catch (t: AdbPairingRequiredException) {
                if (known) pairingLost = true
                last = t
            } catch (t: Throwable) {
                last = t
            }
            return false
        }

        // Turning the switch on takes the phone a moment, so the search gets some time.
        if (attempt(Mdns.find(c, Mdns.CONNECT, 12000), true)) return
        if (!pairingLost) {
            // Some phones do not announce the port to apps: look for it directly.
            for (p in PortScan.open(30000, 65535, skip = port(c)).take(8)) if (attempt(p, false)) return
        }
        if (pairingLost) {
            setPaired(c, false)
            throw Stop(c.t(R.string.l_trust_lost), "trust")
        }
        throw Stop(
            if (last == null) c.t(R.string.l_not_found)
            else c.t(R.string.l_connect_failed, last?.message ?: last?.javaClass?.simpleName ?: "-")
        )
    }

    /**
     * What runs with shell rights: stop an older helper, give the app the permissions it
     * needs (so the user does not have to), and start the helper detached from this shell.
     */
    private fun script(c: Context, port: Int, token: String): String {
        val pkg = c.packageName
        val apk = c.applicationInfo.sourceDir
        // The helper's name is put together at run time, so that the search for an old helper
        // cannot match this script itself.
        return listOf(
            "N=callrec_; N=\${N}helper",
            "pkill -f \"^\$N\"",
            // The helper of version 1.0, which Shizuku started under this name.
            "pkill -f \"^$pkg:helper\"",
            "sleep 0.4",
            "pm grant $pkg android.permission.WRITE_SECURE_SETTINGS",
            "pm grant $pkg android.permission.POST_NOTIFICATIONS",
            "pm grant $pkg android.permission.READ_CALL_LOG",
            "appops set $pkg MANAGE_EXTERNAL_STORAGE allow",
            "appops set $pkg SYSTEM_ALERT_WINDOW allow",
            // For its own updates only: without it Android sends the user to a settings page first.
            "appops set $pkg REQUEST_INSTALL_PACKAGES allow",
            "cmd deviceidle whitelist +$pkg",
            // The app closes this shell as soon as the script is done, and a closing shell hangs up
            // on what it started. So the helper is started deaf to that, in a session of its own,
            // and the script only reports back once the helper has had time to get there.
            "trap '' HUP",
            "S=\$(command -v setsid)",
            "CALLREC_TOKEN=$token CLASSPATH='$apk' \$S app_process /system/bin --nice-name=\$N ${HelperMain::class.java.name} $port </dev/null >/dev/null 2>&1 &",
            "sleep 1.5",
            // Split, so that only the output can contain the whole word, never an echo of the command.
            "echo ${DONE.dropLast(4)}''${DONE.takeLast(4)}",
        ).joinToString("\n")
    }

    // ---- the guide that follows the user into the phone's settings ---------------------------

    /** Set when the user presses the button of a setup step: the next time the app leaves the screen, the guide goes along. */
    @Volatile private var guideArmed = false
    /** The step whose instruction is up as a notification, or "" when none is. */
    @Volatile private var guideStep = ""

    fun guideArm(c: Context) { if (!paired(c)) guideArmed = true }

    /** The app has left the screen: put the next thing to tap where the user can see it. */
    fun leaving(c: Context) {
        val app = c.applicationContext
        if (paired(app)) return
        if (pairingActive) { if (!pairBusy) notifyPair(app, alert = pairPort <= 0); return }
        if (!guideArmed) return
        guideArmed = false
        val (title, text) = when (setupStep(app)) {
            "developer" -> app.t(R.string.n_dev_t) to app.t(R.string.n_dev_d)
            "wifi" -> app.t(R.string.n_wifi_t) to app.t(R.string.n_wifi_d)
            "debugging" -> app.t(R.string.n_debug_t) to app.t(R.string.n_debug_d)
            else -> return
        }
        guideStep = setupStep(app)
        note(app, title, text, ongoing = true)
    }

    /** Called every few seconds: tells the user to come back as soon as the step is done. */
    fun guideTick(c: Context) {
        val was = guideStep
        if (was.isEmpty() || was == "back") return
        val app = c.applicationContext
        if (setupStep(app) == was) return
        guideStep = "back"
        note(app, app.t(R.string.n_step_done_t), app.t(R.string.n_step_done_d), timeoutMs = 120000)
    }

    /** The app is on the screen again: its own page takes over. */
    fun returned(c: Context) {
        guideArmed = false
        if (guideStep.isNotEmpty()) { guideStep = ""; cancelPair(c) }
    }

    // ---- the pairing notification -------------------------------------------------------------

    private fun channel(c: Context): NotificationManager {
        val nm = c.getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel(CH_PAIR, c.t(R.string.ch_pair), NotificationManager.IMPORTANCE_HIGH).apply {
            description = c.t(R.string.ch_pair_d)
            setShowBadge(false)
        })
        return nm
    }

    private fun builder(c: Context, title: String, text: String): Notification.Builder =
        // Its own group: otherwise Android folds it in with the status notifications and the
        // field for the code is two taps deep.
        Notification.Builder(c, CH_PAIR).setSmallIcon(R.drawable.ic_stat_armed).setContentTitle(title).setContentText(text).setGroup("pair")
            .setStyle(Notification.BigTextStyle().bigText(text)).setColor(c.getColor(R.color.brand)).setShowWhen(false)

    private fun notifyPair(c: Context, alert: Boolean = false) {
        try {
            val nm = channel(c)
            val b = when {
                pairBusy -> builder(c, c.t(R.string.n_pairing_t), c.t(R.string.n_pairing_d)).setOngoing(true).setOnlyAlertOnce(true)
                pairPort > 0 -> {
                    val reply = PendingIntent.getBroadcast(
                        c, 0, Intent(c, PairReceiver::class.java), PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                    )
                    val input = RemoteInput.Builder(KEY_CODE).setLabel(c.t(R.string.n_enter_label)).build()
                    builder(c, c.t(R.string.n_enter_t), pairError.ifEmpty { c.t(R.string.n_enter_d) })
                        .setOngoing(true).setOnlyAlertOnce(!alert)
                        .addAction(Notification.Action.Builder(null, c.t(R.string.n_enter_action), reply).addRemoteInput(input).build())
                }
                else -> builder(
                    c, c.t(R.string.n_wait_t),
                    pairError.ifEmpty { c.t(R.string.n_wait_d) }
                ).setOngoing(true).setOnlyAlertOnce(true)
            }
            show(nm, b.build(), withField = !pairBusy && pairPort > 0)
        } catch (t: Throwable) {
            Log.w(TAG, "notify", t)
        }
    }

    private fun note(c: Context, title: String, text: String, ongoing: Boolean = false, timeoutMs: Long = 0) {
        try {
            val open = PendingIntent.getActivity(
                c, 0, Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            val b = builder(c, title, text).setOngoing(ongoing).setAutoCancel(true).setContentIntent(open)
            if (timeoutMs > 0) b.setTimeoutAfter(timeoutMs)
            show(channel(c), b.build(), withField = false)
        } catch (t: Throwable) {
            Log.w(TAG, "note", t)
        }
    }

    /** Shows [n] in place of the notification of the setup that is up now, or as a new one, see [PairSlot]. */
    @Synchronized
    private fun show(nm: NotificationManager, n: Notification, withField: Boolean) {
        val id = slot.next(withField)
        for (old in PairSlot.IDS) if (old != id) nm.cancel(old)
        nm.notify(id, n)
    }

    @Synchronized
    private fun cancelPair(c: Context) {
        slot.clear()
        try { c.getSystemService(NotificationManager::class.java).let { nm -> PairSlot.IDS.forEach(nm::cancel) } } catch (_: Throwable) { }
    }
}
