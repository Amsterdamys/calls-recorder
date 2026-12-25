package local.recorder.callrec

import android.content.Context
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.provider.Settings
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.view.Gravity
import android.view.WindowInsets
import android.view.WindowManager
import android.widget.TextView

/** Small pill over the call screen that shows whether the call is really being recorded. */
class Badge(private val c: Context) {
    private val wm = c.getSystemService(WindowManager::class.java)
    private var view: TextView? = null
    private var params: WindowManager.LayoutParams? = null
    private val bg = GradientDrawable()

    private fun dp(v: Int) = (v * c.resources.displayMetrics.density).toInt()

    /** The height of the status bar, with the camera cutout when there is one. */
    private fun topInset(): Int = try {
        wm.currentWindowMetrics.windowInsets
            .getInsetsIgnoringVisibility(WindowInsets.Type.statusBars() or WindowInsets.Type.displayCutout()).top
    } catch (_: Throwable) { dp(28) }

    fun show(text: String, bad: Boolean) {
        if (!Settings.canDrawOverlays(c)) return
        try {
            var v = view
            if (v == null) {
                v = TextView(c).apply {
                    textSize = 13f
                    setTextColor(c.getColor(R.color.badge_text))
                    typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
                    setPadding(dp(12), dp(6), dp(14), dp(6))
                    background = bg
                }
                bg.cornerRadius = dp(20).toFloat()
                val p = WindowManager.LayoutParams(
                    WindowManager.LayoutParams.WRAP_CONTENT, WindowManager.LayoutParams.WRAP_CONTENT,
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                        WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                    PixelFormat.TRANSLUCENT
                )
                // In the top corner, right under the status bar: the middle of a call screen holds
                // the photo and the name of the other person.
                p.gravity = Gravity.TOP or Gravity.END
                p.x = dp(12)
                p.y = topInset() + dp(6)
                p.alpha = 0.8f // above this Android blocks touches to the app underneath
                wm.addView(v, p)
                view = v
                params = p
            } else {
                // The phone was turned during the call: the status bar has another height there.
                val p = params
                val y = topInset() + dp(6)
                if (p != null && p.y != y) {
                    p.y = y
                    wm.updateViewLayout(v, p)
                }
            }
            bg.setColor(c.getColor(if (bad) R.color.alert else R.color.badge))
            val s = SpannableString("●  $text")
            s.setSpan(ForegroundColorSpan(c.getColor(if (bad) R.color.badge_text else R.color.badge_dot)), 0, 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            v.text = s
        } catch (_: Throwable) { }
    }

    fun hide() {
        val v = view ?: return
        view = null
        params = null
        try { wm.removeView(v) } catch (_: Throwable) { }
    }
}
