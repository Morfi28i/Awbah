package app.sakina.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.os.Bundle
import android.os.SystemClock
import android.text.Layout
import android.text.StaticLayout
import android.text.TextDirectionHeuristics
import android.text.TextPaint
import android.text.TextUtils
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.Random
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Shared data, living AWBAH sky, iOS 26 Liquid Glass refraction, and geometric ornament helpers
 * for all 10 AWBAH home-screen widgets.
 *
 * Authentic AWBAH Dark Palette (from `lib/theme.dart` & `lib/widgets/living_bg.dart`):
 * - OLED Sky: `#000000` -> `#1F212B` -> `#363946` (Charcoal Slate)
 * - Smoky Slate hairlines & subtext: `#696773` / `#9C9AA6`
 * - Misty Sage-Teal & Ice accents: `#819595` / `#AEC0C0` / `#5C7070`
 * - Celestial Orb & Crisp Pearl foreground: `#E8EEEE` / `#F2F5F5`
 */
object SakinaWidgets {
    const val PREFS = "sakina_widget"
    const val ACTION_REFRESH = "app.sakina.app.WIDGET_REFRESH"
    const val ACTION_TASBIH = "app.sakina.app.WIDGET_TASBIH"
    const val ACTION_DHIKR_NEXT = "app.sakina.app.WIDGET_DHIKR_NEXT"
    const val ACTION_PRAYED_TOGGLE = "app.sakina.app.WIDGET_PRAYED_TOGGLE"

    // AWBAH Core Palette
    const val COL_BG = 0xFF000000.toInt()
    const val COL_SKY_MID = 0xFF1F212B.toInt()
    const val COL_PLUM = 0xFF363946.toInt()
    const val COL_SMOKY = 0xFF696773.toInt()
    const val COL_SAGE = 0xFF819595.toInt()
    const val COL_SAGE_SOFT = 0xFFAEC0C0.toInt()
    const val COL_SAGE_DEEP = 0xFF5C7070.toInt()
    const val COL_ORB = 0xFFE8EEEE.toInt()
    const val COL_PEARL = 0xFFF2F5F5.toInt()
    const val COL_TEXT2 = 0xD6E8EEEE.toInt()
    const val COL_TEXT3 = 0xFF9C9AA6.toInt()

    @Volatile private var widgetRegular: Typeface? = null
    @Volatile private var widgetMedium: Typeface? = null

    private data class StarMote(val fx: Float, val fy: Float, val r: Float, val parity: Int)

    private val skyStars: List<StarMote> = run {
        val rng = Random(1448L)
        List(28) { i ->
            StarMote(
                fx = 0.04f + rng.nextFloat() * 0.92f,
                fy = 0.05f + rng.nextFloat() * 0.82f,
                r = 0.85f + rng.nextFloat() * 1.45f,
                parity = i % 2,
            )
        }
    }

    data class PrayerEntry(val key: String, val name: String, val millis: Long, val timeStr: String)

    data class Snapshot(
        val upcoming: List<PrayerEntry>,
        val today: List<PrayerEntry>,
        val city: String,
        val nextAfterName: String,
        val nextAfterTime: String,
        val imsak: String,
        val duha: String,
        val lastThird: String,
        val streak: Int,
        val hijriDay: String,
        val hijriMonth: String,
        val hijriYear: String,
        val greg: String,
        val weekday: String,
        val ramadanDays: Int,
        val prayed: MutableMap<String, Boolean>,
        val tasbih: Int,
        val wirdTitle: String,
        val wirdSub: String,
        val wirdRoute: String,
        val dhikrIndex: Int,
        val dhikrCat: String,
        val dhikrText: String,
        val dhikrSource: String,
        val dhikrList: List<Triple<String, String, String>>,
    ) {
        fun next(now: Long): PrayerEntry? = upcoming.firstOrNull { it.millis > now }

        fun nextAfter(now: Long): Pair<String, String>? {
            val idx = upcoming.indexOfFirst { it.millis > now }
            if (idx >= 0 && idx + 1 < upcoming.size) {
                val e = upcoming[idx + 1]
                return e.name to e.timeStr
            }
            if (nextAfterName.isNotBlank()) return nextAfterName to nextAfterTime
            return null
        }
    }

    private fun parseEntries(arr: JSONArray?): List<PrayerEntry> {
        if (arr == null) return emptyList()
        val out = ArrayList<PrayerEntry>(arr.length())
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            out.add(PrayerEntry(o.optString("k", ""), o.optString("n", ""), o.optLong("t", 0L), o.optString("s", "")))
        }
        return out
    }

    private fun fmtMillis12h(millis: Long): String {
        if (millis <= 0L) return "--:--"
        val cal = Calendar.getInstance().apply { timeInMillis = millis }
        val h24 = cal.get(Calendar.HOUR_OF_DAY)
        val h12 = if (h24 % 12 == 0) 12 else h24 % 12
        val m = cal.get(Calendar.MINUTE).toString().padStart(2, '0')
        val ampm = if (h24 < 12) "ص" else "م"
        return "$h12:$m $ampm"
    }

    /** Converts ASCII digits 0-9 into Eastern Arabic-Indic digits ٠-٩ in natural LTR digit order (10 -> ١٠). */
    fun arDigits(text: String): String = buildString(text.length) {
        for (ch in text) {
            if (ch in '0'..'9') append(('٠'.code + (ch - '0')).toChar())
            else append(ch)
        }
    }

    fun arDigits(n: Int): String = arDigits(n.toString())
    fun arDigits(n: Long): String = arDigits(n.toString())

    /**
     * Computes exact pixel dimensions matching the launcher's allocated cell aspect ratio
     * (`OPTION_APPWIDGET_MIN_WIDTH` × `OPTION_APPWIDGET_MAX_HEIGHT` in portrait,
     * `OPTION_APPWIDGET_MAX_WIDTH` × `OPTION_APPWIDGET_MIN_HEIGHT` in landscape) while keeping
     * dual-frame `ViewFlipper` bitmaps well within Android's `RemoteViews` Binder memory budget.
     */
    fun cellPixels(
        ctx: Context,
        manager: AppWidgetManager,
        id: Int,
        defaultW: Int,
        defaultH: Int,
    ): Pair<Int, Int> {
        val dm = ctx.resources.displayMetrics
        val maxDualFramePixels = min(740_000.0, (dm.widthPixels.toDouble() * dm.heightPixels.toDouble()) * 0.42)
        val cappedArea = min(defaultW.toDouble() * defaultH.toDouble(), maxDualFramePixels)

        val opts = runCatching { manager.getAppWidgetOptions(id) }.getOrNull()
        val isLand = ctx.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        val dpW = if (isLand) {
            opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)?.takeIf { it > 0 }
                ?: opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        } else {
            opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        }
        val dpH = if (isLand) {
            opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)?.takeIf { it > 0 }
                ?: opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) ?: 0
        } else {
            opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)?.takeIf { it > 0 }
                ?: opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) ?: 0
        }
        val refW = if (dpW > 0) dpW.toDouble() else defaultW.toDouble()
        val refH = if (dpH > 0) dpH.toDouble() else defaultH.toDouble()
        val scale = sqrt(cappedArea / (refW * refH))
        val w = (refW * scale).toInt().coerceIn(260, 1200)
        val h = (refH * scale).toInt().coerceIn(100, 1200)
        return w to h
    }

    fun bindFlipperFrames(
        ctx: Context,
        layoutId: Int,
        w: Int,
        h: Int,
        drawFrame: (Canvas, Float) -> Unit,
    ): RemoteViews {
        val bmpA = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        drawFrame(Canvas(bmpA), 0f)
        val bmpB = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        drawFrame(Canvas(bmpB), 1f)
        return RemoteViews(ctx.packageName, layoutId).apply {
            setImageViewBitmap(R.id.w_img_a, bmpA)
            setImageViewBitmap(R.id.w_img_b, bmpB)
        }
    }

    fun load(ctx: Context): Snapshot {
        loadWidgetFonts(ctx)
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString("data", "{}") ?: "{}"
        val obj = try {
            if (raw.trim().startsWith("[")) JSONObject().put("upcoming", JSONArray(raw)) else JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
        val upcoming = parseEntries(obj.optJSONArray("upcoming"))
        val today = parseEntries(obj.optJSONArray("today"))
        val fajrMillis = today.firstOrNull { it.key == "fajr" }?.millis ?: 0L
        val sunriseMillis = today.firstOrNull { it.key == "sunrise" }?.millis ?: 0L
        val maghribMillis = today.firstOrNull { it.key == "maghrib" }?.millis ?: 0L
        val fallbackImsak = if (fajrMillis > 0L) fmtMillis12h(fajrMillis - 10 * 60_000L) else "--:--"
        val fallbackDuha = if (sunriseMillis > 0L) fmtMillis12h(sunriseMillis + 15 * 60_000L) else "--:--"
        val fallbackLastThird = if (maghribMillis > 0L && fajrMillis > 0L) {
            val nextFajrApprox = fajrMillis + 24 * 3_600_000L
            val nightLen = max(0L, nextFajrApprox - maghribMillis)
            fmtMillis12h(maghribMillis + (nightLen * 2L) / 3L)
        } else {
            "--:--"
        }

        val prayedMap = mutableMapOf<String, Boolean>()
        val pObj = obj.optJSONObject("prayed")
        for (k in listOf("fajr", "dhuhr", "asr", "maghrib", "isha")) {
            val localKey = "local_prayed_$k"
            prayedMap[k] = if (prefs.contains(localKey)) prefs.getBoolean(localKey, false) else (pObj?.optBoolean(k, false) ?: false)
        }
        val dhikrArr = obj.optJSONArray("dhikrList")
        val dhikrList = mutableListOf<Triple<String, String, String>>()
        if (dhikrArr != null) {
            for (i in 0 until dhikrArr.length()) {
                val d = dhikrArr.optJSONObject(i) ?: continue
                dhikrList.add(Triple(d.optString("c", "ذكر"), d.optString("t", ""), d.optString("s", "")))
            }
        }
        if (dhikrList.isEmpty()) {
            dhikrList.add(Triple("ذكر الوقت", "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ", "متفق عليه"))
        }
        val idx = prefs.getInt("dhikr_idx", 0).mod(dhikrList.size)
        val curD = dhikrList[idx]
        val tasbihBase = obj.optInt("tasbih", 0)
        val tasbihDelta = prefs.getInt("tasbih_delta", 0)
        return Snapshot(
            upcoming = upcoming,
            today = today,
            city = obj.optString("city", "").ifBlank { "القاهرة" },
            nextAfterName = obj.optString("nextAfterName", ""),
            nextAfterTime = obj.optString("nextAfterTime", ""),
            imsak = obj.optString("imsak", "").ifBlank { fallbackImsak },
            duha = obj.optString("duha", "").ifBlank { fallbackDuha },
            lastThird = obj.optString("lastThird", "").ifBlank { fallbackLastThird },
            streak = max(0, obj.optInt("streak", 0)),
            hijriDay = obj.optString("hijriDay", ""),
            hijriMonth = obj.optString("hijriMonth", ""),
            hijriYear = obj.optString("hijriYear", ""),
            greg = obj.optString("greg", ""),
            weekday = obj.optString("weekday", ""),
            ramadanDays = obj.optInt("ramadanDays", -1),
            prayed = prayedMap,
            tasbih = max(0, tasbihBase + tasbihDelta),
            wirdTitle = obj.optString("wirdTitle", "ابدأ من الفاتحة"),
            wirdSub = obj.optString("wirdSub", "المس لفتح المصحف"),
            wirdRoute = obj.optString("wirdRoute", "quran:1:1"),
            dhikrIndex = idx,
            dhikrCat = curD.first,
            dhikrText = curD.second,
            dhikrSource = curD.third,
            dhikrList = dhikrList,
        )
    }

    fun save(ctx: Context, json: String) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val ed = prefs.edit().putString("data", json).putInt("tasbih_delta", 0)
        for (k in listOf("fajr", "dhuhr", "asr", "maghrib", "isha")) ed.remove("local_prayed_$k")
        ed.apply()
        refreshAll(ctx)
    }

    fun openIntent(ctx: Context, route: String = "", reqCode: Int = 0): PendingIntent {
        val i = Intent(ctx, MainActivity::class.java).apply {
            if (route.isNotEmpty()) putExtra(Adhan.EXTRA_ROUTE, route)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        return PendingIntent.getActivity(ctx, reqCode, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

    fun formatLeft(ms: Long): String {
        val totalMin = max(0L, (ms + 59_999L) / 60_000L)
        val h = totalMin / 60
        val m = totalMin % 60
        return if (h > 0) arDigits("$h:${m.toString().padStart(2, '0')}") else "${arDigits(m)} د"
    }

    fun formatLeftClockAr(ms: Long): String {
        val totalSec = max(0L, ms / 1_000L)
        val h = totalSec / 3600L
        val m = (totalSec % 3600L) / 60L
        val s = totalSec % 60L
        return if (h > 0L) {
            arDigits("$h:${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}")
        } else {
            arDigits("${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}")
        }
    }

    fun formatLeftWords(ms: Long): String {
        val totalMin = max(0L, (ms + 59_999L) / 60_000L)
        val h = totalMin / 60
        val m = totalMin % 60
        val hWord = when (h) {
            0L -> ""
            1L -> "ساعة"
            2L -> "ساعتين"
            in 3L..10L -> "${arDigits(h)} ساعات"
            else -> "${arDigits(h)} ساعة"
        }
        val mWord = when (m) {
            0L -> ""
            1L -> "دقيقة"
            2L -> "دقيقتين"
            in 3L..10L -> "${arDigits(m)} دقائق"
            else -> "${arDigits(m)} دقيقة"
        }
        return when {
            h > 0 && m > 0 -> "بعد $hWord و$mWord"
            h > 0 -> "بعد $hWord"
            m > 0 -> "بعد $mWord"
            else -> "حان الأذان الآن"
        }
    }

    private fun loadWidgetFonts(ctx: Context) {
        if (widgetRegular != null && widgetMedium != null) return
        synchronized(this) {
            if (widgetRegular == null) {
                widgetRegular = runCatching {
                    Typeface.createFromAsset(ctx.assets, "fonts/ThmanyahSans-Regular.otf")
                }.getOrNull()
            }
            if (widgetMedium == null) {
                widgetMedium = runCatching {
                    Typeface.createFromAsset(ctx.assets, "fonts/ThmanyahSans-Medium.otf")
                }.getOrNull()
            }
        }
    }

    fun refreshAll(ctx: Context) {
        val m = AppWidgetManager.getInstance(ctx)
        fun upd(cls: Class<out AppWidgetProvider>, fn: (Context, AppWidgetManager, IntArray) -> Unit) {
            val ids = m.getAppWidgetIds(ComponentName(ctx, cls))
            if (ids.isNotEmpty()) fn(ctx, m, ids)
        }
        upd(SakinaWidget::class.java, SakinaWidget::render)
        upd(FivePrayersWidget::class.java, FivePrayersWidget::render)
        upd(SunPathWidget::class.java, SunPathWidget::render)
        upd(TodayWidget::class.java, TodayWidget::render)
        upd(HijriWidget::class.java, HijriWidget::render)
        upd(TransparentLineWidget::class.java, TransparentLineWidget::render)
        upd(DhikrWidget::class.java, DhikrWidget::render)
        upd(TasbihWidget::class.java, TasbihWidget::render)
        upd(WirdWidget::class.java, WirdWidget::render)
        upd(PrayedWidget::class.java, PrayedWidget::render)
    }

    /** Draws an ornate 8-pointed Rub el Hizb geometric star rosette matching AWBAH's signature corners. */
    fun drawRosette(c: Canvas, cx: Float, cy: Float, r: Float, color: Int, strokeW: Float = 1.6f, rotDeg: Float = 0f) {
        val save = c.save()
        if (rotDeg != 0f) c.rotate(rotDeg, cx, cy)
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = strokeW
            this.color = color
        }
        val d = r * 0.70710677f
        val sq1 = Path().apply {
            moveTo(cx - d, cy - d)
            lineTo(cx + d, cy - d)
            lineTo(cx + d, cy + d)
            lineTo(cx - d, cy + d)
            close()
        }
        val sq2 = Path().apply {
            moveTo(cx, cy - r)
            lineTo(cx + r, cy)
            lineTo(cx, cy + r)
            lineTo(cx - r, cy)
            close()
        }
        c.drawPath(sq1, p)
        c.drawPath(sq2, p)
        c.drawCircle(cx, cy, r * 0.22f, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color })
        c.restoreToCount(save)
    }

    /** Draws the slowly rotating 16-vertex celestial star mandala from `living_bg.dart`. */
    fun drawCelestialMandala(c: Canvas, cx: Float, cy: Float, r: Float, phase: Float, alphaColor: Int = 0x24AEC0C0) {
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = max(1f, r * 0.016f)
            color = alphaColor
        }
        val save = c.save()
        c.translate(cx, cy)
        c.rotate(phase * 11.25f)
        val side = r * 0.68f
        for (a in 0 until 4) {
            val s2 = c.save()
            c.rotate(a * 22.5f)
            c.drawRect(RectF(-side, -side, side, side), p)
            c.restoreToCount(s2)
        }
        c.drawCircle(0f, 0f, r * 0.96f, p)
        c.restoreToCount(save)
    }

    fun drawTwinklingStars(c: Canvas, w: Float, h: Float, phase: Float, minYFrac: Float = 0.0f, maxYFrac: Float = 0.78f) {
        val s = min(w, h) / 380f
        for ((idx, st) in skyStars.withIndex()) {
            if (st.fy < minYFrac || st.fy > maxYFrac) continue
            val active = (st.parity == 0 && phase < 0.5f) || (st.parity == 1 && phase >= 0.5f)
            val alpha = if (active) 0xBE else 0x38
            val rad = st.r * max(0.75f, s * 0.85f) * (if (active) 1.25f else 0.82f)
            val sx = st.fx * w
            val sy = st.fy * h
            val col = (alpha shl 24) or 0xE8EEEE
            c.drawCircle(sx, sy, rad, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = col })
            if (active && idx % 6 == 0) {
                val arm = rad * 2.8f
                val glint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = 0x77AEC0C0
                    strokeWidth = max(0.9f, rad * 0.45f)
                }
                c.drawLine(sx - arm, sy, sx + arm, sy, glint)
                c.drawLine(sx, sy - arm, sx, sy + arm, glint)
            }
        }
    }

    fun drawSanctuaryHills(c: Canvas, w: Float, h: Float) {
        val backHill = Path().apply {
            moveTo(0f, h * 0.86f)
            cubicTo(w * 0.28f, h * 0.74f, w * 0.62f, h * 0.90f, w, h * 0.78f)
            lineTo(w, h)
            lineTo(0f, h)
            close()
        }
        c.drawPath(backHill, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x5510131B })
        val frontHill = Path().apply {
            moveTo(0f, h * 0.92f)
            cubicTo(w * 0.35f, h * 0.84f, w * 0.72f, h * 0.96f, w, h * 0.87f)
            lineTo(w, h)
            lineTo(0f, h)
            close()
        }
        c.drawPath(frontHill, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x88080A0E.toInt() })
    }

    fun drawBreathingHalo(c: Canvas, cx: Float, cy: Float, baseR: Float, phase: Float, intensity: Float = 1f) {
        val r = baseR * (if (phase < 0.5f) 0.90f else 1.16f)
        val a0 = ((if (phase < 0.5f) 0x62 else 0x8A) * intensity).toInt().coerceIn(0, 255)
        val a1 = ((if (phase < 0.5f) 0x26 else 0x3E) * intensity).toInt().coerceIn(0, 255)
        c.drawCircle(cx, cy, r, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                cx, cy, max(8f, r),
                intArrayOf((a0 shl 24) or 0xAEC0C0, (a1 shl 24) or 0x819595, 0x00819595),
                floatArrayOf(0f, 0.52f, 1f),
                Shader.TileMode.CLAMP,
            )
        })
    }

    fun drawCornerRosettes(c: Canvas, w: Float, h: Float, inset: Float, radius: Float, phase: Float = 0f) {
        if (min(w, h) < 120f) return
        val sw = max(1.2f, radius * 0.13f)
        val col = if (phase < 0.5f) 0x96AEC0C0.toInt() else 0xBBE8EEEE.toInt()
        drawRosette(c, inset, inset, radius, col, sw)
        drawRosette(c, w - inset, inset, radius, col, sw)
        drawRosette(c, inset, h - inset, radius, col, sw)
        drawRosette(c, w - inset, h - inset, radius, col, sw)
    }

    /**
     * Draws an authentic AWBAH Living Sky + iOS 26 Liquid Glass surface (`RectF(1.5f, 1.5f, w - 1.5f, h - 1.5f)`)
     * with twinkling stars, breathing misty-sage halo, shifting specular sheen, prismatic crystal rim,
     * and 8-pointed corner rosettes.
     */
    fun drawLivingCard(
        c: Canvas,
        w: Float,
        h: Float,
        radius: Float = 52f,
        phase: Float = 0f,
        haloX: Float = w * 0.82f,
        haloY: Float = h * 0.24f,
        showHills: Boolean = false,
        translucentAlpha: Int = 0xFF,
    ) {
        val rect = RectF(1.5f, 1.5f, w - 1.5f, h - 1.5f)
        val card = Path().apply { addRoundRect(rect, radius, radius, Path.Direction.CW) }
        val save = c.save()
        c.clipPath(card)

        fun withAlpha(rgb: Int, a: Int): Int = ((a.coerceIn(0, 255)) shl 24) or (rgb and 0x00FFFFFF)
        val topA = (translucentAlpha * 0.96f).toInt()
        val midA = (translucentAlpha * 0.98f).toInt()
        val botA = translucentAlpha

        // 1. Living OLED Obsidian -> Charcoal Slate -> Misty Sage sky gradient
        c.drawRect(rect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, 0f, h,
                intArrayOf(
                    withAlpha(0x07090D, topA),
                    withAlpha(0x1F212B, midA),
                    withAlpha(0x363946, midA),
                    withAlpha(0x090B10, botA),
                ),
                floatArrayOf(0f, 0.36f, 0.76f, 1f),
                Shader.TileMode.CLAMP,
            )
        })

        // 2. Twinkling celestial stars
        drawTwinklingStars(c, w, h, phase)

        // 3. Ambient Sage-Teal & Smoky Slate refraction orbs
        val glowR = max(w, h) * 0.72f
        c.drawRect(rect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                haloX, haloY, glowR,
                intArrayOf(
                    if (phase < 0.5f) 0x60819595 else 0x7CAEC0C0,
                    0x2A819595,
                    0x00819595,
                ),
                floatArrayOf(0f, 0.48f, 1f),
                Shader.TileMode.CLAMP,
            )
        })
        c.drawRect(rect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.12f, h * 0.90f, glowR * 0.72f,
                intArrayOf(0x445C7070, 0x20363946, 0x00363946),
                floatArrayOf(0f, 0.52f, 1f),
                Shader.TileMode.CLAMP,
            )
        })

        if (showHills) drawSanctuaryHills(c, w, h)

        // 4. Shifting diagonal iOS 26 Liquid Glass specular sheen
        val shift = if (phase < 0.5f) 0f else w * 0.18f
        c.drawRect(rect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                shift, 0f, shift + w * 0.68f, h * 0.46f,
                intArrayOf(0x2EFFFFFF, 0x0EFFFFFF, 0x00FFFFFF),
                floatArrayOf(0f, 0.46f, 1f),
                Shader.TileMode.CLAMP,
            )
        })

        c.restoreToCount(save)
        drawLiquidRimAndRosettes(c, w, h, radius, phase)
    }

    /** Draws AWBAH's `LiquidRimPainter` prismatic specular border + inner crystal lip + 8-point corner rosettes. */
    fun drawLiquidRimAndRosettes(
        c: Canvas,
        w: Float,
        h: Float,
        radius: Float,
        phase: Float = 0f,
        rosettes: Boolean = true,
    ) {
        val rect = RectF(1.5f, 1.5f, w - 1.5f, h - 1.5f)
        val innerInset = max(6f, min(w, h) * 0.014f)
        val innerRect = RectF(innerInset, innerInset, w - innerInset, h - innerInset)
        val innerR = max(8f, radius - innerInset + 1.5f)
        c.drawRoundRect(innerRect, innerR, innerR, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 1.15f
            shader = LinearGradient(
                0f, 0f, w, h,
                intArrayOf(0x5CE8EEEE, 0x26AEC0C0, 0x14696773, 0x38819595),
                floatArrayOf(0f, 0.35f, 0.72f, 1f),
                Shader.TileMode.CLAMP,
            )
        })
        c.drawRoundRect(rect, radius, radius, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 2.6f
            shader = LinearGradient(
                if (phase < 0.5f) 0f else w * 0.14f,
                0f,
                w,
                h,
                intArrayOf(
                    if (phase < 0.5f) 0xCCFFFFFF.toInt() else 0xE0F2F5F5.toInt(),
                    0xCCAEC0C0.toInt(),
                    0x88696773.toInt(),
                    0xBB819595.toInt(),
                ),
                floatArrayOf(0f, 0.34f, 0.68f, 1f),
                Shader.TileMode.CLAMP,
            )
        })
        if (rosettes) {
            val rosR = (min(w, h) * 0.026f).coerceIn(7f, 15f)
            val rosInset = (radius * 0.54f).coerceAtLeast(rosR + 9f)
            drawCornerRosettes(c, w, h, rosInset, rosR, phase)
        }
    }

    /** Draws an inner frosted iOS 26 Liquid Glass pill/capsule matching `Glass` in `lib/theme.dart`. */
    fun drawGlassPill(c: Canvas, rect: RectF, radius: Float, active: Boolean = false, phase: Float = 0f) {
        c.drawRoundRect(rect, radius, radius, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                rect.left, rect.top, rect.right, rect.bottom,
                if (active) {
                    if (phase < 0.5f) 0x6E5C7070 else 0x84819595.toInt()
                } else {
                    0x52363946
                },
                if (active) 0x4E363946 else 0x381F212B,
                Shader.TileMode.CLAMP,
            )
        })
        c.drawRoundRect(rect, radius, radius, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = if (active) 1.9f else 1.4f
            shader = LinearGradient(
                rect.left, rect.top, rect.right, rect.bottom,
                if (active) 0xDDE8EEEE.toInt() else 0x99AEC0C0.toInt(),
                if (active) 0xAA819595.toInt() else 0x55696773,
                Shader.TileMode.CLAMP,
            )
        })
    }

    fun tp(size: Float, color: Int, align: Paint.Align = Paint.Align.RIGHT, bold: Boolean = false): TextPaint =
        TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = size
            this.color = color
            textAlign = align
            typeface = if (bold) {
                widgetMedium ?: Typeface.create("sans-serif-medium", Typeface.NORMAL)
            } else {
                widgetRegular ?: Typeface.create("sans-serif", Typeface.NORMAL)
            }
        }
}

/** 1. الصلاة الجاية: next prayer, adhan time, live 1s chronometer, next-after footer & 2-phase living sky. */
class SakinaWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == SakinaWidgets.ACTION_REFRESH) SakinaWidgets.refreshAll(context)
    }

    companion object {
        const val ACTION_REFRESH = SakinaWidgets.ACTION_REFRESH
        fun save(context: Context, json: String) = SakinaWidgets.save(context, json)
        fun refreshAll(context: Context) = SakinaWidgets.refreshAll(context)

        fun render(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(context)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val nextAfter = snap.nextAfter(now)
            val name = next?.name ?: "أوبة"
            val time = if (next != null) "الأذان ${SakinaWidgets.arDigits(next.timeStr)}" else "افتح التطبيق لضبط المواقيت"
            val afterLine = if (nextAfter != null && nextAfter.first.isNotBlank()) {
                "الصلاة التالية: ${nextAfter.first}  ·  ${SakinaWidgets.arDigits(nextAfter.second)}"
            } else {
                "${SakinaWidgets.arDigits(snap.hijriDay)} ${snap.hijriMonth}".trim()
            }
            val target = next?.millis ?: 0L
            val open = SakinaWidgets.openIntent(context, reqCode = 10)

            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(context, manager, id, 560, 350)
                val s = min(w / 560f, h / 350f)
                val v = SakinaWidgets.bindFlipperFrames(context, R.layout.sakina_widget, w, h) { c, phase ->
                    val wf = w.toFloat(); val hf = h.toFloat()
                    SakinaWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, wf * 0.78f, hf * 0.44f, showHills = true)
                    SakinaWidgets.drawCelestialMandala(c, wf * 0.78f, hf * 0.46f, 88f * s, phase, 0x22AEC0C0)
                    SakinaWidgets.drawBreathingHalo(c, wf * 0.78f, hf * 0.46f, 96f * s, phase, 0.85f)
                }
                v.setTextViewText(R.id.w_city, snap.city)
                v.setTextViewText(R.id.w_name, name)
                v.setTextViewText(R.id.w_time, time)
                v.setTextViewText(R.id.w_after, afterLine)
                if (target > 0) {
                    v.setChronometer(R.id.w_count, SystemClock.elapsedRealtime() + (target - now), null, true)
                    v.setChronometerCountDown(R.id.w_count, true)
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
            if (target > 0) {
                val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                val pi = PendingIntent.getBroadcast(context, 7, Intent(context, SakinaWidget::class.java).setAction(ACTION_REFRESH), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                am.set(AlarmManager.RTC, target + 1500, pi)
            }
        }
    }
}

/** 2. الخمس صلوات: horizontal Liquid Glass strip of the 5 obligatory prayers with breathing active halo. */
class FivePrayersWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val five = snap.today.filter { it.key != "sunrise" }.ifEmpty {
                listOf("fajr" to "الفجر", "dhuhr" to "الظهر", "asr" to "العصر", "maghrib" to "المغرب", "isha" to "العشاء")
                    .map { SakinaWidgets.PrayerEntry(it.first, it.second, 0L, "--:--") }
            }
            val open = SakinaWidgets.openIntent(ctx, reqCode = 11)
            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 780, 210)
                val sx = w / 780f; val sy = h / 210f; val s = min(sx, sy)
                val nextIdx = five.indexOfFirst { next != null && (it.key == next.key || it.name == next.name) }.coerceAtLeast(1)
                val padX = 20f * sx
                val colW = (w - padX * 2f) / 5f
                val activeCx = w - padX - colW * (nextIdx + 0.5f)

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, w.toFloat(), h.toFloat(), 44f * s, phase, activeCx, h * 0.52f)
                    for (i in 0 until min(5, five.size)) {
                        val p = five[i]
                        val cx = w - padX - colW * (i + 0.5f)
                        val isNext = next != null && (p.key == next.key || p.name == next.name)
                        val isDone = snap.prayed[p.key] == true
                        if (isNext) {
                            SakinaWidgets.drawBreathingHalo(c, cx, h * 0.52f, colW * 0.56f, phase, 0.95f)
                            val hl = RectF(cx - colW * 0.46f, 16f * sy, cx + colW * 0.46f, h - 16f * sy)
                            SakinaWidgets.drawGlassPill(c, hl, 28f * s, active = true, phase = phase)
                        } else if (i > 0) {
                            val divX = cx + colW * 0.5f
                            c.drawLine(divX, 34f * sy, divX, h - 34f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                color = 0x38696773; strokeWidth = 1.2f * s
                            })
                        }
                        c.drawText(
                            p.name,
                            cx,
                            68f * sy,
                            SakinaWidgets.tp(24f * s, if (isNext) SakinaWidgets.COL_ORB else SakinaWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, isNext),
                        )
                        val cleanTime = SakinaWidgets.arDigits(p.timeStr.replace(" ص", "").replace(" م", ""))
                        c.drawText(
                            cleanTime,
                            cx,
                            126f * sy,
                            SakinaWidgets.tp(36f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, isNext),
                        )
                        when {
                            isNext && next != null -> {
                                c.drawText(
                                    "بعد ${SakinaWidgets.formatLeft(next.millis - now)}",
                                    cx,
                                    168f * sy,
                                    SakinaWidgets.tp(19f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true),
                                )
                            }
                            isDone -> {
                                c.drawText("✓ تمّت", cx, 168f * sy, SakinaWidgets.tp(18f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.CENTER))
                            }
                        }
                    }
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 3. رحلة الشمس: AWBAH living sky arc with sanctuary hills, celestial mandala orb & prayer points. */
class SunPathWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val open = SakinaWidgets.openIntent(ctx, reqCode = 12)
            val pts = listOf("الفجر" to 0.06f, "الظهر" to 0.44f, "العصر" to 0.64f, "المغرب" to 0.82f, "العشاء" to 0.94f)

            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 780, 380)
                val sx = w / 780f; val sy = h / 380f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val marginX = 86f * sx
                val horY = hf * 0.66f
                val activeFrac = pts.firstOrNull { next != null && it.first == next.name }?.second ?: 0.44f
                val orbX = wf - marginX - activeFrac * (wf - marginX * 2f)
                val orbY = horY + 26f * sy - sin(activeFrac * Math.PI).toFloat() * 168f * sy

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, orbX, orbY, showHills = true)
                    SakinaWidgets.drawCelestialMandala(c, orbX, orbY, 64f * s, phase, 0x2CAEC0C0)
                    SakinaWidgets.drawBreathingHalo(c, orbX, orbY, 68f * s, phase, 1.0f)

                    // Header eyebrow
                    c.drawText("رحلة السماء", wf - 38f * sx, 50f * sy, SakinaWidgets.tp(24f * s, SakinaWidgets.COL_ORB, Paint.Align.RIGHT, true))
                    c.drawText(snap.city, 38f * sx, 50f * sy, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.LEFT))

                    // Horizon line
                    c.drawLine(34f * sx, horY, wf - 34f * sx, horY, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = 0x55819595; strokeWidth = 1.6f * s
                    })

                    // Celestial arc dots
                    for (i in 0..32) {
                        val frac = i / 32f
                        val x = wf - marginX - frac * (wf - marginX * 2f)
                        val y = horY + 26f * sy - sin(frac * Math.PI).toFloat() * 168f * sy
                        val passed = frac <= activeFrac
                        c.drawCircle(x, y, (if (passed) 3.2f else 2.3f) * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            color = if (passed) 0xCCAEC0C0.toInt() else 0x55696773
                        })
                    }

                    for ((label, frac) in pts) {
                        val x = wf - marginX - frac * (wf - marginX * 2f)
                        val y = horY + 26f * sy - sin(frac * Math.PI).toFloat() * 168f * sy
                        val isNext = next != null && next.name == label
                        if (isNext) {
                            val rOuter = (if (phase < 0.5f) 17f else 22f) * s
                            c.drawCircle(x, y, rOuter, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x48AEC0C0 })
                            c.drawCircle(x, y, 10.5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = SakinaWidgets.COL_PEARL })
                        } else {
                            c.drawCircle(x, y, 5.5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xCCAEC0C0.toInt() })
                        }
                        c.drawText(
                            label,
                            x,
                            y - 18f * sy,
                            SakinaWidgets.tp(21f * s, if (isNext) SakinaWidgets.COL_PEARL else SakinaWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, isNext),
                        )
                    }

                    // Bottom Liquid Glass info bar
                    val title = if (next != null) SakinaWidgets.formatLeftWords(next.millis - now) else "أوبة · مواقيت مدينتك"
                    c.drawText(title, wf - 38f * sx, hf - 34f * sy, SakinaWidgets.tp(26f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                    if (next != null) {
                        val pillTxt = "${next.name}  ·  ${SakinaWidgets.arDigits(next.timeStr)}"
                        val pPaint = SakinaWidgets.tp(22f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true)
                        val pw = pPaint.measureText(pillTxt) + 42f * sx
                        val pill = RectF(36f * sx, hf - 70f * sy, 36f * sx + pw, hf - 22f * sy)
                        SakinaWidgets.drawGlassPill(c, pill, 24f * s, active = true, phase = phase)
                        c.drawText(pillTxt, pill.centerX(), pill.centerY() + 8f * sy, pPaint)
                    }
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/**
 * 4. اليوم (Today 4×4): flagship zero-gap AWBAH Bento dashboard with 2-phase living sky,
 * ornate corner rosettes, city & Ramadan Liquid Glass capsules, split Liquid Glass hero
 * (next prayer + countdown + next-after + imsak/duha/last-third + streak), contiguous 2×3
 * six-times timetable, dual companion strip (daily wird + dhikr/tasbih), and 5-segment completion bar.
 */
class TodayWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        private fun drawSunIcon(c: Canvas, cx: Float, cy: Float, r: Float, color: Int) {
            val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                this.color = color
                style = Paint.Style.STROKE
                strokeWidth = max(1.6f, r * 0.22f)
                strokeCap = Paint.Cap.ROUND
            }
            c.drawCircle(cx, cy, r * 0.50f, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color })
            for (i in 0 until 8) {
                val a = i * (Math.PI / 4.0)
                val x1 = cx + (cos(a) * r * 0.76f).toFloat()
                val y1 = cy + (sin(a) * r * 0.76f).toFloat()
                val x2 = cx + (cos(a) * r * 1.14f).toFloat()
                val y2 = cy + (sin(a) * r * 1.14f).toFloat()
                c.drawLine(x1, y1, x2, y2, p)
            }
        }

        private fun drawCheckBadge(c: Canvas, cx: Float, cy: Float, r: Float, color: Int) {
            c.drawCircle(cx, cy, r, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = 0x445C7070 })
            c.drawCircle(cx, cy, r, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = max(1.5f, r * 0.16f)
                this.color = color
            })
            val path = Path().apply {
                moveTo(cx - r * 0.42f, cy + r * 0.02f)
                lineTo(cx - r * 0.10f, cy + r * 0.36f)
                lineTo(cx + r * 0.46f, cy - r * 0.32f)
            }
            c.drawPath(path, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = max(2.0f, r * 0.22f)
                strokeCap = Paint.Cap.ROUND
                strokeJoin = Paint.Join.ROUND
                this.color = color
            })
        }

        private fun drawCrescent(c: Canvas, cx: Float, cy: Float, r: Float, color: Int) {
            val moon = Path().apply { addCircle(cx, cy, r, Path.Direction.CW) }
            val cut = Path().apply { addCircle(cx + r * 0.42f, cy - r * 0.18f, r * 0.84f, Path.Direction.CW) }
            moon.op(cut, Path.Op.DIFFERENCE)
            c.drawPath(moon, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color })
        }

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val nextAfter = snap.nextAfter(now)
            val open = SakinaWidgets.openIntent(ctx, reqCode = 13)

            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 1200, 1200)
                val sx = w / 1200f
                val sy = h / 1200f
                val s = min(sx, sy)
                val wf = w.toFloat()
                val hf = h.toFloat()
                val radius = 62f * s

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    val cardRect = RectF(1.5f, 1.5f, wf - 1.5f, hf - 1.5f)
                    val cardClip = Path().apply { addRoundRect(cardRect, radius, radius, Path.Direction.CW) }
                    val rootSave = c.save()
                    c.clipPath(cardClip)

                    // Base AWBAH OLED Obsidian -> Charcoal Slate living sky
                    c.drawRect(cardRect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(
                            0f, 0f, 0f, hf,
                            intArrayOf(0xFF05070B.toInt(), 0xFF1F212B.toInt(), 0xFF282B36.toInt(), 0xFF080A0F.toInt()),
                            floatArrayOf(0f, 0.28f, 0.65f, 1f),
                            Shader.TileMode.CLAMP,
                        )
                    })
                    SakinaWidgets.drawTwinklingStars(c, wf, hf, phase, minYFrac = 0.14f, maxYFrac = 0.40f)

                    val hairline = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = 0x55819595
                        strokeWidth = max(1.2f, 1.5f * s)
                    }
                    val softHairline = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = 0x44696773
                        strokeWidth = max(1.0f, 1.2f * s)
                    }

                    // ──────────────────────────────────────────────────────────
                    // BAND 1: Top Header Strip (0 .. 148)
                    // ──────────────────────────────────────────────────────────
                    val yHeaderBot = 148f * sy
                    c.drawRect(RectF(0f, 0f, wf, yHeaderBot), Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(0f, 0f, 0f, yHeaderBot, 0x24FFFFFF, 0x05363946, Shader.TileMode.CLAMP)
                    })

                    val titlePaint = SakinaWidgets.tp(42f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true)
                    val titleX = wf - 58f * sx
                    c.drawText("اليوم", titleX, 64f * sy, titlePaint)
                    val titleW = titlePaint.measureText("اليوم")

                    // City Liquid Glass capsule
                    val cityLabel = snap.city.ifBlank { "القاهرة" }
                    val cityPaint = SakinaWidgets.tp(23f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val cityPadW = cityPaint.measureText(cityLabel) + 58f * sx
                    val cityRight = titleX - titleW - 20f * sx
                    val cityRect = RectF(cityRight - cityPadW, 24f * sy, cityRight, 74f * sy)
                    SakinaWidgets.drawGlassPill(c, cityRect, 25f * s, active = false, phase = phase)
                    c.drawCircle(cityRight - 20f * sx, cityRect.centerY(), 4.8f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = SakinaWidgets.COL_SAGE_SOFT })
                    c.drawText(cityLabel, cityRect.centerX() - 8f * sx, 57f * sy, cityPaint)

                    // Hijri + Gregorian full dates
                    val hijriParts = listOf(
                        SakinaWidgets.arDigits(snap.hijriDay),
                        snap.hijriMonth,
                        if (snap.hijriYear.isNotBlank()) "${SakinaWidgets.arDigits(snap.hijriYear)} هـ" else "",
                    ).filter { it.isNotBlank() }.joinToString(" ")
                    val gregParts = listOf(
                        snap.weekday,
                        SakinaWidgets.arDigits(snap.greg),
                    ).filter { it.isNotBlank() }.joinToString(" ")
                    val dateLine = listOf(hijriParts, gregParts).filter { it.isNotBlank() }.joinToString("  ·  ")
                    if (dateLine.isNotEmpty()) {
                        c.drawText(dateLine, titleX, 118f * sy, SakinaWidgets.tp(25f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    }

                    // Ramadan countdown Liquid Glass pill on top-left
                    val ramadanLabel = when {
                        snap.ramadanDays == 0 -> "رمضان مبارك"
                        snap.ramadanDays > 0 -> "رمضان بعد ${SakinaWidgets.arDigits(snap.ramadanDays)} يوم"
                        else -> "التقويم الهجري"
                    }
                    val ramPaint = SakinaWidgets.tp(22f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val ramW = ramPaint.measureText(ramadanLabel) + 74f * sx
                    val ramRect = RectF(58f * sx, 26f * sy, 58f * sx + ramW, 78f * sy)
                    SakinaWidgets.drawGlassPill(c, ramRect, 26f * s, active = true, phase = phase)
                    drawCrescent(c, ramRect.left + 26f * sx, ramRect.centerY(), 10f * s, SakinaWidgets.COL_PEARL)
                    c.drawText(ramadanLabel, ramRect.centerX() + 11f * sx, 60f * sy, ramPaint)

                    c.drawLine(0f, yHeaderBot, wf, yHeaderBot, hairline)

                    // ──────────────────────────────────────────────────────────
                    // BAND 2: Hero Split Liquid Glass Card (148 .. 438)
                    // ──────────────────────────────────────────────────────────
                    val yHeroTop = yHeaderBot
                    val yHeroSub = 338f * sy
                    val yHeroBot = 438f * sy
                    val splitX = wf * 0.47f
                    val heroRect = RectF(0f, yHeroTop, wf, yHeroBot)

                    c.drawRect(heroRect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(
                            0f, yHeroTop, wf, yHeroBot,
                            intArrayOf(0x66363946, 0x58435B5B, 0x725C7070),
                            floatArrayOf(0f, 0.50f, 1f),
                            Shader.TileMode.CLAMP,
                        )
                    })
                    SakinaWidgets.drawCelestialMandala(c, wf * 0.80f, yHeroTop + 98f * sy, 108f * s, phase, 0x22AEC0C0)
                    SakinaWidgets.drawBreathingHalo(c, wf * 0.80f, yHeroTop + 98f * sy, 145f * s, phase, 0.95f)

                    val sheenShift = if (phase < 0.5f) 0f else wf * 0.16f
                    c.drawRect(heroRect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(sheenShift, yHeroTop, sheenShift + wf * 0.55f, yHeroTop + 120f * sy, 0x24FFFFFF, 0x00FFFFFF, Shader.TileMode.CLAMP)
                    })

                    // Right Pane: Next Prayer + Adhan Capsule + 3-column Imsak / Duha / Last Third
                    c.drawCircle(wf - 34f * sx, yHeroTop + 38f * sy, (if (phase < 0.5f) 5f else 6.8f) * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = SakinaWidgets.COL_ORB })
                    c.drawText("الصلاة القادمة", wf - 52f * sx, yHeroTop + 46f * sy, SakinaWidgets.tp(24f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT, true))
                    val nextName = next?.name ?: "أوبة"
                    c.drawText(nextName, wf - 44f * sx, yHeroTop + 138f * sy, SakinaWidgets.tp(76f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))

                    val adhanStr = if (next != null) "الأذان ${SakinaWidgets.arDigits(next.timeStr)}" else "افتح التطبيق"
                    val adhanPaint = SakinaWidgets.tp(24f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true)
                    val adhanW = adhanPaint.measureText(adhanStr) + 46f * sx
                    val adhanRect = RectF(splitX + 26f * sx, yHeroTop + 82f * sy, splitX + 26f * sx + adhanW, yHeroTop + 140f * sy)
                    SakinaWidgets.drawGlassPill(c, adhanRect, 29f * s, active = true, phase = phase)
                    c.drawText(adhanStr, adhanRect.centerX(), adhanRect.centerY() + 9f * sy, adhanPaint)

                    val sunnahItems = listOf(
                        "الإمساك" to SakinaWidgets.arDigits(snap.imsak),
                        "الضحى" to SakinaWidgets.arDigits(snap.duha),
                        "ثلث الليل الأخير" to SakinaWidgets.arDigits(snap.lastThird),
                    )
                    val sunColW = (wf - splitX) / 3f
                    for ((idx, item) in sunnahItems.withIndex()) {
                        val colRight = wf - idx * sunColW
                        val colCx = colRight - sunColW * 0.5f
                        if (idx > 0) c.drawLine(colRight, yHeroSub, colRight, yHeroBot, softHairline)
                        c.drawText(item.first, colCx, yHeroSub + 36f * sy, SakinaWidgets.tp(19.5f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.CENTER))
                        c.drawText(item.second, colCx, yHeroSub + 78f * sy, SakinaWidgets.tp(25f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true))
                    }

                    // Left Pane: Live Countdown + Streak Badge + Next-After Prayer
                    c.drawText("المتبقي على الأذان", splitX - 32f * sx, yHeroTop + 46f * sy, SakinaWidgets.tp(23f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))

                    val streakLabel = if (snap.streak > 0) "مواظبة ${SakinaWidgets.arDigits(snap.streak)} يوم" else "مواظبة اليوم"
                    val streakPaint = SakinaWidgets.tp(20f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val streakW = streakPaint.measureText(streakLabel) + 52f * sx
                    val streakRect = RectF(32f * sx, yHeroTop + 16f * sy, 32f * sx + streakW, yHeroTop + 62f * sy)
                    SakinaWidgets.drawGlassPill(c, streakRect, 23f * s, active = false, phase = phase)
                    c.drawCircle(streakRect.left + 20f * sx, streakRect.centerY(), 4.8f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = SakinaWidgets.COL_ORB })
                    c.drawText(streakLabel, streakRect.centerX() + 8f * sx, streakRect.centerY() + 7f * sy, streakPaint)

                    if (next != null) {
                        val leftMs = max(0L, next.millis - now)
                        c.drawText(
                            SakinaWidgets.formatLeftClockAr(leftMs),
                            splitX - 32f * sx,
                            yHeroTop + 122f * sy,
                            SakinaWidgets.tp(58f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true),
                        )
                        c.drawText(
                            SakinaWidgets.formatLeftWords(leftMs),
                            splitX - 32f * sx,
                            yHeroTop + 166f * sy,
                            SakinaWidgets.tp(23f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT),
                        )
                    } else {
                        c.drawText(
                            "افتح أوبة لضبط المواقيت",
                            splitX - 32f * sx,
                            yHeroTop + 130f * sy,
                            SakinaWidgets.tp(28f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true),
                        )
                    }

                    val afterName = nextAfter?.first?.ifBlank { "العصر" } ?: "العصر"
                    val afterTime = SakinaWidgets.arDigits(nextAfter?.second?.ifBlank { "--:--" } ?: "--:--")
                    c.drawText("الصلاة التالية", splitX - 32f * sx, yHeroSub + 36f * sy, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_TEXT3, Paint.Align.RIGHT))
                    c.drawText(afterName, splitX - 32f * sx, yHeroSub + 80f * sy, SakinaWidgets.tp(32f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                    c.drawText(afterTime, 38f * sx, yHeroSub + 68f * sy, SakinaWidgets.tp(30f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.LEFT, true))

                    c.drawLine(0f, yHeroSub, wf, yHeroSub, softHairline)
                    c.drawLine(splitX, yHeroTop, splitX, yHeroBot, hairline)
                    c.drawLine(0f, yHeroBot, wf, yHeroBot, hairline)

                    // ──────────────────────────────────────────────────────────
                    // BAND 3: Contiguous 2×3 Six-Prayers Timetable (438 .. 866)
                    // ──────────────────────────────────────────────────────────
                    val yGridHdrBot = 492f * sy
                    val yGridBot = 866f * sy
                    c.drawRect(RectF(0f, yHeroBot, wf, yGridHdrBot), Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x38181B24 })
                    c.drawText("مواقيت اليوم", wf - 44f * sx, yHeroBot + 37f * sy, SakinaWidgets.tp(26f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                    c.drawText("٦ مواقيت  ·  \u2066٢ × ٣\u2069", 44f * sx, yHeroBot + 37f * sy, SakinaWidgets.tp(22f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.LEFT))
                    c.drawLine(0f, yGridHdrBot, wf, yGridHdrBot, softHairline)

                    val defaultSix = listOf(
                        SakinaWidgets.PrayerEntry("fajr", "الفجر", 0L, "--:--"),
                        SakinaWidgets.PrayerEntry("sunrise", "الشروق", 0L, "--:--"),
                        SakinaWidgets.PrayerEntry("dhuhr", "الظهر", 0L, "--:--"),
                        SakinaWidgets.PrayerEntry("asr", "العصر", 0L, "--:--"),
                        SakinaWidgets.PrayerEntry("maghrib", "المغرب", 0L, "--:--"),
                        SakinaWidgets.PrayerEntry("isha", "العشاء", 0L, "--:--"),
                    )
                    val rows = snap.today.ifEmpty { defaultSix }
                    val cellW = wf / 2f
                    val cellH = (yGridBot - yGridHdrBot) / 3f

                    for ((index, p) in rows.take(6).withIndex()) {
                        val isSunrise = p.key == "sunrise" || p.name == "الشروق"
                        val isNext = !isSunrise && next != null && (p.key == next.key || p.name == next.name)
                        val isPrayed = !isSunrise && snap.prayed[p.key] == true
                        val col = index % 2
                        val row = index / 2
                        val cxLeft = wf - cellW - col * cellW
                        val cyTop = yGridHdrBot + row * cellH
                        val cellRect = RectF(cxLeft, cyTop, cxLeft + cellW, cyTop + cellH)

                        if (isNext) {
                            c.drawRect(cellRect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                shader = LinearGradient(
                                    cellRect.left, cellRect.top, cellRect.right, cellRect.bottom,
                                    if (phase < 0.5f) 0x72435B5B else 0x865C7070.toInt(),
                                    0x92819595.toInt(),
                                    Shader.TileMode.CLAMP,
                                )
                            })
                            SakinaWidgets.drawBreathingHalo(c, cellRect.centerX(), cellRect.centerY(), cellW * 0.42f, phase, 0.55f)
                            c.drawRect(
                                RectF(cellRect.left + 1.5f, cellRect.top + 1.5f, cellRect.right - 1.5f, cellRect.bottom - 1.5f),
                                Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                    style = Paint.Style.STROKE; strokeWidth = 2.2f * s; color = 0xCCE8EEEE.toInt()
                                },
                            )
                        } else {
                            val fill = when {
                                isPrayed -> 0x42334849
                                isSunrise -> 0x342B303D
                                row % 2 == 0 -> 0x2A232733
                                else -> 0x382B303E
                            }
                            c.drawRect(cellRect, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = fill })
                        }

                        c.drawText(
                            p.name,
                            cellRect.right - 38f * sx,
                            cyTop + 52f * sy,
                            SakinaWidgets.tp(34f * s, if (isNext) SakinaWidgets.COL_PEARL else SakinaWidgets.COL_ORB, Paint.Align.RIGHT, true),
                        )

                        val badgeY = cyTop + 94f * sy
                        val iconX = cellRect.right - 48f * sx
                        val labelX = cellRect.right - 70f * sx
                        when {
                            isSunrise -> {
                                drawSunIcon(c, iconX, badgeY - 9f * sy, 10f * s, SakinaWidgets.COL_ORB)
                                c.drawText("وقت الشروق", labelX, badgeY, SakinaWidgets.tp(21f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                            }
                            isNext -> {
                                val br = (if (phase < 0.5f) 10f else 13.5f) * s
                                c.drawCircle(iconX, badgeY - 9f * sy, br, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x55E8EEEE })
                                c.drawCircle(iconX, badgeY - 9f * sy, 5.8f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = SakinaWidgets.COL_PEARL })
                                c.drawText("القادمة", labelX, badgeY, SakinaWidgets.tp(22f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                            }
                            isPrayed -> {
                                drawCheckBadge(c, iconX, badgeY - 9f * sy, 10.5f * s, SakinaWidgets.COL_ORB)
                                c.drawText("تمّت", labelX, badgeY, SakinaWidgets.tp(22f * s, SakinaWidgets.COL_ORB, Paint.Align.RIGHT, true))
                            }
                            p.millis > 0L && p.millis < now -> {
                                c.drawCircle(iconX, badgeY - 9f * sy, 4.8f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x88696773.toInt() })
                                c.drawText("مضت", labelX, badgeY, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_TEXT3, Paint.Align.RIGHT))
                            }
                            else -> {
                                c.drawCircle(iconX, badgeY - 9f * sy, 4.8f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x99819595.toInt() })
                                c.drawText("قادمة اليوم", labelX, badgeY, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                            }
                        }

                        c.drawText(
                            SakinaWidgets.arDigits(p.timeStr),
                            cellRect.left + 38f * sx,
                            cyTop + 76f * sy,
                            SakinaWidgets.tp((if (isNext) 40f else 36f) * s, if (isNext) SakinaWidgets.COL_PEARL else SakinaWidgets.COL_ORB, Paint.Align.LEFT, isNext),
                        )
                    }

                    c.drawLine(wf * 0.5f, yGridHdrBot, wf * 0.5f, yGridBot, hairline)
                    c.drawLine(0f, yGridHdrBot + cellH, wf, yGridHdrBot + cellH, hairline)
                    c.drawLine(0f, yGridHdrBot + cellH * 2f, wf, yGridHdrBot + cellH * 2f, hairline)
                    c.drawLine(0f, yGridBot, wf, yGridBot, hairline)

                    // ──────────────────────────────────────────────────────────
                    // BAND 4: Contiguous Dual Companion Strip (866 .. 1054)
                    // ──────────────────────────────────────────────────────────
                    val yCompBot = 1054f * sy
                    val midX = wf * 0.5f

                    // Right Tile: وِردك اليومي
                    val wirdRect = RectF(midX, yGridBot, wf, yCompBot)
                    c.drawRect(wirdRect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(midX, yGridBot, wf, yCompBot, 0x48363946, 0x2E1F212B, Shader.TileMode.CLAMP)
                    })
                    SakinaWidgets.drawBreathingHalo(c, midX + 46f * sx, yGridBot + 40f * sy, 34f * s, phase, 0.7f)
                    SakinaWidgets.drawRosette(c, midX + 46f * sx, yGridBot + 40f * sy, 14f * s, SakinaWidgets.COL_ORB, 1.6f * s, rotDeg = phase * 22.5f)
                    c.drawText("وِردك اليومي", wf - 40f * sx, yGridBot + 44f * sy, SakinaWidgets.tp(22f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT, true))
                    val wirdTitlePaint = SakinaWidgets.tp(34f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true)
                    val wirdTitleFit = TextUtils.ellipsize(snap.wirdTitle, wirdTitlePaint, cellW - 84f * sx, TextUtils.TruncateAt.END).toString()
                    c.drawText(wirdTitleFit, wf - 40f * sx, yGridBot + 104f * sy, wirdTitlePaint)
                    val wirdSubPaint = SakinaWidgets.tp(22f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT)
                    val wirdSubFit = TextUtils.ellipsize(SakinaWidgets.arDigits(snap.wirdSub), wirdSubPaint, cellW - 84f * sx, TextUtils.TruncateAt.END).toString()
                    c.drawText(wirdSubFit, wf - 40f * sx, yGridBot + 154f * sy, wirdSubPaint)

                    // Left Tile: ذكر وتسبيح اليوم
                    val dhikrRect = RectF(0f, yGridBot, midX, yCompBot)
                    c.drawRect(dhikrRect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(0f, yGridBot, midX, yCompBot, 0x44334749, 0x2A1D252B, Shader.TileMode.CLAMP)
                    })
                    c.drawText("ذكر وتسبيح اليوم", midX - 28f * sx, yGridBot + 44f * sy, SakinaWidgets.tp(20.5f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT, true))

                    val tasbihStr = "السبحة: ${SakinaWidgets.arDigits(snap.tasbih)}"
                    val tasbihPaint = SakinaWidgets.tp(18.5f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true)
                    val tasbihW = tasbihPaint.measureText(tasbihStr) + 32f * sx
                    val tasbihRect = RectF(26f * sx, yGridBot + 16f * sy, 26f * sx + tasbihW, yGridBot + 54f * sy)
                    SakinaWidgets.drawGlassPill(c, tasbihRect, 19f * s, active = true, phase = phase)
                    c.drawText(tasbihStr, tasbihRect.centerX(), tasbihRect.centerY() + 6.5f * sy, tasbihPaint)

                    // StaticLayout positions lines inside [0 .. slW], so Paint.Align MUST be LEFT
                    val dhikrPaint = SakinaWidgets.tp(24f * s, SakinaWidgets.COL_PEARL, Paint.Align.LEFT)
                    val slW = (midX - 64f * sx).toInt().coerceAtLeast(120)
                    val sl = StaticLayout.Builder.obtain(snap.dhikrText, 0, snap.dhikrText.length, dhikrPaint, slW)
                        .setAlignment(Layout.Alignment.ALIGN_NORMAL)
                        .setTextDirection(TextDirectionHeuristics.RTL)
                        .setMaxLines(2)
                        .setEllipsize(TextUtils.TruncateAt.END)
                        .setIncludePad(false)
                        .build()
                    val dhikrSave = c.save()
                    c.translate(32f * sx, yGridBot + 72f * sy)
                    sl.draw(c)
                    c.restoreToCount(dhikrSave)

                    c.drawLine(midX, yGridBot, midX, yCompBot, hairline)
                    c.drawLine(0f, yCompBot, wf, yCompBot, hairline)

                    // ──────────────────────────────────────────────────────────
                    // BAND 5: Bottom 5-Segment Contiguous Completion Bar (1054 .. 1200)
                    // ──────────────────────────────────────────────────────────
                    c.drawRect(RectF(0f, yCompBot, wf, hf), Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x4211141C })
                    val oblig = listOf(
                        "fajr" to "الفجر",
                        "dhuhr" to "الظهر",
                        "asr" to "العصر",
                        "maghrib" to "المغرب",
                        "isha" to "العشاء",
                    )
                    val completed = oblig.count { snap.prayed[it.first] == true }
                    c.drawText(
                        "إنجاز الفرائض  ${SakinaWidgets.arDigits(completed)} / ٥",
                        wf - 58f * sx,
                        yCompBot + 40f * sy,
                        SakinaWidgets.tp(25f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true),
                    )
                    c.drawText(
                        "${SakinaWidgets.arDigits(completed * 20)}٪ مكتمل اليوم",
                        58f * sx,
                        yCompBot + 40f * sy,
                        SakinaWidgets.tp(22f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.LEFT),
                    )

                    val barRect = RectF(58f * sx, yCompBot + 56f * sy, wf - 58f * sx, hf - 22f * sy)
                    val barRadius = 20f * s
                    val barClip = Path().apply { addRoundRect(barRect, barRadius, barRadius, Path.Direction.CW) }
                    val barSave = c.save()
                    c.clipPath(barClip)
                    val segW = barRect.width() / 5f
                    for ((i, pair) in oblig.withIndex()) {
                        val (key, label) = pair
                        val done = snap.prayed[key] == true
                        val segRight = barRect.right - i * segW
                        val segLeft = segRight - segW
                        val segRect = RectF(segLeft, barRect.top, segRight, barRect.bottom)
                        if (done) {
                            c.drawRect(segRect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                shader = LinearGradient(
                                    segLeft, segRect.top, segRight, segRect.bottom,
                                    if (phase < 0.5f) 0xB04F6666.toInt() else 0xC45C7070.toInt(),
                                    0xCC819595.toInt(),
                                    Shader.TileMode.CLAMP,
                                )
                            })
                            drawCheckBadge(c, segRight - 34f * sx, segRect.centerY(), 10f * s, SakinaWidgets.COL_PEARL)
                            c.drawText(label, segLeft + (segW - 28f * sx) * 0.5f, segRect.centerY() + 8f * sy, SakinaWidgets.tp(22.5f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true))
                        } else {
                            c.drawRect(segRect, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x52262A36 })
                            c.drawCircle(segRight - 34f * sx, segRect.centerY(), 7.5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                style = Paint.Style.STROKE; strokeWidth = 1.8f * s; color = 0x88819595.toInt()
                            })
                            c.drawText(label, segLeft + (segW - 28f * sx) * 0.5f, segRect.centerY() + 8f * sy, SakinaWidgets.tp(21.5f * s, SakinaWidgets.COL_TEXT3, Paint.Align.CENTER))
                        }
                        if (i > 0) {
                            c.drawLine(segRight, barRect.top, segRight, barRect.bottom, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                color = 0x880B0E14.toInt(); strokeWidth = 2f * s
                            })
                        }
                    }
                    c.restoreToCount(barSave)
                    c.drawRoundRect(barRect, barRadius, barRadius, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        style = Paint.Style.STROKE; strokeWidth = 1.6f * s; color = 0x99AEC0C0.toInt()
                    })

                    c.restoreToCount(rootSave)
                    SakinaWidgets.drawLiquidRimAndRosettes(c, wf, hf, radius, phase)
                }

                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 5. التقويم الهجري: living sky with pearl crescent, celestial mandala & Ramadan progress bar. */
class HijriWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        private fun drawCrescent(c: Canvas, cx: Float, cy: Float, r: Float, color: Int) {
            val moon = Path().apply { addCircle(cx, cy, r, Path.Direction.CW) }
            val cut = Path().apply { addCircle(cx + r * 0.44f, cy - r * 0.22f, r * 0.84f, Path.Direction.CW) }
            moon.op(cut, Path.Op.DIFFERENCE)
            c.drawPath(moon, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color })
        }

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val open = SakinaWidgets.openIntent(ctx, reqCode = 14)
            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 420, 420)
                val sx = w / 420f; val sy = h / 420f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 56f * s, phase, wf * 0.50f, hf * 0.40f, showHills = true)
                    SakinaWidgets.drawCelestialMandala(c, wf * 0.50f, 168f * sy, 86f * s, phase, 0x26AEC0C0)
                    SakinaWidgets.drawBreathingHalo(c, wf * 0.50f, 168f * sy, 92f * s, phase, 0.9f)

                    // Luminous Pearl Crescent on upper-left
                    SakinaWidgets.drawBreathingHalo(c, 84f * sx, 92f * sy, 36f * s, phase, 0.85f)
                    drawCrescent(c, 84f * sx, 92f * sy, 22f * s, SakinaWidgets.COL_ORB)

                    // Weekday Liquid Glass pill on upper-right
                    val wd = snap.weekday.ifEmpty { "اليوم" }
                    val wdPaint = SakinaWidgets.tp(21f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val wdW = wdPaint.measureText(wd) + 46f * sx
                    val wdRect = RectF(wf - 36f * sx - wdW, 30f * sy, wf - 36f * sx, 76f * sy)
                    SakinaWidgets.drawGlassPill(c, wdRect, 23f * s, active = false, phase = phase)
                    c.drawText(wd, wdRect.centerX(), wdRect.centerY() + 8f * sy, wdPaint)

                    val hDay = if (snap.hijriDay.isEmpty()) "--" else SakinaWidgets.arDigits(snap.hijriDay)
                    c.drawText(hDay, wf * 0.5f, 196f * sy, SakinaWidgets.tp(102f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true))
                    c.drawText(snap.hijriMonth.ifEmpty { "التقويم الهجري" }, wf * 0.5f, 254f * sy, SakinaWidgets.tp(31f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))

                    val sub = listOf(
                        if (snap.hijriYear.isNotBlank()) "${SakinaWidgets.arDigits(snap.hijriYear)} هـ" else "",
                        SakinaWidgets.arDigits(snap.greg),
                    ).filter { it.isNotEmpty() }.joinToString("  ·  ")
                    if (sub.isNotEmpty()) {
                        c.drawText(sub, wf * 0.5f, 294f * sy, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_TEXT3, Paint.Align.CENTER))
                    }

                    if (snap.ramadanDays >= 0) {
                        val rTxt = if (snap.ramadanDays == 0) "رمضان مبارك" else "${SakinaWidgets.arDigits(snap.ramadanDays)} يوماً على رمضان"
                        c.drawText("رمضان", wf - 42f * sx, 348f * sy, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_ORB, Paint.Align.RIGHT, true))
                        c.drawText(rTxt, 42f * sx, 348f * sy, SakinaWidgets.tp(19f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.LEFT))
                        val bar = RectF(42f * sx, 364f * sy, wf - 42f * sx, 378f * sy)
                        c.drawRoundRect(bar, 7f * s, 7f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x55363946 })
                        val prog = (1f - (snap.ramadanDays.coerceIn(0, 355) / 355f)).coerceIn(0.14f, 1f)
                        val fill = RectF(bar.right - bar.width() * prog, bar.top, bar.right, bar.bottom)
                        c.drawRoundRect(fill, 7f * s, 7f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            shader = LinearGradient(fill.left, 0f, fill.right, 0f, SakinaWidgets.COL_SAGE, SakinaWidgets.COL_ORB, Shader.TileMode.CLAMP)
                        })
                    }
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 6. سطر شفاف: crystal translucent iOS 26 Liquid Glass strip with breathing sage-ice beacon. */
class TransparentLineWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val open = SakinaWidgets.openIntent(ctx, reqCode = 15)
            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 780, 175)
                val sx = w / 780f; val sy = h / 175f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 42f * s, phase, wf * 0.84f, hf * 0.50f, translucentAlpha = 0xC8)
                    SakinaWidgets.drawBreathingHalo(c, wf - 32f * sx, hf * 0.50f, 54f * s, phase, 0.8f)

                    c.drawRoundRect(
                        RectF(wf - 12f * sx, 26f * sy, wf - 6f * sx, hf - 26f * sy),
                        3f * s, 3f * s,
                        Paint(Paint.ANTI_ALIAS_FLAG).apply { color = if (phase < 0.5f) SakinaWidgets.COL_SAGE_SOFT else SakinaWidgets.COL_ORB },
                    )
                    val title = if (next != null) "${next.name} بعد ${SakinaWidgets.formatLeft(next.millis - now)}" else "أوبة"
                    c.drawText(title, wf - 36f * sx, 78f * sy, SakinaWidgets.tp(34f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))

                    val sub = listOf(
                        snap.city,
                        snap.weekday,
                        "${SakinaWidgets.arDigits(snap.hijriDay)} ${snap.hijriMonth}".trim(),
                    ).filter { it.isNotEmpty() }.joinToString("  ·  ")
                    if (sub.isNotEmpty()) {
                        c.drawText(sub, wf - 36f * sx, 128f * sy, SakinaWidgets.tp(22f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    }
                    if (next != null) {
                        c.drawText(
                            SakinaWidgets.arDigits(next.timeStr),
                            42f * sx,
                            108f * sy,
                            SakinaWidgets.tp(48f * s, SakinaWidgets.COL_PEARL, Paint.Align.LEFT, true),
                        )
                    }
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 7. ذكر الوقت: time-appropriate dhikr card with living mandala, indicator dots & tap-to-cycle. */
class DhikrWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == SakinaWidgets.ACTION_DHIKR_NEXT) {
            val prefs = context.getSharedPreferences(SakinaWidgets.PREFS, Context.MODE_PRIVATE)
            prefs.edit().putInt("dhikr_idx", prefs.getInt("dhikr_idx", 0) + 1).apply()
            SakinaWidgets.refreshAll(context)
        }
    }

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val nextPi = PendingIntent.getBroadcast(ctx, 16, Intent(ctx, DhikrWidget::class.java).setAction(SakinaWidgets.ACTION_DHIKR_NEXT), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 780, 350)
                val sx = w / 780f; val sy = h / 350f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, wf * 0.85f, hf * 0.25f)
                    SakinaWidgets.drawCelestialMandala(c, 92f * sx, hf * 0.52f, 88f * s, phase, 0x1CAEC0C0)

                    val catPaint = SakinaWidgets.tp(22f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val catW = catPaint.measureText(snap.dhikrCat) + 48f * sx
                    val catRect = RectF(wf - 38f * sx - catW, 26f * sy, wf - 38f * sx, 74f * sy)
                    SakinaWidgets.drawGlassPill(c, catRect, 24f * s, active = true, phase = phase)
                    c.drawText(snap.dhikrCat, catRect.centerX(), 58f * sy, catPaint)

                    val counterTxt = "الذكر ${SakinaWidgets.arDigits(snap.dhikrIndex + 1)} من ${SakinaWidgets.arDigits(snap.dhikrList.size)}"
                    c.drawText(counterTxt, 42f * sx, 58f * sy, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.LEFT))

                    // StaticLayout positions lines inside [0 .. slW], so Paint.Align MUST be LEFT
                    val textPaint = SakinaWidgets.tp(33f * s, SakinaWidgets.COL_PEARL, Paint.Align.LEFT)
                    val slW = (wf - 84f * sx).toInt().coerceAtLeast(140)
                    val sl = StaticLayout.Builder.obtain(snap.dhikrText, 0, snap.dhikrText.length, textPaint, slW)
                        .setAlignment(Layout.Alignment.ALIGN_NORMAL)
                        .setTextDirection(TextDirectionHeuristics.RTL)
                        .setMaxLines(3)
                        .setEllipsize(TextUtils.TruncateAt.END)
                        .build()
                    val tSave = c.save()
                    c.translate(42f * sx, 102f * sy)
                    sl.draw(c)
                    c.restoreToCount(tSave)

                    c.drawLine(38f * sx, hf - 68f * sy, wf - 38f * sx, hf - 68f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = 0x44696773; strokeWidth = 1.2f * s
                    })
                    if (snap.dhikrSource.isNotEmpty()) {
                        c.drawText(snap.dhikrSource, wf - 42f * sx, hf - 30f * sy, SakinaWidgets.tp(21f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    }
                    c.drawText("المس للذكر التالي", 42f * sx, hf - 30f * sy, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_ORB, Paint.Align.LEFT))
                }
                v.setOnClickPendingIntent(R.id.w_root, nextPi)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 8. السبحة: interactive 33-bead tasbih counter with breathing active bead & round pill. */
class TasbihWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == SakinaWidgets.ACTION_TASBIH) {
            val prefs = context.getSharedPreferences(SakinaWidgets.PREFS, Context.MODE_PRIVATE)
            prefs.edit().putInt("tasbih_delta", prefs.getInt("tasbih_delta", 0) + 1).apply()
            Adhan.inbox(context, "tasbih", "1")
            SakinaWidgets.refreshAll(context)
        }
    }

    companion object {
        private val phrases = listOf("سُبْحَانَ اللَّهِ", "الْحَمْدُ لِلَّهِ", "اللَّهُ أَكْبَرُ")
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val count = snap.tasbih
            val inRound = count % 33
            val roundNum = (count / 33) % phrases.size + 1
            val phrase = phrases[(count / 33) % phrases.size]
            val tap = PendingIntent.getBroadcast(ctx, 17, Intent(ctx, TasbihWidget::class.java).setAction(SakinaWidgets.ACTION_TASBIH), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 420, 420)
                val sx = w / 420f; val sy = h / 420f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val cx = wf * 0.5f; val cy = hf * 0.46f; val r = 136f * s

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 56f * s, phase, cx, cy)
                    SakinaWidgets.drawCelestialMandala(c, cx, cy, 86f * s, phase, 0x20AEC0C0)
                    SakinaWidgets.drawBreathingHalo(c, cx, cy, 94f * s, phase, 0.85f)

                    for (i in 0 until 33) {
                        val ang = -Math.PI / 2 + i * (2 * Math.PI / 33)
                        val bx = cx + (r * cos(ang)).toFloat()
                        val by = cy + (r * sin(ang)).toFloat()
                        val isCurrent = i == inRound
                        val lit = i < inRound
                        if (isCurrent) {
                            val haloR = (if (phase < 0.5f) 13f else 17f) * s
                            c.drawCircle(bx, by, haloR, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x55E8EEEE })
                            c.drawCircle(bx, by, 8.2f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = SakinaWidgets.COL_PEARL })
                        } else {
                            c.drawCircle(bx, by, (if (lit) 6.5f else 4.6f) * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                color = if (lit) SakinaWidgets.COL_SAGE_SOFT else 0x36F2F5F5
                            })
                        }
                    }

                    c.drawText(SakinaWidgets.arDigits(count), cx, cy + 12f * s, SakinaWidgets.tp(82f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true))
                    c.drawText(phrase, cx, cy + 62f * s, SakinaWidgets.tp(25f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.CENTER))

                    val roundTxt = "الدورة ${SakinaWidgets.arDigits(roundNum)} من ٣"
                    val rPaint = SakinaWidgets.tp(19f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val rw = rPaint.measureText(roundTxt) + 46f * sx
                    val rPill = RectF(cx - rw * 0.5f, hf - 66f * sy, cx + rw * 0.5f, hf - 24f * sy)
                    SakinaWidgets.drawGlassPill(c, rPill, 21f * s, active = false, phase = phase)
                    c.drawText(roundTxt, rPill.centerX(), rPill.centerY() + 7f * sy, rPaint)
                }
                v.setOnClickPendingIntent(R.id.w_root, tap)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 9. وِردك: shows current Qur'an / khatma stop with breathing 8-point Mushaf medallion. */
class WirdWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val open = SakinaWidgets.openIntent(ctx, route = snap.wirdRoute, reqCode = 18)
            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 780, 340)
                val sx = w / 780f; val sy = h / 340f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, 96f * sx, hf * 0.48f, showHills = true)

                    // Breathing 8-point Mushaf medallion on the left
                    val medX = 96f * sx; val medY = hf * 0.46f
                    SakinaWidgets.drawBreathingHalo(c, medX, medY, 72f * s, phase, 0.95f)
                    SakinaWidgets.drawRosette(c, medX, medY, 36f * s, SakinaWidgets.COL_ORB, 2.2f * s, rotDeg = phase * 22.5f)
                    SakinaWidgets.drawRosette(c, medX, medY, 20f * s, SakinaWidgets.COL_SAGE_SOFT, 1.4f * s, rotDeg = -phase * 22.5f)

                    val pillTxt = "وِردك اليومي"
                    val pillPaint = SakinaWidgets.tp(22f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val pw = pillPaint.measureText(pillTxt) + 46f * sx
                    val pill = RectF(wf - 38f * sx - pw, 26f * sy, wf - 38f * sx, 74f * sy)
                    SakinaWidgets.drawGlassPill(c, pill, 24f * s, active = true, phase = phase)
                    c.drawText(pillTxt, pill.centerX(), 58f * sy, pillPaint)

                    c.drawText("تابع من حيث وصلت", wf - 40f * sx, 112f * sy, SakinaWidgets.tp(21f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    c.drawText(snap.wirdTitle, wf - 40f * sx, 174f * sy, SakinaWidgets.tp(46f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                    c.drawText(SakinaWidgets.arDigits(snap.wirdSub), wf - 40f * sx, 226f * sy, SakinaWidgets.tp(24f * s, SakinaWidgets.COL_ORB, Paint.Align.RIGHT))

                    c.drawLine(38f * sx, hf - 62f * sy, wf - 38f * sx, hf - 62f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = 0x44696773; strokeWidth = 1.2f * s
                    })
                    c.drawText("المس لفتح المصحف مباشرة", wf - 40f * sx, hf - 26f * sy, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 10. صلّيت؟: 5 interactive prayer circles over a 2-phase living AWBAH Liquid Glass surface. */
class PrayedWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == SakinaWidgets.ACTION_PRAYED_TOGGLE) {
            val p = intent.getStringExtra("prayer") ?: return
            val snap = SakinaWidgets.load(context)
            val nextVal = !(snap.prayed[p] ?: false)
            context.getSharedPreferences(SakinaWidgets.PREFS, Context.MODE_PRIVATE).edit().putBoolean("local_prayed_$p", nextVal).apply()
            Adhan.inbox(context, "prayed_set", "$p:${if (nextVal) 1 else 0}")
            SakinaWidgets.refreshAll(context)
        }
    }

    companion object {
        private val mapping = listOf(
            Triple("fajr", R.id.wp_fajr, R.id.wp_fajr_dot),
            Triple("dhuhr", R.id.wp_dhuhr, R.id.wp_dhuhr_dot),
            Triple("asr", R.id.wp_asr, R.id.wp_asr_dot),
            Triple("maghrib", R.id.wp_maghrib, R.id.wp_maghrib_dot),
            Triple("isha", R.id.wp_isha, R.id.wp_isha_dot),
        )

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val doneCount = mapping.count { snap.prayed[it.first] == true }
            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 780, 190)
                val s = min(w / 780f, h / 190f)
                val wf = w.toFloat(); val hf = h.toFloat()

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_prayed, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 44f * s, phase, wf * 0.85f, hf * 0.50f)
                    val scoreZoneW = wf * 0.16f
                    val colW = (wf - scoreZoneW - 24f * (w / 780f)) / 5f
                    for ((idx, item) in mapping.withIndex()) {
                        if (snap.prayed[item.first] == true) {
                            val cx = wf - scoreZoneW - colW * (idx + 0.5f)
                            SakinaWidgets.drawBreathingHalo(c, cx, hf * 0.46f, 44f * s, phase, 0.8f)
                        }
                    }
                }

                v.setTextViewText(R.id.wp_score, "${SakinaWidgets.arDigits(doneCount)}/٥")
                for ((idx, item) in mapping.withIndex()) {
                    val (key, rowId, dotId) = item
                    val done = snap.prayed[key] == true
                    v.setTextViewText(dotId, if (done) "✓" else "○")
                    v.setTextColor(dotId, if (done) SakinaWidgets.COL_PEARL else SakinaWidgets.COL_SAGE)
                    val pi = PendingIntent.getBroadcast(
                        ctx,
                        20 + idx,
                        Intent(ctx, PrayedWidget::class.java).setAction(SakinaWidgets.ACTION_PRAYED_TOGGLE).putExtra("prayer", key),
                        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                    )
                    v.setOnClickPendingIntent(rowId, pi)
                }
                manager.updateAppWidget(id, v)
            }
        }
    }
}
