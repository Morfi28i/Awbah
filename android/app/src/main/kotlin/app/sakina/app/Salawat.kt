package app.sakina.app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import org.json.JSONObject
import java.util.Calendar

/**
 * T-48 — the «صلِّ على النبي ﷺ» reminder as a self-arming native chain (like SideDhikr):
 * each alarm posts one reminder and arms the next, so it keeps arriving every N minutes
 * even when AWBAH is never opened (the Dart side could only schedule ~40 ahead).
 *
 * Rules mirror Planner.salawatPings: inside the user's window (and before quiet hours),
 * 7 minutes after the window's start, every [every] minutes (halved on Friday when ≥ 10),
 * never before Fajr and never within 10 minutes of an adhan (times sent by Dart for the
 * next days; beyond them only the window applies).
 *
 * Hardened: receiver not exported; config written only by MainActivity; every value is
 * clamped / allow-listed here; texts capped.
 */
object Salawat {
    private const val PREFS = "awbah_salawat"
    const val ACTION = "app.awbah.SALAWAT"
    const val NOTE_ID = 2900
    private val SOUNDS = setOf("voice", "system", "silent")

    fun configure(ctx: Context, json: String) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("cfg", json).commit()
        arm(ctx)
    }

    private fun cfg(ctx: Context): JSONObject? = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        .getString("cfg", null)?.let { try { JSONObject(it) } catch (_: Exception) { null } }

    private fun pending(ctx: Context) = PendingIntent.getBroadcast(
        ctx, 7401, Intent(ctx, SalawatReceiver::class.java).setAction(ACTION),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun arm(ctx: Context) {
        val am = ctx.getSystemService(AlarmManager::class.java)
        val pi = pending(ctx)
        am.cancel(pi)
        val sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val c = cfg(ctx)
        val at = if (c == null || !c.optBoolean("on", false)) null else nextAfter(c, System.currentTimeMillis())
        if (at == null) {
            sp.edit().remove("next_at").apply()
            return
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

    /** The next reminder strictly after [now], or null (off / nothing within a week). */
    fun nextAfter(c: JSONObject, now: Long): Long? {
        val every = c.optInt("every", 60).coerceIn(1, 24 * 60)
        val from = c.optInt("from", 8 * 60).coerceIn(0, 24 * 60 - 1)
        val stop = c.optInt("stop", 22 * 60).coerceIn(1, 24 * 60)
        val friday = c.optBoolean("friday", true)
        val adhans = c.optJSONObject("adhans")
        val day = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
        }
        for (d in 0..7) {
            val start = day.timeInMillis
            val key = "%04d-%02d-%02d".format(day.get(Calendar.YEAR), day.get(Calendar.MONTH) + 1, day.get(Calendar.DAY_OF_MONTH))
            val isFriday = friday && day.get(Calendar.DAY_OF_WEEK) == Calendar.FRIDAY
            val step = (if (isFriday && every >= 10) every / 2 else every) * 60_000L
            val list = adhans?.optJSONArray(key)
            val times = if (list == null) LongArray(0) else LongArray(list.length()) { list.optLong(it) }
            val end = start + stop * 60_000L
            var w = start + (from + 7) * 60_000L
            while (w < end) {
                if (w > now && (times.isEmpty() || (w >= times[0] && times.none { kotlin.math.abs(w - it) < 10 * 60_000L }))) {
                    return w
                }
                w += step
            }
            day.add(Calendar.DAY_OF_YEAR, 1)
        }
        return null
    }

    fun fire(ctx: Context) {
        val c = cfg(ctx) ?: return
        if (!c.optBoolean("on", false)) return
        // T-67: a Khushoo session skips this one; the chain keeps going
        if (!Khushoo.holdsReminders(ctx)) try { post(ctx, c) } catch (_: Exception) {}
        arm(ctx)
    }

    private fun post(ctx: Context, c: JSONObject) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        if (!nm.areNotificationsEnabled()) return
        val sound = c.optString("sound", "voice").let { if (it in SOUNDS) it else "voice" }
        val ch = "salawat_$sound"
        if (nm.getNotificationChannel(ch) == null) {
            val ch0 = NotificationChannel(
                ch, c.optString("chName", "الصلاة على النبي ﷺ").take(80),
                if (sound == "silent") NotificationManager.IMPORTANCE_LOW else NotificationManager.IMPORTANCE_DEFAULT,
            )
            ch0.description = c.optString("chDesc", "").take(160)
            when (sound) {
                "voice" -> ch0.setSound(
                    Uri.parse("android.resource://${ctx.packageName}/raw/awbah_salawat"),
                    AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION).build(),
                )
                "silent" -> { ch0.setSound(null, null); ch0.enableVibration(false) }
            }
            nm.createNotificationChannel(ch0)
        }
        val items = c.optJSONArray("items")
        val sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val n = items?.length() ?: 0
        val i = sp.getInt("i", 0)
        sp.edit().putInt("i", i + 1).apply()
        val item = if (n > 0) items!!.optJSONObject(i % n) else null
        val title = c.optString("title", "صلِّ على النبي ﷺ").take(80)
        val body = item?.optString("b").orEmpty().take(200).ifBlank { "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ" }
        val big = item?.optString("big").orEmpty().take(900)
        val open = PendingIntent.getActivity(
            ctx, 8996,
            Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val b = Notification.Builder(ctx, ch)
            .setSmallIcon(R.drawable.ic_stat_awbah)
            .setColor(0xFF819595.toInt())
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setContentIntent(open)
            .setAutoCancel(true)
        if (big.isNotBlank()) b.setStyle(Notification.BigTextStyle().bigText(big).setBigContentTitle(title))
        nm.notify(NOTE_ID, b.build())
    }
}

class SalawatReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        when (intent.action) {
            Salawat.ACTION -> Salawat.fire(ctx)
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED, Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED, "android.intent.action.QUICKBOOT_POWERON" -> Salawat.arm(ctx)
        }
    }
}
