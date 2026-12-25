package local.recorder.callrec

import android.content.Context
import android.os.PowerManager

/**
 * Keeps the processor running while the app writes a transcript or notes or downloads a model.
 * After a call the phone is usually put away: its screen goes dark, a few seconds later the
 * phone sleeps, and the work would stand still until somebody picks it up again.
 */
object Awake {
    /** The longest a single piece of work may hold the phone awake, should it never end. */
    private const val MOST = 60 * 60_000L

    fun <T> during(c: Context, what: String, work: () -> T): T {
        val lock = c.getSystemService(PowerManager::class.java).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "callrec:$what")
        lock.setReferenceCounted(false)
        lock.acquire(MOST)
        try { return work() } finally { if (lock.isHeld) lock.release() }
    }
}
