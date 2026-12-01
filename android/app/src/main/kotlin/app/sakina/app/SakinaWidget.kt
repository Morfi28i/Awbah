package app.sakina.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.os.SystemClock
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** Shared data & Canvas drawing helpers for all 10 Sakina home-screen widgets. */
object SakinaWidgets {
    const val PREFS = "sakina_widget"
    const val ACTION_REFRESH = "app.sakina.app.WIDGET_REFRESH"
    const val ACTION_TASBIH = "app.sakina.app.WIDGET_TASBIH"
    const val ACTION_DHIKR_NEXT = "app.sakina.app.WIDGET_DHIKR_NEXT"
    const val ACTION_PRAYED_TOGGLE = "app.sakina.app.WIDGET_PRAYED_TOGGLE"

    @Volatile private var widgetRegular: Typeface? = null
    @Volatile private var widgetMedium: Typeface? = null

    data class PrayerEntry(val key: String, val name: String, val millis: Long, val timeStr: String)

    data class Snapshot(
        val upcoming: List<PrayerEntry>,
        val today: List<PrayerEntry>,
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
        val dhikrCat: String,
        val dhikrText: String,
        val dhikrSource: String,
        val dhikrList: List<Triple<String, String, String>>,
    ) {
        fun next(now: Long): PrayerEntry? = upcoming.firstOrNull { it.millis > now }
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

    fun load(ctx: Context): Snapshot {
        loadWidgetFonts(ctx)
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString("data", "{}") ?: "{}"
        val obj = try {
            if (raw.trim().startsWith("[")) JSONObject().put("upcoming", JSONArray(raw)) else JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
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
            upcoming = parseEntries(obj.optJSONArray("upcoming")),
            today = parseEntries(obj.optJSONArray("today")),
            hijriDay = obj.optString("hijriDay", ""),
            hijriMonth = obj.optString("hijriMonth", ""),
            hijriYear = obj.optString("hijriYear", ""),
            greg = obj.optString("greg", ""),
            weekday = obj.optString("weekday", ""),
            ramadanDays = obj.optInt("ramadanDays", -1),
            prayed = prayedMap,
            tasbih = max(0, tasbihBase + tasbihDelta),
            wirdTitle = obj.optString("wirdTitle", "ابدأ من الفاتحة"),
            wirdSub = obj.optString("wirdSub", "المس عشان تفتح المصحف"),
            wirdRoute = obj.optString("wirdRoute", "quran:1:1"),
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
        return if (h > 0) "$h:${m.toString().padStart(2, '0')}" else "$m د"
    }

    fun formatLeftWords(ms: Long): String {
        val totalMin = max(0L, (ms + 59_999L) / 60_000L)
        val h = totalMin / 60
        val m = totalMin % 60
        return when {
            h > 0 && m > 0 -> "بعد $h ساعات و$m دقيقة"
            h > 0 -> "بعد $h ساعات"
            else -> "بعد $m دقيقة"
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

    fun drawCard(c: Canvas, w: Float, h: Float, radius: Float = 52f, topColor: Int = 0xFF3B3E4D.toInt(), botColor: Int = 0xFF000000.toInt(), stroke: Int = 0x88819595.toInt()) {
        val rect = RectF(2f, 2f, w - 2f, h - 2f)
        val card = Path().apply {
            addRoundRect(rect, radius, radius, Path.Direction.CW)
        }
        val save = c.save()
        c.clipPath(card)
        val bg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(0f, 0f, 0f, h, topColor, botColor, Shader.TileMode.CLAMP)
        }
        c.drawRoundRect(rect, radius, radius, bg)
        val glowRadius = max(w, h) * 0.72f
        val tealGlow = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.84f,
                h * 0.10f,
                glowRadius,
                intArrayOf(0x44819595.toInt(), 0x16819595, 0x00819595),
                floatArrayOf(0f, 0.46f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        c.drawRect(rect, tealGlow)
        val violetGlow = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.08f,
                h * 0.94f,
                glowRadius * 0.78f,
                intArrayOf(0x28696773, 0x10696773, 0x00696773),
                floatArrayOf(0f, 0.52f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        c.drawRect(rect, violetGlow)
        c.restoreToCount(save)
        val border = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 3f
            color = stroke
        }
        c.drawRoundRect(rect, radius, radius, border)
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

/** 1. الصلاة الجاية: next prayer, adhan time, and live countdown chronometer. */
class SakinaWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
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
            val name = next?.name ?: "أوبة"
            val time = if (next != null) "الأذان ${next.timeStr}" else "افتح التطبيق مرة"
            val target = next?.millis ?: 0L
            val open = SakinaWidgets.openIntent(context, reqCode = 10)
            for (id in ids) {
                val v = RemoteViews(context.packageName, R.layout.sakina_widget)
                v.setTextViewText(R.id.w_name, name)
                v.setTextViewText(R.id.w_time, time)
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

/** 2. الخمس صلوات: horizontal strip of the 5 obligatory prayers with the next one highlighted. */
class FivePrayersWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val five = snap.today.filter { it.key != "sunrise" }.ifEmpty {
                listOf("الفجر", "الظهر", "العصر", "المغرب", "العشاء").map { SakinaWidgets.PrayerEntry("", it, 0L, "--:--") }
            }
            val w = 780; val h = 190
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            SakinaWidgets.drawCard(c, w.toFloat(), h.toFloat(), 44f)
            val colW = (w - 32f) / 5f
            for (i in 0 until min(5, five.size)) {
                val p = five[i]
                // RTL: index 0 (Fajr) on the right
                val cx = w - 16f - colW * (i + 0.5f)
                val isNext = next != null && (p.key == next.key || p.name == next.name)
                if (isNext) {
                    val hl = RectF(cx - colW * 0.46f, 16f, cx + colW * 0.46f, h - 16f)
                    c.drawRoundRect(hl, 28f, 28f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x44819595 })
                }
                c.drawText(p.name, cx, 66f, SakinaWidgets.tp(24f, if (isNext) 0xFFAEC0C0.toInt() else 0xCCF2F5F5.toInt(), Paint.Align.CENTER, isNext))
                c.drawText(p.timeStr.replace(" ص", "").replace(" م", ""), cx, 118f, SakinaWidgets.tp(34f, 0xFFF2F5F5.toInt(), Paint.Align.CENTER, isNext))
                if (isNext && next != null) {
                    c.drawText("بعد ${SakinaWidgets.formatLeft(next.millis - now)}", cx, 156f, SakinaWidgets.tp(20f, 0xFF819595.toInt(), Paint.Align.CENTER))
                }
            }
            val open = SakinaWidgets.openIntent(ctx, reqCode = 11)
            for (id in ids) {
                val v = RemoteViews(ctx.packageName, R.layout.sakina_widget_img)
                v.setImageViewBitmap(R.id.w_img, bmp)
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 3. رحلة الشمس: day arc with prayers plotted along the sky curve + countdown. */
class SunPathWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val w = 780; val h = 360
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            SakinaWidgets.drawCard(c, w.toFloat(), h.toFloat(), 48f, 0xFF363946.toInt(), 0xFF08090C.toInt())
            // horizon band
            val horY = h * 0.60f
            c.drawRect(RectF(2f, horY, w - 2f, horY + 3f), Paint().apply { color = 0x44819595 })
            // dotted arc across the sky
            val arcPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x66819595 }
            for (i in 0..28) {
                val frac = i / 28f
                val x = w - 90f - frac * (w - 180f)
                val y = horY + 38f - sin(frac * Math.PI).toFloat() * 175f
                c.drawCircle(x, y, 3f, arcPaint)
            }
            val pts = listOf("الفجر" to 0.04f, "الظهر" to 0.45f, "العصر" to 0.64f, "المغرب" to 0.84f, "العشاء" to 0.94f)
            for ((label, frac) in pts) {
                val x = w - 90f - frac * (w - 180f)
                val y = horY + 38f - sin(frac * Math.PI).toFloat() * 175f
                val isNext = next != null && next.name == label
                c.drawCircle(x, y, if (isNext) 10f else 6f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = if (isNext) 0xFF819595.toInt() else 0xCCF2F5F5.toInt() })
                c.drawText(label, x, y - 16f, SakinaWidgets.tp(22f, if (isNext) 0xFFAEC0C0.toInt() else 0xCCF2F5F5.toInt(), Paint.Align.CENTER, isNext))
            }
            val title = if (next != null) "${next.name} ${SakinaWidgets.formatLeftWords(next.millis - now)}" else "أوبة"
            c.drawText(title, w - 36f, h - 38f, SakinaWidgets.tp(28f, 0xFFF2F5F5.toInt(), Paint.Align.RIGHT, true))
            if (next != null) {
                c.drawText(next.timeStr, 36f, h - 38f, SakinaWidgets.tp(24f, 0xCCF2F5F5.toInt(), Paint.Align.LEFT))
            }
            val open = SakinaWidgets.openIntent(ctx, reqCode = 12)
            for (id in ids) {
                val v = RemoteViews(ctx.packageName, R.layout.sakina_widget_img)
                v.setImageViewBitmap(R.id.w_img, bmp)
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 4. اليوم: full day overview with sky header + all 6 times. */
class TodayWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val w = 760; val h = 760
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            SakinaWidgets.drawCard(c, w.toFloat(), h.toFloat(), 56f, 0xFF363946.toInt(), 0xFF06070A.toInt())
            // Header
            c.drawText("الصلاة الجاية", w - 42f, 70f, SakinaWidgets.tp(24f, 0xFF819595.toInt(), Paint.Align.RIGHT))
            if (snap.hijriDay.isNotEmpty()) {
                c.drawText("${snap.hijriDay} ${snap.hijriMonth}", 42f, 70f, SakinaWidgets.tp(24f, 0xCCF2F5F5.toInt(), Paint.Align.LEFT))
            }
            c.drawText(next?.name ?: "أوبة", w - 42f, 146f, SakinaWidgets.tp(56f, 0xFFF2F5F5.toInt(), Paint.Align.RIGHT, true))
            if (next != null) {
                c.drawText("بعد ${SakinaWidgets.formatLeft(next.millis - now)} · الأذان ${next.timeStr}", w - 42f, 198f, SakinaWidgets.tp(26f, 0xFFAEC0C0.toInt(), Paint.Align.RIGHT))
            }
            // Dark hill divider
            val hill = Path().apply {
                moveTo(2f, 290f)
                quadTo(w / 2f, 235f, w - 2f, 290f)
                lineTo(w - 2f, h - 2f)
                lineTo(2f, h - 2f)
                close()
            }
            c.drawPath(hill, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF0E1015.toInt() })
            // 6 prayer rows
            val rows = snap.today.ifEmpty {
                listOf("الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء").map { SakinaWidgets.PrayerEntry("", it, 0L, "--:--") }
            }
            var y = 330f
            for (p in rows.take(6)) {
                val isNext = next != null && (p.key == next.key || p.name == next.name)
                if (isNext) {
                    c.drawRoundRect(RectF(28f, y - 42f, w - 28f, y + 18f), 22f, 22f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x38819595 })
                }
                val col = if (isNext) 0xFFAEC0C0.toInt() else if (p.key == "sunrise") 0x88F2F5F5.toInt() else 0xFFF2F5F5.toInt()
                c.drawText(p.name, w - 52f, y, SakinaWidgets.tp(28f, col, Paint.Align.RIGHT, isNext))
                c.drawText(p.timeStr, 52f, y, SakinaWidgets.tp(28f, col, Paint.Align.LEFT, isNext))
                y += 66f
            }
            val open = SakinaWidgets.openIntent(ctx, reqCode = 13)
            for (id in ids) {
                val v = RemoteViews(ctx.packageName, R.layout.sakina_widget_img)
                v.setImageViewBitmap(R.id.w_img, bmp)
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 5. التقويم الهجري: Hijri day, month, year, Gregorian date, and Ramadan countdown. */
class HijriWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val w = 380; val h = 380
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            SakinaWidgets.drawCard(c, w.toFloat(), h.toFloat(), 56f)
            c.drawText(snap.weekday.ifEmpty { "اليوم" }, w - 34f, 62f, SakinaWidgets.tp(24f, 0xFF819595.toInt(), Paint.Align.RIGHT))
            c.drawText(snap.hijriDay.ifEmpty { "--" }, w / 2f, 174f, SakinaWidgets.tp(96f, 0xFFF2F5F5.toInt(), Paint.Align.CENTER))
            c.drawText(snap.hijriMonth.ifEmpty { "التقويم الهجري" }, w / 2f, 232f, SakinaWidgets.tp(30f, 0xFFF2F5F5.toInt(), Paint.Align.CENTER, true))
            val sub = listOf(snap.hijriYear, snap.greg).filter { it.isNotEmpty() }.joinToString(" · ")
            if (sub.isNotEmpty()) c.drawText(sub, w / 2f, 272f, SakinaWidgets.tp(22f, 0x99F2F5F5.toInt(), Paint.Align.CENTER))
            if (snap.ramadanDays >= 0) {
                val r = if (snap.ramadanDays == 0) "رمضان مبارك" else "${snap.ramadanDays} يوم على رمضان"
                c.drawText(r, w / 2f, 332f, SakinaWidgets.tp(24f, 0xFFAEC0C0.toInt(), Paint.Align.CENTER))
            }
            val open = SakinaWidgets.openIntent(ctx, reqCode = 14)
            for (id in ids) {
                val v = RemoteViews(ctx.packageName, R.layout.sakina_widget_img)
                v.setImageViewBitmap(R.id.w_img, bmp)
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 6. سطر شفاف: clean frosted transparent line with next prayer, countdown, time & Hijri date. */
class TransparentLineWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val now = System.currentTimeMillis()
            val next = snap.next(now)
            val w = 780; val h = 160
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            SakinaWidgets.drawCard(c, w.toFloat(), h.toFloat(), 40f, 0x88363946.toInt(), 0x5512141A, 0x55819595)
            val title = if (next != null) "${next.name} بعد ${SakinaWidgets.formatLeft(next.millis - now)}" else "أوبة"
            c.drawText(title, w - 36f, 76f, SakinaWidgets.tp(34f, 0xFFF2F5F5.toInt(), Paint.Align.RIGHT, true))
            val sub = listOf(snap.weekday, "${snap.hijriDay} ${snap.hijriMonth}".trim()).filter { it.isNotEmpty() }.joinToString(" · ")
            if (sub.isNotEmpty()) c.drawText(sub, w - 36f, 122f, SakinaWidgets.tp(24f, 0xCCF2F5F5.toInt(), Paint.Align.RIGHT))
            if (next != null) {
                c.drawText(next.timeStr.replace(" ص", "").replace(" م", ""), 40f, 102f, SakinaWidgets.tp(52f, 0xFFF2F5F5.toInt(), Paint.Align.LEFT))
            }
            val open = SakinaWidgets.openIntent(ctx, reqCode = 15)
            for (id in ids) {
                val v = RemoteViews(ctx.packageName, R.layout.sakina_widget_img)
                v.setImageViewBitmap(R.id.w_img, bmp)
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 7. ذكر الوقت: time-appropriate dhikr card with source; tap to cycle to the next dhikr. */
class DhikrWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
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
            val w = 780; val h = 340
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            SakinaWidgets.drawCard(c, w.toFloat(), h.toFloat(), 48f)
            // Category pill
            c.drawRoundRect(RectF(w - 220f, 28f, w - 30f, 78f), 25f, 25f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x38819595 })
            c.drawText(snap.dhikrCat, w - 125f, 62f, SakinaWidgets.tp(24f, 0xFFAEC0C0.toInt(), Paint.Align.CENTER, true))
            // Dhikr text wrapped
            val textPaint = SakinaWidgets.tp(34f, 0xFFF2F5F5.toInt(), Paint.Align.RIGHT)
            val sl = StaticLayout.Builder.obtain(snap.dhikrText, 0, snap.dhikrText.length, textPaint, w - 76)
                .setAlignment(Layout.Alignment.ALIGN_NORMAL)
                .setMaxLines(3)
                .build()
            c.save()
            c.translate(38f, 108f)
            sl.draw(c)
            c.restore()
            if (snap.dhikrSource.isNotEmpty()) {
                c.drawText(snap.dhikrSource, w - 38f, h - 34f, SakinaWidgets.tp(22f, 0x99F2F5F5.toInt(), Paint.Align.RIGHT))
            }
            c.drawText("المس للذكر التالي", 38f, h - 34f, SakinaWidgets.tp(20f, 0xAA819595.toInt(), Paint.Align.LEFT))
            val nextPi = PendingIntent.getBroadcast(ctx, 16, Intent(ctx, DhikrWidget::class.java).setAction(SakinaWidgets.ACTION_DHIKR_NEXT), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            for (id in ids) {
                val v = RemoteViews(ctx.packageName, R.layout.sakina_widget_img)
                v.setImageViewBitmap(R.id.w_img, bmp)
                v.setOnClickPendingIntent(R.id.w_root, nextPi)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 8. السبحة: interactive 33-bead tasbih counter right on the home screen. */
class TasbihWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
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
            val phrase = phrases[(count / 33) % phrases.size]
            val w = 380; val h = 380
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            SakinaWidgets.drawCard(c, w.toFloat(), h.toFloat(), 56f)
            val cx = w / 2f; val cy = h / 2f; val r = 136f
            for (i in 0 until 33) {
                val ang = -Math.PI / 2 + i * (2 * Math.PI / 33)
                val bx = cx + (r * cos(ang)).toFloat()
                val by = cy + (r * sin(ang)).toFloat()
                val lit = i < inRound
                c.drawCircle(bx, by, if (lit) 7f else 5f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = if (lit) 0xFF819595.toInt() else 0x30F2F5F5 })
            }
            c.drawText(count.toString(), cx, cy + 10f, SakinaWidgets.tp(78f, 0xFFF2F5F5.toInt(), Paint.Align.CENTER))
            c.drawText(phrase, cx, cy + 62f, SakinaWidgets.tp(26f, 0xFFAEC0C0.toInt(), Paint.Align.CENTER))
            val tap = PendingIntent.getBroadcast(ctx, 17, Intent(ctx, TasbihWidget::class.java).setAction(SakinaWidgets.ACTION_TASBIH), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            for (id in ids) {
                val v = RemoteViews(ctx.packageName, R.layout.sakina_widget_img)
                v.setImageViewBitmap(R.id.w_img, bmp)
                v.setOnClickPendingIntent(R.id.w_root, tap)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 9. وِردك: shows current Qur'an / khatma stop and opens that exact ayah on tap. */
class WirdWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
    companion object {
        fun render(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
            val snap = SakinaWidgets.load(ctx)
            val w = 780; val h = 320
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            SakinaWidgets.drawCard(c, w.toFloat(), h.toFloat(), 48f, 0xFF363946.toInt(), 0xFF0A0B0F.toInt())
            c.drawText("وِردك", w - 40f, 76f, SakinaWidgets.tp(26f, 0xFF819595.toInt(), Paint.Align.RIGHT))
            c.drawText(snap.wirdTitle, w - 40f, 152f, SakinaWidgets.tp(44f, 0xFFF2F5F5.toInt(), Paint.Align.RIGHT, true))
            c.drawText(snap.wirdSub, w - 40f, 206f, SakinaWidgets.tp(26f, 0xCCF2F5F5.toInt(), Paint.Align.RIGHT))
            val open = SakinaWidgets.openIntent(ctx, route = snap.wirdRoute, reqCode = 18)
            for (id in ids) {
                val v = RemoteViews(ctx.packageName, R.layout.sakina_widget_img)
                v.setImageViewBitmap(R.id.w_img, bmp)
                v.setOnClickPendingIntent(R.id.w_root, open)
                manager.updateAppWidget(id, v)
            }
        }
    }
}

/** 10. صلّيت؟: 5 interactive circles for today's prayers synced back to the app. */
class PrayedWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context, manager, ids)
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
                val v = RemoteViews(ctx.packageName, R.layout.sakina_widget_prayed)
                v.setTextViewText(R.id.wp_score, "$doneCount/5")
                for ((idx, item) in mapping.withIndex()) {
                    val (key, rowId, dotId) = item
                    val done = snap.prayed[key] == true
                    v.setTextViewText(dotId, if (done) "✓" else "○")
                    v.setTextColor(dotId, if (done) 0xFFAEC0C0.toInt() else 0x88819595.toInt())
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
