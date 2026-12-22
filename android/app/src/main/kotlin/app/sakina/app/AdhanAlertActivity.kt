package app.sakina.app

import android.animation.ValueAnimator
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.format.DateFormat
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.animation.LinearInterpolator
import android.widget.LinearLayout
import android.widget.TextView
import java.util.Date

/**
 * T-59: the adhan's own light pop-up (no Flutter engine, its own task). It appears over the lock
 * screen / home / any app while the adhan sounds and closes itself the moment the adhan ends or is
 * silenced, returning the phone to whatever was there before. Opening the whole app stays the
 * owner's choice (tapping the notification).
 */
class AdhanAlertActivity : Activity() {
    companion object {
        const val ACTION_CLOSE = "app.sakina.app.ADHAN_ALERT_CLOSE"
        private const val PEARL = 0xFFF2F5F5.toInt()
        private const val SAGE = 0xFF819595.toInt()
        private const val SAGE_LIGHT = 0xFFAEC0C0.toInt()
        private const val HAIRLINE = 0xFF696773.toInt()

        /** Tells an open pop-up to close (the adhan ended or was silenced). In-app only. */
        fun close(ctx: Context) {
            try { ctx.sendBroadcast(Intent(ACTION_CLOSE).setPackage(ctx.packageName)) } catch (_: Exception) {}
        }
    }

    private val main = Handler(Looper.getMainLooper())
    private var closeRx: BroadcastReceiver? = null
    private var breath: ValueAnimator? = null
    private var prayer = ""
    private var card = false

    /** Phone in use: the same screen as a floating card over what the owner was doing. */
    private fun cardOf(content: View): View {
        (content as LinearLayout).apply {
            setPadding(dp(22), dp(18), dp(22), dp(22))
            background = GradientDrawable().apply { cornerRadius = dp(30).toFloat(); setColor(0xF00E1015.toInt()); setStroke(dp(1), HAIRLINE) }
            elevation = dp(12).toFloat()
        }
        return android.widget.FrameLayout(this).apply {
            setBackgroundColor(0x66000000)
            setOnClickListener { done() } // tapping outside closes the card; the adhan keeps its notification
            addView(content, android.widget.FrameLayout.LayoutParams(android.widget.FrameLayout.LayoutParams.MATCH_PARENT, android.widget.FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.CENTER).apply { leftMargin = dp(18); rightMargin = dp(18) })
            content.setOnClickListener { }
        }
    }

    private val watch = object : Runnable {
        override fun run() {
            // backup for a missed close broadcast: the adhan is no longer sounding
            if (!AdhanService.playing) { done(); return }
            main.postDelayed(this, 3_000)
        }
    }

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        if (Build.VERSION.SDK_INT >= 27) { setShowWhenLocked(true); setTurnScreenOn(true) }
        else @Suppress("DEPRECATION") window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        window.statusBarColor = Color.BLACK
        window.navigationBarColor = Color.BLACK
        prayer = Adhan.safePrayer(intent.getStringExtra("prayer"), "")
        card = intent.getBooleanExtra("card", false)
        if (card) window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        setContentView(if (card) cardOf(build()) else build())
        val rx = object : BroadcastReceiver() { override fun onReceive(c: Context, i: Intent) = done() }
        try {
            val f = IntentFilter(ACTION_CLOSE)
            if (Build.VERSION.SDK_INT >= 33) registerReceiver(rx, f, RECEIVER_NOT_EXPORTED) else registerReceiver(rx, f)
            closeRx = rx
        } catch (_: Exception) {}
        // the service starts the sound a moment after it shows the notification
        main.postDelayed(watch, 6_000)
    }

    private fun build(): View {
        val rtl = NativeText.rtl(this)
        val en = !rtl
        val bold = face("ThmanyahSans-Bold.otf", R.font.thmanyah_sans_regular)
        val regular = face("ThmanyahSans-Regular.otf", R.font.thmanyah_sans_regular)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.BLACK)
            layoutDirection = if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
            setPadding(dp(28), dp(48), dp(28), dp(40))
        }
        val halo = Halo(this)
        val size = if (intent.getBooleanExtra("card", false)) 120 else 210
        root.addView(halo, LinearLayout.LayoutParams(dp(size), dp(size)))
        breath = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 3_600; repeatCount = ValueAnimator.INFINITE; repeatMode = ValueAnimator.REVERSE
            interpolator = LinearInterpolator()
            addUpdateListener { halo.phase = it.animatedValue as Float; halo.invalidate() }
        }
        root.addView(text("AWBAH", 12f, SAGE_LIGHT, bold).apply { letterSpacing = 0.35f }, wrap(top = 18))
        root.addView(text(NativeText.t(this, "now_$prayer", intent.getStringExtra("title").orEmpty().ifBlank { "الأذان" }), 30f, PEARL, bold), wrap(top = 10))
        root.addView(text(DateFormat.getTimeFormat(this).format(Date()), 18f, SAGE_LIGHT, regular), wrap(top = 6))
        intent.getStringExtra("body")?.takeIf { it.isNotBlank() }?.let {
            root.addView(text(it, 15f, 0xCCF2F5F5.toInt(), regular), wrap(top = 14))
        }
        val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER }
        row.addView(button(intent.getStringExtra("stop") ?: NativeText.t(this, "silence", "سكّت النداء"), false, bold) {
            sendBroadcast(Intent(this, AdhanReceiver::class.java).setAction(Adhan.ACTION_STOP))
            done()
        }, LinearLayout.LayoutParams(0, dp(54), 1f).apply { marginEnd = dp(6) })
        if (prayer.isNotEmpty()) row.addView(button(intent.getStringExtra("prayed") ?: NativeText.t(this, "prayed", "صلّيتها ✓"), true, bold) {
            sendBroadcast(Intent(this, AdhanReceiver::class.java).setAction(Adhan.ACTION_PRAYED).putExtra("prayer", prayer))
            done()
        }, LinearLayout.LayoutParams(0, dp(54), 1f).apply { marginStart = dp(6) })
        root.addView(row, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { topMargin = dp(36) })
        return root
    }

    private fun text(s: String, sp: Float, color: Int, tf: Typeface) = TextView(this).apply {
        text = s; setTextColor(color); typeface = tf; gravity = Gravity.CENTER
        setTextSize(TypedValue.COMPLEX_UNIT_SP, sp)
    }

    private fun button(label: String, filled: Boolean, tf: Typeface, onTap: () -> Unit) = TextView(this).apply {
        text = label; typeface = tf; gravity = Gravity.CENTER; setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        setTextColor(if (filled) Color.BLACK else PEARL)
        background = GradientDrawable().apply {
            cornerRadius = dp(27).toFloat()
            if (filled) setColor(SAGE_LIGHT) else { setColor(0x1AF2F5F5); setStroke(dp(1), HAIRLINE) }
        }
        isClickable = true; isFocusable = true
        setOnClickListener { onTap() }
    }

    private fun wrap(top: Int) = LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { topMargin = dp(top) }
    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
    private fun face(file: String, fallback: Int): Typeface =
        try { Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/$file") }
        catch (_: Exception) { try { resources.getFont(fallback) } catch (_: Exception) { Typeface.DEFAULT } }

    override fun onStart() { super.onStart(); breath?.start() }   // the glow breathes only while seen
    override fun onStop() { breath?.pause(); super.onStop() }

    private fun done() {
        main.removeCallbacks(watch)
        if (!isFinishing) finishAndRemoveTask()
    }

    override fun onDestroy() {
        main.removeCallbacks(watch)
        breath?.cancel()
        closeRx?.let { try { unregisterReceiver(it) } catch (_: Exception) {} }
        super.onDestroy()
    }

    /** Breathing sage halo with AWBAH's 8-point star. */
    private class Halo(ctx: Context) : View(ctx) {
        var phase = 0f
        private val glow = Paint(Paint.ANTI_ALIAS_FLAG)
        private val star = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; color = SAGE_LIGHT }
        private val core = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = PEARL }
        override fun onDraw(c: Canvas) {
            val cx = width / 2f; val cy = height / 2f; val r = width / 2f
            val reach = r * (0.78f + 0.22f * phase)
            glow.shader = RadialGradient(cx, cy, reach, intArrayOf(0x66AEC0C0, 0x22819595, 0x00000000), floatArrayOf(0f, 0.55f, 1f), Shader.TileMode.CLAMP)
            c.drawCircle(cx, cy, reach, glow)
            star.strokeWidth = r * 0.025f
            star.alpha = (150 + 105 * phase).toInt()
            val s = r * 0.42f
            for (a in floatArrayOf(0f, 45f)) { c.save(); c.rotate(a + phase * 10f, cx, cy); c.drawRect(cx - s, cy - s, cx + s, cy + s, star); c.restore() }
            c.drawCircle(cx, cy, r * 0.08f, core)
        }
    }
}
