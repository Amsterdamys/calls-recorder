package local.recorder.callrec

import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.provider.Settings
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.view.Gravity
import android.view.WindowManager
import android.widget.TextView

/** Small pill over the call screen that shows whether the call is really being recorded. */
class Badge(private val c: Context) {
    private val wm = c.getSystemService(WindowManager::class.java)
    private var view: TextView? = null
    private val bg = GradientDrawable()

    private fun dp(v: Int) = (v * c.resources.displayMetrics.density).toInt()

    fun show(text: String, bad: Boolean) {
        if (!Settings.canDrawOverlays(c)) return
        try {
            var v = view
            if (v == null) {
                v = TextView(c).apply {
                    textSize = 13f
                    setTextColor(Color.WHITE)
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
                p.gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
                p.y = dp(46)
                p.alpha = 0.8f // above this Android blocks touches to the app underneath
                wm.addView(v, p)
                view = v
            }
            bg.setColor(if (bad) 0xFFC62828.toInt() else 0xFF1C1B1F.toInt())
            val s = SpannableString("●  $text")
            s.setSpan(ForegroundColorSpan(if (bad) Color.WHITE else 0xFFFF5449.toInt()), 0, 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            v.text = s
        } catch (_: Throwable) { }
    }

    fun hide() {
        val v = view ?: return
        view = null
        try { wm.removeView(v) } catch (_: Throwable) { }
    }
}
