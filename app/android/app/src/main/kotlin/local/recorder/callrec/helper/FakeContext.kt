package local.recorder.callrec.helper

import android.content.AttributionSource
import android.content.Context
import android.content.ContextWrapper
import android.os.Looper
import android.os.Process

/**
 * The helper runs as the shell user, outside any app. System services check that the calling
 * package belongs to the calling uid, so everything it creates must present itself as the
 * shell package.
 */
class FakeContext private constructor(base: Context) : ContextWrapper(base) {
    override fun getPackageName(): String = PKG
    override fun getOpPackageName(): String = PKG
    override fun getAttributionTag(): String? = null
    override fun getApplicationContext(): Context = this
    override fun getDeviceId(): Int = 0
    override fun getAttributionSource(): AttributionSource =
        AttributionSource.Builder(Process.SHELL_UID).setPackageName(PKG).build()

    companion object {
        const val PKG = "com.android.shell"

        fun create(): FakeContext {
            val at = Class.forName("android.app.ActivityThread")
            var thread = at.getMethod("currentActivityThread").invoke(null)
            if (thread == null) {
                if (Looper.getMainLooper() == null) Looper.prepareMainLooper()
                thread = at.getMethod("systemMain").invoke(null)
            }
            val ctx = at.getMethod("getSystemContext").invoke(thread) as Context
            return FakeContext(ctx)
        }
    }
}
