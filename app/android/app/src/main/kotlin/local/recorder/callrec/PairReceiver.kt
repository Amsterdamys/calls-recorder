package local.recorder.callrec

import android.app.RemoteInput
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Receives the pairing code typed into the pairing notification. */
class PairReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val code = RemoteInput.getResultsFromIntent(intent)?.getCharSequence(Link.KEY_CODE)?.toString() ?: return
        HelperClient.init(context)
        Link.pairSubmit(context, code, 0)
    }
}
