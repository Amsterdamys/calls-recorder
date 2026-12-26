package local.recorder.callrec

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Starts the guard after boot, after an update, and from the periodic watchdog alarm. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        GuardService.start(context)
        if (intent?.action == Intent.ACTION_MY_PACKAGE_REPLACED) Update.replaced(context)
    }
}
