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
import kotlin.math.floor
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
object AwbahWidgets {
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
    // T-02: a tap flips a widget to its next face (Hijri ↔ Gregorian ↔ Ramadan, …)
    const val ACTION_CYCLE = "app.sakina.app.WIDGET_CYCLE"

    /** The face a cycling widget shows now (0 .. faces-1). Previews always show Face 0. */
    fun face(ctx: Context, key: String, faces: Int): Int =
        if (previewSize != null) 0
        else ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getInt("face_$key", 0).mod(faces)

    /** Signed tap that advances [key]'s face on the provider [cls]. */
    fun cyclePi(ctx: Context, cls: Class<*>, key: String, req: Int): PendingIntent = PendingIntent.getBroadcast(
        ctx, req,
        signed(ctx, Intent(ctx, cls).setAction(ACTION_CYCLE).putExtra("face", key)),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    /** Handles [ACTION_CYCLE] for a provider; true when it consumed the intent. */
    fun handleCycle(ctx: Context, intent: Intent, rerender: () -> Unit): Boolean {
        if (intent.action != ACTION_CYCLE || !trusted(ctx, intent)) return false
        val key = intent.getStringExtra("face")?.takeIf { it.matches(Regex("^[a-z_]{1,24}$")) } ?: return true
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.edit().putInt("face_$key", prefs.getInt("face_$key", 0) + 1).apply()
        try { rerender() } catch (_: Exception) {}
        return true
    }

    /** Small page dots that tell the user the card turns on tap. */
    fun drawFaceDots(c: Canvas, cx: Float, cy: Float, faces: Int, current: Int, r: Float) {
        val gap = r * 3.6f
        val x0 = cx - gap * (faces - 1) / 2f
        for (i in 0 until faces) {
            c.drawCircle(x0 + gap * i, cy, if (i == current) r * 1.25f else r, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (i == current) COL_ORB else ac(0x66AEC0C0)
            })
        }
    }

    /**
     * T-94: where now is among [rows] on a rail: 2.5 is half way from the third to the fourth.
     * From Isha on it is a new lap: it comes in from -0.5 and reaches the first (0) at Fajr.
     */
    fun railAt(rows: List<PrayerEntry>, next: PrayerEntry?, now: Long): Float? {
        if (rows.size < 2 || rows.any { it.millis <= 0L }) return null
        fun part(from: Long, to: Long) = ((now - from).toFloat() / (to - from).coerceAtLeast(1L)).coerceIn(0f, 1f)
        val i = rows.indexOfLast { it.millis <= now }
        return when (i) {
            -1 -> -0.5f + 0.5f * part(rows.last().millis - 86_400_000L, rows.first().millis)
            rows.lastIndex -> -0.5f + 0.5f * part(rows[i].millis, next?.millis ?: (rows.first().millis + 86_400_000L))
            else -> i + part(rows[i].millis, rows[i + 1].millis)
        }
    }

    /** The way already walked on a rail, and the star that nears the next prayer. */
    fun drawWalker(c: Canvas, from: Float, x: Float, y: Float, r: Float, phase: Float) {
        c.drawLine(from, y, x, y, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            strokeWidth = max(1.6f, r * 0.26f); strokeCap = Paint.Cap.ROUND; color = ac(0xE6AEC0C0)
        })
        drawBreathingHalo(c, x, y, r * 2.6f, phase, 0.9f)
        drawOctStar(c, x, y, r * (if (phase < 0.5f) 0.92f else 1.06f), COL_PEARL)
    }

    /** The prayer whose time most recently passed today (not sunrise), if any. */
    fun lastPassed(snap: Snapshot, now: Long): PrayerEntry? =
        todayFive(snap, now).filter { it.millis in 1..now }.maxByOrNull { it.millis }

    /** Today's 5 obligatory prayers; falls back to matching today's date in [Snapshot.upcoming] across midnight. */
    fun todayFive(snap: Snapshot, now: Long): List<PrayerEntry> {
        val nowCal = Calendar.getInstance().apply { timeInMillis = now }
        fun sameLocalDay(ms: Long): Boolean {
            if (ms <= 0L) return false
            val c = Calendar.getInstance().apply { timeInMillis = ms }
            return c.get(Calendar.YEAR) == nowCal.get(Calendar.YEAR) &&
                c.get(Calendar.DAY_OF_YEAR) == nowCal.get(Calendar.DAY_OF_YEAR)
        }
        val fromToday = snap.today.filter { it.key != "sunrise" }
        if (fromToday.isNotEmpty() && fromToday.any { sameLocalDay(it.millis) }) return fromToday
        if (fromToday.isNotEmpty() && fromToday.first().millis > now) return fromToday // T-88: turned to tomorrow
        val fromUpcoming = snap.upcoming.filter { it.key != "sunrise" && sameLocalDay(it.millis) }.take(5)
        if (fromUpcoming.size == 5) return fromUpcoming
        if (fromToday.isNotEmpty()) return fromToday
        return listOf("fajr" to w("fajr", "الفجر"), "dhuhr" to w("dhuhr", "الظهر"), "asr" to w("asr", "العصر"), "maghrib" to w("maghrib", "المغرب"), "isha" to w("isha", "العشاء"))
            .map { PrayerEntry(it.first, it.second, 0L, "--:--") }
    }
    /** Dhikr line in the Today / Dhikr widgets changes every 10 minutes. */
    const val DHIKR_PERIOD_MS = 600_000L

    // AWBAH Core Palette
    const val COL_BG = 0xFF000000.toInt()
    const val COL_SKY_MID = 0xFF06070B.toInt()
    const val COL_PLUM = 0xFF0E1015.toInt()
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

    // ── Accent (the app's «لون الهوية», sent in the widget data) ──────────────
    // AWBAH Sage stays the default identity and is returned untouched; the other
    // presets swap each Sage tone for the same role in that palette (same values
    // as `SK._accents` in lib/theme.dart), keeping every alpha as drawn.
    @Volatile var accent = "sage"
    private val SAGE_TONES = intArrayOf(0x819595, 0xAEC0C0, 0x5C7070, 0x435B5B, 0x3E5656, 0x2E4242)
    private val ACCENT_TONES = mapOf(
        "emerald" to intArrayOf(0x5FA88A, 0x9CCFB8, 0x3E7A62, 0x2F6B54, 0x3D7D64, 0x1F4E3C),
        "sky" to intArrayOf(0x7FA6C9, 0xB3CCE3, 0x51779A, 0x3A5F80, 0x4A7093, 0x27445F),
        "sand" to intArrayOf(0xC2A27A, 0xDCC6A6, 0x8E7450, 0x7A5F3E, 0x8C704B, 0x5A452B),
        "mono" to intArrayOf(0xB8BCC4, 0xDADCE1, 0x7E828B, 0x3F424A, 0x52555E, 0x2A2C32),
    )
    fun ac(c: Int): Int {
        val tones = ACCENT_TONES[accent] ?: return c
        val i = SAGE_TONES.indexOf(c and 0xFFFFFF)
        return if (i < 0) c else (c and 0xFF000000.toInt()) or tones[i]
    }
    fun ac(c: Long): Int = ac(c.toInt())
    val COL_SAGE get() = if (light) ac(0xFF435B5B) else ac(0xFF819595)
    val COL_SAGE_SOFT get() = if (light) ac(0xFF3E5656) else ac(0xFFAEC0C0)
    val COL_SAGE_DEEP get() = if (light) ac(0xFF2E4242) else ac(0xFF5C7070)
    val COL_ORB get() = if (light) 0xFF1F252A.toInt() else 0xFFEDF3F3.toInt()
    val COL_PEARL get() = if (light) 0xFF0E1015.toInt() else 0xFFF2F5F5.toInt()
    val COL_TEXT2 get() = if (light) 0xD6161A1E.toInt() else 0xD6EDF3F3.toInt()
    val COL_TEXT3 get() = if (light) 0xFF4A4E60.toInt() else 0xFF9FA8AB.toInt()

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
    @Volatile private var widgetBold: Typeface? = null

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

    data class PrayerEntry(val key: String, val name: String, val millis: Long, val timeStr: String, val muezzin: String = "")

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
        /** No reading mark yet (the widget says «first step», not «continue»). */
        val wirdFresh: Boolean = false,
        /** T-50: the reading mark's page / juz as numbers (the sub line is in the app language). */
        val wirdPage: Int = 0,
        val wirdJuz: Int = 0,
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
            out.add(PrayerEntry(o.optString("k", ""), o.optString("n", ""), o.optLong("t", 0L), o.optString("s", ""), o.optString("m", "")))
        }
        return out
    }

    fun fmtMillis12h(millis: Long): String {
        if (millis <= 0L) return "--:--"
        val cal = Calendar.getInstance().apply { timeInMillis = millis }
        val h24 = cal.get(Calendar.HOUR_OF_DAY)
        val h12 = if (h24 % 12 == 0) 12 else h24 % 12
        val m = cal.get(Calendar.MINUTE).toString().padStart(2, '0')
        val ampm = if (h24 < 12) w("am", "ص") else w("pm", "م")
        return "$h12:$m $ampm"
    }

    // ---- T-50: the app language (published by Dart through NativeText), read once per render ----
    @Volatile var lang: String = "ar"
    @Volatile private var words: org.json.JSONObject? = null
    val isAr: Boolean get() = lang == "ar"
    /** Left-to-right languages lay text out LTR; Arabic, Urdu and Persian stay RTL. */
    @Volatile var rtl: Boolean = true

    fun useLanguage(ctx: Context) {
        lang = NativeText.lang(ctx)
        rtl = NativeText.rtl(ctx)
        words = if (lang == "ar") null else NativeText.words(ctx)
    }

    /** A widget word in the app language; Arabic is the literal itself. */
    fun w(key: String, ar: String): String =
        if (isAr) ar else words?.optString(key, "")?.takeIf { it.isNotBlank() }?.take(120) ?: ar

    /** A template with {0}, {1}… filled in (Arabic uses the literal template, so it reads exactly as before). */
    fun wt(key: String, ar: String, vararg args: Any): String {
        var out = w(key, ar)
        args.forEachIndexed { i, a -> out = out.replace("{$i}", a.toString()) }
        return out
    }

    /**
     * Digits for the widget's language: Arabic-Indic ٠-٩ for Arabic (as always), the Persian/Urdu
     * forms ۰-۹ for fa/ur, and plain digits for every other language (natural LTR order: 10 -> ١٠).
     */
    fun arDigits(text: String): String {
        val zero = when (lang) { "ar" -> '٠'; "fa", "ur" -> '۰'; else -> return text }
        return buildString(text.length) {
            for (ch in text) {
                if (ch in '0'..'9') append((zero.code + (ch - '0')).toChar())
                else append(ch)
            }
        }
    }

    fun arDigits(n: Int): String = arDigits(n.toString())

    /**
     * At widget sizes the middle dot «·» is the same shape as the Arabic zero
     * «٠», so «الآية ١ · صفحة ١» reads «الآية ١٠ صفحة ١٠». Next to a number
     * the separator becomes the Arabic comma «،» + two spaces (a final letter
     * such as ـه swallows one space at this size). Between words it stays.
     */
    fun sepAr(text: String): String = if (!isAr) text else text
        .replace(Regex("(?<=[٠-٩0-9])\\s*·\\s*"), "،  ")
        .replace(Regex("\\s*·\\s*(?=[٠-٩0-9])"), "،  ")
    /** "4 ديسمبر 2026" → "٤ ديسمبر  ٢٠٢٦": the final ر's tail swallows a single space before the year. */
    fun gregAr(greg: String): String = arDigits(greg).replace(Regex(" (?=[٠-٩]{4})"), "  ")
    /**
     * Draws one line with a forced RTL paragraph. Canvas.drawText lays mixed lines such as
     * "١٤٤٨ هـ · ٤ ديسمبر ٢٠٢٦" out left-to-right (wrong order, year glued to the month);
     * StaticLayout with [TextDirectionHeuristics.RTL] runs the full bidi algorithm.
     * [y] is the baseline and [p]'s textAlign is honoured, exactly like drawText.
     */
    /** RTL exactly as before for Arabic; other languages follow the text's first strong letter. */
    /** Chronological strips run right-to-left in RTL languages and left-to-right otherwise (T-50). */
    fun slot(i: Int, n: Int): Int = if (rtl) i else n - 1 - i

    fun textDir(): android.text.TextDirectionHeuristic =
        if (isAr) TextDirectionHeuristics.RTL else TextDirectionHeuristics.FIRSTSTRONG_LTR

    fun drawRtl(c: Canvas, text: CharSequence, x: Float, y: Float, p: Paint) {
        if (text.isEmpty()) return
        val tp = TextPaint(p).apply { textAlign = Paint.Align.LEFT }
        val w = kotlin.math.ceil(Layout.getDesiredWidth(text, tp)).toInt() + 2
        val sl = StaticLayout.Builder.obtain(text, 0, text.length, tp, w)
            .setTextDirection(textDir())
            .setAlignment(Layout.Alignment.ALIGN_NORMAL)
            .setIncludePad(false)
            .setMaxLines(1)
            .build()
        val left = when (p.textAlign) {
            Paint.Align.RIGHT -> x - w
            Paint.Align.CENTER -> x - w / 2f
            else -> x
        }
        val save = c.save()
        c.translate(left, y - sl.getLineBaseline(0))
        sl.draw(c)
        c.restoreToCount(save)
    }
    fun arDigits(n: Long): String = arDigits(n.toString())

    /** Parses an integer written with either Arabic-Indic (٠-٩) or ASCII (0-9) digits. */
    fun parseArInt(text: String): Int? = buildString(text.length) {
        for (ch in text) {
            when (ch) {
                in '0'..'9' -> append(ch)
                in '٠'..'٩' -> append(('0'.code + (ch - '٠')).toChar())
                in '۰'..'۹' -> append(('0'.code + (ch - '۰')).toChar())
            }
        }
    }.toIntOrNull()

    /** Arabic lunar phase label matching `MoonPhase.nameAr` in `lib/data/astro.dart`. */
    fun moonPhaseNameAr(k: Double, waxing: Boolean): String = when {
        k < 0.0 -> AwbahWidgets.w("moonTonight", "القمر الليلة")
        k < 0.03 -> AwbahWidgets.w("moonNew", "محاق")
        k > 0.97 -> AwbahWidgets.w("moonFull", "بدر")
        abs(k - 0.5) < 0.06 -> if (waxing) AwbahWidgets.w("moonFirstQ", "تربيع أول") else AwbahWidgets.w("moonLastQ", "تربيع ثانٍ")
        k < 0.5 -> if (waxing) AwbahWidgets.w("moonWaxCres", "هلال متزايد") else AwbahWidgets.w("moonWanCres", "هلال متناقص")
        else -> if (waxing) AwbahWidgets.w("moonWaxGib", "أحدب متزايد") else AwbahWidgets.w("moonWanGib", "أحدب متناقص")
    }

    fun drawCrescent(c: Canvas, cx: Float, cy: Float, r: Float, color: Int) {
        val moon = Path().apply { addCircle(cx, cy, r, Path.Direction.CW) }
        val cut = Path().apply { addCircle(cx + r * 0.44f, cy - r * 0.22f, r * 0.84f, Path.Direction.CW) }
        moon.op(cut, Path.Op.DIFFERENCE)
        c.drawPath(moon, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color })
    }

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
        previewSize?.let { theme = THEME_OBSIDIAN; cellDp = it.first / 3 to it.second / 3; return it }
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
        cellDp = if (dpW > 0 && dpH > 0) dpW to dpH else NO_CELL
        val refW = if (dpW > 0) dpW.toDouble() else defaultW.toDouble()
        val refH = if (dpH > 0) dpH.toDouble() else defaultH.toDouble()
        val scale = sqrt(cappedArea / (refW * refH))
        val w = (refW * scale).toInt().coerceIn(260, 1200)
        val h = (refH * scale).toInt().coerceIn(100, 1200)
        return w to h
    }

    private val NO_CELL = 10_000 to 10_000

    /** The size in dp of the card [cellPixels] measured last (huge when the launcher doesn't say). */
    @Volatile var cellDp: Pair<Int, Int> = NO_CELL

    /** Less room than the full card needs: draw its [SmallWidgets] face. */
    fun small(minW: Int, minH: Int): Boolean = cellDp.first < minW || cellDp.second < minH

    /** Debug-only picker-preview capture (MainActivity `awbah.renderPreviews`). */
    @Volatile var previewSize: Pair<Int, Int>? = null
    @Volatile var previewSink: ((Bitmap) -> Unit)? = null
    /** Debug-only: widgets that put live TextViews over the bitmap hand over the whole RemoteViews. */
    @Volatile var previewRemote: ((RemoteViews) -> Unit)? = null

    /** Arabic draws exactly as designed; longer languages get lines fitted to the card. */
    fun canvasFor(bmp: Bitmap): Canvas = if (isAr) Canvas(bmp) else FitCanvas(bmp)

    /**
     * T-50: Latin / Cyrillic / Bengali lines run longer than the Arabic the cards were drawn for.
     * Any single line that would cross the card's edge is shrunk (down to 72%), then ellipsized.
     */
    class FitCanvas(bmp: Bitmap) : Canvas(bmp) {
        private val cardW = bmp.width.toFloat()
        override fun drawText(text: String, x: Float, y: Float, paint: Paint) {
            val edge = cardW * 0.035f
            val room = when (paint.textAlign) {
                Paint.Align.RIGHT -> x - edge
                Paint.Align.LEFT -> cardW - edge - x
                else -> 2f * min(x, cardW - x) - 2f * edge
            }
            if (room <= 0f || paint.measureText(text) <= room) { super.drawText(text, x, y, paint); return }
            val p = TextPaint(paint)
            val floor = p.textSize * 0.72f
            while (p.textSize > floor && p.measureText(text) > room) p.textSize -= 0.5f
            val shown = if (p.measureText(text) > room) TextUtils.ellipsize(text, p, room, TextUtils.TruncateAt.END).toString() else text
            super.drawText(shown, x, y, p)
        }
    }

    fun bindFlipperFrames(
        ctx: Context,
        layoutId: Int,
        w: Int,
        h: Int,
        drawFrame: (Canvas, Float) -> Unit,
    ): RemoteViews {
        val bmpA = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        drawFrame(canvasFor(bmpA), 0f)
        previewSink?.invoke(bmpA)
        val bmpB = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        drawFrame(canvasFor(bmpB), 1f)
        return RemoteViews(ctx.packageName, layoutId).apply {
            setImageViewBitmap(R.id.w_img_a, bmpA)
            setImageViewBitmap(R.id.w_img_b, bmpB)
            if (layoutId == R.layout.sakina_widget_img) {
                setViewVisibility(R.id.w_split_overlay, android.view.View.GONE)
            }
        }
    }

    /** Start of the day the ticks made on a widget belong to. */
    const val TICKS_DAY = "local_prayed_from"

    /** The entry of "days" that [now] falls in; null for data saved by an older version. */
    private fun currentDay(obj: JSONObject, now: Long): JSONObject? {
        val days = obj.optJSONArray("days") ?: return null
        var cur = days.optJSONObject(0)
        for (i in 1 until days.length()) {
            val d = days.optJSONObject(i) ?: continue
            if (d.optLong("from", Long.MAX_VALUE) <= now) cur = d
        }
        return cur
    }

    /** Remembers a tick made on a widget, for the current day only. */
    fun tickPrayer(ctx: Context, prayer: String, on: Boolean) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val obj = try { JSONObject(prefs.getString("data", "{}") ?: "{}") } catch (_: Exception) { JSONObject() }
        val from = currentDay(obj, System.currentTimeMillis())?.optLong("from", 0L) ?: 0L
        val ed = prefs.edit()
        if (prefs.getLong(TICKS_DAY, 0L) != from) {
            for (k in listOf("fajr", "dhuhr", "asr", "maghrib", "isha")) ed.remove("local_prayed_$k")
        }
        ed.putLong(TICKS_DAY, from).putBoolean("local_prayed_$prayer", on).apply()
    }

    fun load(ctx: Context): Snapshot {
        useLanguage(ctx)
        loadWidgetFonts(ctx)
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString("data", "{}") ?: "{}"
        val obj = try {
            if (raw.trim().startsWith("[")) JSONObject().put("upcoming", JSONArray(raw)) else JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
        accent = obj.optString("accent", "sage")
        // T-80: the app sends the coming days ready-made; the widget picks its own day, so
        // the date, times and ticks turn over at midnight even if AWBAH is never opened.
        val now = System.currentTimeMillis()
        val day = currentDay(obj, now)
        val dayFrom = day?.optLong("from", 0L) ?: 0L
        val savedToday = day == null || dayFrom == obj.optJSONArray("days")?.optJSONObject(0)?.optLong("from", 0L)
        fun dayStr(k: String): String = (day ?: obj).optString(k, "")
        val upcoming = parseEntries(obj.optJSONArray("upcoming"))
        val today = parseEntries((day ?: obj).optJSONArray("today"))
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
        val pObj = if (savedToday) obj.optJSONObject("prayed") else null
        val localTicks = prefs.getLong(TICKS_DAY, 0L) == dayFrom
        for (k in listOf("fajr", "dhuhr", "asr", "maghrib", "isha")) {
            val localKey = "local_prayed_$k"
            prayedMap[k] = if (localTicks && prefs.contains(localKey)) prefs.getBoolean(localKey, false) else (pObj?.optBoolean(k, false) ?: false)
        }
        val hour = if (dayFrom > 0L) ((now - dayFrom) / 3_600_000L).toInt() else -1
        val part = when (hour) {
            in 4..11 -> "morning"; in 12..14 -> "general"; in 15..20 -> "evening"; else -> "sleep"
        }
        val dhikrArr = (if (hour >= 0) obj.optJSONObject("dhikrSets")?.optJSONArray(part) else null)
            ?: obj.optJSONArray("dhikrList")
        val dhikrList = mutableListOf<Triple<String, String, String>>()
        if (dhikrArr != null) {
            for (i in 0 until dhikrArr.length()) {
                val d = dhikrArr.optJSONObject(i) ?: continue
                dhikrList.add(Triple(d.optString("c", "ذكر"), d.optString("t", ""), d.optString("s", "")))
            }
        }
        if (dhikrList.isEmpty()) {
            dhikrList.add(Triple(AwbahWidgets.w("dhikrOfTime", "ذكر الوقت"), "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ", "متفق عليه"))
        }
        // Auto-rotates every 10 minutes; a tap (ACTION_DHIKR_NEXT) adds a manual offset on top.
        val idx = (prefs.getInt("dhikr_idx", 0) + (now / DHIKR_PERIOD_MS).toInt())
            .mod(dhikrList.size)
        val curD = dhikrList[idx]
        val ayah = day?.optJSONObject("ayah") ?: obj.optJSONObject("ayah")
        val tasbihBase = obj.optInt("tasbih", 0)
        val tasbihDelta = prefs.getInt("tasbih_delta", 0)
        return Snapshot(
            upcoming = upcoming,
            today = today,
            city = obj.optString("city", "").ifBlank { AwbahWidgets.w("cairo", "القاهرة") },
            nextAfterName = obj.optString("nextAfterName", ""),
            nextAfterTime = obj.optString("nextAfterTime", ""),
            imsak = dayStr("imsak").ifBlank { fallbackImsak },
            duha = dayStr("duha").ifBlank { fallbackDuha },
            lastThird = dayStr("lastThird").ifBlank { fallbackLastThird },
            streak = max(0, obj.optInt("streak", 0)),
            hijriDay = dayStr("hijriDay"),
            hijriMonth = dayStr("hijriMonth"),
            hijriYear = dayStr("hijriYear"),
            greg = dayStr("greg"),
            weekday = dayStr("weekday"),
            ramadanDays = (day ?: obj).optInt("ramadanDays", -1),
            prayed = prayedMap,
            tasbih = max(0, tasbihBase + tasbihDelta),
            wirdTitle = obj.optString("wirdTitle", "ابدأ من الفاتحة"),
            wirdSub = obj.optString("wirdSub", "الآية ١ · صفحة ١ · الجزء ١"),
            wirdFresh = obj.optBoolean("wirdFresh", !obj.has("wirdSub")),
            wirdPage = obj.optInt("wirdPage", 0),
            wirdJuz = obj.optInt("wirdJuz", 0),
            wirdRoute = obj.optString("wirdRoute", "quran:1:1"),
            dhikrIndex = idx,
            dhikrCat = curD.first,
            dhikrText = curD.second,
            dhikrSource = curD.third,
            moonK = (day ?: obj).optDouble("moonK", -1.0),
            moonWax = (day ?: obj).optBoolean("moonWax", true),
            ayahText = ayah?.optString("t", "") ?: "",
            ayahSurah = ayah?.optString("sn", "") ?: "",
            ayahS = ayah?.optInt("s", 1) ?: 1,
            ayahA = ayah?.optInt("a", 1) ?: 1,
            lat = obj.optDouble("lat", 30.0444),
            lng = obj.optDouble("lng", 31.2357),
            muezzin = upcoming.firstOrNull { it.millis > now }?.muezzin?.ifBlank { null } ?: obj.optString("muezzin", ""),
            dhikrList = dhikrList,
        )
    }

    /**
     * T-88: what the widgets you tick show. Isha is the day's last prayer, so once it
     * is marked they turn to the next day at once — its times, its date, fresh ticks —
     * instead of waiting for midnight. The ticks of the day just finished stay saved.
     */
    fun loadBoard(ctx: Context): Snapshot {
        val snap = load(ctx)
        val now = System.currentTimeMillis()
        val isha = snap.today.firstOrNull { it.key == "isha" }?.millis ?: 0L
        if (snap.prayed["isha"] != true || isha !in 1..now) return snap
        val days = try {
            JSONObject(ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("data", "{}") ?: "{}").optJSONArray("days")
        } catch (_: Exception) { null } ?: return snap
        val next = (0 until days.length()).mapNotNull { days.optJSONObject(it) }
            .firstOrNull { it.optLong("from", 0L) > now } ?: return snap
        val rows = parseEntries(next.optJSONArray("today"))
        if (rows.none { it.key == "fajr" && it.millis > now }) return snap
        return snap.copy(
            today = rows,
            prayed = mutableMapOf(),
            hijriDay = next.optString("hijriDay", ""),
            hijriMonth = next.optString("hijriMonth", ""),
            hijriYear = next.optString("hijriYear", ""),
            greg = next.optString("greg", ""),
            weekday = next.optString("weekday", ""),
        )
    }

    fun save(ctx: Context, json: String) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val ed = prefs.edit().putString("data", json).putInt("tasbih_delta", 0).remove(TICKS_DAY)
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
        return if (h > 0) arDigits("$h:${m.toString().padStart(2, '0')}") else wt("minShort", "{0} د", arDigits(m))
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
        if (!isAr) return when {
            h > 0 && m > 0 -> wt("inHM", "بعد {0} س و{1} د", arDigits(h), arDigits(m))
            h > 0 -> wt("inH", "بعد {0} س", arDigits(h))
            m > 0 -> wt("inM", "بعد {0} د", arDigits(m))
            else -> w("adhanNow", "حان الأذان الآن")
        }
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
        if (widgetRegular != null && widgetMedium != null && widgetBold != null) return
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
            // titles / big numbers: the app's own ThmanyahSans Bold (was Medium)
            if (widgetBold == null) {
                widgetBold = runCatching {
                    Typeface.createFromAsset(ctx.assets, "fonts/ThmanyahSans-Bold.otf")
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

    /** The last full drawing: which dhikr turn, which next prayer, which day. */
    private var lastFull = ""

    private fun turn(ctx: Context, now: Long): String {
        val snap = load(ctx)
        return "${now / DHIKR_PERIOD_MS}|${snap.next(now)?.millis}|${snap.hijriDay}"
    }

    /** One step of the clock: the widgets with something that walks, or all of them when more than the time changed. */
    fun tick(ctx: Context) = refreshAll(ctx, onlyMoving = lastFull.isNotEmpty() && lastFull == turn(ctx, System.currentTimeMillis()))

    fun refreshAll(ctx: Context, onlyMoving: Boolean = false) {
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
        if (onlyMoving) return scheduleTick(ctx)
        lastFull = turn(ctx, System.currentTimeMillis())
        upd(HijriWidget::class.java, HijriWidget::render)
        upd(TransparentLineWidget::class.java, TransparentLineWidget::render)
        upd(DhikrWidget::class.java, DhikrWidget::render)
        upd(TasbihWidget::class.java, TasbihWidget::render)
        upd(WirdWidget::class.java, WirdWidget::render)
        upd(PrayedWidget::class.java, PrayedWidget::render)
        upd(AyahWidget::class.java, AyahWidget::render)
        upd(NightTimesWidget::class.java, NightTimesWidget::render)
        upd(QiblaWidget::class.java, QiblaWidget::render)
        scheduleTick(ctx)
    }

    private val providers = listOf(
        SakinaWidget::class.java, FivePrayersWidget::class.java, SunPathWidget::class.java, TodayWidget::class.java,
        HijriWidget::class.java, TransparentLineWidget::class.java, DhikrWidget::class.java, TasbihWidget::class.java,
        WirdWidget::class.java, PrayedWidget::class.java, AyahWidget::class.java, NightTimesWidget::class.java,
        QiblaWidget::class.java,
    )

    /** When the widgets next need drawing: a step of the clock, a prayer, or a new day. */
    private fun nextTick(ctx: Context, now: Long): Long {
        val obj = try {
            JSONObject(ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("data", "{}") ?: "{}")
        } catch (_: Exception) { JSONObject() }
        val prayer = parseEntries(obj.optJSONArray("upcoming")).firstOrNull { it.millis > now }?.millis
        // small steps, and smaller ones in the last half hour before a prayer
        val step = if (prayer != null && prayer - now <= 1_800_000L) 60_000L else 300_000L
        var at = (now / step + 1) * step + 500
        if (prayer != null) at = min(at, prayer + 1500)
        val days = obj.optJSONArray("days")
        for (i in 0 until (days?.length() ?: 0)) {
            val from = days!!.optJSONObject(i)?.optLong("from", 0L) ?: 0L
            if (from > now) { at = min(at, from + 1500); break }
        }
        return at
    }

    /**
     * T-80: one alarm keeps every widget moving. It is non-wakeup, so it never wakes a
     * sleeping phone: it fires as soon as the screen comes on. Exact where allowed,
     * because a plain alarm may be held back for up to an hour (Isha → Fajr).
     */
    fun scheduleTick(ctx: Context) {
        val m = AppWidgetManager.getInstance(ctx)
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = PendingIntent.getBroadcast(
            ctx, 21,
            signed(ctx, Intent(ctx, DhikrWidget::class.java).setAction(ACTION_DHIKR_TICK)),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        if (providers.none { m.getAppWidgetIds(ComponentName(ctx, it)).isNotEmpty() }) {
            am.cancel(pi)
            return
        }
        val at = nextTick(ctx, System.currentTimeMillis())
        val exact = android.os.Build.VERSION.SDK_INT < android.os.Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        try {
            if (exact) am.setExact(AlarmManager.RTC, at, pi) else am.set(AlarmManager.RTC, at, pi)
        } catch (_: SecurityException) {
            am.set(AlarmManager.RTC, at, pi)
        }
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
    fun drawCelestialMandala(c: Canvas, cx: Float, cy: Float, r: Float, phase: Float, alphaColor: Int = ac(0x24AEC0C0)) {
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = max(1f, r * 0.016f)
            // T-31: half as loud — an ornament behind text, never competing with it
            color = (((alphaColor ushr 24) / 2) shl 24) or (alphaColor and 0x00FFFFFF)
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
            if (idx % 3 != 0) continue // T-31: a calmer, more premium sky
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
                    color = ac(0x77AEC0C0)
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
        c.drawPath(backHill, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x550E1015 })
        val frontHill = Path().apply {
            moveTo(0f, h * 0.92f)
            cubicTo(w * 0.35f, h * 0.84f, w * 0.72f, h * 0.96f, w, h * 0.87f)
            lineTo(w, h)
            lineTo(0f, h)
            close()
        }
        c.drawPath(frontHill, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x8806070B.toInt() })
    }

    fun drawBreathingHalo(c: Canvas, cx: Float, cy: Float, baseR: Float, phase: Float, intensity: Float = 1f) {
        val r = baseR * (if (phase < 0.5f) 0.90f else 1.16f)
        val a0 = ((if (phase < 0.5f) 0x62 else 0x8A) * intensity).toInt().coerceIn(0, 255)
        val a1 = ((if (phase < 0.5f) 0x26 else 0x3E) * intensity).toInt().coerceIn(0, 255)
        c.drawCircle(cx, cy, r, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                cx, cy, max(8f, r),
                intArrayOf(ac((a0 shl 24) or 0xAEC0C0), ac((a1 shl 24) or 0x819595), ac(0x00819595)),
                floatArrayOf(0f, 0.52f, 1f),
                Shader.TileMode.CLAMP,
            )
        })
    }

    fun drawCornerRosettes(c: Canvas, w: Float, h: Float, inset: Float, radius: Float, phase: Float = 0f) {
        if (min(w, h) < 120f) return
        val sw = max(1.2f, radius * 0.13f)
        val col = if (phase < 0.5f) ac(0x96AEC0C0) else 0xBBEDF3F3.toInt()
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
                    if (theme == THEME_OBSIDIAN) intArrayOf(withAlpha(0x000000, topA), withAlpha(0x050609, midA), withAlpha(0x0C0E13, midA), withAlpha(0x000000, botA)) else b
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
                    if (phase < 0.5f) ac(0x4C819595) else ac(0x66AEC0C0),
                    ac(0x1E819595),
                    ac(0x00819595),
                ),
                floatArrayOf(0f, 0.48f, 1f),
                Shader.TileMode.CLAMP,
            )
        })
        c.drawRect(rect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.12f, h * 0.90f, glowR * 0.72f,
                intArrayOf(0x28687C7C, 0x100E1015, 0x00000000),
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
        rosettes: Boolean = false, // T-31: corner rosettes read as gears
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
                intArrayOf(0x5CEDF3F3, ac(0x26AEC0C0), 0x26696773, ac(0x38819595)),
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
                    ac(0xCCAEC0C0),
                    0xA6696773.toInt(),
                    ac(0xBB819595),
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

    /** T-31: filled 8-point star (two squares, one turned 45°) — AWBAH's mark. */
    fun drawOctStar(c: Canvas, cx: Float, cy: Float, r: Float, color: Int) {
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
        val d = r * 0.70710677f
        val save = c.save()
        c.drawRect(cx - d, cy - d, cx + d, cy + d, p)
        c.rotate(45f, cx, cy)
        c.drawRect(cx - d, cy - d, cx + d, cy + d, p)
        c.restoreToCount(save)
    }

    /** Draws an inner frosted iOS 26 Liquid Glass pill/capsule matching `Glass` in `lib/theme.dart`. */
    fun drawGlassPill(c: Canvas, rect: RectF, radius: Float, active: Boolean = false, phase: Float = 0f) {
        c.drawRoundRect(rect, radius, radius, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                rect.left, rect.top, rect.right, rect.bottom,
                if (active) {
                    if (phase < 0.5f) ac(0x6E5C7070) else ac(0x84819595)
                } else {
                    0x780E1015
                },
                if (active) 0x6E0E1015 else 0x6E06070B,
                Shader.TileMode.CLAMP,
            )
        })
        c.drawRoundRect(rect, radius, radius, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = if (active) 1.9f else 1.4f
            shader = LinearGradient(
                rect.left, rect.top, rect.right, rect.bottom,
                if (active) 0xDDEDF3F3.toInt() else ac(0x99AEC0C0),
                if (active) ac(0xAA819595) else 0x55696773,
                Shader.TileMode.CLAMP,
            )
        })
    }

    /** [p] made just small enough for [text] to stay inside [room]. */
    fun fitted(text: String, p: TextPaint, room: Float): TextPaint {
        while (p.textSize > 6f && p.measureText(text) > room) p.textSize -= 0.5f
        return p
    }

    /** A cell taller than the design has room to spare: how much the words may grow into it (1..1.28). */
    fun tall(sx: Float, sy: Float): Float = 1f + 0.28f * ((sy / sx - 1f) / 0.55f).coerceIn(0f, 1f)

    fun tp(size: Float, color: Int, align: Paint.Align = Paint.Align.RIGHT, bold: Boolean = false): TextPaint =
        TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = size
            this.color = color
            textAlign = align
            typeface = if (bold) {
                widgetBold ?: widgetMedium ?: Typeface.create("sans-serif-medium", Typeface.NORMAL)
            } else {
                widgetRegular ?: Typeface.create("sans-serif", Typeface.NORMAL)
            }
        }
}

/** 1. الصلاة الجاية: next prayer, adhan time, live 1s chronometer, next-after footer & 2-phase living sky. */
class SakinaWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == AwbahWidgets.ACTION_REFRESH && AwbahWidgets.trusted(context, intent)) AwbahWidgets.refreshAll(context)
    }

    companion object {
        const val ACTION_REFRESH = AwbahWidgets.ACTION_REFRESH
        fun save(context: Context, json: String) = AwbahWidgets.save(context, json)
        fun refreshAll(context: Context) = AwbahWidgets.refreshAll(context)

        fun render(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.load(context)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val nextAfter = snap.nextAfter(now)
            val name = next?.name ?: AwbahWidgets.w("awbah", "أوبة")
            val time = if (next != null) AwbahWidgets.wt("adhanAt", "الأذان {0}", AwbahWidgets.arDigits(next.timeStr)) else AwbahWidgets.w("openToSet", "افتح التطبيق لضبط المواقيت")
            val afterLine = if (nextAfter != null && nextAfter.first.isNotBlank()) {
                AwbahWidgets.sepAr(AwbahWidgets.wt("nextIs", "الصلاة التالية: {0}  ·  {1}", nextAfter.first, AwbahWidgets.arDigits(nextAfter.second)))
            } else {
                "${AwbahWidgets.arDigits(snap.hijriDay)} ${snap.hijriMonth}".trim()
            }
            val target = next?.millis ?: 0L
            // T-94: how much of the way from the last prayer to the next is behind us
            val five = AwbahWidgets.todayFive(snap, now)
            val walked = AwbahWidgets.railAt(five, next, now)?.let { if (it < 0f) (it + 0.5f) * 2f else it - floor(it) }
            val open = AwbahWidgets.openIntent(context, reqCode = 10)
            // T-02: if the prayer that just passed isn't ticked yet, the card asks — one tap marks it prayed.
            val due = AwbahWidgets.lastPassed(snap, now)?.takeIf { snap.prayed[it.key] != true }
            val tap = if (due != null) PendingIntent.getBroadcast(
                context, 70,
                AwbahWidgets.signed(context, Intent(context, PrayedWidget::class.java)
                    .setAction(AwbahWidgets.ACTION_PRAYED_TOGGLE).putExtra("prayer", due.key)),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            ) else open
            val afterShown = if (due != null) AwbahWidgets.wt("prayedAsk", "صلّيت {0}؟ المس للتأكيد ✓", due.name) else afterLine

            val isFriday = Calendar.getInstance().apply { timeInMillis = now }.get(Calendar.DAY_OF_WEEK) == Calendar.FRIDAY
            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(context, manager, id, 560, 350)
                if (AwbahWidgets.small(215, 130)) {
                    // T-84: one cell is enough for the prayer, its countdown and its time
                    val b = SmallWidgets.box(w)
                    val shown = if (next?.key == "dhuhr" && isFriday) AwbahWidgets.w("jumuah", "الجمعة") else name
                    val v = AwbahWidgets.bindFlipperFrames(context, R.layout.widget_small_clock, w, h) { c, phase ->
                        SmallWidgets.next(c, b, phase, shown, if (next != null) AwbahWidgets.arDigits(next.timeStr) else AwbahWidgets.w("openAwbah", "افتح أوبة"))
                    }
                    SmallWidgets.clock(context, v, b, target, now, b.h * 0.38f, b.h * 0.72f, SmallWidgets.nextClock(b))
                    v.setOnClickPendingIntent(R.id.w_root, open)
                    val shot = AwbahWidgets.previewRemote
                    if (shot != null) shot(v) else manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 560f; val sy = h / 350f; val s = min(sx, sy)
                val v = AwbahWidgets.bindFlipperFrames(context, R.layout.sakina_widget, w, h) { c, phase ->
                    val wf = w.toFloat(); val hf = h.toFloat()
                    AwbahWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, wf * 0.78f, hf * 0.44f, showHills = true)
                    AwbahWidgets.drawCelestialMandala(c, wf * 0.78f, hf * 0.46f, 88f * s, phase, ac(0x22AEC0C0))
                    AwbahWidgets.drawBreathingHalo(c, wf * 0.78f, hf * 0.46f, 96f * s, phase, 0.85f)

                    // Top row: right «الصلاة القادمة» pill, hairline, left city pill — drawn in ThmanyahSans
                    val pillH = 34f * sy
                    val pillY = 20f * sy
                    val rightLabel = AwbahWidgets.w("nextPrayer", "الصلاة القادمة")
                    val rp = AwbahWidgets.tp(17.5f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER, bold = true)
                    val rpW = rp.measureText(rightLabel) + 34f * sx
                    val rRect = RectF(wf - 24f * sx - rpW, pillY, wf - 24f * sx, pillY + pillH)
                    AwbahWidgets.drawGlassPill(c, rRect, pillH / 2f, active = true, phase = phase)
                    c.drawText(rightLabel, rRect.centerX(), rRect.centerY() + 6f * sy, rp)

                    val cityLabel = snap.city.ifBlank { AwbahWidgets.w("cairo", "القاهرة") }
                    val lp = AwbahWidgets.tp(16.5f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, bold = false)
                    val lpW = min(wf * 0.34f, lp.measureText(cityLabel) + 30f * sx)
                    val lRect = RectF(24f * sx, pillY, 24f * sx + lpW, pillY + pillH)
                    AwbahWidgets.drawGlassPill(c, lRect, pillH / 2f, active = false, phase = phase)
                    val shownCity = TextUtils.ellipsize(cityLabel, lp, lpW - 18f * sx, TextUtils.TruncateAt.END).toString()
                    c.drawText(shownCity, lRect.centerX(), lRect.centerY() + 6f * sy, lp)

                    if (rRect.left - lRect.right > 24f * sx) {
                        c.drawLine(lRect.right + 12f * sx, pillY + pillH / 2f, rRect.left - 12f * sx, pillY + pillH / 2f, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            color = ac(0x44819595); strokeWidth = max(1f, 1.4f * s)
                        })
                    }

                    // Middle right column: prayer name + adhan time (ThmanyahSans)
                    val shownName = if (next?.key == "dhuhr" && isFriday) AwbahWidgets.w("jumuah", "الجمعة") else name
                    c.drawText(shownName, wf - 26f * sx, 168f * sy, AwbahWidgets.tp(42f * s, AwbahWidgets.COL_PEARL, Paint.Align.RIGHT, bold = true))
                    AwbahWidgets.drawRtl(c, time, wf - 26f * sx, 208f * sy, AwbahWidgets.tp(19.5f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT, bold = false))

                    // Middle left label under live Chronometer
                    c.drawText(AwbahWidgets.w("timeLeft", "الوقت المتبقي"), 26f * sx, 208f * sy, AwbahWidgets.tp(16.5f * s, AwbahWidgets.COL_TEXT3, Paint.Align.LEFT, bold = false))

                    // Bottom divider + next-after / pray-confirm prompt (ThmanyahSans RTL)
                    c.drawLine(24f * sx, hf - 64f * sy, wf - 24f * sx, hf - 64f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = 0x44696773; strokeWidth = max(1f, 1.4f * s)
                    })
                    if (walked != null) {
                        val a = if (AwbahWidgets.rtl) wf - 24f * sx else 24f * sx
                        val z = wf - a
                        c.drawCircle(z, hf - 64f * sy, 5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 1.8f * s; color = AwbahWidgets.COL_PEARL })
                        AwbahWidgets.drawWalker(c, a, a + (z - a) * walked, hf - 64f * sy, 8f * s, phase)
                    }
                    val footCol = if (due != null) AwbahWidgets.COL_ORB else AwbahWidgets.COL_SAGE_SOFT
                    val footPaint = AwbahWidgets.tp(17.5f * s, footCol, Paint.Align.RIGHT, bold = due != null)
                    val footTxt = TextUtils.ellipsize(afterShown, footPaint, wf - 52f * sx, TextUtils.TruncateAt.END).toString()
                    AwbahWidgets.drawRtl(c, footTxt, wf - 26f * sx, hf - 26f * sy, footPaint)
                }
                v.setTextColor(R.id.w_count, AwbahWidgets.COL_PEARL)
                if (target > 0) {
                    v.setChronometer(R.id.w_count, SystemClock.elapsedRealtime() + (target - now), null, true)
                    v.setChronometerCountDown(R.id.w_count, true)
                } else {
                    v.setChronometer(R.id.w_count, SystemClock.elapsedRealtime(), "--:--", false)
                }
                v.setOnClickPendingIntent(R.id.w_root, tap)
                val preview = AwbahWidgets.previewRemote
                if (preview != null) { preview(v); continue }
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 2. الخمس صلوات: horizontal Liquid Glass strip of the 5 obligatory prayers with breathing active halo. */
class FivePrayersWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == AwbahWidgets.ACTION_REFRESH && AwbahWidgets.trusted(context, intent)) {
            val m = AppWidgetManager.getInstance(context)
            val ids = m.getAppWidgetIds(ComponentName(context, FivePrayersWidget::class.java))
            if (ids.isNotEmpty()) render(context, m, ids)
        }
    }

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.loadBoard(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val five = AwbahWidgets.todayFive(snap, now)
            val open = AwbahWidgets.openIntent(ctx, reqCode = 11)
            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 780, 210)
                val sx = w / 780f; val sy = h / 210f; val s = min(sx, sy)
                val ts = s * AwbahWidgets.tall(sx, sy)
                val nextIdx = five.indexOfFirst { next != null && (it.key == next.key || it.name == next.name) }.coerceAtLeast(0)
                val padX = 20f * sx
                val colW = (w - padX * 2f) / 5f
                val activeCx = w - padX - colW * (AwbahWidgets.slot(nextIdx, 5) + 0.5f)

                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.widget_five_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, w.toFloat(), h.toFloat(), 44f * s, phase, activeCx, h * 0.52f)
                    val at = AwbahWidgets.railAt(five, next, now)
                    // one size for the five names: the longest decides
                    val nameSize = five.minOfOrNull { AwbahWidgets.fitted(it.name, AwbahWidgets.tp(24f * ts, 0, Paint.Align.CENTER, true), colW * 0.88f).textSize / ts } ?: 24f
                    for (i in 0 until min(5, five.size)) {
                        val p = five[i]
                        val cx = w - padX - colW * (AwbahWidgets.slot(i, 5) + 0.5f)
                        val isNext = next != null && (p.key == next.key || p.name == next.name)
                        val isDone = snap.prayed[p.key] == true
                        if (isNext) {
                            AwbahWidgets.drawBreathingHalo(c, cx, h * 0.52f, colW * 0.56f, phase, 0.95f)
                            val hl = RectF(cx - colW * 0.46f, 16f * sy, cx + colW * 0.46f, h - 16f * sy)
                            AwbahWidgets.drawGlassPill(c, hl, 28f * s, active = true, phase = phase)
                        } else if (i > 0) {
                            val divX = cx + colW * 0.5f
                            c.drawLine(divX, 34f * sy, divX, h - 34f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                color = 0x38696773; strokeWidth = 1.2f * s
                            })
                        }
                        // the words grow into a tall row and never leave their own column
                        fun put(text: String, y: Float, size: Float, color: Int, bold: Boolean) =
                            c.drawText(text, cx, y, AwbahWidgets.fitted(text, AwbahWidgets.tp(size * ts, color, Paint.Align.CENTER, bold), colW * 0.88f))
                        put(p.name, 68f * sy, nameSize, if (isNext) AwbahWidgets.COL_ORB else AwbahWidgets.COL_SAGE_SOFT, isNext)
                        val cleanTime = AwbahWidgets.arDigits((if (isNext) next!!.timeStr else p.timeStr).substringBefore(" "))
                        put(cleanTime, 126f * sy, 36f, AwbahWidgets.COL_PEARL, isNext)
                        when {
                            isNext && next != null -> {
                                put(AwbahWidgets.wt("inX", "بعد {0}", AwbahWidgets.formatLeft(next.millis - now)), 168f * sy, 21f, AwbahWidgets.COL_ORB, true)
                            }
                            isDone -> {
                                put(AwbahWidgets.w("doneMark", "✓ تمّت"), 168f * sy, 19f, AwbahWidgets.COL_SAGE_SOFT, false)
                            }
                        }
                    }
                    // T-94: the five hang on one thread, and the star walks it towards the next
                    if (at != null) {
                        val y = 24f * sy
                        fun x(pos: Float) = w - padX - colW * ((if (AwbahWidgets.rtl) pos else 4f - pos) + 0.5f)
                        c.drawLine(x(-0.5f), y, x(4.5f), y, Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeWidth = max(1f, 1.5f * s); color = ac(0x55AEC0C0) })
                        AwbahWidgets.drawWalker(c, x(-0.5f), x(at), y, 9f * s, phase)
                        for (i in five.indices) c.drawCircle(x(i.toFloat()), y, 4.6f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            if (i > at) { style = Paint.Style.STROKE; strokeWidth = 1.7f * s }
                            color = if (i > at && five[i].key != next?.key) ac(0xAAAEC0C0) else AwbahWidgets.COL_PEARL
                        })
                    }
                }
                v.setOnClickPendingIntent(R.id.wf_gl, open)
                v.setOnClickPendingIntent(R.id.wf_gr, open)
                // Tap a prayer whose time has come to tick it; upcoming ones open the app.
                val cells = intArrayOf(R.id.wf_c0, R.id.wf_c1, R.id.wf_c2, R.id.wf_c3, R.id.wf_c4)
                for ((i, cid) in cells.withIndex()) {
                    // the tap cells sit right-to-left in the layout; each one ticks the prayer drawn above it
                    val p = five.getOrNull(AwbahWidgets.slot(i, 5))
                    val pi = if (p != null && p.key != next?.key && p.millis in 1..now) PendingIntent.getBroadcast(
                        ctx, 50 + i,
                        AwbahWidgets.signed(ctx, Intent(ctx, PrayedWidget::class.java)
                            .setAction(AwbahWidgets.ACTION_PRAYED_TOGGLE).putExtra("prayer", p.key)),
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
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    companion object {
        /** Where the sun / moon is: [frac] along the sky (0 = its start, 1 = its end), on the day or the night path. */
        data class SkyAt(val frac: Float, val night: Boolean)

        /**
         * It moves with the clock, dot by dot, from one prayer's point to the next. From Isha to
         * Fajr it takes a path of its own, lower in the sky, so the long night is walked too.
         */
        fun skyAt(snap: AwbahWidgets.Snapshot, next: AwbahWidgets.PrayerEntry?, now: Long, at: Map<String, Float>): SkyAt? {
            val to = at[next?.key] ?: return null
            val fard = snap.today.filter { it.key in at && it.millis > 0L }
            val last = fard.filter { it.millis <= now }.maxByOrNull { it.millis }
            // after midnight the last prayer was yesterday's Isha
            val prev = last ?: fard.firstOrNull { it.key == "isha" }?.let { it.copy(millis = it.millis - 86_400_000L) } ?: return null
            val from = at[prev.key] ?: return null
            val t = ((now - prev.millis).toFloat() / (next!!.millis - prev.millis).coerceAtLeast(1L)).coerceIn(0f, 1f)
            return SkyAt(from + (to - from) * t, night = next.key == "fajr")
        }

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val open = AwbahWidgets.openIntent(ctx, route = "tab:0", reqCode = 12)
            val pts = listOf(
                Triple("fajr", AwbahWidgets.w("fajr", "الفجر"), 0.06f),
                Triple("dhuhr", AwbahWidgets.w("dhuhr", "الظهر"), 0.44f),
                Triple("asr", AwbahWidgets.w("asr", "العصر"), 0.64f),
                Triple("maghrib", AwbahWidgets.w("maghrib", "المغرب"), 0.82f),
                Triple("isha", AwbahWidgets.w("isha", "العشاء"), 0.94f),
            )

            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 780, 380)
                // T-84: in two cells the sky keeps its steps and drops the small print
                val tiny = AwbahWidgets.small(215, 150)
                val b = SmallWidgets.box(w)
                val sx = w / 780f; val sy = h / 380f; val s = if (tiny) b.d * 0.72f else min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val marginX = (if (tiny) 74f else 86f) * sx
                val horY = hf * (if (tiny) 0.80f else 0.66f)
                val activeFrac = pts.firstOrNull { next != null && (it.first == next.key || it.second == next.name) }?.third ?: 0.44f
                // T-80: where the sun / moon really is now, between the last prayer and the next
                val sky = skyAt(snap, next, now, pts.associate { it.first to it.third }) ?: SkyAt(activeFrac, night = false)
                val dawn = pts.first().third; val dusk = pts.last().third
                fun skyX(frac: Float) = wf - marginX - frac * (wf - marginX * 2f)
                fun dayY(frac: Float) = horY + 26f * sy - sin(frac * Math.PI).toFloat() * 168f * sy
                fun nightY(frac: Float) = dayY(dawn) - sin((dusk - frac) / (dusk - dawn) * Math.PI).toFloat() * 62f * sy
                val orbX = skyX(sky.frac)
                val orbY = if (sky.night) nightY(sky.frac) else dayY(sky.frac)
                val rise = snap.today.firstOrNull { it.key == "sunrise" }?.millis ?: 0L
                val set = snap.today.firstOrNull { it.key == "maghrib" }?.millis ?: 0L
                val isDay = now in rise until set

                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, if (tiny) 22f * b.d else 48f * s, phase, orbX, orbY, showHills = true)
                    AwbahWidgets.drawCelestialMandala(c, orbX, orbY, 64f * s, phase, ac(0x2CAEC0C0))
                    AwbahWidgets.drawBreathingHalo(c, orbX, orbY, 68f * s, phase, 1.0f)

                    // Header eyebrow
                    if (tiny) SmallWidgets.skyHead(
                        c, b,
                        if (next != null) next.name else AwbahWidgets.w("awbah", "أوبة"),
                        if (next != null) AwbahWidgets.formatLeftWords(next.millis - now) else snap.city,
                        if (next != null) AwbahWidgets.arDigits(next.timeStr) else "",
                    ) else {
                        c.drawText(AwbahWidgets.w("skyJourney", "رحلة السماء"), wf - 38f * sx, 50f * sy, AwbahWidgets.tp(24f * s, AwbahWidgets.COL_ORB, Paint.Align.RIGHT, true))
                        c.drawText(snap.city, 38f * sx, 50f * sy, AwbahWidgets.tp(20f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.LEFT))
                    }

                    // Horizon line
                    c.drawLine(34f * sx, horY, wf - 34f * sx, horY, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = ac(0x55819595); strokeWidth = 1.6f * s
                    })

                    // The steps of the sky: the ones already walked are lit
                    fun step(x: Float, y: Float, passed: Boolean) =
                        c.drawCircle(x, y, (if (passed) 3.4f else 2.4f) * (if (tiny) 0.62f else 1f) * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            color = if (passed) ac(0xE6AEC0C0) else ac(0x80819595)
                        })
                    for (i in 0..32) {
                        val frac = i / 32f
                        step(skyX(frac), dayY(frac), !sky.night && frac in dawn..sky.frac)
                    }
                    if (sky.night) for (i in 1 until 28) {
                        val frac = dusk - (dusk - dawn) * i / 28f
                        step(skyX(frac), nightY(frac), frac >= sky.frac)
                    }

                    for ((key, defaultLabel, frac) in pts) {
                        val label = snap.today.firstOrNull { it.key == key }?.name?.takeIf { it.isNotBlank() } ?: defaultLabel
                        val x = skyX(frac)
                        val y = dayY(frac)
                        val isNext = next != null && (next.key == key || next.name == label)
                        if (isNext) {
                            // an open ring: the place still to be reached, not where the sun / moon is
                            c.drawCircle(x, y, (if (phase < 0.5f) 9f else 11f) * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                color = AwbahWidgets.COL_PEARL; style = Paint.Style.STROKE; strokeWidth = 2.4f * s
                            })
                        } else {
                            c.drawCircle(x, y, (if (tiny) 4.4f else 5.5f) * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = ac(0xCCAEC0C0) })
                        }
                        // the sun / moon standing over the name: the name steps down out of its light
                        val covered = abs(orbX - x) < 78f * s && orbY - y in -84f * s..30f * s
                        if (!tiny) c.drawText(
                            label,
                            x,
                            if (covered) y + 36f * sy else y - 18f * sy,
                            AwbahWidgets.tp(21f * s, if (isNext) AwbahWidgets.COL_PEARL else AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, isNext),
                        )
                    }

                    // The sun by day, the moon (its real phase) by night
                    if (isDay || snap.moonK < 0) {
                        val ray = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = AwbahWidgets.COL_PEARL; strokeWidth = 2.2f * s; strokeCap = Paint.Cap.ROUND }
                        for (k in 0 until 8) {
                            val a = k * Math.PI / 4
                            val dx = cos(a).toFloat(); val dy = sin(a).toFloat()
                            c.drawLine(orbX + dx * 16f * s, orbY + dy * 16f * s, orbX + dx * 21f * s, orbY + dy * 21f * s, ray)
                        }
                        c.drawCircle(orbX, orbY, 11.5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = AwbahWidgets.COL_PEARL })
                    } else {
                        AwbahWidgets.drawMoonPhase(c, orbX, orbY, 14f * s, AwbahWidgets.COL_PEARL, snap.moonK, snap.moonWax)
                    }

                    if (tiny) return@bindFlipperFrames
                    // Bottom Liquid Glass info bar
                    val title = if (next != null) AwbahWidgets.formatLeftWords(next.millis - now) else AwbahWidgets.w("cityTimes", "أوبة · مواقيت مدينتك")
                    var pillEnd = 36f * sx
                    if (next != null) {
                        val pillTxt = AwbahWidgets.sepAr("${next.name}  ·  ${AwbahWidgets.arDigits(next.timeStr)}")
                        val pPaint = AwbahWidgets.tp(22f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true)
                        val pw = pPaint.measureText(pillTxt) + 42f * sx
                        val pill = RectF(36f * sx, hf - 70f * sy, 36f * sx + pw, hf - 22f * sy)
                        pillEnd = pill.right
                        AwbahWidgets.drawGlassPill(c, pill, 24f * s, active = true, phase = phase)
                        c.drawText(pillTxt, pill.centerX(), pill.centerY() + 8f * sy, pPaint)
                    }
                    val titleMaxW = (wf - 38f * sx - pillEnd - 18f * sx).coerceAtLeast(120f * sx)
                    val tPaint = AwbahWidgets.tp(26f * s, AwbahWidgets.COL_PEARL, Paint.Align.RIGHT, true)
                    while (tPaint.measureText(title) > titleMaxW && tPaint.textSize > 16f * s) tPaint.textSize -= 1f * s
                    val shownTitle = TextUtils.ellipsize(title, tPaint, titleMaxW, TextUtils.TruncateAt.END).toString()
                    c.drawText(shownTitle, wf - 38f * sx, hf - 34f * sy, tPaint)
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
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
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
            c.drawCircle(cx, cy, r, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = ac(0x445C7070) })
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
            val snap = AwbahWidgets.loadBoard(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val nextAfter = snap.nextAfter(now)
            val open = AwbahWidgets.openIntent(ctx, reqCode = 13)
            val dhikrNext = PendingIntent.getBroadcast(
                ctx, 16,
                AwbahWidgets.signed(ctx, Intent(ctx, DhikrWidget::class.java).setAction(AwbahWidgets.ACTION_DHIKR_NEXT)),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val defaultSix = listOf(
                AwbahWidgets.PrayerEntry("fajr", AwbahWidgets.w("fajr", "الفجر"), 0L, "--:--"),
                AwbahWidgets.PrayerEntry("sunrise", AwbahWidgets.w("sunrise", "الشروق"), 0L, "--:--"),
                AwbahWidgets.PrayerEntry("dhuhr", AwbahWidgets.w("dhuhr", "الظهر"), 0L, "--:--"),
                AwbahWidgets.PrayerEntry("asr", AwbahWidgets.w("asr", "العصر"), 0L, "--:--"),
                AwbahWidgets.PrayerEntry("maghrib", AwbahWidgets.w("maghrib", "المغرب"), 0L, "--:--"),
                AwbahWidgets.PrayerEntry("isha", AwbahWidgets.w("isha", "العشاء"), 0L, "--:--"),
            )
            val rows = snap.today.ifEmpty { defaultSix }.take(6)
            val cellIds = intArrayOf(R.id.wt_c0, R.id.wt_c1, R.id.wt_c2, R.id.wt_c3, R.id.wt_c4, R.id.wt_c5)

            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 1200, 900)
                if (AwbahWidgets.small(215, 150)) {
                    val b = SmallWidgets.box(w)
                    val time = if (next != null) AwbahWidgets.arDigits(next.timeStr) else AwbahWidgets.w("openAwbah", "افتح أوبة")
                    val title = next?.name ?: AwbahWidgets.w("awbah", "أوبة")
                    val row = b.h < 150f // one row of cells: only the next prayer fits
                    val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.widget_small_clock, w, h) { c, phase ->
                        if (row) SmallWidgets.next(c, b, phase, title, time) else SmallWidgets.today(
                            c, b, phase,
                            hijri = listOf(AwbahWidgets.arDigits(snap.hijriDay), snap.hijriMonth).filter { it.isNotBlank() }.joinToString(" "),
                            weekday = snap.weekday,
                            name = title,
                            time = time,
                            after = if (nextAfter != null) AwbahWidgets.wt("then", "ثم {0} {1}", nextAfter.first, AwbahWidgets.arDigits(nextAfter.second)) else snap.city,
                            day = AwbahWidgets.todayFive(snap, now).take(5).map {
                                when {
                                    next != null && it.key == next.key -> 3
                                    snap.prayed[it.key] == true -> 2
                                    it.millis in 1..now -> 1
                                    else -> 0
                                }
                            },
                            at = AwbahWidgets.railAt(AwbahWidgets.todayFive(snap, now).take(5), next, now),
                        )
                    }
                    val at = SmallWidgets.todayClock(b)
                    if (row) SmallWidgets.clock(ctx, v, b, next?.millis ?: 0L, now, b.h * 0.38f, b.h * 0.72f, SmallWidgets.nextClock(b))
                    else SmallWidgets.clock(ctx, v, b, next?.millis ?: 0L, now, at[0], at[1], at[2])
                    v.setOnClickPendingIntent(R.id.w_root, open)
                    val shot = AwbahWidgets.previewRemote
                    if (shot != null) shot(v) else manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 1200f
                val sy = h / 900f
                val s = min(sx, sy)
                // a tall cell has room to spare: the words grow into it
                val ts = s * AwbahWidgets.tall(sx, sy)
                val wf = w.toFloat()
                val hf = h.toFloat()
                val radius = 58f * s

                // T-31: «اليوم» redesigned — simpler & premium. Three calm bands that keep
                // the touch zones of widget_today_img.xml (0..390 / 390..660 / 660..900):
                //   1. a quiet panel holding the next prayer + its live countdown,
                //   2. the day as AWBAH's rail (thread + one node per prayer, tap = prayed),
                //   3. one quiet dhikr line.
                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.widget_today_img, w, h) { c, phase ->
                    val cardRect = RectF(1.5f, 1.5f, wf - 1.5f, hf - 1.5f)
                    val rootSave = c.save()
                    c.clipPath(Path().apply { addRoundRect(cardRect, radius, radius, Path.Direction.CW) })
                    c.drawRect(cardRect, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(0f, 0f, 0f, hf, AwbahWidgets.themeBase(), floatArrayOf(0f, 0.30f, 0.62f, 1f), Shader.TileMode.CLAMP)
                    })
                    AwbahWidgets.drawTwinklingStars(c, wf, hf, phase, minYFrac = 0.04f, maxYFrac = 0.36f)
                    // one soft light pool behind the panel (breathes with the flipper)
                    AwbahWidgets.drawBreathingHalo(c, wf * 0.70f, 190f * sy, 260f * s, phase, 0.55f)

                    // ── 1. the next prayer (0..390) ──
                    val nL = wf * 0.42f
                    val nR = wf - 44f * sx
                    val nT = 54f * sy
                    val nB = 366f * sy
                    val ncx = (nL + nR) / 2f
                    // T-74: a plain rounded panel (the arch stays in the Qibla widget only)
                    val panel = RectF(nL, nT, nR, nB)
                    c.drawRoundRect(panel, 40f * s, 40f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = LinearGradient(0f, nT, 0f, nB, ac(0x33AEC0C0), ac(0x14AEC0C0), Shader.TileMode.CLAMP)
                    })
                    c.drawRoundRect(panel, 40f * s, 40f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        style = Paint.Style.STROKE; strokeWidth = max(1.2f, 1.6f * s)
                        shader = LinearGradient(nL, nT, nR, nB, ac(0x88AEC0C0), ac(0x26AEC0C0), Shader.TileMode.CLAMP)
                    })
                    if (next != null) c.drawText(AwbahWidgets.w("nextPrayer", "الصلاة القادمة"), ncx, nT + 56f * sy, AwbahWidgets.tp(24f * ts, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, false))
                    c.drawText(next?.name ?: AwbahWidgets.w("awbah", "أوبة"), ncx, nT + 158f * sy, AwbahWidgets.tp(84f * ts, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, true))
                    if (next != null) {
                        val leftMs = max(0L, next.millis - now)
                        c.drawText(AwbahWidgets.formatLeft(leftMs), ncx, nT + 240f * sy, AwbahWidgets.tp(58f * ts, AwbahWidgets.COL_ORB, Paint.Align.CENTER, false))
                        c.drawText(AwbahWidgets.wt("adhanAt", "الأذان {0}", AwbahWidgets.arDigits(next.timeStr)), ncx, nT + 288f * sy, AwbahWidgets.tp(24f * ts, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))
                    } else {
                        c.drawText(AwbahWidgets.w("openAwbah", "افتح أوبة"), ncx, nT + 240f * sy, AwbahWidgets.tp(34f * ts, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true))
                    }
                    // left column: the date & place, small and quiet
                    val lX = 60f * sx
                    val hijri = listOf(AwbahWidgets.arDigits(snap.hijriDay), snap.hijriMonth).filter { it.isNotBlank() }.joinToString(" ")
                    c.drawText(hijri.ifBlank { AwbahWidgets.w("today", "اليوم") }, lX, 150f * sy, AwbahWidgets.tp(40f * ts, AwbahWidgets.COL_PEARL, Paint.Align.LEFT, true))
                    if (snap.weekday.isNotBlank()) c.drawText(snap.weekday, lX, 200f * sy, AwbahWidgets.tp(26f * ts, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.LEFT))
                    c.drawText(snap.city.ifBlank { AwbahWidgets.w("cairo", "القاهرة") }, lX, 244f * sy, AwbahWidgets.tp(24f * ts, AwbahWidgets.COL_TEXT3, Paint.Align.LEFT))
                    if (nextAfter != null) {
                        c.drawText(AwbahWidgets.wt("then", "ثم {0} {1}", nextAfter.first, AwbahWidgets.arDigits(nextAfter.second)), lX, 330f * sy, AwbahWidgets.tp(23f * ts, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.LEFT))
                    }

                    // ── 2. the rail (390..660) ──
                    val yHero = 390f * sy
                    val cellW = (wf - 60f * sx) / 6f
                    val railY = yHero + 200f * sy
                    val firstX = wf - 30f * sx - cellW / 2f
                    val lastX = firstX - 5 * cellW
                    c.drawLine(lastX, railY, firstX, railY, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        strokeWidth = max(1.4f, 2f * s); color = ac(0x55AEC0C0)
                    })
                    // T-94: the star walks the rail; the next prayer is an open ring until it gets there
                    val at = AwbahWidgets.railAt(rows, next, now)
                    fun railX(pos: Float) = firstX - (if (AwbahWidgets.rtl) pos else rows.size - 1 - pos) * cellW
                    if (at != null) {
                        c.drawLine(railX(-0.5f), railY, railX(rows.size - 0.5f), railY, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            strokeWidth = max(1.4f, 2f * s); color = ac(0x55AEC0C0)
                        })
                        c.drawLine(railX(-0.5f), railY, railX(at), railY, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            strokeWidth = max(1.8f, 3.2f * s); color = ac(0xE6AEC0C0)
                        })
                    }
                    for ((index, p) in rows.withIndex()) {
                        val isSunrise = p.key == "sunrise"
                        val isNext = !isSunrise && next != null && p.key == next.key
                        val isPrayed = !isSunrise && snap.prayed[p.key] == true
                        val passed = p.millis in 1..now
                        val x = firstX - AwbahWidgets.slot(index, rows.size) * cellW
                        val nameCol = when {
                            isNext -> AwbahWidgets.COL_PEARL
                            isSunrise -> AwbahWidgets.COL_TEXT3
                            passed && !isPrayed -> AwbahWidgets.COL_TEXT3
                            else -> AwbahWidgets.COL_ORB
                        }
                        c.drawText(p.name, x, yHero + 70f * sy, AwbahWidgets.tp((if (isSunrise) 25f else 30f) * ts, nameCol, Paint.Align.CENTER, isNext))
                        c.drawText(AwbahWidgets.arDigits(if (isNext) next!!.timeStr else p.timeStr), x, yHero + 128f * sy,
                            AwbahWidgets.tp((if (isNext) 34f else if (isSunrise) 25f else 30f) * ts, if (isNext) AwbahWidgets.COL_PEARL else nameCol, Paint.Align.CENTER, isNext))
                        when {
                            isNext && at != null -> {
                                c.drawCircle(x, railY, 11f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF000000.toInt() })
                                c.drawCircle(x, railY, 11f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                    style = Paint.Style.STROKE; strokeWidth = 2.6f * s; color = AwbahWidgets.COL_PEARL
                                })
                            }
                            isNext -> {
                                AwbahWidgets.drawBreathingHalo(c, x, railY, 34f * s, phase, 0.9f)
                                AwbahWidgets.drawOctStar(c, x, railY, (if (phase < 0.5f) 13f else 15f) * s, AwbahWidgets.COL_PEARL)
                            }
                            isPrayed -> {
                                c.drawCircle(x, railY, 15f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = AwbahWidgets.COL_ORB })
                                drawCheckBadge(c, x, railY, 9f * s, 0xFF0E1015.toInt())
                            }
                            isSunrise -> c.drawCircle(x, railY, 5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = ac(0x88AEC0C0) })
                            passed -> {
                                c.drawCircle(x, railY, 11f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF000000.toInt() })
                                c.drawCircle(x, railY, 11f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                    style = Paint.Style.STROKE; strokeWidth = 2.2f * s; color = ac(0xCCAEC0C0)
                                })
                            }
                            else -> {
                                c.drawCircle(x, railY, 8f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF000000.toInt() })
                                c.drawCircle(x, railY, 8f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                    style = Paint.Style.STROKE; strokeWidth = 1.6f * s; color = 0x77696773
                                })
                            }
                        }
                    }

                    if (at != null) AwbahWidgets.drawWalker(c, railX(at), railX(at), railY, 14f * s, phase)

                    // ── 3. one quiet dhikr line (660..900) ──
                    val yGrid = 660f * sy
                    c.drawLine(wf * 0.30f, yGrid + 10f * sy, wf * 0.70f, yGrid + 10f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        strokeWidth = max(1f, 1.2f * s)
                        shader = LinearGradient(wf * 0.30f, 0f, wf * 0.70f, 0f, intArrayOf(0x00AEC0C0, ac(0x66AEC0C0), ac(0x00AEC0C0)), null, Shader.TileMode.CLAMP)
                    })
                    AwbahWidgets.drawOctStar(c, wf / 2f, yGrid + 10f * sy, 6f * s, ac(0xCCAEC0C0))
                    val text = snap.dhikrText
                    val maxW = wf - 120f * sx
                    val areaTop = yGrid + 34f * sy
                    val areaH = hf - 30f * sy - areaTop
                    val one = AwbahWidgets.tp(38f * ts, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, false)
                    while (one.textSize > 26f * s && one.measureText(text) > maxW) one.textSize -= 1f * s
                    if (one.measureText(text) <= maxW) {
                        c.drawText(text, wf / 2f, areaTop + areaH / 2f + one.textSize * 0.36f, one)
                    } else {
                        var size = 32f * s
                        fun build(sz: Float, lines: Int) = StaticLayout.Builder
                            .obtain(text, 0, text.length, AwbahWidgets.tp(sz, AwbahWidgets.COL_PEARL, Paint.Align.LEFT, false), maxW.toInt())
                            .setAlignment(Layout.Alignment.ALIGN_CENTER)
                            .setTextDirection(AwbahWidgets.textDir())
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
                        c.translate(60f * sx, areaTop + (areaH - sl.height) / 2f)
                        sl.draw(c)
                        c.restoreToCount(save)
                    }

                    c.restoreToCount(rootSave)
                    AwbahWidgets.drawLiquidRimAndRosettes(c, wf, hf, radius, phase)
                }

                v.setOnClickPendingIntent(R.id.wt_open, open)
                v.setOnClickPendingIntent(R.id.wt_dhikr, dhikrNext)
                for ((index, cid) in cellIds.withIndex()) {
                    val p = rows.getOrNull(AwbahWidgets.slot(index, rows.size))
                    val tickable = p != null && p.key != "sunrise" && p.key != next?.key && p.millis in 1..now
                    val pi = if (tickable) {
                        PendingIntent.getBroadcast(
                            ctx, 40 + index,
                            AwbahWidgets.signed(ctx, Intent(ctx, PrayedWidget::class.java)
                                .setAction(AwbahWidgets.ACTION_PRAYED_TOGGLE).putExtra("prayer", p!!.key)),
                            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                        )
                    } else open
                    v.setOnClickPendingIntent(cid, pi)
                }
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 5. التقويم الهجري: living sky with pearl crescent, celestial mandala & Ramadan progress bar. */
class HijriWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        AwbahWidgets.handleCycle(context, intent) {
            val m = AppWidgetManager.getInstance(context)
            render(context, m, m.getAppWidgetIds(ComponentName(context, HijriWidget::class.java)))
        }
    }

    companion object {
        private fun drawCrescent(c: Canvas, cx: Float, cy: Float, r: Float, color: Int) {
            val moon = Path().apply { addCircle(cx, cy, r, Path.Direction.CW) }
            val cut = Path().apply { addCircle(cx + r * 0.44f, cy - r * 0.22f, r * 0.84f, Path.Direction.CW) }
            moon.op(cut, Path.Op.DIFFERENCE)
            c.drawPath(moon, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color })
        }

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.load(ctx)
            val tap = AwbahWidgets.cyclePi(ctx, HijriWidget::class.java, "hijri", 71)
            val faces = if (snap.ramadanDays >= 0) 3 else 2
            val face = AwbahWidgets.face(ctx, "hijri", faces)
            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 420, 420)
                if (AwbahWidgets.small(125, 135)) {
                    val b = SmallWidgets.box(w)
                    val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                        val g = AwbahWidgets.gregAr(snap.greg)
                        when (face) {
                            1 -> SmallWidgets.hijri(
                                c, b, phase, snap.weekday,
                                AwbahWidgets.arDigits(Calendar.getInstance().get(Calendar.DAY_OF_MONTH)),
                                g.replace(Regex("[\\p{Nd},،]"), "").trim(), faces, face,
                            )
                            2 -> SmallWidgets.hijri(
                                c, b, phase, AwbahWidgets.w("ramadan", "رمضان"),
                                if (snap.ramadanDays == 0) "☾" else AwbahWidgets.arDigits(snap.ramadanDays),
                                if (snap.ramadanDays == 0) AwbahWidgets.w("ramadanMubarak", "رمضان مبارك") else AwbahWidgets.w("daysToRamadanShort", "يوماً على رمضان"),
                                faces, face,
                            )
                            else -> SmallWidgets.hijri(
                                c, b, phase, snap.weekday.ifEmpty { AwbahWidgets.w("today", "اليوم") },
                                if (snap.hijriDay.isEmpty()) "--" else AwbahWidgets.arDigits(snap.hijriDay),
                                snap.hijriMonth.ifEmpty { AwbahWidgets.w("hijriCal", "التقويم الهجري") }, faces, face,
                            )
                        }
                    }
                    v.setOnClickPendingIntent(R.id.w_root, tap)
                    manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 420f; val sy = h / 420f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()

                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, 56f * s, phase, wf * 0.50f, hf * 0.40f, showHills = true)
                    AwbahWidgets.drawCelestialMandala(c, wf * 0.50f, 168f * sy, 86f * s, phase, ac(0x26AEC0C0))
                    AwbahWidgets.drawBreathingHalo(c, wf * 0.50f, 168f * sy, 92f * s, phase, 0.9f)

                    // Luminous Pearl Crescent on upper-left
                    AwbahWidgets.drawBreathingHalo(c, 84f * sx, 92f * sy, 36f * s, phase, 0.85f)
                    if (snap.moonK >= 0) AwbahWidgets.drawMoonPhase(c, 84f * sx, 92f * sy, 22f * s, AwbahWidgets.COL_ORB, snap.moonK, snap.moonWax)
                    else drawCrescent(c, 84f * sx, 92f * sy, 22f * s, AwbahWidgets.COL_ORB)

                    // Weekday Liquid Glass pill on upper-right
                    val wd = snap.weekday.ifEmpty { AwbahWidgets.w("today", "اليوم") }
                    val wdPaint = AwbahWidgets.tp(21f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val wdW = wdPaint.measureText(wd) + 46f * sx
                    val wdRect = RectF(wf - 36f * sx - wdW, 30f * sy, wf - 36f * sx, 76f * sy)
                    AwbahWidgets.drawGlassPill(c, wdRect, 23f * s, active = false, phase = phase)
                    c.drawText(wd, wdRect.centerX(), wdRect.centerY() + 8f * sy, wdPaint)

                    // T-02: face 0 Hijri · 1 Gregorian · 2 Ramadan countdown (tap to turn)
                    val hDay = if (snap.hijriDay.isEmpty()) "--" else AwbahWidgets.arDigits(snap.hijriDay)
                    when (face) {
                        1 -> {
                            val g = AwbahWidgets.gregAr(snap.greg).ifBlank { "--" }
                            val gp = AwbahWidgets.tp(44f * s, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, true)
                            while (gp.measureText(g) > wf - 60f * sx && gp.textSize > 18f * s) gp.textSize -= 1f * s
                            AwbahWidgets.drawRtl(c, g, wf * 0.5f, 186f * sy, gp)
                            c.drawText(AwbahWidgets.w("gregCal", "بالتقويم الميلادي"), wf * 0.5f, 254f * sy, AwbahWidgets.tp(28f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))
                        }
                        2 -> {
                            val big = if (snap.ramadanDays == 0) "☾" else AwbahWidgets.arDigits(snap.ramadanDays)
                            c.drawText(big, wf * 0.5f, 196f * sy, AwbahWidgets.tp(102f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true))
                            c.drawText(if (snap.ramadanDays == 0) AwbahWidgets.w("ramadanMubarak", "رمضان مبارك") else AwbahWidgets.w("daysToRamadanShort", "يوماً على رمضان"), wf * 0.5f, 254f * sy, AwbahWidgets.tp(31f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))
                        }
                        else -> {
                            c.drawText(hDay, wf * 0.5f, 196f * sy, AwbahWidgets.tp(102f * s, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, true))
                            c.drawText(snap.hijriMonth.ifEmpty { AwbahWidgets.w("hijriCal", "التقويم الهجري") }, wf * 0.5f, 254f * sy, AwbahWidgets.tp(31f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))
                        }
                    }
                    AwbahWidgets.drawFaceDots(c, wf * 0.5f, 318f * sy, faces, face, 4f * s)

                    val sub = listOf(
                        if (snap.hijriYear.isNotBlank()) AwbahWidgets.wt("hYear", "{0} هـ", AwbahWidgets.arDigits(snap.hijriYear)) else "",
                        AwbahWidgets.gregAr(snap.greg),
                    ).filter { it.isNotEmpty() }.joinToString("  ·  ").let(AwbahWidgets::sepAr)
                    if (sub.isNotEmpty()) {
                        AwbahWidgets.drawRtl(c, sub, wf * 0.5f, 294f * sy, AwbahWidgets.tp(20f * s, AwbahWidgets.COL_TEXT3, Paint.Align.CENTER))
                    }

                    if (snap.ramadanDays >= 0 && face != 2) {
                        val rTxt = if (snap.ramadanDays == 0) AwbahWidgets.w("ramadanMubarak", "رمضان مبارك") else AwbahWidgets.wt("daysToRamadan", "{0} يوماً على رمضان", AwbahWidgets.arDigits(snap.ramadanDays))
                        c.drawText(AwbahWidgets.w("ramadan", "رمضان"), wf - 42f * sx, 348f * sy, AwbahWidgets.tp(20f * s, AwbahWidgets.COL_ORB, Paint.Align.RIGHT, true))
                        c.drawText(rTxt, 42f * sx, 348f * sy, AwbahWidgets.tp(19f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.LEFT))
                        val bar = RectF(42f * sx, 364f * sy, wf - 42f * sx, 378f * sy)
                        c.drawRoundRect(bar, 7f * s, 7f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x55363946 })
                        val prog = (1f - (snap.ramadanDays.coerceIn(0, 355) / 355f)).coerceIn(0.14f, 1f)
                        val fill = RectF(bar.right - bar.width() * prog, bar.top, bar.right, bar.bottom)
                        c.drawRoundRect(fill, 7f * s, 7f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            shader = LinearGradient(fill.left, 0f, fill.right, 0f, AwbahWidgets.COL_SAGE, AwbahWidgets.COL_ORB, Shader.TileMode.CLAMP)
                        })
                    }
                }
                v.setOnClickPendingIntent(R.id.w_root, tap)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 6. سطر شفاف: crystal translucent iOS 26 Liquid Glass strip with breathing sage-ice beacon. */
class TransparentLineWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        AwbahWidgets.handleCycle(context, intent) {
            val m = AppWidgetManager.getInstance(context)
            render(context, m, m.getAppWidgetIds(ComponentName(context, TransparentLineWidget::class.java)))
        }
    }

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val tap = AwbahWidgets.cyclePi(ctx, TransparentLineWidget::class.java, "line", 72)
            val face = AwbahWidgets.face(ctx, "line", 3)
            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 780, 175)
                if (AwbahWidgets.small(215, 0)) {
                    val b = SmallWidgets.box(w)
                    val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                        val day = "${AwbahWidgets.arDigits(snap.hijriDay)} ${snap.hijriMonth}".trim()
                        when {
                            face == 1 -> SmallWidgets.line(c, b, phase, listOf(snap.weekday, AwbahWidgets.gregAr(snap.greg)).filter { it.isNotBlank() }.joinToString(" "), null, day, face)
                            face == 2 -> SmallWidgets.line(c, b, phase, snap.dhikrText.ifBlank { "سبحان الله وبحمده" }, null, snap.dhikrCat, face)
                            next == null -> SmallWidgets.line(c, b, phase, AwbahWidgets.w("awbah", "أوبة"), null, day, face)
                            else -> SmallWidgets.line(
                                c, b, phase, AwbahWidgets.wt("nameIn", "{0} بعد {1}", next.name, AwbahWidgets.formatLeft(next.millis - now)),
                                AwbahWidgets.arDigits(next.timeStr), day, face,
                            )
                        }
                    }
                    v.setOnClickPendingIntent(R.id.w_root, tap)
                    manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 780f; val sy = h / 175f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()

                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, 42f * s, phase, wf * 0.84f, hf * 0.50f, translucentAlpha = 0xC8)
                    AwbahWidgets.drawBreathingHalo(c, wf - 32f * sx, hf * 0.50f, 54f * s, phase, 0.8f)

                    c.drawRoundRect(
                        RectF(wf - 12f * sx, 26f * sy, wf - 6f * sx, hf - 26f * sy),
                        3f * s, 3f * s,
                        Paint(Paint.ANTI_ALIAS_FLAG).apply { color = if (phase < 0.5f) AwbahWidgets.COL_SAGE_SOFT else AwbahWidgets.COL_ORB },
                    )
                    // T-02: tap turns the line: 0 next prayer · 1 the date · 2 a short dhikr
                    val title = when (face) {
                        1 -> listOf(snap.weekday, AwbahWidgets.gregAr(snap.greg)).filter { it.isNotBlank() }.joinToString(" ").ifEmpty { AwbahWidgets.w("awbah", "أوبة") }
                        2 -> snap.dhikrText.ifBlank { "سبحان الله وبحمده" }
                        else -> if (next != null) AwbahWidgets.wt("nameIn", "{0} بعد {1}", next.name, AwbahWidgets.formatLeft(next.millis - now)) else AwbahWidgets.w("awbah", "أوبة")
                    }
                    val tpaint = AwbahWidgets.tp(34f * s, AwbahWidgets.COL_PEARL, Paint.Align.RIGHT, true)
                    val maxW = if (face == 0 && next != null) wf * 0.62f else wf - 72f * sx
                    var shown = title
                    while (tpaint.measureText(shown) > maxW && tpaint.textSize > 20f * s) tpaint.textSize -= 1f * s
                    if (tpaint.measureText(shown) > maxW) shown = TextUtils.ellipsize(shown, android.text.TextPaint(tpaint), maxW, TextUtils.TruncateAt.END).toString()
                    AwbahWidgets.drawRtl(c, shown, wf - 36f * sx, 78f * sy, tpaint)
                    AwbahWidgets.drawFaceDots(c, 74f * sx, hf - 36f * sy, 3, face, 4.5f * s)

                    val sub = listOf(
                        snap.city,
                        snap.weekday,
                        "${AwbahWidgets.arDigits(snap.hijriDay)} ${snap.hijriMonth}".trim(),
                    ).filter { it.isNotEmpty() }.joinToString("  ·  ").let(AwbahWidgets::sepAr)
                    if (sub.isNotEmpty()) {
                        c.drawText(sub, wf - 36f * sx, 128f * sy, AwbahWidgets.tp(22f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    }
                    if (next != null && face == 0) {
                        c.drawText(
                            AwbahWidgets.arDigits(next.timeStr),
                            42f * sx,
                            108f * sy,
                            AwbahWidgets.tp(48f * s, AwbahWidgets.COL_PEARL, Paint.Align.LEFT, true),
                        )
                    }
                }
                v.setOnClickPendingIntent(R.id.w_root, tap)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 7. ذكر الوقت: time-appropriate dhikr card with living mandala, indicator dots & tap-to-cycle. */
class DhikrWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (!AwbahWidgets.trusted(context, intent)) return
        if (intent.action == AwbahWidgets.ACTION_DHIKR_NEXT) {
            val prefs = context.getSharedPreferences(AwbahWidgets.PREFS, Context.MODE_PRIVATE)
            prefs.edit().putInt("dhikr_idx", prefs.getInt("dhikr_idx", 0) + 1).apply()
            AwbahWidgets.refreshAll(context)
        } else if (intent.action == AwbahWidgets.ACTION_DHIKR_TICK) {
            AwbahWidgets.tick(context)
        }
    }

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.load(ctx)
            val nextPi = PendingIntent.getBroadcast(ctx, 16, AwbahWidgets.signed(ctx, Intent(ctx, DhikrWidget::class.java).setAction(AwbahWidgets.ACTION_DHIKR_NEXT)), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 780, 350)
                if (AwbahWidgets.small(215, 150)) {
                    val b = SmallWidgets.box(w)
                    val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                        SmallWidgets.words(c, b, phase, snap.dhikrCat, snap.dhikrText, snap.dhikrSource, null)
                    }
                    v.setOnClickPendingIntent(R.id.w_root, nextPi)
                    manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 780f; val sy = h / 350f; val s = min(sx, sy)
                val ts = s * AwbahWidgets.tall(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()

                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, wf * 0.85f, hf * 0.25f)
                    AwbahWidgets.drawCelestialMandala(c, 92f * sx, hf * 0.52f, 88f * s, phase, ac(0x1CAEC0C0))

                    val catPaint = AwbahWidgets.tp(22f * ts, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val catW = catPaint.measureText(snap.dhikrCat) + 48f * sx
                    val catRect = RectF(wf - 38f * sx - catW, 26f * sy, wf - 38f * sx, 74f * sy)
                    AwbahWidgets.drawGlassPill(c, catRect, 24f * s, active = true, phase = phase)
                    c.drawText(snap.dhikrCat, catRect.centerX(), 58f * sy, catPaint)

                    val counterTxt = AwbahWidgets.wt("dhikrNofM", "الذكر {0} من {1}", AwbahWidgets.arDigits(snap.dhikrIndex + 1), AwbahWidgets.arDigits(snap.dhikrList.size))
                    c.drawText(counterTxt, 42f * sx, 58f * sy, AwbahWidgets.tp(20f * ts, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.LEFT))

                    // the largest size at which the whole dhikr fits between the header and the line
                    // (StaticLayout positions lines itself, so Paint.Align MUST be LEFT)
                    val slW = (wf - 84f * sx).toInt().coerceAtLeast(140)
                    val area = hf - 178f * sy
                    fun layout(sz: Float): StaticLayout =
                        StaticLayout.Builder.obtain(snap.dhikrText, 0, snap.dhikrText.length, AwbahWidgets.tp(sz, AwbahWidgets.COL_PEARL, Paint.Align.LEFT), slW)
                            .setAlignment(Layout.Alignment.ALIGN_NORMAL)
                            .setTextDirection(TextDirectionHeuristics.RTL)
                            .setMaxLines(6)
                            .setEllipsize(TextUtils.TruncateAt.END)
                            .build()
                    fun fits(l: StaticLayout) = l.height <= area && l.getEllipsisCount(l.lineCount - 1) == 0
                    var size = 40f * ts
                    var sl = layout(size)
                    while (size > 20f * s && !fits(sl)) { size -= 1f * s; sl = layout(size) }
                    val tSave = c.save()
                    c.translate(42f * sx, 92f * sy + ((area - sl.height) / 2f).coerceAtLeast(0f))
                    sl.draw(c)
                    c.restoreToCount(tSave)

                    c.drawLine(38f * sx, hf - 68f * sy, wf - 38f * sx, hf - 68f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = 0x44696773; strokeWidth = 1.2f * s
                    })
                    if (snap.dhikrSource.isNotEmpty()) {
                        c.drawText(snap.dhikrSource, wf - 42f * sx, hf - 30f * sy, AwbahWidgets.tp(21f * ts, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    }
                    c.drawText(AwbahWidgets.w("tapNextDhikr", "المس للذكر التالي"), 42f * sx, hf - 30f * sy, AwbahWidgets.tp(20f * ts, AwbahWidgets.COL_ORB, Paint.Align.LEFT))
                }
                v.setOnClickPendingIntent(R.id.w_root, nextPi)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 8. السبحة: interactive 33-bead tasbih counter with breathing active bead & round pill. */
class TasbihWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == AwbahWidgets.ACTION_TASBIH && AwbahWidgets.trusted(context, intent)) {
            val prefs = context.getSharedPreferences(AwbahWidgets.PREFS, Context.MODE_PRIVATE)
            prefs.edit().putInt("tasbih_delta", prefs.getInt("tasbih_delta", 0) + 1).apply()
            Adhan.inbox(context, "tasbih", "1")
            AwbahWidgets.refreshAll(context)
        }
    }

    companion object {
        private val phrases = listOf("سُبْحَانَ اللَّهِ", "الْحَمْدُ لِلَّهِ", "اللَّهُ أَكْبَرُ")
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.load(ctx)
            val count = snap.tasbih
            val inRound = count % 33
            val roundNum = (count / 33) % phrases.size + 1
            val phrase = phrases[(count / 33) % phrases.size]
            val tap = PendingIntent.getBroadcast(ctx, 17, AwbahWidgets.signed(ctx, Intent(ctx, TasbihWidget::class.java).setAction(AwbahWidgets.ACTION_TASBIH)), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 420, 420)
                if (AwbahWidgets.small(125, 135)) {
                    val b = SmallWidgets.box(w)
                    val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                        SmallWidgets.tasbih(c, b, phase, count, phrase)
                    }
                    v.setOnClickPendingIntent(R.id.w_root, tap)
                    manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 420f; val sy = h / 420f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val cx = wf * 0.5f; val cy = hf * 0.46f; val r = 136f * s

                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, 56f * s, phase, cx, cy)
                    AwbahWidgets.drawCelestialMandala(c, cx, cy, 86f * s, phase, ac(0x20AEC0C0))
                    AwbahWidgets.drawBreathingHalo(c, cx, cy, 94f * s, phase, 0.85f)

                    for (i in 0 until 33) {
                        val ang = -Math.PI / 2 + i * (2 * Math.PI / 33)
                        val bx = cx + (r * cos(ang)).toFloat()
                        val by = cy + (r * sin(ang)).toFloat()
                        val isCurrent = i == inRound
                        val lit = i < inRound
                        if (isCurrent) {
                            val haloR = (if (phase < 0.5f) 13f else 17f) * s
                            c.drawCircle(bx, by, haloR, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x55EDF3F3 })
                            c.drawCircle(bx, by, 8.2f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = AwbahWidgets.COL_PEARL })
                        } else {
                            c.drawCircle(bx, by, (if (lit) 6.5f else 4.6f) * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                color = if (lit) AwbahWidgets.COL_SAGE_SOFT else 0x36F2F5F5
                            })
                        }
                    }

                    c.drawText(AwbahWidgets.arDigits(count), cx, cy + 12f * s, AwbahWidgets.tp(82f * s, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, true))
                    c.drawText(phrase, cx, cy + 62f * s, AwbahWidgets.tp(25f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER))

                    val roundTxt = AwbahWidgets.wt("roundNofM", "الدورة {0} من {1}", AwbahWidgets.arDigits(roundNum), AwbahWidgets.arDigits(3))
                    val rPaint = AwbahWidgets.tp(19f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val rw = rPaint.measureText(roundTxt) + 46f * sx
                    val rPill = RectF(cx - rw * 0.5f, hf - 66f * sy, cx + rw * 0.5f, hf - 24f * sy)
                    AwbahWidgets.drawGlassPill(c, rPill, 21f * s, active = false, phase = phase)
                    c.drawText(roundTxt, rPill.centerX(), rPill.centerY() + 7f * sy, rPaint)
                }
                v.setOnClickPendingIntent(R.id.w_root, tap)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 9. وِردك: Face 0 current stop ↔ Face 1 Juz/Page progress visual (tap cycles faces). */
class WirdWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        AwbahWidgets.handleCycle(context, intent) {
            val m = AppWidgetManager.getInstance(context)
            render(context, m, m.getAppWidgetIds(ComponentName(context, WirdWidget::class.java)))
        }
    }

    companion object {
        private val pageRegex = Regex("صفحة\\s*([٠-٩0-9]+)")
        private val juzRegex = Regex("الجزء\\s*([٠-٩0-9]+)")

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.load(ctx)
            val tap = AwbahWidgets.cyclePi(ctx, WirdWidget::class.java, "wird", 74)
            val face = AwbahWidgets.face(ctx, "wird", 2)
            val parsedPage = snap.wirdPage.takeIf { it > 0 } ?: pageRegex.find(snap.wirdSub)?.groupValues?.getOrNull(1)?.let(AwbahWidgets::parseArInt)
            val parsedJuz = snap.wirdJuz.takeIf { it > 0 } ?: juzRegex.find(snap.wirdSub)?.groupValues?.getOrNull(1)?.let(AwbahWidgets::parseArInt)
            val page = if (snap.wirdFresh) 0 else (parsedPage ?: 1).coerceIn(1, 604)
            val juz = if (snap.wirdFresh) 1 else (parsedJuz ?: (((page - 1) * 30) / 604 + 1)).coerceIn(1, 30)
            val progress = if (snap.wirdFresh) 0f else (page / 604f).coerceIn(0.01f, 1f)
            val pct = if (snap.wirdFresh) 0 else ((page * 100f) / 604f).roundToInt().coerceIn(1, 100)

            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 780, 340)
                if (AwbahWidgets.small(215, 150)) {
                    val b = SmallWidgets.box(w)
                    val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                        SmallWidgets.wird(
                            c, b, phase,
                            eye = if (face == 1) AwbahWidgets.w("khatmaProgress", "تقدم الختمة") else AwbahWidgets.w("dailyWird", "وِردك اليومي"),
                            title = if (face == 1) AwbahWidgets.wt("juzNofM", "الجزء {0} من {1}", AwbahWidgets.arDigits(juz), AwbahWidgets.arDigits(30)) else snap.wirdTitle,
                            sub = if (face == 1) AwbahWidgets.wt("remaining", "متبقي {0}", AwbahWidgets.arDigits(604 - page))
                                else AwbahWidgets.wt("juzNofM", "الجزء {0} من {1}", AwbahWidgets.arDigits(juz), AwbahWidgets.arDigits(30)),
                            progress = progress, pct = AwbahWidgets.wt("pct", "{0}٪", AwbahWidgets.arDigits(pct)), face = face,
                        )
                    }
                    v.setOnClickPendingIntent(R.id.w_root, tap)
                    manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 780f; val sy = h / 340f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()

                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, 96f * sx, hf * 0.46f, showHills = true)

                    if (face == 1) {
                        // Face 1: Juz & Page progress visual
                        val ringX = 96f * sx; val ringY = 112f * sy; val ringR = 46f * s
                        AwbahWidgets.drawBreathingHalo(c, ringX, ringY, 68f * s, phase, 0.85f)
                        c.drawCircle(ringX, ringY, ringR, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            style = Paint.Style.STROKE; strokeWidth = 5.5f * s; color = 0x55363946
                        })
                        if (progress > 0f) {
                            val oval = RectF(ringX - ringR, ringY - ringR, ringX + ringR, ringY + ringR)
                            c.drawArc(oval, -90f, 360f * progress, false, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                style = Paint.Style.STROKE
                                strokeWidth = 6f * s
                                strokeCap = Paint.Cap.ROUND
                                color = if (phase < 0.5f) AwbahWidgets.COL_SAGE_SOFT else AwbahWidgets.COL_ORB
                            })
                        }
                        c.drawText("${AwbahWidgets.arDigits(pct)}٪", ringX, ringY + 10f * s, AwbahWidgets.tp(24f * s, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, true))

                        val pillTxt = AwbahWidgets.w("khatmaProgress", "تقدم الختمة")
                        val pillPaint = AwbahWidgets.tp(22f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true)
                        val pw = pillPaint.measureText(pillTxt) + 46f * sx
                        val pill = RectF(wf - 38f * sx - pw, 24f * sy, wf - 38f * sx, 70f * sy)
                        AwbahWidgets.drawGlassPill(c, pill, 23f * s, active = true, phase = phase)
                        c.drawText(pillTxt, pill.centerX(), pill.centerY() + 8f * sy, pillPaint)

                        val juzLine = AwbahWidgets.wt("juzNofM", "الجزء {0} من {1}", AwbahWidgets.arDigits(juz), AwbahWidgets.arDigits(30))
                        c.drawText(juzLine, wf - 40f * sx, 120f * sy, AwbahWidgets.tp(38f * s, AwbahWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                        val rem = (604 - page).coerceAtLeast(0)
                        val pageLine = AwbahWidgets.sepAr(AwbahWidgets.wt("pageNofM", "صفحة {0} من {1} · باقي {2}", AwbahWidgets.arDigits(page), AwbahWidgets.arDigits(604), AwbahWidgets.arDigits(rem)))
                        val subP = AwbahWidgets.tp(21f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT)
                        val maxSubW = wf - 200f * sx
                        while (subP.measureText(pageLine) > maxSubW && subP.textSize > 15f * s) subP.textSize -= 1f * s
                        AwbahWidgets.drawRtl(c, pageLine, wf - 40f * sx, 162f * sy, subP)

                        // 30-Juz RTL progress strip (Juz 1 on the right .. Juz 30 on the left)
                        val barL = 40f * sx; val barR = wf - 40f * sx
                        val segGap = 3.2f * sx
                        val segW = (barR - barL - segGap * 29f) / 30f
                        val segT = 194f * sy; val segB = 224f * sy
                        for (j in 1..30) {
                            val right = barR - (j - 1) * (segW + segGap)
                            val left = right - segW
                            val segRect = RectF(left, segT, right, segB)
                            val done = !snap.wirdFresh && (j < juz || (page >= 604 && j == 30))
                            val active = !snap.wirdFresh && j == juz && page < 604
                            when {
                                active -> {
                                    c.drawRoundRect(segRect, 4f * s, 4f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                        color = if (phase < 0.5f) AwbahWidgets.COL_ORB else AwbahWidgets.COL_PEARL
                                    })
                                }
                                done -> {
                                    c.drawRoundRect(segRect, 4f * s, 4f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                        color = ac(0xCCAEC0C0)
                                    })
                                }
                                else -> {
                                    c.drawRoundRect(segRect, 4f * s, 4f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x3A363946 })
                                    c.drawRoundRect(segRect, 4f * s, 4f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                        style = Paint.Style.STROKE; strokeWidth = 1f * s; color = 0x44696773
                                    })
                                }
                            }
                        }

                        // Fine 604-page progress rail underneath
                        val pBar = RectF(barL, 240f * sy, barR, 252f * sy)
                        c.drawRoundRect(pBar, 6f * s, 6f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x44363946 })
                        if (progress > 0f) {
                            val fillW = (pBar.width() * progress).coerceAtLeast(12f * s)
                            val fillRect = RectF(pBar.right - fillW, pBar.top, pBar.right, pBar.bottom)
                            c.drawRoundRect(fillRect, 6f * s, 6f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                shader = LinearGradient(fillRect.left, 0f, fillRect.right, 0f, AwbahWidgets.COL_SAGE, AwbahWidgets.COL_ORB, Shader.TileMode.CLAMP)
                            })
                        }

                        c.drawLine(38f * sx, hf - 62f * sy, wf - 38f * sx, hf - 62f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            color = 0x44696773; strokeWidth = 1.2f * s
                        })
                        c.drawText(AwbahWidgets.w("tapResume", "المس للعودة لموضع التوقف"), wf - 40f * sx, hf - 26f * sy, AwbahWidgets.tp(20f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    } else {
                        // Face 0: current stop
                        val medX = 96f * sx; val medY = hf * 0.46f
                        AwbahWidgets.drawBreathingHalo(c, medX, medY, 72f * s, phase, 0.95f)
                        AwbahWidgets.drawRosette(c, medX, medY, 36f * s, AwbahWidgets.COL_ORB, 2.2f * s, rotDeg = phase * 22.5f)
                        AwbahWidgets.drawRosette(c, medX, medY, 20f * s, AwbahWidgets.COL_SAGE_SOFT, 1.4f * s, rotDeg = -phase * 22.5f)

                        val pillTxt = AwbahWidgets.w("dailyWird", "وِردك اليومي")
                        val pillPaint = AwbahWidgets.tp(22f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true)
                        val pw = pillPaint.measureText(pillTxt) + 46f * sx
                        val pill = RectF(wf - 38f * sx - pw, 26f * sy, wf - 38f * sx, 74f * sy)
                        AwbahWidgets.drawGlassPill(c, pill, 24f * s, active = true, phase = phase)
                        c.drawText(pillTxt, pill.centerX(), 58f * sy, pillPaint)

                        c.drawText(if (snap.wirdFresh) AwbahWidgets.w("firstStep", "أول خطوة في الختمة") else AwbahWidgets.w("continueFrom", "تابع من حيث وصلت"), wf - 40f * sx, 112f * sy, AwbahWidgets.tp(21f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                        val titlePaint = AwbahWidgets.tp(46f * s, AwbahWidgets.COL_PEARL, Paint.Align.RIGHT, true)
                        val titleMaxW = wf - 200f * sx
                        while (titlePaint.measureText(snap.wirdTitle) > titleMaxW && titlePaint.textSize > 26f * s) titlePaint.textSize -= 1f * s
                        c.drawText(TextUtils.ellipsize(snap.wirdTitle, titlePaint, titleMaxW, TextUtils.TruncateAt.END).toString(), wf - 40f * sx, 174f * sy, titlePaint)
                        val subStr = AwbahWidgets.sepAr(AwbahWidgets.arDigits(snap.wirdSub))
                        val subPaint = AwbahWidgets.tp(24f * s, AwbahWidgets.COL_ORB, Paint.Align.RIGHT)
                        AwbahWidgets.drawRtl(c, subStr, wf - 40f * sx, 226f * sy, subPaint)

                        c.drawLine(38f * sx, hf - 62f * sy, wf - 38f * sx, hf - 62f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                            color = 0x44696773; strokeWidth = 1.2f * s
                        })
                        c.drawText(AwbahWidgets.w("tapKhatma", "المس لعرض تقدم الختمة"), wf - 40f * sx, hf - 26f * sy, AwbahWidgets.tp(20f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    }
                    AwbahWidgets.drawFaceDots(c, 74f * sx, hf - 32f * sy, 2, face, 4.2f * s)
                }
                v.setOnClickPendingIntent(R.id.w_root, tap)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 10. صلّيت؟: 5 interactive prayer circles over a 2-phase living AWBAH Liquid Glass surface. */
class PrayedWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == AwbahWidgets.ACTION_PRAYED_TOGGLE && AwbahWidgets.trusted(context, intent)) {
            val p = intent.getStringExtra("prayer") ?: return
            if (p !in setOf("fajr", "dhuhr", "asr", "maghrib", "isha")) return
            val snap = AwbahWidgets.loadBoard(context)
            val nextVal = !(snap.prayed[p] ?: false)
            // A prayer can only be ticked once its time has come (un-ticking is always allowed).
            val five = AwbahWidgets.todayFive(snap, System.currentTimeMillis())
            val at = five.firstOrNull { it.key == p }?.millis ?: 0L
            if (nextVal && (at <= 0L || at > System.currentTimeMillis())) {
                android.widget.Toast.makeText(context, AwbahWidgets.w("notYet", "لسه وقت الصلاة ما دخلش"), android.widget.Toast.LENGTH_SHORT).show()
                return
            }
            AwbahWidgets.tickPrayer(context, p, nextVal)
            Adhan.inbox(context, "prayed_set", "$p:${if (nextVal) 1 else 0}")
            AwbahWidgets.refreshAll(context)
            // the row has just become tomorrow's: say that the tap was kept
            if (p == "isha" && nextVal) {
                android.widget.Toast.makeText(context, AwbahWidgets.w("dayDone", "اتسجّلت العشاء، ودي مواقيت بكرة"), android.widget.Toast.LENGTH_SHORT).show()
            }
        }
    }

    companion object {
        // read again at every drawing: the app's language may have changed since
        private val mapping get() = listOf(
            Triple("fajr", R.id.wp_fajr, AwbahWidgets.w("fajr", "الفجر")),
            Triple("dhuhr", R.id.wp_dhuhr, AwbahWidgets.w("dhuhr", "الظهر")),
            Triple("asr", R.id.wp_asr, AwbahWidgets.w("asr", "العصر")),
            Triple("maghrib", R.id.wp_maghrib, AwbahWidgets.w("maghrib", "المغرب")),
            Triple("isha", R.id.wp_isha, AwbahWidgets.w("isha", "العشاء")),
        )

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.loadBoard(ctx)
            val now = System.currentTimeMillis()
            val five = AwbahWidgets.todayFive(snap, now)
            val doneCount = mapping.count { snap.prayed[it.first] == true }
            val open = AwbahWidgets.openIntent(ctx, reqCode = 19)
            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 780, 190)
                val sx = w / 780f; val sy = h / 190f; val s = min(sx, sy)
                val ts = s * AwbahWidgets.tall(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val rightMargin = 20f * sx
                val scoreZoneW = 148f * sx
                val colW = (wf - rightMargin - scoreZoneW - 22f * sx) / 5f
                val scoreCx = wf - rightMargin - scoreZoneW * 0.5f

                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_prayed, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, 44f * s, phase, scoreCx, hf * 0.50f)

                    // Right column: score + question in ThmanyahSans
                    c.drawText(
                        "${AwbahWidgets.arDigits(doneCount)}/${AwbahWidgets.arDigits(5)}",
                        scoreCx,
                        88f * sy,
                        AwbahWidgets.tp(42f * s, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, bold = true),
                    )
                    c.drawText(
                        AwbahWidgets.w("prayedQ", "صلّيت؟"),
                        scoreCx,
                        138f * sy,
                        AwbahWidgets.fitted(AwbahWidgets.w("prayedQ", "صلّيت؟"), AwbahWidgets.tp(23f * ts, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, bold = false), scoreZoneW * 0.96f),
                    )

                    val cy = 72f * sy
                    val nameSize = mapping.minOf { AwbahWidgets.fitted(it.third, AwbahWidgets.tp(24f * ts, 0, Paint.Align.CENTER, true), colW * 0.92f).textSize }
                    for ((idx, item) in mapping.withIndex()) {
                        val (key, _, label) = item
                        val done = snap.prayed[key] == true
                        val at = five.firstOrNull { it.key == key }?.millis ?: 0L
                        val upcoming = !done && (at <= 0L || at > now)
                        val cx = wf - rightMargin - scoreZoneW - colW * (AwbahWidgets.slot(idx, mapping.size) + 0.5f)
                        if (done) {
                            AwbahWidgets.drawBreathingHalo(c, cx, cy, 44f * s, phase, 0.85f)
                            c.drawCircle(cx, cy, 17f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = ac(0x3CAEC0C0) })
                            c.drawCircle(cx, cy, 17f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                style = Paint.Style.STROKE; strokeWidth = 2.4f * s; color = AwbahWidgets.COL_ORB
                            })
                            val check = Path().apply {
                                moveTo(cx - 7.5f * s, cy + 0.5f * s)
                                lineTo(cx - 2f * s, cy + 6f * s)
                                lineTo(cx + 8f * s, cy - 5.5f * s)
                            }
                            c.drawPath(check, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                style = Paint.Style.STROKE; strokeWidth = 3f * s
                                strokeCap = Paint.Cap.ROUND; strokeJoin = Paint.Join.ROUND
                                color = AwbahWidgets.COL_PEARL
                            })
                        } else if (!upcoming) {
                            c.drawCircle(cx, cy, 16f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                style = Paint.Style.STROKE; strokeWidth = 2.6f * s; color = AwbahWidgets.COL_SAGE_SOFT
                            })
                        } else {
                            c.drawCircle(cx, cy, 4.5f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = AwbahWidgets.COL_TEXT3 })
                        }
                        c.drawText(
                            label,
                            cx,
                            138f * sy,
                            AwbahWidgets.tp(
                                nameSize,
                                if (done) AwbahWidgets.COL_PEARL else if (!upcoming) AwbahWidgets.COL_TEXT2 else AwbahWidgets.COL_SAGE_SOFT,
                                Paint.Align.CENTER,
                                bold = done,
                            ),
                        )
                    }
                }

                v.setOnClickPendingIntent(R.id.wp_open, open)
                for ((idx, item) in mapping.withIndex()) {
                    // the row cells sit right-to-left in the layout; each one ticks the prayer drawn above it
                    val rowId = item.second
                    val key = mapping[AwbahWidgets.slot(idx, mapping.size)].first
                    val pi = PendingIntent.getBroadcast(
                        ctx,
                        20 + idx,
                        AwbahWidgets.signed(ctx, Intent(ctx, PrayedWidget::class.java).setAction(AwbahWidgets.ACTION_PRAYED_TOGGLE).putExtra("prayer", key)),
                        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                    )
                    v.setOnClickPendingIntent(rowId, pi)
                }
                manager.updateAppWidget(id, v)
            }
        }
    }
}


/** 11. آية اليوم: curated verses from the bundled Uthmani Mushaf; pill/dots tap cycles, body tap opens reader at that verse. */
class AyahWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle) =
        render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        AwbahWidgets.handleCycle(context, intent) {
            val m = AppWidgetManager.getInstance(context)
            render(context, m, m.getAppWidgetIds(ComponentName(context, AyahWidget::class.java)))
        }
    }

    companion object {
        private data class CuratedAyah(val s: Int, val a: Int, val surah: String, val text: String)

        private val curatedPool = listOf(
            CuratedAyah(13, 28, "الرعد", "ٱلَّذِينَ ءَامَنُواْ وَتَطۡمَئِنُّ قُلُوبُهُم بِذِكۡرِ ٱللَّهِۗ أَلَا بِذِكۡرِ ٱللَّهِ تَطۡمَئِنُّ ٱلۡقُلُوبُ"),
            CuratedAyah(2, 152, "البقرة", "فَٱذۡكُرُونِيٓ أَذۡكُرۡكُمۡ وَٱشۡكُرُواْ لِي وَلَا تَكۡفُرُونِ"),
            CuratedAyah(94, 5, "الشرح", "فَإِنَّ مَعَ ٱلۡعُسۡرِ يُسۡرًا"),
            CuratedAyah(93, 5, AwbahWidgets.w("duha", "الضحى"), "وَلَسَوۡفَ يُعۡطِيكَ رَبُّكَ فَتَرۡضَىٰٓ"),
            CuratedAyah(16, 128, "النحل", "إِنَّ ٱللَّهَ مَعَ ٱلَّذِينَ ٱتَّقَواْ وَّٱلَّذِينَ هُم مُّحۡسِنُونَ"),
            CuratedAyah(3, 139, "آل عمران", "وَلَا تَهِنُواْ وَلَا تَحۡزَنُواْ وَأَنتُمُ ٱلۡأَعۡلَوۡنَ إِن كُنتُم مُّؤۡمِنِينَ"),
            CuratedAyah(2, 153, "البقرة", "يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ ٱسۡتَعِينُواْ بِٱلصَّبۡرِ وَٱلصَّلَوٰةِۚ إِنَّ ٱللَّهَ مَعَ ٱلصَّٰبِرِينَ"),
        )

        @Volatile private var quranFace: Typeface? = null
        private fun quran(ctx: Context): Typeface? = quranFace ?: runCatching {
            Typeface.createFromAsset(ctx.assets, "flutter_assets/assets/fonts/UthmanicHafs1Ver18.ttf")
        }.getOrNull().also { quranFace = it }

        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.load(ctx)
            val daily = if (snap.ayahText.isNotBlank()) {
                CuratedAyah(snap.ayahS, snap.ayahA, snap.ayahSurah.ifBlank { "الرعد" }, snap.ayahText)
            } else {
                CuratedAyah(13, 28, "الرعد", "أَلَا بِذِكۡرِ ٱللَّهِ تَطۡمَئِنُّ ٱلۡقُلُوبُ")
            }
            val extras = curatedPool.filterNot { it.s == daily.s && it.a == daily.a }.take(5)
            val items = listOf(daily) + extras
            val face = AwbahWidgets.face(ctx, "ayah", items.size)
            val cur = items[face]
            val tapCycle = AwbahWidgets.cyclePi(ctx, AyahWidget::class.java, "ayah", 75)
            val open = AwbahWidgets.openIntent(ctx, route = "quran:${cur.s}:${cur.a}", reqCode = 61)

            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 780, 350)
                if (AwbahWidgets.small(215, 150)) {
                    val b = SmallWidgets.box(w)
                    val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                        SmallWidgets.words(
                            c, b, phase, AwbahWidgets.w("ayahOfDay", "آية اليوم"), cur.text,
                            AwbahWidgets.sepAr(AwbahWidgets.wt("surahAyah", "سورة {0} · الآية {1}", cur.surah, AwbahWidgets.arDigits(cur.a))),
                            quran(ctx), items.size to face,
                        )
                    }
                    // the top band turns to another ayah, the rest opens this one
                    v.setViewVisibility(R.id.w_split_overlay, android.view.View.VISIBLE)
                    v.setOnClickPendingIntent(R.id.w_root, open)
                    v.setOnClickPendingIntent(R.id.w_tap_body, open)
                    v.setOnClickPendingIntent(R.id.w_tap_header, tapCycle)
                    v.setOnClickPendingIntent(R.id.w_tap_cycle, tapCycle)
                    manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 780f; val sy = h / 350f; val s = min(sx, sy)
                val ts = s * AwbahWidgets.tall(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, wf * 0.86f, hf * 0.22f)
                    AwbahWidgets.drawCelestialMandala(c, 90f * sx, hf * 0.50f, 84f * s, phase, ac(0x1CAEC0C0))

                    // Top-left interactive pill + face dots (inside w_tap_cycle)
                    val cycleTxt = AwbahWidgets.w("anotherAyah", "آية أخرى")
                    val cyclePaint = AwbahWidgets.tp(19f * ts, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true)
                    val cw = cyclePaint.measureText(cycleTxt) + 40f * sx
                    val cyclePill = RectF(38f * sx, 24f * sy, 38f * sx + cw, 70f * sy)
                    AwbahWidgets.drawGlassPill(c, cyclePill, 23f * s, active = false, phase = phase)
                    c.drawText(cycleTxt, cyclePill.centerX(), cyclePill.centerY() + 7f * sy, cyclePaint)
                    AwbahWidgets.drawFaceDots(c, cyclePill.right + 52f * sx, cyclePill.centerY(), items.size, face, 3.6f * s)

                    // Top-right header label
                    c.drawText(AwbahWidgets.w("ayahOfDay", "آية اليوم"), wf - 42f * sx, 56f * sy, AwbahWidgets.tp(24f * ts, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT, true))

                    // Main body: verse in the Mushaf font (largest size whose lines fit the card)
                    val area = hf - 154f * sy
                    var size = 52f * ts
                    fun layout(sz: Float): StaticLayout {
                        val p = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                            textSize = sz; color = AwbahWidgets.COL_PEARL; quran(ctx)?.let { typeface = it }
                        }
                        return StaticLayout.Builder.obtain(cur.text, 0, cur.text.length, p, (wf - 84f * sx).toInt())
                            .setAlignment(Layout.Alignment.ALIGN_CENTER)
                            .setTextDirection(TextDirectionHeuristics.RTL)
                            .setLineSpacing(0f, 1.15f).setIncludePad(false).build()
                    }
                    var sl = layout(size)
                    while (size > 18f * s && sl.height > area) { size -= 1f * s; sl = layout(size) }
                    val save = c.save()
                    c.translate(42f * sx, 80f * sy + (area - sl.height) / 2f)
                    sl.draw(c)
                    c.restoreToCount(save)

                    c.drawLine(38f * sx, hf - 62f * sy, wf - 38f * sx, hf - 62f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x44696773; strokeWidth = 1.2f * s })
                    val ref = AwbahWidgets.sepAr(AwbahWidgets.wt("surahAyah", "سورة {0} · الآية {1}", cur.surah, AwbahWidgets.arDigits(cur.a)))
                    c.drawText(ref, wf - 42f * sx, hf - 26f * sy, AwbahWidgets.tp(21f * ts, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                    c.drawText(AwbahWidgets.w("tapMushaf", "المس لفتح المصحف"), 42f * sx, hf - 26f * sy, AwbahWidgets.tp(19f * ts, AwbahWidgets.COL_ORB, Paint.Align.LEFT))
                }
                v.setViewVisibility(R.id.w_split_overlay, android.view.View.VISIBLE)
                v.setOnClickPendingIntent(R.id.w_root, open)
                v.setOnClickPendingIntent(R.id.w_tap_body, open)
                v.setOnClickPendingIntent(R.id.w_tap_header, open)
                v.setOnClickPendingIntent(R.id.w_tap_cycle, tapCycle)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 12. أوقات الليل والضحى: Face 0 5 night/duha times ↔ Face 1 Qiyam countdown, midnight/last-third & moon phase. */
class NightTimesWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
    override fun onAppWidgetOptionsChanged(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle) =
        render(context, appWidgetManager, intArrayOf(appWidgetId))

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        AwbahWidgets.handleCycle(context, intent) {
            val m = AppWidgetManager.getInstance(context)
            render(context, m, m.getAppWidgetIds(ComponentName(context, NightTimesWidget::class.java)))
        }
    }

    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = AwbahWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val tap = AwbahWidgets.cyclePi(ctx, NightTimesWidget::class.java, "night", 73)
            val face = AwbahWidgets.face(ctx, "night", 2)

            val maghribToday = snap.today.firstOrNull { it.key == "maghrib" }?.millis ?: 0L
            val fajrToday = snap.today.firstOrNull { it.key == "fajr" }?.millis ?: 0L
            val sunrise = snap.today.firstOrNull { it.key == "sunrise" }?.timeStr ?: "--:--"

            val nightStart: Long
            val nightEnd: Long
            if (maghribToday > 0L && fajrToday > 0L) {
                val nextFajrAfterMaghrib = snap.upcoming.firstOrNull {
                    it.key == "fajr" && it.millis > maghribToday && (it.millis - maghribToday) < 64_800_000L
                }?.millis ?: (fajrToday + 86_400_000L)
                var s0: Long
                var e0: Long
                if (now < fajrToday) {
                    s0 = maghribToday - 86_400_000L
                    e0 = fajrToday
                } else {
                    s0 = maghribToday
                    e0 = nextFajrAfterMaghrib
                    while (e0 <= now && (now - e0) < 30L * 86_400_000L) {
                        s0 += 86_400_000L
                        e0 += 86_400_000L
                    }
                }
                nightStart = s0
                nightEnd = e0
            } else {
                nightStart = 0L
                nightEnd = 0L
            }
            val hasNight = nightStart > 0L && nightEnd > nightStart
            val midnightMs = if (hasNight) nightStart + (nightEnd - nightStart) / 2L else 0L
            val lastThirdMs = if (hasNight) nightStart + ((nightEnd - nightStart) * 2L) / 3L else 0L
            val midnightStr = if (hasNight) AwbahWidgets.fmtMillis12h(midnightMs) else "--:--"
            val lastThirdStr = if (hasNight) AwbahWidgets.fmtMillis12h(lastThirdMs) else snap.lastThird

            val cells = listOf(
                AwbahWidgets.w("imsak", "الإمساك") to snap.imsak, AwbahWidgets.w("sunrise", "الشروق") to sunrise, AwbahWidgets.w("duha", "الضحى") to snap.duha,
                AwbahWidgets.w("midnight", "منتصف الليل") to midnightStr, AwbahWidgets.w("lastThird", "الثلث الأخير") to lastThirdStr,
            )

            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 780, 350)
                if (AwbahWidgets.small(215, 150)) {
                    val b = SmallWidgets.box(w)
                    val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                        if (face == 0) SmallWidgets.night(c, b, phase, cells.map { it.first to AwbahWidgets.arDigits(it.second) }, face)
                        else {
                            val inThird = hasNight && now in lastThirdMs until nightEnd
                            SmallWidgets.qiyam(
                                c, b, phase,
                                eye = if (inThird || !hasNight) AwbahWidgets.w("qiyam", "قيام الليل") else AwbahWidgets.w("lastThird", "الثلث الأخير"),
                                main = when {
                                    !hasNight -> AwbahWidgets.w("openAwbah", "افتح أوبة")
                                    inThird -> AwbahWidgets.wt("leftToFajr", "باقي للفجر {0}", AwbahWidgets.formatLeft(nightEnd - now))
                                    else -> AwbahWidgets.wt("inX", "بعد {0}", AwbahWidgets.formatLeft(lastThirdMs - now))
                                },
                                rows = listOf(
                                    AwbahWidgets.w("midnight", "منتصف الليل") to AwbahWidgets.arDigits(midnightStr),
                                    AwbahWidgets.w("lastThird", "الثلث الأخير") to AwbahWidgets.arDigits(lastThirdStr),
                                ),
                            ) { cc, x, y, r ->
                                if (snap.moonK >= 0) AwbahWidgets.drawMoonPhase(cc, x, y, r, AwbahWidgets.COL_ORB, snap.moonK, snap.moonWax)
                                else AwbahWidgets.drawCrescent(cc, x, y, r, AwbahWidgets.COL_ORB)
                            }
                        }
                    }
                    v.setOnClickPendingIntent(R.id.w_root, tap)
                    manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 780f; val sy = h / 350f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, 48f * s, phase, wf * 0.14f, hf * 0.30f, showHills = true)
                    AwbahWidgets.drawBreathingHalo(c, 70f * sx, 62f * sy, 38f * s, phase, 0.85f)
                    if (snap.moonK >= 0) AwbahWidgets.drawMoonPhase(c, 70f * sx, 62f * sy, 22f * s, AwbahWidgets.COL_ORB, snap.moonK, snap.moonWax)
                    else AwbahWidgets.drawCrescent(c, 70f * sx, 62f * sy, 22f * s, AwbahWidgets.COL_ORB)

                    if (face == 1) {
                        // Face 1: Qiyam countdown + midnight/last-third remaining + moon phase label
                        c.drawText(AwbahWidgets.w("qiyamMoon", "قيام الليل والقمر"), wf - 42f * sx, 60f * sy, AwbahWidgets.tp(26f * s, AwbahWidgets.COL_PEARL, Paint.Align.RIGHT, true))

                        val moonLabel = if (snap.moonK >= 0) {
                            val pct = (snap.moonK.coerceIn(0.0, 1.0) * 100.0).roundToInt()
                            AwbahWidgets.sepAr("${AwbahWidgets.moonPhaseNameAr(snap.moonK, snap.moonWax)} · ${AwbahWidgets.wt("pct", "{0}٪", AwbahWidgets.arDigits(pct))}")
                        } else {
                            AwbahWidgets.w("moonTonight", "القمر الليلة")
                        }
                        val moonPaint = AwbahWidgets.tp(20f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER, true)
                        val mpw = moonPaint.measureText(moonLabel) + 42f * sx
                        val moonPill = RectF(38f * sx, 108f * sy, 38f * sx + mpw, 156f * sy)
                        AwbahWidgets.drawGlassPill(c, moonPill, 24f * s, active = false, phase = phase)
                        c.drawText(moonLabel, moonPill.centerX(), moonPill.centerY() + 7f * sy, moonPaint)

                        val inLastThird = hasNight && now in lastThirdMs until nightEnd
                        val qiyamEye = when {
                            !hasNight -> AwbahWidgets.w("qiyam", "قيام الليل")
                            inLastThird -> AwbahWidgets.w("inLastThird", "أنت في الثلث الأخير · قيام الليل")
                            else -> AwbahWidgets.w("lastThirdCountdown", "العد التنازلي للثلث الأخير")
                        }
                        val qiyamMain = when {
                            !hasNight -> AwbahWidgets.w("openToSet", "افتح التطبيق لضبط المواقيت")
                            inLastThird -> AwbahWidgets.wt("leftToFajr", "باقي للفجر {0}", AwbahWidgets.formatLeft(nightEnd - now))
                            else -> AwbahWidgets.wt("inX", "بعد {0}", AwbahWidgets.formatLeft(lastThirdMs - now))
                        }
                        c.drawText(qiyamEye, wf - 42f * sx, 114f * sy, AwbahWidgets.tp(20f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.RIGHT))
                        val qMainPaint = AwbahWidgets.tp(if (hasNight) 38f * s else 24f * s, AwbahWidgets.COL_PEARL, Paint.Align.RIGHT, true)
                        val qMaxW = (wf - 42f * sx - moonPill.right - 20f * sx).coerceAtLeast(160f * sx)
                        while (qMainPaint.measureText(qiyamMain) > qMaxW && qMainPaint.textSize > 18f * s) qMainPaint.textSize -= 1f * s
                        AwbahWidgets.drawRtl(c, qiyamMain, wf - 42f * sx, 166f * sy, qMainPaint)

                        // Bottom 2-column strip: midnight | last third
                        val divY = 192f * sy
                        c.drawLine(38f * sx, divY, wf - 38f * sx, divY, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x3A696773; strokeWidth = 1.2f * s })
                        c.drawLine(wf * 0.5f, divY + 12f * sy, wf * 0.5f, hf - 40f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x3A696773; strokeWidth = 1.2f * s })

                        val midRem = when {
                            !hasNight -> "--"
                            now < midnightMs -> AwbahWidgets.wt("remaining", "متبقي {0}", AwbahWidgets.formatLeft(midnightMs - now))
                            now < nightEnd -> AwbahWidgets.wt("passedAgo", "مرّ منذ {0}", AwbahWidgets.formatLeft(now - midnightMs))
                            else -> "--"
                        }
                        val thirdRem = when {
                            !hasNight -> "--"
                            now < lastThirdMs -> AwbahWidgets.wt("remaining", "متبقي {0}", AwbahWidgets.formatLeft(lastThirdMs - now))
                            now < nightEnd -> AwbahWidgets.wt("nowToFajr", "الآن · للفجر {0}", AwbahWidgets.formatLeft(nightEnd - now))
                            else -> "--"
                        }

                        val rCx = wf * 0.75f
                        c.drawText(AwbahWidgets.w("midnight", "منتصف الليل"), rCx, 224f * sy, AwbahWidgets.tp(19f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))
                        c.drawText(AwbahWidgets.arDigits(midnightStr), rCx, 260f * sy, AwbahWidgets.tp(27f * s, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, true))
                        c.drawText(midRem, rCx, 294f * sy, AwbahWidgets.tp(18f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER))

                        val lCx = wf * 0.25f
                        c.drawText(AwbahWidgets.w("lastThird", "الثلث الأخير"), lCx, 224f * sy, AwbahWidgets.tp(19f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))
                        c.drawText(AwbahWidgets.arDigits(lastThirdStr), lCx, 260f * sy, AwbahWidgets.tp(27f * s, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, true))
                        c.drawText(thirdRem, lCx, 294f * sy, AwbahWidgets.tp(18f * s, AwbahWidgets.COL_ORB, Paint.Align.CENTER))
                    } else {
                        // Face 0: 5 night/duha times
                        c.drawText(AwbahWidgets.w("nightDuha", "أوقات الليل والضحى"), wf - 42f * sx, 60f * sy, AwbahWidgets.tp(26f * s, AwbahWidgets.COL_PEARL, Paint.Align.RIGHT, true))
                        val top = 112f * sy
                        val colW = wf / cells.size
                        for ((i, cell) in cells.withIndex()) {
                            val k = AwbahWidgets.slot(i, cells.size)
                            val right = wf - k * colW
                            val cx = right - colW / 2f
                            if (k > 0) c.drawLine(right, top, right, hf - 44f * sy, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x3A696773; strokeWidth = 1.2f * s })
                            c.drawText(cell.first, cx, top + 58f * sy, AwbahWidgets.tp(20f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))
                            c.drawText(AwbahWidgets.arDigits(cell.second), cx, top + 128f * sy, AwbahWidgets.tp(30f * s, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, true))
                        }
                    }
                    AwbahWidgets.drawFaceDots(c, wf * 0.5f, hf - 22f * sy, 2, face, 4.2f * s)
                }
                v.setOnClickPendingIntent(R.id.w_root, tap)
                manager.updateAppWidget(id, v)
            }
        }
    }
}


/** 13. القبلة والمؤذن: the Qibla bearing for the chosen city + the next prayer's muezzin. */
class QiblaWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        AwbahWidgets.scheduleTick(context)
    }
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
            val snap = AwbahWidgets.load(ctx)
            val deg = bearing(snap.lat, snap.lng)
            val next = snap.next(System.currentTimeMillis())
            val open = AwbahWidgets.openIntent(ctx, route = "tab:3", reqCode = 63)
            for (id in ids) {
                val (w, h) = AwbahWidgets.cellPixels(ctx, manager, id, 400, 400)
                if (AwbahWidgets.small(125, 135)) {
                    val b = SmallWidgets.box(w)
                    val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                        SmallWidgets.qibla(c, b, phase, deg)
                    }
                    v.setOnClickPendingIntent(R.id.w_root, open)
                    manager.updateAppWidget(id, v)
                    continue
                }
                val sx = w / 400f; val sy = h / 400f; val s = min(sx, sy)
                val wf = w.toFloat(); val hf = h.toFloat()
                val v = AwbahWidgets.bindFlipperFrames(ctx, R.layout.sakina_widget_img, w, h) { c, phase ->
                    AwbahWidgets.drawLivingCard(c, wf, hf, 44f * s, phase, wf * 0.5f, hf * 0.42f)
                    // T-31: «mihrab sight» like the app's Qibla — an arch with the Kaaba,
                    // the bearing as the hero number, and a short degree tape (no dial).
                    val cx = wf / 2f
                    val aL = 92f * sx; val aR = wf - 92f * sx; val aT = 34f * sy; val aB = 232f * sy; val rise = 64f * sy
                    val arch = Path().apply {
                        moveTo(aL, aB); lineTo(aL, aT + rise)
                        cubicTo(aL, aT + rise * 0.4f, cx - (cx - aL) * 0.42f, aT + rise * 0.1f, cx, aT)
                        cubicTo(cx + (aR - cx) * 0.42f, aT + rise * 0.1f, aR, aT + rise * 0.4f, aR, aT + rise)
                        lineTo(aR, aB); close()
                    }
                    c.drawPath(arch, Paint(Paint.ANTI_ALIAS_FLAG).apply { shader = LinearGradient(0f, aT, 0f, aB, ac(0x33AEC0C0), 0x08363946, Shader.TileMode.CLAMP) })
                    c.drawPath(arch, Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 1.8f * s; shader = LinearGradient(aL, aT, aR, aB, 0xCCEDF3F3.toInt(), ac(0x44819595), Shader.TileMode.CLAMP) })
                    // Kaaba glyph
                    val kc = 118f * sy; val kw = 46f * s
                    AwbahWidgets.drawBreathingHalo(c, cx, kc, 52f * s, phase, 0.7f)
                    val body = RectF(cx - kw / 2f, kc - kw * 0.45f, cx + kw / 2f, kc + kw * 0.5f)
                    c.drawRoundRect(body, 4f * s, 4f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF0E1015.toInt() })
                    c.drawRoundRect(body, 4f * s, 4f * s, Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 2f * s; color = AwbahWidgets.COL_ORB })
                    c.drawRect(body.left, body.top + body.height() * 0.24f, body.right, body.top + body.height() * 0.36f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = AwbahWidgets.COL_ORB })
                    c.drawText("${AwbahWidgets.arDigits(deg.roundToInt())}°", cx, 212f * sy, AwbahWidgets.tp(44f * s, AwbahWidgets.COL_PEARL, Paint.Align.CENTER, false))
                    // short tape: north at the left end, the Kaaba's mark at its bearing
                    val tL = 60f * sx; val tR = wf - 60f * sx; val ty = 262f * sy
                    c.drawLine(tL, ty, tR, ty, Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeWidth = 1.4f * s; color = ac(0x55AEC0C0) })
                    for (d in 0..360 step 45) {
                        val x = tR - (tR - tL) * d / 360f
                        c.drawLine(x, ty - (if (d % 90 == 0) 8f else 5f) * s, x, ty, Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeWidth = 1.2f * s; color = ac(0x88AEC0C0) })
                    }
                    AwbahWidgets.drawOctStar(c, tR - (tR - tL) * (deg / 360.0).toFloat(), ty, 8f * s, AwbahWidgets.COL_PEARL)
                    c.drawText(AwbahWidgets.w("qiblaFromNorth", "القبلة من الشمال"), cx, 300f * sy, AwbahWidgets.tp(20f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER, true))
                    val mz = snap.muezzin.ifBlank { AwbahWidgets.w("adhan", "الأذان") }
                    val mp = AwbahWidgets.tp(18f * s, AwbahWidgets.COL_SAGE_SOFT, Paint.Align.CENTER)
                    val bottomLine = listOfNotNull(next?.name?.takeIf { it.isNotBlank() }, mz).joinToString(" · ").let(AwbahWidgets::sepAr)
                    c.drawText(TextUtils.ellipsize(bottomLine, mp, wf - 40f * sx, TextUtils.TruncateAt.END).toString(), cx, 350f * sy, mp)
                }
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** Accent-mapped colour for widget providers outside [AwbahWidgets] (see [AwbahWidgets.ac]). */
internal fun ac(c: Int): Int = AwbahWidgets.ac(c)
internal fun ac(c: Long): Int = AwbahWidgets.ac(c)
