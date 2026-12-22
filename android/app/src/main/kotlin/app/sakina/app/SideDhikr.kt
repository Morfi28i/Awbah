package app.sakina.app

import android.app.AlarmManager
import android.app.KeyguardManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONObject
import java.util.Calendar

/**
 * T-11 — optional floating dhikr pill (AWBAH Liquid Glass), adapted under GPL-3.0 from the idea
 * in amirmhmdart/Sakina's SideDhikr.
 *
 * Light: no service. One inexact alarm wakes [SideDhikrReceiver]; it shows a small glass pill
 * over the current app for a few seconds, then arms the next alarm.
 *
 * Hardened against overlay abuse:
 * - off unless the user enabled it in AWBAH *and* granted "Display over other apps";
 * - never shown with the screen off or the device locked (no lock-screen overlay);
 * - FLAG_NOT_FOCUSABLE + FLAG_NOT_TOUCH_MODAL: it never takes keyboard focus and only
 *   its own small rectangle receives a tap (which dismisses it) — it cannot capture input
 *   meant for the app underneath; it is also semi-transparent and auto-dismisses;
 * - text comes only from the app's own pool, capped at 160 characters;
 * - the receiver is not exported; config is written only by MainActivity.
 */
object SideDhikr {
    private const val PREFS = "awbah_side_dhikr"
    const val ACTION = "app.awbah.SIDE_DHIKR"
    private const val MAX_CHARS = 160

    fun configure(ctx: Context, json: String) {
        val sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val old = cfg(ctx)
        val wasOn = old?.optBoolean("on", false) ?: false
        val prevEvery = old?.optLong("every", -1L) ?: -1L
        val next = try { JSONObject(json) } catch (_: Exception) { null }
        val nowOn = next?.optBoolean("on", false) ?: false
        val newEvery = next?.optLong("every", 3600L) ?: 3600L
        sp.edit().putString("cfg", json).commit()
        val pendingAt = sp.getLong("next_at", 0L)
        if (!nowOn) {
            arm(ctx, first = false)
        } else if (!wasOn || prevEvery != newEvery || pendingAt <= System.currentTimeMillis()) {
            arm(ctx, first = true)
        }
    }

    private fun cfg(ctx: Context): JSONObject? = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        .getString("cfg", null)?.let { try { JSONObject(it) } catch (_: Exception) { null } }

    fun canDraw(ctx: Context) = Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(ctx)

    fun arm(ctx: Context, first: Boolean = false) {
        val sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val am = ctx.getSystemService(AlarmManager::class.java)
        val pi = PendingIntent.getBroadcast(
            ctx, 7301, Intent(ctx, SideDhikrReceiver::class.java).setAction(ACTION),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        am.cancel(pi)
        val c = cfg(ctx)
        if (c == null || !c.optBoolean("on", false)) {
            sp.edit().remove("next_at").apply()
            return
        }
        val every = c.optLong("every", 3600).coerceIn(60L, 24L * 3600) * 1000 // T-39: user may pick 1 min+
        var at = System.currentTimeMillis() + if (first) minOf(every, 60_000L) else every
        val from = c.optInt("from", 6 * 60).coerceIn(0, 24 * 60 - 1)
        val to = c.optInt("to", 23 * 60).coerceIn(0, 24 * 60 - 1)
        val cal = Calendar.getInstance().apply { timeInMillis = at }
        val m = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
        val inside = if (from <= to) m in from until to else (m >= from || m < to)
        if (!inside) {
            cal.set(Calendar.HOUR_OF_DAY, from / 60); cal.set(Calendar.MINUTE, from % 60); cal.set(Calendar.SECOND, 0)
            if (cal.timeInMillis <= at) cal.add(Calendar.DAY_OF_YEAR, 1)
            at = cal.timeInMillis
        }
        sp.edit().putLong("next_at", at).apply()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()) {
            try {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            } catch (_: SecurityException) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            }
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    private fun next(ctx: Context, c: JSONObject): Pair<String, String?>? {
        val items = c.optJSONArray("items")
        val pool = c.optJSONArray("pool")
        val total = items?.length() ?: pool?.length() ?: 0
        if (total == 0) return null
        val sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val i = sp.getInt("i", 0) % total
        sp.edit().putInt("i", i + 1).apply()
        if (items != null) {
            val obj = items.optJSONObject(i)
            val t = obj?.optString("t").orEmpty().take(MAX_CHARS).ifBlank { return null }
            val s = obj?.optString("s").orEmpty().take(MAX_CHARS).ifBlank { null }
            return t to s
        }
        val t = pool?.optString(i).orEmpty().take(MAX_CHARS).ifBlank { return null }
        return t to null
    }

    /** [force]: the in-app «try now» (works before the switch is on). */
    fun show(ctx: Context, force: Boolean = false) {
        val c = cfg(ctx) ?: return
        val pm = ctx.getSystemService(PowerManager::class.java)
        val kg = ctx.getSystemService(KeyguardManager::class.java)
        // T-67: quiet while a Khushoo session runs (the «try now» still shows)
        if (!force && Khushoo.holdsReminders(ctx)) return
        if ((!force && !c.optBoolean("on", false)) || !pm.isInteractive || kg.isKeyguardLocked || !canDraw(ctx)) return
        val (text, sub) = next(ctx, c) ?: return
        // T-39: user look — every value clamped / allow-listed here too
        val left = c.optBoolean("left", false)
        val size = c.optDouble("size", 14.5).toFloat().coerceIn(12f, 22f)
        val lines = c.optInt("lines", 2).coerceIn(1, 4)
        val pos = c.optDouble("pos", 0.30).coerceIn(0.08, 0.80)
        val alpha = c.optDouble("alpha", 0.95).toFloat().coerceIn(0.6f, 1f)
        val secs = c.optInt("secs", 0)
        val font = c.optString("font", "ThmanyahSans")
        val wm = ctx.getSystemService(WindowManager::class.java)
        val dm = ctx.resources.displayMetrics
        val dp = { v: Float -> TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, dm) }
        // T-28 «نسمة ذكر»: a small capsule flush with the screen edge (rounded only on its inner
        // side) that slides out, shows the dhikr text only, and slides back. AWBAH's 8-point star leads it.
        val r = dp(22f)
        val capsule = LinearLayout(ctx).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            // T-50: the dhikr itself is Arabic, but the virtue line follows the app language,
            // so the capsule takes its direction from the text's first strong letter.
            layoutDirection = if (java.text.Bidi(text, java.text.Bidi.DIRECTION_DEFAULT_RIGHT_TO_LEFT).baseIsLeftToRight())
                View.LAYOUT_DIRECTION_LTR else View.LAYOUT_DIRECTION_RTL
            setPadding(dp(14f).toInt(), dp(9f).toInt(), dp(16f).toInt(), dp(9f).toInt())
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(0xFC0E1015.toInt(), 0xFE06070B.toInt(), 0xFF000000.toInt()),
            ).apply {
                cornerRadii = if (left) floatArrayOf(0f, 0f, r, r, r, r, 0f, 0f) else floatArrayOf(r, r, 0f, 0f, 0f, 0f, r, r)
                setStroke(dp(1f).toInt(), 0x80AEC0C0.toInt())
            }
            contentDescription = text
        }
        capsule.addView(Star(ctx, 0xFFAEC0C0.toInt()), LinearLayout.LayoutParams(dp(9f).toInt(), dp(9f).toInt()).apply {
            marginEnd = dp(10f).toInt()
        })
        val face = face(ctx, font)
        val body = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            addView(TextView(ctx).apply {
                this.text = text
                setTextColor(0xFFF2F5F5.toInt()) // Pearl
                setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
                typeface = face
                setLineSpacing(0f, 1.2f)
                textDirection = View.TEXT_DIRECTION_FIRST_STRONG
                maxLines = lines
                ellipsize = android.text.TextUtils.TruncateAt.END
                maxWidth = (dm.widthPixels * 0.62).toInt()
            })
            if (sub != null) {
                addView(TextView(ctx).apply {
                    this.text = sub
                    setTextColor(0xB8AEC0C0.toInt()) // muted sage-pearl subtitle
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, (size * 0.74f).coerceIn(10.5f, 14.5f))
                    typeface = face
                    setLineSpacing(0f, 1.15f)
                    textDirection = View.TEXT_DIRECTION_FIRST_STRONG
                    maxLines = 2
                    ellipsize = android.text.TextUtils.TruncateAt.END
                    maxWidth = (dm.widthPixels * 0.62).toInt()
                    setPadding(0, dp(3f).toInt(), 0, 0)
                })
            }
        }
        capsule.addView(body)
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or (if (left) Gravity.LEFT else Gravity.RIGHT)
            x = 0
            y = (dm.heightPixels * pos).toInt()
        }
        val main = Handler(Looper.getMainLooper())
        var gone = false
        val dismiss = Runnable {
            if (gone) return@Runnable
            gone = true
            capsule.animate().translationX((capsule.width.toFloat() + dp(12f)) * if (left) -1 else 1).alpha(0f).setDuration(320).withEndAction {
                try { wm.removeView(capsule) } catch (_: Exception) {}
            }.start()
        }
        capsule.setOnClickListener { dismiss.run() }
        try {
            capsule.alpha = 0f
            capsule.translationX = dp(180f) * if (left) -1 else 1
            wm.addView(capsule, lp)
            capsule.animate().translationX(0f).alpha(alpha).setDuration(420)
                .setInterpolator(android.view.animation.DecelerateInterpolator(2f)).start()
            main.postDelayed(dismiss, if (secs > 0) secs.coerceIn(3, 30) * 1000L else readMs(if (sub != null) "$text $sub" else text))
        } catch (_: Exception) {}
    }

    /** T-28: on-screen time fitted to each dhikr — a calm reading pace from the
     *  real letter count (tashkeel ignored) plus a pause per word, so a short
     *  «سبحان الله» leaves quickly and a long du'a stays long enough to finish. */
    internal fun readMs(text: String): Long {
        val letters = text.count { it.isLetter() && it.code !in 0x064B..0x065F && it.code != 0x0670 }
        val words = text.trim().split(Regex("\\s+")).size
        return (1800L + letters * 80L + words * 120L).coerceIn(3000L, 12000L)
    }

    /** T-39: the chosen font, loaded only from the app's own bundled assets (allow-list). */
    private val FONTS = mapOf(
        "Naskh" to "NotoNaskhArabic.ttf",
        "AmiriQuran" to "AmiriQuran-Regular.ttf",
        "Kitab" to "Kitab-Regular.ttf",
        "Qalam" to "ScheherazadeNew-Regular.ttf",
    )
    private fun face(ctx: Context, key: String): Typeface {
        FONTS[key]?.let { f ->
            try { return Typeface.createFromAsset(ctx.assets, "flutter_assets/assets/fonts/$f") } catch (_: Exception) {}
        }
        return try { ctx.resources.getFont(R.font.thmanyah_sans_regular) } catch (_: Exception) { Typeface.DEFAULT }
    }

    /** AWBAH's 8-point star (two squares, one turned 45°). */
    private class Star(ctx: Context, color: Int) : View(ctx) {
        private val p = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
        override fun onDraw(c: android.graphics.Canvas) {
            val cx = width / 2f; val cy = height / 2f; val s = width * 0.36f
            for (a in floatArrayOf(0f, 45f)) {
                c.save(); c.rotate(a, cx, cy); c.drawRect(cx - s, cy - s, cx + s, cy + s, p); c.restore()
            }
        }
    }
}

class SideDhikrReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        when (intent.action) {
            SideDhikr.ACTION -> { SideDhikr.show(ctx); SideDhikr.arm(ctx) }
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> SideDhikr.arm(ctx, first = true)
        }
    }
}
