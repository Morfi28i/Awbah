package app.sakina.app

import android.app.AlarmManager
import android.app.AutomaticZenRule
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.service.notification.Condition
import android.service.notification.ZenPolicy

/**
 * T-67: Khushoo mode for the whole phone, not just the screen.
 *
 * * Ringer: made quieter only (vibrate / silent), never louder. The ringer from before is kept
 *   once and shared with «silent at prayer time» (T-57), so whichever ends first leaves the
 *   phone quiet while the other still runs, and the original comes back exactly once.
 * * Do not disturb: an AWBAH-owned automatic rule (Android 10+) that lets alarms (the adhan
 *   plays as an alarm) and media (recitation) through, plus repeat callers and starred
 *   contacts when chosen. It never touches the user's own DND settings. Android 8–9: the
 *   priority filter, restored to what it was.
 * * Every session has an end alarm (a 3 h safety for «until I leave»), so a force-close, a
 *   crash or a reboot can never leave the phone silent.
 * * While it runs, AWBAH's own reminders (side dhikr, salawat, update) stay quiet.
 */
object Khushoo {
    const val ACTION_END = "app.sakina.app.KHUSHOO_END"
    private const val P = Adhan.PREFS
    private const val ON = "kh_on"
    private const val END = "kh_end_at"
    private const val HOLD = "kh_hold"
    internal const val PREV_RINGER = "kh_prev_ringer"
    private const val RULE = "kh_rule"
    private const val PREV_FILTER = "kh_prev_filter"
    private const val END_CODE = 9460
    private const val MAX_MS = 4 * 60 * 60_000L
    private val COND: Uri = Uri.parse("condition://app.awbah.app/khushoo")

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(P, Context.MODE_PRIVATE)

    fun active(ctx: Context): Boolean {
        val p = prefs(ctx)
        return p.getBoolean(ON, false) && p.getLong(END, 0L) > System.currentTimeMillis()
    }

    /** AWBAH's own reminders wait while a session runs (when the user chose so). */
    fun holdsReminders(ctx: Context): Boolean = active(ctx) && prefs(ctx).getBoolean(HOLD, true)

    /** [ringer]: 0 unchanged, 1 vibrate, 2 silent. Returns what really happened, for the app. */
    fun enter(ctx: Context, ringer: Int, dnd: Boolean, calls: Boolean, hold: Boolean, endAt: Long, label: String): Map<String, Any> {
        val now = System.currentTimeMillis()
        val end = endAt.coerceIn(now + 60_000L, now + MAX_MS)
        val p = prefs(ctx)
        p.edit().putBoolean(ON, true).putLong(END, end).putBoolean(HOLD, hold).commit()
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = ctx.getSystemService(NotificationManager::class.java)
        val granted = nm.isNotificationPolicyAccessGranted
        var ringerSet = -1
        if (ringer in 1..2) {
            if (!p.contains(PREV_RINGER)) {
                // the phone's own mode: during a prayer-time quiet window that is the one it saved
                p.edit().putInt(PREV_RINGER, Adhan.originalRinger(ctx) ?: am.ringerMode).commit()
            }
            val want = if (ringer == 2 && granted) AudioManager.RINGER_MODE_SILENT else AudioManager.RINGER_MODE_VIBRATE
            if (am.ringerMode > want) {
                try { am.ringerMode = want } catch (_: Exception) {
                    try { am.ringerMode = AudioManager.RINGER_MODE_VIBRATE } catch (_: Exception) {}
                }
            }
            ringerSet = am.ringerMode
        }
        var dndOn = false
        if (dnd && granted) dndOn = startDnd(ctx, nm, calls, label)
        armEnd(ctx, end)
        return mapOf("ringer" to ringerSet, "dnd" to dndOn, "granted" to granted, "end" to end)
    }

    private fun startDnd(ctx: Context, nm: NotificationManager, calls: Boolean, label: String): Boolean {
        val p = prefs(ctx)
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val b = ZenPolicy.Builder()
                    .allowAlarms(true)
                    .allowMedia(true)
                    .allowSystem(false)
                    .allowReminders(false)
                    .allowEvents(false)
                    .allowMessages(ZenPolicy.PEOPLE_TYPE_NONE)
                    .allowCalls(if (calls) ZenPolicy.PEOPLE_TYPE_STARRED else ZenPolicy.PEOPLE_TYPE_NONE)
                    .allowRepeatCallers(calls)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) b.allowConversations(ZenPolicy.CONVERSATION_SENDERS_NONE)
                val policy = b.build()
                var id = p.getString(RULE, null)
                val rule = AutomaticZenRule(
                    label.take(40), null, ComponentName(ctx, MainActivity::class.java), COND,
                    policy, NotificationManager.INTERRUPTION_FILTER_PRIORITY, true,
                )
                if (id == null || nm.getAutomaticZenRule(id) == null) {
                    id = nm.addAutomaticZenRule(rule)
                    p.edit().putString(RULE, id).commit()
                } else {
                    nm.updateAutomaticZenRule(id, rule)
                }
                nm.setAutomaticZenRuleState(id!!, Condition(COND, label.take(40), Condition.STATE_TRUE))
            } else {
                if (!p.contains(PREV_FILTER)) p.edit().putInt(PREV_FILTER, nm.currentInterruptionFilter).commit()
                nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun stopDnd(ctx: Context) {
        val p = prefs(ctx)
        val nm = ctx.getSystemService(NotificationManager::class.java)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                p.getString(RULE, null)?.let { id ->
                    try { nm.setAutomaticZenRuleState(id, Condition(COND, "", Condition.STATE_FALSE)) } catch (_: Exception) {}
                    nm.removeAutomaticZenRule(id)
                }
            } else if (p.contains(PREV_FILTER)) {
                val prev = p.getInt(PREV_FILTER, NotificationManager.INTERRUPTION_FILTER_ALL)
                // only undo what AWBAH did: if the user changed it meanwhile, leave theirs
                if (nm.isNotificationPolicyAccessGranted &&
                    nm.currentInterruptionFilter == NotificationManager.INTERRUPTION_FILTER_PRIORITY
                ) nm.setInterruptionFilter(prev)
            }
        } catch (_: Exception) {}
        p.edit().remove(RULE).remove(PREV_FILTER).commit()
    }

    /** Back to how the phone was. Safe to call any time (also when nothing runs). */
    fun exit(ctx: Context) {
        val p = prefs(ctx)
        (ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(endIntent(ctx))
        stopDnd(ctx)
        if (p.contains(PREV_RINGER)) {
            val prev = p.getInt(PREV_RINGER, AudioManager.RINGER_MODE_NORMAL)
            p.edit().remove(PREV_RINGER).commit()
            // a prayer-time quiet window still running keeps the phone quiet and restores it itself
            if (!Adhan.quietRunning(ctx)) {
                val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                // SILENT 0 < VIBRATE 1 < NORMAL 2: only ever back up, never over a louder choice
                if (am.ringerMode < prev) try { am.ringerMode = prev } catch (_: Exception) {}
            }
        }
        p.edit().remove(ON).remove(END).remove(HOLD).commit()
    }

    /** After a reboot / update: keep the end alarm, or end at once if its time passed. */
    fun rearm(ctx: Context) {
        val p = prefs(ctx)
        if (!p.getBoolean(ON, false) && !p.contains(PREV_RINGER) && !p.contains(RULE) && !p.contains(PREV_FILTER)) return
        if (active(ctx)) armEnd(ctx, p.getLong(END, 0L)) else exit(ctx)
    }

    private fun endIntent(ctx: Context) = PendingIntent.getBroadcast(
        ctx, END_CODE, Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_END),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun armEnd(ctx: Context, at: Long) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = endIntent(ctx)
        val can = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        try {
            if (can) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi) else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        } catch (_: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }
}
