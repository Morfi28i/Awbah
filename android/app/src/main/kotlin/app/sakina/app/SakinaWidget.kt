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
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.roundToInt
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
    private const val EXTRA_KEY = "awbah.k"

    /**
     * Widget receivers must be exported for the launcher, which means any app could
     * otherwise send them an explicit broadcast (bump the tasbih, tick prayers as
     * prayed…). Every internal action carries a random per-install token that only
     * our own PendingIntents know; [trusted] rejects anything else.
     */
    private fun token(ctx: Context): String {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.getString(EXTRA_KEY, null)?.let { return it }
        val bytes = ByteArray(24).also { java.security.SecureRandom().nextBytes(it) }
        val t = android.util.Base64.encodeToString(bytes, android.util.Base64.NO_WRAP or android.util.Base64.URL_SAFE)
        prefs.edit().putString(EXTRA_KEY, t).apply()
        return t
    }

    fun signed(ctx: Context, intent: Intent): Intent = intent.putExtra(EXTRA_KEY, token(ctx))

    fun trusted(ctx: Context, intent: Intent): Boolean {
        val got = intent.getStringExtra(EXTRA_KEY) ?: return false
        return java.security.MessageDigest.isEqual(got.toByteArray(), token(ctx).toByteArray())
    }
    const val ACTION_REFRESH = "app.sakina.app.WIDGET_REFRESH"
    const val ACTION_TASBIH = "app.sakina.app.WIDGET_TASBIH"
    const val ACTION_DHIKR_NEXT = "app.sakina.app.WIDGET_DHIKR_NEXT"
    const val ACTION_DHIKR_TICK = "app.sakina.app.WIDGET_DHIKR_TICK"
    const val ACTION_PRAYED_TOGGLE = "app.sakina.app.WIDGET_PRAYED_TOGGLE"
    /** Dhikr line in the Today / Dhikr widgets changes every 10 minutes. */
    const val DHIKR_PERIOD_MS = 600_000L

    // AWBAH Core Palette
    const val COL_BG = 0xFF000000.toInt()
    const val COL_SKY_MID = 0xFF1F212B.toInt()
    const val COL_PLUM = 0xFF363946.toInt()
    const val COL_SMOKY = 0xFF696773.toInt()
    // ── Per-widget themes ─────────────────────────────────────────────────────
    // 0 OLED Obsidian (default) · 1 Crystal Light · 2 Transparent Glass · 3 Deep Sky.
    // Stored per appWidgetId ("theme_<id>", falling back to "theme_default") and
    // made current by [cellPixels], which every widget calls first for each id —
    // so all ink colors below follow the widget being drawn.
    const val THEME_OBSIDIAN = 0
    const val THEME_CRYSTAL = 1
    const val THEME_CLEAR = 2
    const val THEME_SKY = 3
    @Volatile var theme = THEME_OBSIDIAN

    fun themeFor(ctx: Context, id: Int): Int {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return p.getInt("theme_$id", p.getInt("theme_default", THEME_OBSIDIAN)).coerceIn(0, 3)
    }

    fun setTheme(ctx: Context, id: Int?, t: Int) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putInt(if (id == null) "theme_default" else "theme_$id", t.coerceIn(0, 3)).apply()
    }

    private val light get() = theme == THEME_CRYSTAL
    val COL_SAGE get() = if (light) 0xFF435B5B.toInt() else 0xFF819595.toInt()
    val COL_SAGE_SOFT get() = if (light) 0xFF3E5656.toInt() else 0xFFAEC0C0.toInt()
    val COL_SAGE_DEEP get() = if (light) 0xFF2E4242.toInt() else 0xFF5C7070.toInt()
    val COL_ORB get() = if (light) 0xFF1E2430.toInt() else 0xFFE8EEEE.toInt()
    val COL_PEARL get() = if (light) 0xFF101218.toInt() else 0xFFF2F5F5.toInt()
    val COL_TEXT2 get() = if (light) 0xD6181A20.toInt() else 0xD6E8EEEE.toInt()
    val COL_TEXT3 get() = if (light) 0xFF55535F.toInt() else 0xFF9C9AA6.toInt()

    /** The card's base fill for the current theme (top → bottom). */
    fun themeBase(alpha: Int = 0xFF): IntArray {
        fun a(c: Int) = ((alpha.coerceIn(0, 255)) shl 24) or (c and 0x00FFFFFF)
        return when (theme) {
            THEME_CRYSTAL -> intArrayOf(a(0xF7F9F9), a(0xECF1F1), a(0xE2EAEA), a(0xF3F5F5))
            THEME_CLEAR -> intArrayOf(0x2E000000, 0x14000000, 0x1A000000, 0x38000000)
            THEME_SKY -> intArrayOf(a(0x050816), a(0x14213A), a(0x2C4656), a(0x0A1220))
            else -> intArrayOf(a(0x000000), a(0x0B0D12), a(0x1A1C24), a(0x000000))
        }
    }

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
        val moonK: Double = -1.0,
        val moonWax: Boolean = true,
        val ayahText: String = "",
        val ayahSurah: String = "",
        val ayahS: Int = 1,
        val ayahA: Int = 1,
        val lat: Double = 30.0444,
        val lng: Double = 31.2357,
        val muezzin: String = "",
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

    fun fmtMillis12h(millis: Long): String {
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
        previewSize?.let { theme = THEME_OBSIDIAN; return it }
        theme = themeFor(ctx, id)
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

    /** Debug-only picker-preview capture (MainActivity `awbah.renderPreviews`). */
    @Volatile var previewSize: Pair<Int, Int>? = null
    @Volatile var previewSink: ((Bitmap) -> Unit)? = null

    fun bindFlipperFrames(
        ctx: Context,
        layoutId: Int,
        w: Int,
        h: Int,
        drawFrame: (Canvas, Float) -> Unit,
    ): RemoteViews {
        val bmpA = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        drawFrame(Canvas(bmpA), 0f)
        previewSink?.invoke(bmpA)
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
        // Auto-rotates every 10 minutes; a tap (ACTION_DHIKR_NEXT) adds a manual offset on top.
        val idx = (prefs.getInt("dhikr_idx", 0) + (System.currentTimeMillis() / DHIKR_PERIOD_MS).toInt())
            .mod(dhikrList.size)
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
            moonK = obj.optDouble("moonK", -1.0),
            moonWax = obj.optBoolean("moonWax", true),
            ayahText = obj.optJSONObject("ayah")?.optString("t", "") ?: "",
            ayahSurah = obj.optJSONObject("ayah")?.optString("sn", "") ?: "",
            ayahS = obj.optJSONObject("ayah")?.optInt("s", 1) ?: 1,
            ayahA = obj.optJSONObject("ayah")?.optInt("a", 1) ?: 1,
            lat = obj.optDouble("lat", 30.0444),
            lng = obj.optDouble("lng", 31.2357),
            muezzin = obj.optString("muezzin", ""),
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

    /** The Moon in its real phase (k = illuminated fraction): faint earthshine disc
     *  plus the lit part bounded by the limb and an elliptical terminator. */
    fun drawMoonPhase(c: Canvas, cx: Float, cy: Float, r: Float, color: Int, k: Double, waxing: Boolean) {
        c.drawCircle(cx, cy, r, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = (color and 0x00FFFFFF) or 0x22000000 })
        val kk = k.coerceIn(0.0, 1.0).toFloat()
        if (kk < 0.02f) return
        val a = r * abs(1f - 2f * kk)
        val lit = Path().apply {
            moveTo(cx, cy - r)
            arcTo(RectF(cx - r, cy - r, cx + r, cy + r), -90f, 180f, false)
            arcTo(RectF(cx - a, cy - r, cx + a, cy + r), 90f, if (kk < 0.5f) -180f else 180f, false)
            close()
        }
        val save = c.save()
        if (!waxing) c.scale(-1f, 1f, cx, cy)
        c.drawPath(lit, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color })
        c.restoreToCount(save)
    }

    fun refreshAll(ctx: Context) {
        val m = AppWidgetManager.getInstance(ctx)
        fun upd(cls: Class<out AppWidgetProvider>, fn: (Context, AppWidgetManager, IntArray) -> Unit) {
            // one failing widget must never leave the others on a stale «Can't load widget» view
            try {
                val ids = m.getAppWidgetIds(ComponentName(ctx, cls))
                if (ids.isNotEmpty()) fn(ctx, m, ids)
            } catch (e: Exception) {
                android.util.Log.w("AWBAH", "widget refresh failed: ${cls.simpleName}", e)
            }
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
        upd(AyahWidget::class.java, AyahWidget::render)
        upd(NightTimesWidget::class.java, NightTimesWidget::render)
        upd(QiblaWidget::class.java, QiblaWidget::render)
        scheduleDhikrTick(ctx)
    }

    /**
     * Re-renders the dhikr-bearing widgets at the next 10-minute boundary. Uses a
     * non-wakeup RTC alarm: it never wakes a sleeping phone, it simply fires on the
     * next screen-on, so the home screen is always current at zero battery cost.
     */
    fun scheduleDhikrTick(ctx: Context) {
        val m = AppWidgetManager.getInstance(ctx)
        val needed = m.getAppWidgetIds(ComponentName(ctx, TodayWidget::class.java)).isNotEmpty() ||
            m.getAppWidgetIds(ComponentName(ctx, DhikrWidget::class.java)).isNotEmpty()
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = PendingIntent.getBroadcast(
            ctx, 21,
            signed(ctx, Intent(ctx, DhikrWidget::class.java).setAction(ACTION_DHIKR_TICK)),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        if (!needed) {
            am.cancel(pi)
            return
        }
        val now = System.currentTimeMillis()
        val nextTick = (now / DHIKR_PERIOD_MS + 1) * DHIKR_PERIOD_MS
        am.set(AlarmManager.RTC, nextTick + 500, pi)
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

        // 1. Living OLED sky: true #000000 at both edges and only a hint of Charcoal
        //    Slate in the middle, so the card reads as crisp OLED black on the home
        //    screen (the old #363946 band made it look washed-out grey).
        c.drawRect(rect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, 0f, h,
                themeBase(translucentAlpha).let { b ->
                    if (theme == THEME_OBSIDIAN) intArrayOf(withAlpha(0x000000, topA), withAlpha(0x0B0D12, midA), withAlpha(0x1A1C24, midA), withAlpha(0x000000, botA)) else b
                },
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
                    if (phase < 0.5f) 0x4C819595 else 0x66AEC0C0,
                    0x1E819595,
                    0x00819595,
                ),
                floatArrayOf(0f, 0.48f, 1f),
                Shader.TileMode.CLAMP,
            )
        })
        c.drawRect(rect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.12f, h * 0.90f, glowR * 0.72f,
                intArrayOf(0x345C7070, 0x14363946, 0x00363946),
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
        if (intent.action == SakinaWidgets.ACTION_REFRESH && SakinaWidgets.trusted(context, intent)) SakinaWidgets.refreshAll(context)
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
                for ((tv, col) in listOf(R.id.w_city to SakinaWidgets.COL_SAGE_SOFT, R.id.w_name to SakinaWidgets.COL_PEARL, R.id.w_time to SakinaWidgets.COL_ORB, R.id.w_after to SakinaWidgets.COL_TEXT2, R.id.w_count to SakinaWidgets.COL_PEARL)) v.setTextColor(tv, col)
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
                val pi = PendingIntent.getBroadcast(context, 7, SakinaWidgets.signed(context, Intent(context, SakinaWidget::class.java).setAction(ACTION_REFRESH)), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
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

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.widget_five_img, w, h) { c, phase ->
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
                // Tap a prayer whose time has come to tick it; upcoming ones open the app.
                val cells = intArrayOf(R.id.wf_c0, R.id.wf_c1, R.id.wf_c2, R.id.wf_c3, R.id.wf_c4)
                for ((i, cid) in cells.withIndex()) {
                    val p = five.getOrNull(i)
                    val pi = if (p != null && p.millis in 1..now) PendingIntent.getBroadcast(
                        ctx, 50 + i,
                        SakinaWidgets.signed(ctx, Intent(ctx, PrayedWidget::class.java)
                            .setAction(SakinaWidgets.ACTION_PRAYED_TOGGLE).putExtra("prayer", p.key)),
                        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                    ) else open
                    v.setOnClickPendingIntent(cid, pi)
                }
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

        /**
         * Today 4×3 — designed on a 1200×900 canvas (exactly the 4:3 launcher cells),
         * four flush bands separated by hairlines, zero outer gutters:
         *   0..120   header: «اليوم» + Hijri · Gregorian date, city capsule
         *   120..390 hero: next prayer + adhan capsule | live countdown + the one after
         *   390..660 six contiguous prayer cells (tap a passed prayer to tick it)
         *   660..900 one-line dhikr strip, auto-rotating every 10 minutes (tap = next)
         */
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val nextAfter = snap.nextAfter(now)
            val open = SakinaWidgets.openIntent(ctx, reqCode = 13)
            val dhikrNext = PendingIntent.getBroadcast(
                ctx, 16,
                SakinaWidgets.signed(ctx, Intent(ctx, DhikrWidget::class.java).setAction(SakinaWidgets.ACTION_DHIKR_NEXT)),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val defaultSix = listOf(
                SakinaWidgets.PrayerEntry("fajr", "الفجر", 0L, "--:--"),
                SakinaWidgets.PrayerEntry("sunrise", "الشروق", 0L, "--:--"),
                SakinaWidgets.PrayerEntry("dhuhr", "الظهر", 0L, "--:--"),
                SakinaWidgets.PrayerEntry("asr", "العصر", 0L, "--:--"),
                SakinaWidgets.PrayerEntry("maghrib", "المغرب", 0L, "--:--"),
                SakinaWidgets.PrayerEntry("isha", "العشاء", 0L, "--:--"),
            )
            val rows = snap.today.ifEmpty { defaultSix }.take(6)
            val cellIds = intArrayOf(R.id.wt_c0, R.id.wt_c1, R.id.wt_c2, R.id.wt_c3, R.id.wt_c4, R.id.wt_c5)

            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 1200, 900)
                val sx = w / 1200f
                val sy = h / 900f
                val s = min(sx, sy)
                val wf = w.toFloat()
                val hf = h.toFloat()
                val radius = 58f * s

                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.widget_today_img, w, h) { c, phase ->
                    val cardRect = RectF(1.5f, 1.5f, wf - 1.5f, hf - 1.5f)
                    val rootSave = c.save()
                    c.clipPath(Path().apply { addRoundRect(cardRect, radius, radius, Path.Direction.CW) })

                    // OLED #000000 living sky with only a breath of Charcoal Slate
                    c.drawRect(cardRect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(
                            0f, 0f, 0f, hf,
                            SakinaWidgets.themeBase(),
                            floatArrayOf(0f, 0.30f, 0.62f, 1f),
                            Shader.TileMode.CLAMP,
                        )
                    })
                    SakinaWidgets.drawTwinklingStars(c, wf, hf, phase, minYFrac = 0.04f, maxYFrac = 0.40f)

                    val hairline = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x55819595; strokeWidth = max(1.2f, 1.5f * s) }
                    val softHairline = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x3A696773; strokeWidth = max(1.0f, 1.2f * s) }

                    // ── Band 1: header (0..120) ──
                    val yHead = 120f * sy
                    c.drawRect(RectF(0f, 0f, wf, yHead), Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(0f, 0f, 0f, yHead, 0x1CFFFFFF, 0x00000000, Shader.TileMode.CLAMP)
                    })
                    val titleX = wf - 52f * sx
                    c.drawText("اليوم", titleX, 60f * sy, SakinaWidgets.tp(44f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                    val hijri = listOf(
                        SakinaWidgets.arDigits(snap.hijriDay),
                        snap.hijriMonth,
                        if (snap.hijriYear.isNotBlank()) "${SakinaWidgets.arDigits(snap.hijriYear)} هـ" else "",
                    ).filter { it.isNotBlank() }.joinToString(" ")
                    val greg = listOf(snap.weekday, SakinaWidgets.arDigits(snap.greg)).filter { it.isNotBlank() }.joinToString(" ")
                    val dateLine = listOf(hijri, greg).filter { it.isNotBlank() }.joinToString("  ·  ")
                    if (dateLine.isNotEmpty()) {
                        val dp = SakinaWidgets.tp(24f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT)
                        c.drawText(TextUtils.ellipsize(dateLine, dp, wf * 0.62f, TextUtils.TruncateAt.END).toString(), titleX, 100f * sy, dp)
                    }
                    val cityLabel = snap.city.ifBlank { "القاهرة" }
                    val cityPaint = SakinaWidgets.tp(24f * s, SakinaWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val cityRect = RectF(48f * sx, 30f * sy, 48f * sx + cityPaint.measureText(cityLabel) + 64f * sx, 86f * sy)
                    SakinaWidgets.drawGlassPill(c, cityRect, 28f * s, active = false, phase = phase)
                    c.drawCircle(cityRect.left + 24f * sx, cityRect.centerY(), 5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = SakinaWidgets.COL_SAGE_SOFT })
                    c.drawText(cityLabel, cityRect.centerX() + 10f * sx, cityRect.centerY() + 8.5f * sy, cityPaint)
                    c.drawLine(0f, yHead, wf, yHead, hairline)

                    // ── Band 2: hero (120..390) ──
                    val yHero = 390f * sy
                    val splitX = wf * 0.5f
                    c.drawRect(RectF(0f, yHead, wf, yHero), Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(0f, yHead, wf, yHero, intArrayOf(0x40363946, 0x3A2A3A3B, 0x585C7070), floatArrayOf(0f, 0.5f, 1f), Shader.TileMode.CLAMP)
                    })
                    SakinaWidgets.drawCelestialMandala(c, wf * 0.86f, yHead + 120f * sy, 96f * s, phase, 0x1EAEC0C0)
                    SakinaWidgets.drawBreathingHalo(c, wf * 0.86f, yHead + 120f * sy, 130f * s, phase, 0.9f)
                    val sheenShift = if (phase < 0.5f) 0f else wf * 0.16f
                    c.drawRect(RectF(0f, yHead, wf, yHero), Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(sheenShift, yHead, sheenShift + wf * 0.55f, yHead + 120f * sy, 0x22FFFFFF, 0x00FFFFFF, Shader.TileMode.CLAMP)
                    })

                    // right: the next prayer
                    val rX = wf - 52f * sx
                    c.drawText("الصلاة القادمة", rX, yHead + 52f * sy, SakinaWidgets.tp(25f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT, true))
                    c.drawText(next?.name ?: "أوبة", rX, yHead + 150f * sy, SakinaWidgets.tp(86f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                    val adhanStr = if (next != null) "الأذان ${SakinaWidgets.arDigits(next.timeStr)}" else "افتح التطبيق"
                    val adhanPaint = SakinaWidgets.tp(26f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true)
                    val adhanW = adhanPaint.measureText(adhanStr) + 52f * sx
                    val adhanRect = RectF(rX - adhanW, yHead + 186f * sy, rX, yHead + 244f * sy)
                    SakinaWidgets.drawGlassPill(c, adhanRect, 29f * s, active = true, phase = phase)
                    c.drawText(adhanStr, adhanRect.centerX(), adhanRect.centerY() + 9f * sy, adhanPaint)

                    // left: live countdown + the prayer after
                    val lX = splitX - 44f * sx
                    c.drawText("المتبقي على الأذان", lX, yHead + 52f * sy, SakinaWidgets.tp(24f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    if (next != null) {
                        val leftMs = max(0L, next.millis - now)
                        c.drawText(SakinaWidgets.formatLeftClockAr(leftMs), lX, yHead + 140f * sy, SakinaWidgets.tp(66f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                        c.drawText(SakinaWidgets.formatLeftWords(leftMs), lX, yHead + 184f * sy, SakinaWidgets.tp(24f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    } else {
                        c.drawText("افتح أوبة لضبط المواقيت", lX, yHead + 140f * sy, SakinaWidgets.tp(30f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                    }
                    if (nextAfter != null) {
                        val after = "بعدها ${nextAfter.first}  ·  ${SakinaWidgets.arDigits(nextAfter.second)}"
                        c.drawText(after, lX, yHead + 236f * sy, SakinaWidgets.tp(25f * s, SakinaWidgets.COL_ORB, Paint.Align.RIGHT, true))
                    }
                    c.drawLine(splitX, yHead + 24f * sy, splitX, yHero - 24f * sy, softHairline)
                    c.drawLine(0f, yHero, wf, yHero, hairline)

                    // ── Band 3: six contiguous prayer cells (390..660) ──
                    val yGrid = 660f * sy
                    val cellW = wf / 6f
                    for ((index, p) in rows.withIndex()) {
                        val isSunrise = p.key == "sunrise"
                        val isNext = !isSunrise && next != null && p.key == next.key
                        val isPrayed = !isSunrise && snap.prayed[p.key] == true
                        val passed = p.millis in 1..now
                        val right = wf - index * cellW
                        val cell = RectF(right - cellW, yHero, right, yGrid)
                        if (isNext) {
                            c.drawRect(cell, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                shader = LinearGradient(cell.left, cell.top, cell.right, cell.bottom,
                                    if (phase < 0.5f) 0x70435B5B else 0x845C7070.toInt(), 0x90819595.toInt(), Shader.TileMode.CLAMP)
                            })
                            SakinaWidgets.drawBreathingHalo(c, cell.centerX(), cell.centerY(), cellW * 0.48f, phase, 0.5f)
                            c.drawRect(RectF(cell.left + 1.5f, cell.top + 1.5f, cell.right - 1.5f, cell.bottom - 1.5f), Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                style = Paint.Style.STROKE; strokeWidth = 2.2f * s; color = 0xCCE8EEEE.toInt()
                            })
                        } else {
                            c.drawRect(cell, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                color = when {
                                    isPrayed -> 0x3A334849
                                    isSunrise -> 0x18FFFFFF
                                    else -> if (index % 2 == 0) 0x14FFFFFF else 0x0AFFFFFF
                                }
                            })
                        }
                        val nameCol = if (isNext) SakinaWidgets.COL_PEARL else if (passed && !isPrayed) SakinaWidgets.COL_TEXT3 else SakinaWidgets.COL_ORB
                        c.drawText(p.name, cell.centerX(), yHero + 74f * sy, SakinaWidgets.tp(31f * s, nameCol, Paint.Align.CENTER, true))
                        c.drawText(SakinaWidgets.arDigits(p.timeStr), cell.centerX(), yHero + 144f * sy,
                            SakinaWidgets.tp((if (isNext) 36f else 32f) * s, if (isNext) SakinaWidgets.COL_PEARL else SakinaWidgets.COL_ORB, Paint.Align.CENTER, isNext))
                        val iy = yHero + 214f * sy
                        when {
                            isSunrise -> drawSunIcon(c, cell.centerX(), iy, 13f * s, SakinaWidgets.COL_SAGE_SOFT)
                            isPrayed -> drawCheckBadge(c, cell.centerX(), iy, 16f * s, SakinaWidgets.COL_ORB)
                            isNext -> {
                                c.drawCircle(cell.centerX(), iy, (if (phase < 0.5f) 12f else 15f) * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x55E8EEEE })
                                c.drawCircle(cell.centerX(), iy, 6.5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = SakinaWidgets.COL_PEARL })
                            }
                            passed -> c.drawCircle(cell.centerX(), iy, 14f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                style = Paint.Style.STROKE; strokeWidth = 2f * s; color = 0xAA819595.toInt()
                            })
                            else -> c.drawCircle(cell.centerX(), iy, 5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x88696773.toInt() })
                        }
                        if (index > 0) c.drawLine(right, yHero, right, yGrid, softHairline)
                    }
                    c.drawLine(0f, yGrid, wf, yGrid, hairline)

                    // ── Band 4: one-line dhikr strip (660..900), rotates every 10 minutes ──
                    c.drawRect(RectF(0f, yGrid, wf, hf), Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(0f, yGrid, wf, hf, 0x36334749, 0x101D252B, Shader.TileMode.CLAMP)
                    })
                    c.drawText(snap.dhikrCat.ifBlank { "ذكر" }, wf - 52f * sx, yGrid + 50f * sy, SakinaWidgets.tp(23f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT, true))
                    c.drawText("يتجدد كل ١٠ دقائق · المس للتالي", 52f * sx, yGrid + 50f * sy, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_TEXT3, Paint.Align.LEFT))
                    SakinaWidgets.drawRosette(c, wf - 52f * sx - SakinaWidgets.tp(23f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT, true).measureText(snap.dhikrCat.ifBlank { "ذكر" }) - 24f * sx,
                        yGrid + 42f * sy, 10f * s, SakinaWidgets.COL_ORB, 1.4f * s, rotDeg = phase * 22.5f)
                    // Short adhkar: one clear line, shrunk to fit the width (never clipped).
                    // Long ones (e.g. Ayat al-Kursi): the largest size whose wrapped lines
                    // still fit the strip's height, centred, so nothing is cut or tiny.
                    val text = snap.dhikrText
                    val maxW = wf - 104f * sx
                    val areaTop = yGrid + 72f * sy
                    val areaH = hf - 24f * sy - areaTop
                    val one = SakinaWidgets.tp(40f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true)
                    while (one.textSize > 28f * s && one.measureText(text) > maxW) one.textSize -= 1f * s
                    if (one.measureText(text) <= maxW) {
                        c.drawText(text, wf / 2f, areaTop + areaH / 2f + one.textSize * 0.36f, one)
                    } else {
                        var size = 34f * s
                        fun build(sz: Float, lines: Int) = StaticLayout.Builder
                            .obtain(text, 0, text.length, SakinaWidgets.tp(sz, SakinaWidgets.COL_PEARL, Paint.Align.LEFT, true), maxW.toInt())
                            .setAlignment(Layout.Alignment.ALIGN_CENTER)
                            .setTextDirection(TextDirectionHeuristics.RTL)
                            .setLineSpacing(0f, 1.05f)
                            .setMaxLines(lines)
                            .setEllipsize(TextUtils.TruncateAt.END)
                            .setIncludePad(false)
                            .build()
                        var sl = build(size, Int.MAX_VALUE)
                        while (size > 18f * s && sl.height > areaH) {
                            size -= 1f * s
                            sl = build(size, Int.MAX_VALUE)
                        }
                        if (sl.height > areaH) {
                            val fitLines = max(1, (areaH / (sl.height.toFloat() / sl.lineCount)).toInt())
                            sl = build(size, fitLines)
                        }
                        val save = c.save()
                        c.translate(52f * sx, areaTop + (areaH - sl.height) / 2f)
                        sl.draw(c)
                        c.restoreToCount(save)
                    }

                    c.restoreToCount(rootSave)
                    SakinaWidgets.drawLiquidRimAndRosettes(c, wf, hf, radius, phase)
                }

                v.setOnClickPendingIntent(R.id.wt_open, open)
                v.setOnClickPendingIntent(R.id.wt_dhikr, dhikrNext)
                for ((index, cid) in cellIds.withIndex()) {
                    val p = rows.getOrNull(index)
                    val tickable = p != null && p.key != "sunrise" && p.millis in 1..now
                    val pi = if (tickable) {
                        PendingIntent.getBroadcast(
                            ctx, 40 + index,
                            SakinaWidgets.signed(ctx, Intent(ctx, PrayedWidget::class.java)
                                .setAction(SakinaWidgets.ACTION_PRAYED_TOGGLE).putExtra("prayer", p!!.key)),
                            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                        )
                    } else open
                    v.setOnClickPendingIntent(cid, pi)
                }
                manager.updateAppWidget(id, v)
            }
            SakinaWidgets.scheduleDhikrTick(ctx)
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
                    if (snap.moonK >= 0) SakinaWidgets.drawMoonPhase(c, 84f * sx, 92f * sy, 22f * s, SakinaWidgets.COL_ORB, snap.moonK, snap.moonWax)
                    else drawCrescent(c, 84f * sx, 92f * sy, 22f * s, SakinaWidgets.COL_ORB)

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
        if (!SakinaWidgets.trusted(context, intent)) return
        if (intent.action == SakinaWidgets.ACTION_DHIKR_NEXT) {
            val prefs = context.getSharedPreferences(SakinaWidgets.PREFS, Context.MODE_PRIVATE)
            prefs.edit().putInt("dhikr_idx", prefs.getInt("dhikr_idx", 0) + 1).apply()
            SakinaWidgets.refreshAll(context)
        } else if (intent.action == SakinaWidgets.ACTION_DHIKR_TICK) {
            val m = AppWidgetManager.getInstance(context)
            for (cls in listOf(TodayWidget::class.java, DhikrWidget::class.java)) {
                val ids = m.getAppWidgetIds(ComponentName(context, cls))
                if (ids.isEmpty()) continue
                if (cls == TodayWidget::class.java) TodayWidget.render(context, m, ids)
                else DhikrWidget.render(context, m, ids)
            }
            SakinaWidgets.scheduleDhikrTick(context)
        }
    }

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val nextPi = PendingIntent.getBroadcast(ctx, 16, SakinaWidgets.signed(ctx, Intent(ctx, DhikrWidget::class.java).setAction(SakinaWidgets.ACTION_DHIKR_NEXT)), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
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
            SakinaWidgets.scheduleDhikrTick(ctx)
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
        if (intent.action == SakinaWidgets.ACTION_TASBIH && SakinaWidgets.trusted(context, intent)) {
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
            val tap = PendingIntent.getBroadcast(ctx, 17, SakinaWidgets.signed(ctx, Intent(ctx, TasbihWidget::class.java).setAction(SakinaWidgets.ACTION_TASBIH)), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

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
        if (intent.action == SakinaWidgets.ACTION_PRAYED_TOGGLE && SakinaWidgets.trusted(context, intent)) {
            val p = intent.getStringExtra("prayer") ?: return
            if (p !in setOf("fajr", "dhuhr", "asr", "maghrib", "isha")) return
            val snap = SakinaWidgets.load(context)
            val nextVal = !(snap.prayed[p] ?: false)
            // A prayer can only be ticked once its time has come (un-ticking is always allowed).
            val at = snap.today.firstOrNull { it.key == p }?.millis ?: 0L
            if (nextVal && (at <= 0L || at > System.currentTimeMillis())) {
                android.widget.Toast.makeText(context, "لسه وقت الصلاة ما دخلش", android.widget.Toast.LENGTH_SHORT).show()
                return
            }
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
            val now = System.currentTimeMillis()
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

                v.setTextColor(R.id.wp_score, SakinaWidgets.COL_PEARL)
                for (rid in intArrayOf(R.id.wp_fajr, R.id.wp_dhuhr, R.id.wp_asr, R.id.wp_maghrib, R.id.wp_isha)) v.setTextColor(rid, SakinaWidgets.COL_ORB)
                v.setTextViewText(R.id.wp_score, "${SakinaWidgets.arDigits(doneCount)}/٥")
                for ((idx, item) in mapping.withIndex()) {
                    val (key, rowId, dotId) = item
                    val done = snap.prayed[key] == true
                    val at = snap.today.firstOrNull { it.key == key }?.millis ?: 0L
                    val upcoming = !done && (at <= 0L || at > now)
                    v.setTextViewText(dotId, if (done) "✓" else if (upcoming) "·" else "○")
                    v.setTextColor(dotId, if (done) SakinaWidgets.COL_PEARL else if (upcoming) SakinaWidgets.COL_TEXT3 else SakinaWidgets.COL_SAGE)
                    val pi = PendingIntent.getBroadcast(
                        ctx,
                        20 + idx,
                        SakinaWidgets.signed(ctx, Intent(ctx, PrayedWidget::class.java).setAction(SakinaWidgets.ACTION_PRAYED_TOGGLE).putExtra("prayer", key)),
                        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                    )
                    v.setOnClickPendingIntent(rowId, pi)
                }
                manager.updateAppWidget(id, v)
            }
        }
    }
}


/** 11. آية اليوم: a calm verse a day from the bundled Uthmani Mushaf; tap opens it in the reader. */
class AyahWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle) =
        render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        @Volatile private var quranFace: Typeface? = null
        private fun quran(ctx: Context): Typeface? = quranFace ?: runCatching {
            Typeface.createFromAsset(ctx.assets, "flutter_assets/assets/fonts/UthmanicHafs1Ver18.ttf")
        }.getOrNull().also { quranFace = it }

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val text = snap.ayahText.ifBlank { "أَلَا بِذِكۡرِ ٱللَّهِ تَطۡمَئِنُّ ٱلۡقُلُوبُ" }
            val open = SakinaWidgets.openIntent(ctx, route = "quran:${snap.ayahS}:${snap.ayahA}", reqCode = 61)
            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 780, 350)
                val sx = w / 780f; val sy = h / 350f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, wf * 0.86f, hf * 0.22f)
                    SakinaWidgets.drawCelestialMandala(c, 90f * sx, hf * 0.50f, 84f * s, phase, 0x1CAEC0C0)
                    c.drawText("آية اليوم", wf - 42f * sx, 56f * sy, SakinaWidgets.tp(22f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT, true))
                    // the verse in the Mushaf font: largest size whose lines fit the card
                    val area = hf - 150f * sy
                    var size = 40f * s
                    fun layout(sz: Float): StaticLayout {
                        val p = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                            textSize = sz; color = SakinaWidgets.COL_PEARL; quran(ctx)?.let { typeface = it }
                        }
                        return StaticLayout.Builder.obtain(text, 0, text.length, p, (wf - 84f * sx).toInt())
                            .setAlignment(Layout.Alignment.ALIGN_CENTER)
                            .setTextDirection(TextDirectionHeuristics.RTL)
                            .setLineSpacing(0f, 1.15f).setIncludePad(false).build()
                    }
                    var sl = layout(size)
                    while (size > 18f * s && sl.height > area) { size -= 1f * s; sl = layout(size) }
                    val save = c.save()
                    c.translate(42f * sx, 76f * sy + (area - sl.height) / 2f)
                    sl.draw(c)
                    c.restoreToCount(save)
                    c.drawLine(38f * sx, hf - 62f * sy, wf - 38f * sx, hf - 62f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x44696773; strokeWidth = 1.2f * s })
                    val ref = if (snap.ayahSurah.isNotBlank()) "سورة ${snap.ayahSurah} · ${SakinaWidgets.arDigits(snap.ayahA)}" else "سورة الرعد · ٢٨"
                    c.drawText(ref, wf - 42f * sx, hf - 26f * sy, SakinaWidgets.tp(21f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    c.drawText("المس لفتح المصحف", 42f * sx, hf - 26f * sy, SakinaWidgets.tp(19f * s, SakinaWidgets.COL_ORB, Paint.Align.LEFT))
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 12. أوقات الليل والضحى: Imsak · sunrise · Duha · midnight · last third, on a night sky. */
class NightTimesWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle) =
        render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val maghrib = snap.today.firstOrNull { it.key == "maghrib" }?.millis ?: 0L
            val fajr = snap.today.firstOrNull { it.key == "fajr" }?.millis ?: 0L
            val sunrise = snap.today.firstOrNull { it.key == "sunrise" }?.timeStr ?: "--:--"
            // Islamic midnight: halfway from Maghrib to the next Fajr
            val midnight = if (maghrib > 0 && fajr > 0) SakinaWidgets.fmtMillis12h(maghrib + (fajr + 86_400_000L - maghrib) / 2) else "--:--"
            val cells = listOf(
                "الإمساك" to snap.imsak, "الشروق" to sunrise, "الضحى" to snap.duha,
                "منتصف الليل" to midnight, "الثلث الأخير" to snap.lastThird,
            )
            val open = SakinaWidgets.openIntent(ctx, reqCode = 62)
            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 780, 350)
                val sx = w / 780f; val sy = h / 350f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, wf * 0.14f, hf * 0.30f, showHills = true)
                    if (snap.moonK >= 0) SakinaWidgets.drawMoonPhase(c, 70f * sx, 64f * sy, 22f * s, SakinaWidgets.COL_ORB, snap.moonK, snap.moonWax)
                    c.drawText("أوقات الليل والضحى", wf - 42f * sx, 60f * sy, SakinaWidgets.tp(26f * s, SakinaWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                    val top = 112f * sy
                    val colW = wf / cells.size
                    for ((i, cell) in cells.withIndex()) {
                        val right = wf - i * colW
                        val cx = right - colW / 2f
                        if (i > 0) c.drawLine(right, top, right, hf - 28f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x3A696773; strokeWidth = 1.2f * s })
                        c.drawText(cell.first, cx, top + 58f * sy, SakinaWidgets.tp(20f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))
                        c.drawText(SakinaWidgets.arDigits(cell.second), cx, top + 128f * sy, SakinaWidgets.tp(30f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true))
                    }
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}


/** 13. القبلة والمؤذن: the Qibla bearing for the chosen city + the next prayer's muezzin. */
class QiblaWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    override fun onAppWidgetOptionsChanged(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle) =
        render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        /** Great-circle initial bearing from (lat, lng) to the Kaaba, degrees from true north. */
        fun bearing(lat: Double, lng: Double): Double {
            val k1 = Math.toRadians(21.4225); val k2 = Math.toRadians(39.8262)
            val p1 = Math.toRadians(lat); val l1 = Math.toRadians(lng)
            val y = sin(k2 - l1) * cos(k1)
            val x = cos(p1) * sin(k1) - sin(p1) * cos(k1) * cos(k2 - l1)
            return (Math.toDegrees(kotlin.math.atan2(y, x)) + 360.0) % 360.0
        }

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val deg = bearing(snap.lat, snap.lng)
            val next = snap.next(System.currentTimeMillis())
            val open = SakinaWidgets.openIntent(ctx, reqCode = 63)
            for (id in ids) {
                val (w, h) = SakinaWidgets.cellPixels(ctx, manager, id, 400, 400)
                val sx = w / 400f; val sy = h / 400f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val v = SakinaWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    SakinaWidgets.drawLivingCard(c, wf, hf, 44f * s, phase, wf * 0.5f, hf * 0.42f)
                    val cx = wf / 2f; val cy = 168f * sy; val r = 96f * s
                    c.drawCircle(cx, cy, r, Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 1.6f * s; color = 0x66AEC0C0 })
                    c.drawText("ش", cx, cy - r - 10f * s, SakinaWidgets.tp(18f * s, SakinaWidgets.COL_TEXT3, Paint.Align.CENTER, true))
                    val a = Math.toRadians(deg)
                    val tx = cx + (sin(a) * (r - 14f * s)).toFloat()
                    val ty = cy - (cos(a) * (r - 14f * s)).toFloat()
                    c.drawLine(cx, cy, tx, ty, Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeWidth = 5f * s; strokeCap = Paint.Cap.ROUND; color = SakinaWidgets.COL_PEARL })
                    SakinaWidgets.drawBreathingHalo(c, tx, ty, 26f * s, phase, 0.9f)
                    c.drawRect(tx - 9f * s, ty - 9f * s, tx + 9f * s, ty + 9f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF0B0D12.toInt() })
                    c.drawCircle(cx, cy, 6f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = SakinaWidgets.COL_SAGE_SOFT })
                    c.drawText("القبلة ${SakinaWidgets.arDigits(deg.roundToInt())}°", cx, 310f * sy, SakinaWidgets.tp(26f * s, SakinaWidgets.COL_PEARL, Paint.Align.CENTER, true))
                    val mz = snap.muezzin.ifBlank { "الأذان" }
                    val mp = SakinaWidgets.tp(18f * s, SakinaWidgets.COL_SAGE_SOFT, Paint.Align.CENTER)
                    c.drawText(TextUtils.ellipsize("${next?.name ?: ""} · $mz", mp, wf - 40f * sx, TextUtils.TruncateAt.END).toString(), cx, 350f * sy, mp)
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}
