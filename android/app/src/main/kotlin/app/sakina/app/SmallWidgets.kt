package app.sakina.app

import android.content.Context
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.util.TypedValue
import android.widget.RemoteViews
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin
import app.sakina.app.AwbahWidgets as A

/**
 * T-84: the smallest face of each widget, the one the launcher's picker shows
 * and drops on the home screen.
 *
 * The full cards scale their words with the card, so in one or two cells they
 * fell to 4–6 dp. These faces are laid out in dp instead (every length below is
 * a dp, times [Box.d]) and keep only what the widget is for: nothing under 9 dp.
 */
object SmallWidgets {
    /** The card in dp, and how many bitmap pixels one dp is. */
    class Box(val w: Float, val h: Float, val d: Float)

    fun box(px: Int): Box = A.cellDp.let { (w, h) -> Box(w.toFloat(), h.toFloat(), px / w.toFloat()) }

    private fun paint(size: Float, color: Int, align: Paint.Align, bold: Boolean) = A.tp(size, color, align, bold)

    /** One line that never leaves its [room]: smaller first (down to 9 dp), then cut. */
    private fun Canvas.line(
        b: Box, text: String, x: Float, y: Float, size: Float, color: Int, room: Float,
        align: Paint.Align = Paint.Align.CENTER, bold: Boolean = false,
    ) {
        if (text.isBlank()) return
        val p = paint(size * b.d, color, align, bold)
        val max = room * b.d
        while (p.measureText(text) > max && p.textSize > min(size, 9f) * b.d) p.textSize -= 0.5f
        val shown = if (p.measureText(text) > max) TextUtils.ellipsize(text, TextPaint(p), max, TextUtils.TruncateAt.END) else text
        A.drawRtl(this, shown, x * b.d, y * b.d, p)
    }

    /** A paragraph at the largest size that fits its rectangle. */
    private fun Canvas.block(
        b: Box, text: String, l: Float, t: Float, r: Float, bot: Float, from: Float, to: Float,
        bold: Boolean = false, face: Typeface? = null, center: Boolean = true, color: Int = A.COL_PEARL,
    ) {
        if (text.isBlank()) return
        val w = ((r - l) * b.d).toInt(); val area = (bot - t) * b.d
        fun at(size: Float, lines: Int = Int.MAX_VALUE) = StaticLayout.Builder
            .obtain(text, 0, text.length, paint(size * b.d, color, Paint.Align.LEFT, bold).apply { face?.let { typeface = it } }, w)
            .setAlignment(if (center) Layout.Alignment.ALIGN_CENTER else Layout.Alignment.ALIGN_NORMAL)
            .setTextDirection(if (text.any { it in '\u0600'..'\u06FF' }) android.text.TextDirectionHeuristics.RTL else A.textDir())
            .setLineSpacing(0f, 1.08f).setIncludePad(false).setMaxLines(lines).setEllipsize(TextUtils.TruncateAt.END).build()
        var size = from
        var sl = at(size)
        while (size > to && sl.height > area) { size -= 0.5f; sl = at(size) }
        if (sl.height > area) sl = at(size, max(1, (area / (sl.height.toFloat() / sl.lineCount)).toInt()))
        save(); translate(l * b.d, t * b.d + (area - sl.height) / 2f); sl.draw(this); restore()
    }

    private fun Canvas.card(b: Box, phase: Float, haloX: Float, haloY: Float, hills: Boolean = false) =
        A.drawLivingCard(this, b.w * b.d, b.h * b.d, min(22f, min(b.w, b.h) * 0.24f) * b.d, phase, haloX * b.d, haloY * b.d, showHills = hills)

    private fun Canvas.hair(b: Box, x0: Float, x1: Float, y: Float) =
        drawLine(x0 * b.d, y * b.d, x1 * b.d, y * b.d, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = ac(0x33AEC0C0); strokeWidth = max(1f, 0.8f * b.d) })

    /** The seconds run by themselves in [size] dp, centred between [top] and [bottom] dp. */
    fun clock(ctx: Context, v: RemoteViews, b: Box, target: Long, now: Long, top: Float, bottom: Float, size: Float) {
        val px = ctx.resources.displayMetrics.density
        v.setTextColor(R.id.w_count, A.COL_PEARL)
        v.setTextViewTextSize(R.id.w_count, TypedValue.COMPLEX_UNIT_DIP, size)
        v.setViewPadding(R.id.w_clock, 0, (top * px).roundToInt(), 0, ((b.h - bottom) * px).roundToInt())
        if (target > 0) {
            v.setChronometer(R.id.w_count, android.os.SystemClock.elapsedRealtime() + (target - now), null, true)
            v.setChronometerCountDown(R.id.w_count, true)
        } else {
            v.setChronometer(R.id.w_count, android.os.SystemClock.elapsedRealtime(), "--:--", false)
        }
    }

    // ── one cell ──

    fun nextClock(b: Box) = min(b.w * 0.2f, b.h * 0.26f)

    fun next(c: Canvas, b: Box, phase: Float, name: String, time: String) {
        c.card(b, phase, b.w * 0.5f, b.h * 0.42f, hills = true)
        A.drawBreathingHalo(c, b.w * b.d * 0.5f, b.h * b.d * 0.42f, min(b.w, b.h) * 0.42f * b.d, phase, 0.8f)
        c.line(b, name, b.w / 2, b.h * 0.31f, min(20f, b.h * 0.2f), A.COL_PEARL, b.w - 16f, bold = true)
        c.line(b, time, b.w / 2, b.h * 0.85f, min(12f, b.h * 0.12f), A.COL_SAGE_SOFT, b.w - 16f)
    }

    fun hijri(c: Canvas, b: Box, phase: Float, top: String, big: String, under: String, faces: Int, face: Int) {
        c.card(b, phase, b.w * 0.5f, b.h * 0.45f, hills = true)
        A.drawBreathingHalo(c, b.w * b.d * 0.5f, b.h * b.d * 0.45f, min(b.w, b.h) * 0.42f * b.d, phase, 0.8f)
        c.line(b, top, b.w / 2, b.h * 0.2f, min(11f, b.h * 0.12f), A.COL_SAGE_SOFT, b.w - 16f)
        c.line(b, big, b.w / 2, b.h * 0.6f, b.h * 0.4f, A.COL_PEARL, b.w - 12f, bold = true)
        c.line(b, under, b.w / 2, b.h * 0.8f, min(14f, b.h * 0.14f), A.COL_ORB, b.w - 12f, bold = true)
        A.drawFaceDots(c, b.w * b.d * 0.5f, b.h * b.d * 0.905f, faces, face, 1.5f * b.d)
    }

    fun tasbih(c: Canvas, b: Box, phase: Float, count: Int, phrase: String) {
        val r = min(b.w * 0.5f - 11f, b.h * 0.42f - 11f)
        val cx = b.w / 2; val cy = 11f + r + max(0f, (b.h - 24f - 2 * r - 11f) / 3f)
        c.card(b, phase, cx, cy)
        A.drawBreathingHalo(c, cx * b.d, cy * b.d, r * 0.8f * b.d, phase, 0.8f)
        val lit = Paint(Paint.ANTI_ALIAS_FLAG)
        for (i in 0 until 33) {
            val a = -Math.PI / 2 + i * (2 * Math.PI / 33)
            val here = i == count % 33
            lit.color = if (here) A.COL_PEARL else if (i < count % 33) A.COL_SAGE_SOFT else ac(0x66AEC0C0)
            c.drawCircle((cx + r * cos(a).toFloat()) * b.d, (cy + r * sin(a).toFloat()) * b.d, (if (here) 2.8f else if (i < count % 33) 1.9f else 1.3f) * b.d, lit)
        }
        c.line(b, A.arDigits(count), cx, cy + r * 0.27f, r * 0.8f, A.COL_PEARL, r * 1.6f, bold = true)
        c.line(b, phrase, cx, b.h - 11f, min(13f, b.h * 0.125f), A.COL_SAGE_SOFT, b.w - 14f)
    }

    fun qibla(c: Canvas, b: Box, phase: Float, deg: Double) {
        c.card(b, phase, b.w * 0.5f, b.h * 0.4f)
        val d = b.d; val cx = b.w / 2 * d
        // the same «mihrab sight» as the full card, filling the cell
        val aw = min(b.w - 20f, b.h * 0.72f) / 2 * d
        val aT = b.h * 0.09f * d; val aB = b.h * 0.72f * d; val rise = b.h * 0.2f * d
        val arch = Path().apply {
            moveTo(cx - aw, aB); lineTo(cx - aw, aT + rise)
            cubicTo(cx - aw, aT + rise * 0.4f, cx - aw * 0.42f, aT + rise * 0.1f, cx, aT)
            cubicTo(cx + aw * 0.42f, aT + rise * 0.1f, cx + aw, aT + rise * 0.4f, cx + aw, aT + rise)
            lineTo(cx + aw, aB); close()
        }
        c.drawPath(arch, Paint(Paint.ANTI_ALIAS_FLAG).apply { shader = LinearGradient(0f, aT, 0f, aB, ac(0x33AEC0C0), 0x08363946, Shader.TileMode.CLAMP) })
        c.drawPath(arch, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE; strokeWidth = 1f * d
            shader = LinearGradient(cx - aw, aT, cx + aw, aB, A.COL_ORB, ac(0x44819595), Shader.TileMode.CLAMP)
        })
        val kw = min(24f, b.h * 0.22f) * d; val kc = b.h * 0.32f * d
        A.drawBreathingHalo(c, cx, kc, kw * 1.1f, phase, 0.7f)
        val body = RectF(cx - kw / 2, kc - kw * 0.45f, cx + kw / 2, kc + kw * 0.5f)
        c.drawRoundRect(body, 2f * d, 2f * d, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF0E1015.toInt() })
        c.drawRoundRect(body, 2f * d, 2f * d, Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 1.1f * d; color = A.COL_ORB })
        c.drawRect(body.left, body.top + body.height() * 0.24f, body.right, body.top + body.height() * 0.36f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = A.COL_ORB })
        c.line(b, "${A.arDigits(deg.roundToInt())}°", b.w / 2, b.h * 0.645f, b.h * 0.21f, A.COL_PEARL, b.w - 26f)
        // north at one end, the Kaaba's star at its bearing
        val tL = 14f * d; val tR = (b.w - 14f) * d; val ty = b.h * 0.86f * d
        val tick = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeWidth = max(1f, 0.9f * d); color = ac(0x88AEC0C0) }
        c.drawLine(tL, ty, tR, ty, tick)
        for (a in 0..360 step 90) { val x = tR - (tR - tL) * a / 360f; c.drawLine(x, ty - 4f * d, x, ty, tick) }
        A.drawOctStar(c, tR - (tR - tL) * (deg / 360.0).toFloat(), ty, 4f * d, A.COL_PEARL)
    }

    // ── two cells in a row ──

    fun line(c: Canvas, b: Box, phase: Float, title: String, big: String?, sub: String, face: Int) {
        c.card(b, phase, b.w * 0.8f, b.h * 0.4f)
        val room = b.w - 24f
        if (big != null) {
            c.line(b, title, b.w / 2, b.h * 0.27f, 14f, A.COL_ORB, room, bold = true)
            c.line(b, big, b.w / 2, b.h * 0.6f, min(30f, b.h * 0.3f), A.COL_PEARL, room, bold = true)
        } else {
            c.block(b, title, 12f, 10f, b.w - 12f, b.h * 0.64f, 20f, 10f, bold = true)
        }
        c.line(b, sub, b.w / 2, b.h * 0.79f, 11f, A.COL_SAGE_SOFT, room)
        A.drawFaceDots(c, b.w * b.d * 0.5f, b.h * b.d * 0.89f, 3, face, 1.5f * b.d)
    }

    fun wird(c: Canvas, b: Box, phase: Float, eye: String, title: String, sub: String, progress: Float, pct: String, face: Int) {
        val d = b.d; val r = min(23f, b.h * 0.24f)
        val rtl = A.rtl
        val rx = if (rtl) 14f + r else b.w - 14f - r; val ry = b.h * 0.47f
        c.card(b, phase, rx, ry, hills = true)
        A.drawBreathingHalo(c, rx * d, ry * d, r * 1.4f * d, phase, 0.8f)
        val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 3f * d; strokeCap = Paint.Cap.ROUND; color = ac(0x44AEC0C0) }
        c.drawCircle(rx * d, ry * d, r * d, ring)
        if (progress > 0f) c.drawArc(RectF((rx - r) * d, (ry - r) * d, (rx + r) * d, (ry + r) * d), -90f, 360f * progress, false, ring.apply { color = A.COL_ORB })
        c.line(b, pct, rx, ry + 4.5f, 12.5f, A.COL_PEARL, r * 1.7f, bold = true)
        val x = if (rtl) b.w - 13f else 13f; val al = if (rtl) Paint.Align.RIGHT else Paint.Align.LEFT
        val room = b.w - 2 * r - 38f
        c.line(b, eye, x, b.h * 0.27f, 10.5f, A.COL_SAGE_SOFT, room, al)
        c.line(b, title, x, b.h * 0.54f, 20f, A.COL_PEARL, room, al, bold = true)
        c.line(b, sub, x, b.h * 0.76f, 11.5f, A.COL_ORB, room, al)
        A.drawFaceDots(c, rx * d, b.h * 0.87f * d, 2, face, 1.5f * d)
    }

    // ── two by two ──

    fun todayClock(b: Box) = floatArrayOf(b.h * 0.53f, b.h * 0.68f, min(24f, b.w * 0.15f))

    fun today(
        c: Canvas, b: Box, phase: Float, hijri: String, weekday: String, name: String, time: String, after: String,
        /** 0 still to come · 1 passed · 2 prayed · 3 the next one */ day: List<Int>,
        /** T-94: where now is on the rail (see [AwbahWidgets.railAt]) */ at: Float?,
    ) {
        val d = b.d; val rtl = A.rtl
        c.card(b, phase, b.w * 0.5f, b.h * 0.42f)
        A.drawBreathingHalo(c, b.w * d / 2, b.h * 0.42f * d, b.w * 0.36f * d, phase, 0.8f)
        val start = if (rtl) b.w - 15f else 15f; val end = b.w - start
        val sa = if (rtl) Paint.Align.RIGHT else Paint.Align.LEFT; val ea = if (rtl) Paint.Align.LEFT else Paint.Align.RIGHT
        c.line(b, hijri, start, b.h * 0.115f, 12.5f, A.COL_PEARL, b.w * 0.5f - 17f, sa, bold = true)
        c.line(b, weekday, end, b.h * 0.115f, 11f, A.COL_SAGE_SOFT, b.w * 0.5f - 17f, ea)
        c.hair(b, 15f, b.w - 15f, b.h * 0.165f)
        c.line(b, name, b.w / 2, b.h * 0.365f, min(34f, b.h * 0.165f), A.COL_PEARL, b.w - 28f, bold = true)
        c.line(b, time, b.w / 2, b.h * 0.475f, 13f, A.COL_SAGE_SOFT, b.w - 28f)
        // the day's rail: one node for each of the five
        val y = b.h * 0.785f * d; val x0 = 24f * d; val x1 = (b.w - 24f) * d
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = ac(0x66AEC0C0); strokeWidth = 1.1f * d }
        val gap = (x1 - x0) / (day.size - 1f)
        fun railX(pos: Float) = x1 - gap * run {
            // half the room before the first, and the whole night is walked in it
            val q = if (pos < 0f) pos / 2 else pos
            if (rtl) q else day.size - 1 - q
        }
        c.drawLine(if (at == null) x0 else x0 - gap * 0.25f, y, if (at == null) x1 else x1 + gap * 0.25f, y, p)
        if (at != null) A.drawWalker(c, railX(-0.5f), railX(at), y, 5.2f * d, phase)
        for ((i, st) in day.withIndex()) {
            val k = A.slot(i, day.size)
            val x = x1 - (x1 - x0) * k / (day.size - 1f)
            when {
                at != null && kotlin.math.abs(at - i) < 0.22f -> {} // the star stands on it
                st == 3 && at != null -> c.drawCircle(x, y, 4.4f * d, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    style = Paint.Style.STROKE; strokeWidth = 1.6f * d; color = A.COL_PEARL
                })
                st == 3 -> { A.drawBreathingHalo(c, x, y, 12f * d, phase, 0.9f); A.drawOctStar(c, x, y, 5.6f * d, A.COL_PEARL) }
                st == 2 -> c.drawCircle(x, y, 4.6f * d, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = A.COL_ORB })
                else -> {
                    c.drawCircle(x, y, 4.2f * d, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = A.themeBase()[2] or 0xFF000000.toInt() })
                    c.drawCircle(x, y, 4.2f * d, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        style = Paint.Style.STROKE; strokeWidth = 1.3f * d; color = if (st == 1) A.COL_SAGE_SOFT else ac(0x88819595)
                    })
                }
            }
        }
        c.line(b, after, b.w / 2, b.h * 0.92f, 11.5f, A.COL_SAGE_SOFT, b.w - 28f)
    }

    fun skyHead(c: Canvas, b: Box, name: String, left: String, time: String) {
        val rtl = A.rtl
        val start = if (rtl) b.w - 15f else 15f; val end = b.w - start
        val sa = if (rtl) Paint.Align.RIGHT else Paint.Align.LEFT; val ea = if (rtl) Paint.Align.LEFT else Paint.Align.RIGHT
        c.line(b, name, start, 31f, 19f, A.COL_PEARL, b.w * 0.56f - 15f, sa, bold = true)
        c.line(b, time, end, 30f, 13f, A.COL_ORB, b.w * 0.44f - 19f, ea, bold = true)
        c.line(b, left, start, 49f, 12f, A.COL_SAGE_SOFT, b.w - 30f, sa)
    }

    fun night(c: Canvas, b: Box, phase: Float, rows: List<Pair<String, String>>, face: Int) {
        c.card(b, phase, b.w * 0.2f, b.h * 0.2f, hills = true)
        val rtl = A.rtl
        val start = if (rtl) b.w - 15f else 15f; val end = b.w - start
        val sa = if (rtl) Paint.Align.RIGHT else Paint.Align.LEFT; val ea = if (rtl) Paint.Align.LEFT else Paint.Align.RIGHT
        val top = 8f; val step = (b.h - 24f) / rows.size
        for ((i, row) in rows.withIndex()) {
            val y = top + step * i
            if (i > 0) c.hair(b, 15f, b.w - 15f, y)
            c.line(b, row.first, start, y + step / 2 + 4.2f, 12f, A.COL_SAGE_SOFT, b.w * 0.5f - 16f, sa)
            c.line(b, row.second, end, y + step / 2 + 4.6f, 13.5f, A.COL_PEARL, b.w * 0.5f - 18f, ea, bold = true)
        }
        A.drawFaceDots(c, b.w * b.d * 0.5f, (b.h - 9f) * b.d, 2, face, 1.6f * b.d)
    }

    fun qiyam(c: Canvas, b: Box, phase: Float, eye: String, main: String, rows: List<Pair<String, String>>, moon: (Canvas, Float, Float, Float) -> Unit) {
        c.card(b, phase, b.w * 0.5f, b.h * 0.18f, hills = true)
        A.drawBreathingHalo(c, b.w * b.d / 2, b.h * 0.16f * b.d, 22f * b.d, phase, 0.85f)
        moon(c, b.w * b.d / 2, b.h * 0.16f * b.d, 12f * b.d)
        c.line(b, eye, b.w / 2, b.h * 0.34f, 11.5f, A.COL_SAGE_SOFT, b.w - 26f)
        c.line(b, main, b.w / 2, b.h * 0.485f, 24f, A.COL_PEARL, b.w - 26f, bold = true)
        val rtl = A.rtl
        val start = if (rtl) b.w - 15f else 15f; val end = b.w - start
        val sa = if (rtl) Paint.Align.RIGHT else Paint.Align.LEFT; val ea = if (rtl) Paint.Align.LEFT else Paint.Align.RIGHT
        for ((i, row) in rows.withIndex()) {
            val y = b.h * (0.565f + 0.165f * i)
            c.hair(b, 15f, b.w - 15f, y)
            c.line(b, row.first, start, y + b.h * 0.1f, 12f, A.COL_SAGE_SOFT, b.w * 0.5f - 16f, sa)
            c.line(b, row.second, end, y + b.h * 0.102f, 13.5f, A.COL_PEARL, b.w * 0.5f - 18f, ea, bold = true)
        }
        A.drawFaceDots(c, b.w * b.d * 0.5f, (b.h - 9f) * b.d, 2, 1, 1.6f * b.d)
    }

    /** A dhikr or an ayah: what it is, the words as large as they go, where it is from. */
    fun words(c: Canvas, b: Box, phase: Float, head: String, text: String, from: String, face: Typeface?, dots: Pair<Int, Int>? = null) {
        c.card(b, phase, b.w * 0.8f, b.h * 0.2f)
        A.drawCelestialMandala(c, b.w * b.d / 2, b.h * b.d / 2, b.w * 0.4f * b.d, phase, ac(0x1CAEC0C0))
        val tall = b.h >= 150f
        val hy = if (tall) 25f else 18f
        c.line(b, head, b.w / 2, hy, 12f, A.COL_ORB, b.w - 28f, bold = true)
        val foot = if (from.isBlank()) 12f else if (tall) 34f else 24f
        c.block(b, text, 13f, hy + 8f, b.w - 13f, b.h - foot, if (face != null) 27f else 23f, if (tall) 11f else 10f, face = face)
        if (from.isNotBlank()) {
            if (tall) c.hair(b, b.w * 0.32f, b.w * 0.68f, b.h - 31f)
            c.line(b, from, b.w / 2, b.h - if (tall) 14f else 10f, 11f, A.COL_SAGE_SOFT, b.w - 26f)
        }
        dots?.let { A.drawFaceDots(c, b.w * b.d / 2, (b.h - 6.5f) * b.d, it.first, it.second, 1.3f * b.d) }
    }
}
