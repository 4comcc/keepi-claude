package com.egyptweb.keepi

import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.TextView
import android.widget.Toast

/**
 * رسالة تأكيد واضحة أسفل الشاشة بعد الحفظ (فوق أي تطبيق).
 * تستخدم إذن «الظهور فوق التطبيقات» الممنوح للزر العائم؛ وإن لم يتوفر تعود إلى Toast.
 */
object KeepiNotice {
    private val main = Handler(Looper.getMainLooper())
    private var current: View? = null
    private var wm: WindowManager? = null
    private val hide = Runnable { remove() }

    fun show(ctx: Context, msg: String, ok: Boolean = true) {
        val app = ctx.applicationContext
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || !Settings.canDrawOverlays(app)) {
            Toast.makeText(app, msg, Toast.LENGTH_SHORT).show()
            return
        }
        main.post {
            try {
                remove()
                val w = app.getSystemService(Context.WINDOW_SERVICE) as WindowManager
                fun dp(v: Float) = TypedValue.applyDimension(
                    TypedValue.COMPLEX_UNIT_DIP, v, app.resources.displayMetrics).toInt()
                val tv = TextView(app).apply {
                    text = (if (ok) "✓  " else "!  ") + msg
                    setTextColor(Color.WHITE)
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
                    setPadding(dp(20f), dp(12f), dp(20f), dp(12f))
                    gravity = Gravity.CENTER
                    maxWidth = (app.resources.displayMetrics.widthPixels * 0.86).toInt()
                    background = GradientDrawable().apply {
                        cornerRadius = dp(24f).toFloat()
                        setColor(Color.parseColor(if (ok) "#1E6F5C" else "#9A2A22"))
                        setStroke(dp(1.5f), Color.parseColor("#FFB703"))
                    }
                    elevation = dp(6f).toFloat()
                    alpha = 0f
                }
                val lp = WindowManager.LayoutParams(
                    WindowManager.LayoutParams.WRAP_CONTENT,
                    WindowManager.LayoutParams.WRAP_CONTENT,
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                        WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                        WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                    PixelFormat.TRANSLUCENT
                ).apply {
                    gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
                    y = dp(96f)
                }
                w.addView(tv, lp)
                wm = w
                current = tv
                tv.animate().alpha(1f).setDuration(160).start()
                main.removeCallbacks(hide)
                main.postDelayed(hide, 2200)
            } catch (_: Exception) {
                Toast.makeText(app, msg, Toast.LENGTH_SHORT).show()
            }
        }
    }

    private fun remove() {
        val v = current ?: return
        current = null
        try { wm?.removeView(v) } catch (_: Exception) {}
    }
}
