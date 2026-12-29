package app.sakina.app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.VolumeProvider
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.content.IntentFilter
import android.os.PowerManager
import android.os.SystemClock
import android.net.Uri
import android.os.Build
import android.os.IBinder
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import kotlin.math.roundToInt

/**
 * The adhan player. The adhan used to be only a notification's sound, which Android cuts or skips
 * while the phone is in use. Now an exact alarm (setAlarmClock: never delayed by Doze) starts this
 * foreground service, which plays the adhan on the alarm stream at Sakina's own volume and shows a
 * heads-up notification: tap → the adhan screen, swipe away / «إيقاف» → silence, «صلّيت» → marked.
 */
object Adhan {
    const val PREFS = "sakina_native"
    const val ACTION_FIRE = "app.sakina.app.ADHAN_FIRE"
    const val ACTION_STOP = "app.sakina.app.ADHAN_STOP"
    const val ACTION_PRAYED = "app.sakina.app.ADHAN_PRAYED"
    const val ACTION_QUIET_START = "app.sakina.app.QUIET_START"
    const val ACTION_QUIET_END = "app.sakina.app.QUIET_END"
    const val EXTRA_ROUTE = "sakina_route"
    private const val MAX = 60
    private const val MAX_INBOX = 100
    private val VALID_PRAYERS = setOf("fajr", "dhuhr", "asr", "maghrib", "isha")
    private val RAW_NAME = Regex("^[a-z0-9_]{1,64}$")
    private val PRAYED_SET = Regex("^(fajr|dhuhr|asr|maghrib|isha):[01]$")

    /** The adhan pop-up (T-59), filled from the adhan item. */
    fun alertIntent(ctx: Context, item: JSONObject, prayer: String): Intent =
        Intent(ctx, AdhanAlertActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_NO_USER_ACTION)
            .putExtra("prayer", prayer)
            .putExtra("title", item.optString("title"))
            .putExtra("body", item.optString("body"))
            .putExtra("en", item.optBoolean("en"))
            .putExtra("stop", item.optString("stop", "").ifBlank { null })
            .putExtra("prayed", item.optString("prayed", "").ifBlank { null })

    internal fun safePrayer(raw: String?, fallback: String = "maghrib"): String {
        val p = raw?.trim()?.removePrefix("adhan:") ?: ""
        return if (p in VALID_PRAYERS) p else fallback
    }

    internal fun safeRawSound(raw: String?): String {
        val name = raw?.trim()?.removePrefix("raw:") ?: ""
        return if (RAW_NAME.matches(name)) name else "adhan_jazi"
    }

    /** Returns [rawPath] only if its canonical path sits inside this app's filesDir or cacheDir. */
    internal fun ownedSoundFile(ctx: Context, rawPath: String?): File? {
        if (rawPath.isNullOrBlank()) return null
        return try {
            val f = File(rawPath).canonicalFile
            val roots = listOf(ctx.filesDir, ctx.cacheDir).map { it.canonicalPath + File.separator }
            if (roots.any { f.path.startsWith(it) } && f.isFile) f else null
        } catch (_: Exception) { null }
    }

    /** [json]: {"items":[{t, prayer, title, body, sound}], "volume": 0..1 or -1, "loud": bool, "vibrate": bool, "quietPrayer": bool, ...}. */
    fun schedule(ctx: Context, json: String) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.edit().putString("adhan", json).apply()
        arm(ctx)
    }

    /** (Re)arms every future adhan (and optional quiet-during-prayer windows) from the saved plan; called after scheduling and after a reboot. */
    fun arm(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (i in 0 until MAX) {
            PendingIntent.getBroadcast(ctx, 9000 + i, Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_FIRE), PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)?.let { am.cancel(it); it.cancel() }
            PendingIntent.getBroadcast(ctx, 9200 + i, Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_QUIET_START), PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)?.let { am.cancel(it); it.cancel() }
            PendingIntent.getBroadcast(ctx, 9300 + i, Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_QUIET_END), PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)?.let { am.cancel(it); it.cancel() }
        }
        val plan = config(ctx) ?: return
        val items = plan.optJSONArray("items") ?: JSONArray()
        val quietOn = plan.optBoolean("quietPrayer", false)
        val quietMode = plan.optInt("quietPrayerMode", 0) // 0 silent, 1 vibrate
        // same limits as the settings screen (lib/data/settings.dart: after 0..60, for 5..240)
        val quietAfterMs = plan.optInt("quietPrayerAfter", 5).coerceIn(QUIET_AFTER_MIN, QUIET_AFTER_MAX) * 60_000L
        val quietDurMs = plan.optInt("quietPrayerDur", 20).coerceIn(QUIET_DUR_MIN, QUIET_DUR_MAX) * 60_000L
        val now = System.currentTimeMillis()
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        // updated from a build whose end alarms were just cancelled above: restore now
        if (prefs.contains("prev_ringer") && !prefs.contains(QUIET_END_AT)) exitQuiet(ctx, force = true)
        val runningEnd = prefs.getLong(QUIET_END_AT, 0L)
        var n = 0
        var q = 0
        for (i in 0 until items.length()) {
            val it = items.optJSONObject(i) ?: continue
            val t = it.optLong("t", 0L)
            if (quietOn && q < MAX) {
                // a prayer whose quiet window is still ahead (also one whose adhan just passed:
                // a reschedule or a reboot between the adhan and the start must not skip it)
                val startAt = t + quietAfterMs
                val endAt = startAt + quietDurMs
                // skip a window that is already running (re-entering would undo a ringer
                // change the user made by hand during prayer)
                if (endAt > now && !(startAt <= now && runningEnd >= endAt)) {
                    val qs = PendingIntent.getBroadcast(ctx, 9200 + q, Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_QUIET_START).putExtra("mode", quietMode).putExtra("end", endAt), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                    exact(am, maxOf(startAt, now + 1_000L), qs)
                    q++
                }
            }
            if (t <= now || n >= MAX) continue
            val fire = Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_FIRE).putExtra("item", it.toString())
            val pi = PendingIntent.getBroadcast(ctx, 9000 + n, fire, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val show = PendingIntent.getActivity(ctx, 8999, Intent(ctx, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
            try {
                am.setAlarmClock(AlarmManager.AlarmClockInfo(t, show), pi)
            } catch (_: SecurityException) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi)
            }
            n++
        }
        // A quiet window that is running now keeps its own end alarm: re-arm it (alarms die on
        // reboot), restore at once if its end already passed, or if the feature was turned off.
        if (prefs.contains(QUIET_END_AT)) {
            if (!quietOn || prefs.getLong(QUIET_END_AT, 0L) <= now) exitQuiet(ctx, force = true) else armQuietEnd(ctx)
        }
    }

    const val QUIET_AFTER_MIN = 0
    const val QUIET_AFTER_MAX = 60
    const val QUIET_DUR_MIN = 5
    const val QUIET_DUR_MAX = 240
    private const val QUIET_END_AT = "quiet_end_at"
    private const val QUIET_SET = "quiet_set"
    private const val QUIET_END_CODE = 9450

    /** T-67: a prayer-time quiet window is running now (it restores the ringer itself). */
    fun quietRunning(ctx: Context): Boolean {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return p.contains("prev_ringer") && p.getLong(QUIET_END_AT, 0L) > System.currentTimeMillis()
    }

    /** T-67: the ringer from before a running prayer-time quiet window, if one runs. */
    fun originalRinger(ctx: Context): Int? {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return if (quietRunning(ctx)) p.getInt("prev_ringer", AudioManager.RINGER_MODE_NORMAL) else null
    }

    /** Exact when allowed; otherwise the inexact while-idle alarm (Android may delay it a little). */
    private fun exact(am: AlarmManager, at: Long, pi: PendingIntent) {
        val can = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        try {
            if (can) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi) else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        } catch (_: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    private fun quietEndIntent(ctx: Context) = PendingIntent.getBroadcast(ctx, QUIET_END_CODE, Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_QUIET_END), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    private fun armQuietEnd(ctx: Context) {
        val at = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getLong(QUIET_END_AT, 0L)
        if (at <= 0L) return
        exact(ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager, at, quietEndIntent(ctx))
    }

    /**
     * Enters quiet mode during prayer until [endAt]. The ringer mode from before prayer is kept
     * once (overlapping windows only push the end later), and the end lives in prefs with its own
     * alarm, so a reschedule, an app update or a reboot can never leave the phone silent.
     */
    fun enterQuiet(ctx: Context, mode: Int, endAt: Long) {
        val now = System.currentTimeMillis()
        if (endAt <= now) return
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = ctx.getSystemService(NotificationManager::class.java)
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val e = prefs.edit()
        // T-67: inside a Khushoo session the phone is already quieter: keep the one from before it
        if (!prefs.contains("prev_ringer")) {
            e.putInt("prev_ringer", if (Khushoo.active(ctx) && prefs.contains(Khushoo.PREV_RINGER)) prefs.getInt(Khushoo.PREV_RINGER, am.ringerMode) else am.ringerMode)
        }
        e.putLong(QUIET_END_AT, maxOf(endAt, prefs.getLong(QUIET_END_AT, 0L))).apply()
        val want = if (mode == 1) AudioManager.RINGER_MODE_VIBRATE else AudioManager.RINGER_MODE_SILENT
        try {
            if (want == AudioManager.RINGER_MODE_SILENT && !nm.isNotificationPolicyAccessGranted) {
                am.ringerMode = AudioManager.RINGER_MODE_VIBRATE
            } else {
                am.ringerMode = want
            }
        } catch (_: SecurityException) {
            try { am.ringerMode = AudioManager.RINGER_MODE_VIBRATE } catch (_: Exception) {}
        }
        prefs.edit().putInt(QUIET_SET, am.ringerMode).apply()
        armQuietEnd(ctx)
    }

    /**
     * Restores the ringer mode saved before prayer, once the window really ended. If the user
     * already made the phone as loud as before (or louder) by hand during prayer, it stays so;
     * anything quieter is restored (turning «Do not disturb» off mid-prayer leaves Android on
     * vibrate, which must not outlive the prayer).
     */
    fun exitQuiet(ctx: Context, force: Boolean = false) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val endAt = prefs.getLong(QUIET_END_AT, 0L)
        if (!force && endAt > System.currentTimeMillis() + 30_000L) {
            armQuietEnd(ctx) // an older, earlier end: a later prayer's window is still running
            return
        }
        (ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(quietEndIntent(ctx))
        if (!prefs.contains("prev_ringer")) {
            prefs.edit().remove(QUIET_END_AT).remove(QUIET_SET).apply()
            return
        }
        val prev = prefs.getInt("prev_ringer", AudioManager.RINGER_MODE_NORMAL)
        prefs.edit().remove("prev_ringer").remove(QUIET_END_AT).remove(QUIET_SET).apply()
        // T-67: a Khushoo session still running keeps the phone quiet and restores it when it ends
        if (Khushoo.active(ctx) && prefs.contains(Khushoo.PREV_RINGER)) return
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        // SILENT 0 < VIBRATE 1 < NORMAL 2
        if (am.ringerMode >= prev) return
        try {
            am.ringerMode = prev
        } catch (_: Exception) {}
    }

    fun config(ctx: Context): JSONObject? = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("adhan", null)?.let { try { JSONObject(it) } catch (_: Exception) { null } }

    fun channel(ctx: Context, vibrate: Boolean, en: Boolean = false): String {
        val id = if (vibrate) "adhan_live_v" else "adhan_live_n"
        val nm = ctx.getSystemService(NotificationManager::class.java)
        val name = NativeText.t(ctx, "adhan", if (en) "Adhan" else "الأذان")
        val desc = NativeText.t(ctx, "adhanDesc", if (en) "The floating adhan: tap for the adhan screen, swipe to stop" else "إشعار الأذان العائم: اضغط للشاشة، اسحبه للإيقاف")
        val have = nm.getNotificationChannel(id)
        if (have != null && have.name != name) {
            // only the name / description may change on an existing channel; the user's own settings stay
            have.name = name
            have.description = desc
            nm.createNotificationChannel(have)
        }
        if (have == null) {
            val c = NotificationChannel(id, name, NotificationManager.IMPORTANCE_HIGH)
            c.description = desc
            c.setSound(null, null) // the service plays the adhan itself
            c.enableVibration(vibrate)
            if (vibrate) c.vibrationPattern = longArrayOf(0, 900, 500, 900, 500, 900, 1400, 1600)
            c.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            c.setBypassDnd(true) // honoured once the user gives Sakina Do Not Disturb access
            nm.createNotificationChannel(c)
        }
        return id
    }

    /** Leaves a note for the Flutter side (applied on next open, or right away if it's running). */
    fun inbox(ctx: Context, action: String, payload: String) {
        val clean = when (action) {
            "prayed" -> safePrayer(payload, "").ifEmpty { return }
            "prayed_set" -> payload.trim().takeIf { PRAYED_SET.matches(it) } ?: return
            "tasbih" -> payload.trim().toIntOrNull()?.takeIf { it in 1..1000 }?.toString() ?: return
            "read_morning", "read_evening" -> payload.take(64)
            else -> return
        }
        val sp = ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val key = "flutter.sakina.inbox.native"
        val prev = try { JSONArray(sp.getString(key, "[]")) } catch (_: Exception) { JSONArray() }
        val arr = JSONArray()
        val drop = (prev.length() - (MAX_INBOX - 1)).coerceAtLeast(0)
        for (i in drop until prev.length()) {
            prev.optJSONObject(i)?.let { arr.put(it) }
        }
        arr.put(JSONObject().put("a", action).put("p", clean).put("t", System.currentTimeMillis()))
        sp.edit().putString(key, arr.toString()).apply()
        MainActivity.poke()
    }
}

class AdhanReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        when (intent.action) {
            Adhan.ACTION_FIRE -> {
                val item = intent.getStringExtra("item") ?: return
                val obj = try { JSONObject(item) } catch (_: Exception) { return }
                val svc = Intent(ctx, AdhanService::class.java).setAction(Adhan.ACTION_FIRE).putExtra("item", item)
                try {
                    ctx.startForegroundService(svc)
                } catch (_: Exception) {
                    fallback(ctx, obj) // never lose an adhan
                }
                // T-80: the widgets move on with the adhan, once it has started
                val app = ctx.applicationContext
                android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                    try { AwbahWidgets.refreshAll(app) } catch (_: Exception) {}
                }, 3000)
            }
            Adhan.ACTION_STOP -> ctx.stopService(Intent(ctx, AdhanService::class.java))
            Adhan.ACTION_PRAYED -> {
                val prayer = Adhan.safePrayer(intent.getStringExtra("prayer"), "")
                if (prayer.isNotEmpty()) Adhan.inbox(ctx, "prayed", prayer)
                ctx.stopService(Intent(ctx, AdhanService::class.java))
                ctx.getSystemService(NotificationManager::class.java).cancel(AdhanService.NOTE_ID)
            }
            Adhan.ACTION_QUIET_START -> Adhan.enterQuiet(ctx, intent.getIntExtra("mode", 0), intent.getLongExtra("end", System.currentTimeMillis() + 20 * 60_000L))
            Adhan.ACTION_QUIET_END -> Adhan.exitQuiet(ctx)
            Khushoo.ACTION_END -> Khushoo.exit(ctx)
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED, "android.intent.action.QUICKBOOT_POWERON" -> {
                Adhan.arm(ctx)
                Khushoo.rearm(ctx)
                // After an update the launcher still holds the old views (old resource ids) and
                // shows «Can't load widget» until the app redraws them; redraw on every such event.
                try { AwbahWidgets.refreshAll(ctx) } catch (_: Exception) {}
            }
        }
    }

    /** If the service can't start, the old way: a notification that carries the adhan as its sound. */
    private fun fallback(ctx: Context, item: JSONObject) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        val raw = Adhan.safeRawSound(item.optString("sound"))
        val prayer = Adhan.safePrayer(item.optString("prayer"), "maghrib")
        val id = "adhan_fallback_$raw"
        if (nm.getNotificationChannel(id) == null) {
            val c = NotificationChannel(id, NativeText.t(ctx, "adhanBackup", if (item.optBoolean("en")) "Adhan (backup)" else "الأذان (احتياطي)"), NotificationManager.IMPORTANCE_HIGH)
            c.setSound(Uri.parse("android.resource://${ctx.packageName}/raw/$raw"), AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build())
            nm.createNotificationChannel(c)
        }
        val open = PendingIntent.getActivity(ctx, 8998, Intent(ctx, MainActivity::class.java).putExtra(Adhan.EXTRA_ROUTE, "adhan:$prayer").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        nm.notify(AdhanService.NOTE_ID, Notification.Builder(ctx, id).setSmallIcon(R.drawable.ic_stat_awbah).setContentTitle(item.optString("title")).setContentText(item.optString("body")).setCategory(Notification.CATEGORY_ALARM).setContentIntent(open).setAutoCancel(true).build())
    }
}

class AdhanService : Service() {
    companion object {
        const val NOTE_ID = 5050
        @Volatile var playing = false
        @Volatile var lastPrayer: String = ""
        const val POWER_QUICK_MS = 4_000L
        const val VOLUME_GRACE_MS = 1_500L
        const val FACE_UP_Z = 3f
        const val FACE_DOWN_Z = -8f
        const val FLIP_HOLD_MS = 600L
        const val SHAKE_ACCEL = 11f
        const val SHAKE_WINDOW_MS = 1_200L
    }

    private var player: MediaPlayer? = null
    private var restoreVolume = -1
    private var focus: AudioFocusRequest? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val preview = when (intent?.action) {
            Adhan.ACTION_FIRE -> false
            "preview" -> true
            else -> {
                stopSelf()
                return START_NOT_STICKY
            }
        }
        val item = try {
            JSONObject(intent.getStringExtra("item") ?: "{}")
        } catch (_: Exception) {
            stopSelf()
            return START_NOT_STICKY
        }
        start(item, preview = preview)
        return START_NOT_STICKY
    }

    private fun start(item: JSONObject, preview: Boolean) {
        val cfg = Adhan.config(this) ?: JSONObject()
        val vibrate = cfg.optBoolean("vibrate", true)
        val loud = cfg.optBoolean("loud", true)
        val volume = if (item.has("volume")) item.optDouble("volume", -1.0) else cfg.optDouble("volume", -1.0)
        val prayer = Adhan.safePrayer(item.optString("prayer", "maghrib"))
        lastPrayer = prayer
        val am = getSystemService(AUDIO_SERVICE) as AudioManager
        val nm = getSystemService(NotificationManager::class.java)
        val quietPhone = am.ringerMode != AudioManager.RINGER_MODE_NORMAL || nm.currentInterruptionFilter > NotificationManager.INTERRUPTION_FILTER_ALL
        val silent = quietPhone && !loud && !preview
        startedAt = System.currentTimeMillis()
        afterwards = if (preview) null else notification(item, prayer, vibrate, preview = false, sounding = false, again = true)
        val note = notification(item, prayer, vibrate && !preview, preview, sounding = !silent)
        if (Build.VERSION.SDK_INT >= 29) startForeground(NOTE_ID, note, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK) else startForeground(NOTE_ID, note)
        if (!preview) WearSync.adhanNow(this, prayer)

        if (silent) {
            // the owner chose to respect silent / Do Not Disturb: the notification (and its vibration) only
            stopForeground(STOP_FOREGROUND_DETACH)
            stopSelf()
            return
        }
        MainActivity.radio("adhanStart") // T-75: the live radio gives way to the adhan
        stopPlayer()
        val attrs = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()
        // Sakina's own adhan volume: set the alarm stream for the adhan, put the phone's back afterwards
        if (volume >= 0) {
            restoreVolume = am.getStreamVolume(AudioManager.STREAM_ALARM)
            val max = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            try { am.setStreamVolume(AudioManager.STREAM_ALARM, (volume * max).roundToInt().coerceIn(1, max), 0) } catch (_: Exception) {}
        }
        focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT).setAudioAttributes(attrs).build().also { am.requestAudioFocus(it) }
        try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(attrs)
            val sound = item.optString("sound", "raw:adhan_jazi")
            val soundFile = if (sound.startsWith("file:")) Adhan.ownedSoundFile(this, sound.removePrefix("file:")) else null
            if (soundFile != null) {
                mp.setDataSource(soundFile.path)
            } else {
                val raw = Adhan.safeRawSound(sound)
                var id = resources.getIdentifier(raw, "raw", packageName)
                if (id == 0) id = resources.getIdentifier("adhan_jazi", "raw", packageName)
                resources.openRawResourceFd(id).use { fd -> mp.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length) }
            }
            mp.setOnCompletionListener { finish(keepNote = !preview) }
            mp.setOnErrorListener { _, _, _ -> finish(keepNote = true); true }
            mp.prepare()
            mp.start()
            player = mp
            playing = true
            armStopTriggers(cfg)
            if (!preview) popUpInUse(item, prayer)
            if (preview) android.os.Handler(mainLooper).postDelayed({ if (player === mp) finish(keepNote = false) }, 20000)
        } catch (e: Exception) {
            finish(keepNote = true)
        }
    }

    private var startedAt = 0L

    /** T-99: what the adhan's notification becomes once there is nothing left to silence. */
    private var afterwards: Notification? = null

    /** [again]: takes the place of the one on screen, so it neither vibrates nor opens the adhan screen. */
    private fun notification(item: JSONObject, prayer: String, vibrate: Boolean, preview: Boolean, sounding: Boolean, again: Boolean = false): Notification {
        val ch = Adhan.channel(this, vibrate, item.optBoolean("en"))
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val open = PendingIntent.getActivity(this, 8997, Intent(this, MainActivity::class.java).putExtra(Adhan.EXTRA_ROUTE, if (preview) "" else "adhan:$prayer").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP), flags)
        val stop = PendingIntent.getBroadcast(this, 8996, Intent(this, AdhanReceiver::class.java).setAction(Adhan.ACTION_STOP), flags)
        val prayed = PendingIntent.getBroadcast(this, 8995, Intent(this, AdhanReceiver::class.java).setAction(Adhan.ACTION_PRAYED).putExtra("prayer", prayer), flags)
        val b = Notification.Builder(this, ch)
            .setSmallIcon(R.drawable.ic_stat_awbah)
            .setContentTitle(item.optString("title", if (item.optBoolean("en")) "Adhan" else "الأذان"))
            .setContentText(item.optString("body", ""))
            .setCategory(Notification.CATEGORY_ALARM)
            .setColor(0xFF819595.toInt()) // AWBAH Misty Sage-Teal (T-37: was Sakina peach)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(open)
            .setDeleteIntent(stop) // swipe it away = stop the adhan
            .setOngoing(false)
            .setAutoCancel(true)
            // with Sakina on the watch, the watch shows its own adhan screen; otherwise the watch mirrors this one
            .setLocalOnly(!preview && WearSync.watchApp(this))
            .setWhen(startedAt)
            .setOnlyAlertOnce(again)
        if (sounding) b.addAction(Notification.Action.Builder(null, item.optString("stop", "سكّت النداء").take(24), stop).build())
        if (!preview) {
            b.addAction(Notification.Action.Builder(null, item.optString("prayed", "صلّيتها ✓").take(24), prayed).build())
        }
        if (!preview && !again) {
            // T-59: a light pop-up of its own (not the whole app) that closes itself when the adhan ends
            val alert = Adhan.alertIntent(this, item, prayer)
            b.setFullScreenIntent(PendingIntent.getActivity(this, 8994, alert, flags), true)
        }
        if (Build.VERSION.SDK_INT >= 31) b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        return b.build()
    }

    /**
     * T-59: with the phone unlocked and in use Android turns the full-screen alert into a small
     * heads-up; with «Display over other apps» (already granted for the side dhikr) AWBAH may show
     * its adhan card itself. It closes on its own with the adhan.
     */
    private fun popUpInUse(item: JSONObject, prayer: String) {
        try {
            val pm = getSystemService(POWER_SERVICE) as PowerManager
            val kg = getSystemService(KEYGUARD_SERVICE) as android.app.KeyguardManager
            if (!pm.isInteractive || kg.isKeyguardLocked || !android.provider.Settings.canDrawOverlays(this)) return
            startActivity(Adhan.alertIntent(this, item, prayer).putExtra("card", true))
        } catch (_: Exception) {}
    }

    private fun stopPlayer() {
        disarmStopTriggers()
        player?.let { try { it.stop() } catch (_: Exception) {}; it.release() }
        player = null
        playing = false
    }

    // ---- T-58: the owner's own ways to silence the adhan while it plays (Settings.adhanStop*) ----
    // Everything below exists only while the adhan sounds: no background service, no idle sensor.
    private var session: MediaSession? = null
    private var screenRx: BroadcastReceiver? = null
    private var volumeRx: BroadcastReceiver? = null

    /** System broadcasts only: not exported, so no other app can stop the adhan through it. */
    private fun listen(rx: BroadcastReceiver, f: IntentFilter): Boolean = try {
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(rx, f, RECEIVER_NOT_EXPORTED) else registerReceiver(rx, f)
        true
    } catch (_: Exception) { false }
    private var sensors: SensorManager? = null
    private var motion: SensorEventListener? = null

    /** Stops the adhan from a trigger: same as «سكّت النداء» (the notification stays to mark it prayed). */
    private fun stopByTrigger() {
        android.os.Handler(mainLooper).post { if (playing) finish(keepNote = true) }
    }

    private fun armStopTriggers(cfg: JSONObject) {
        val startedAt = SystemClock.elapsedRealtime()
        if (cfg.optBoolean("stopVolume", true)) {
            // A remote-volume session receives the volume keys (screen on or off) while it is active.
            try {
                val ms = MediaSession(this, "awbah_adhan")
                // the volume provider's calls are delivered through the session's callback handler
                ms.setCallback(object : MediaSession.Callback() {
                    override fun onMediaButtonEvent(i: Intent): Boolean { stopByTrigger(); return true }
                    override fun onPause() = stopByTrigger()
                    override fun onStop() = stopByTrigger()
                }, android.os.Handler(mainLooper))
                ms.setPlaybackToRemote(object : VolumeProvider(VOLUME_CONTROL_RELATIVE, 100, 50) {
                    override fun onAdjustVolume(direction: Int) = stopByTrigger()
                })
                ms.setPlaybackState(PlaybackState.Builder().setState(PlaybackState.STATE_PLAYING, 0, 1f).build())
                ms.isActive = true
                session = ms
            } catch (_: Exception) {}
            // Android 12+ no longer hands the volume keys to a background session: any volume
            // change during the adhan (the key moved a stream) silences it too. The first moment
            // is skipped: AWBAH sets the adhan's own volume itself just before.
            val vrx = object : BroadcastReceiver() {
                override fun onReceive(c: Context, i: Intent) {
                    if (SystemClock.elapsedRealtime() - startedAt > VOLUME_GRACE_MS) stopByTrigger()
                }
            }
            if (listen(vrx, IntentFilter("android.media.VOLUME_CHANGED_ACTION"))) volumeRx = vrx
        }
        if (cfg.optBoolean("stopPower", true)) {
            // A quick press of the power button: the screen goes off within seconds of coming on
            // (a timeout never does that).
            val pm = getSystemService(POWER_SERVICE) as PowerManager
            var onAt = if (pm.isInteractive) startedAt else -1L
            val rx = object : BroadcastReceiver() {
                override fun onReceive(c: Context, i: Intent) {
                    val now = SystemClock.elapsedRealtime()
                    when (i.action) {
                        Intent.ACTION_SCREEN_OFF -> if (onAt >= 0 && now - onAt < POWER_QUICK_MS) stopByTrigger() else onAt = -1L
                        // the adhan's full-screen alert wakes the screen by itself, so waking is never a stop
                        Intent.ACTION_SCREEN_ON -> onAt = now
                    }
                }
            }
            if (listen(rx, IntentFilter().apply { addAction(Intent.ACTION_SCREEN_OFF); addAction(Intent.ACTION_SCREEN_ON) })) screenRx = rx
        }
        val flip = cfg.optBoolean("stopFlip", true)
        val shake = cfg.optBoolean("stopShake", false)
        if (flip || shake) {
            val sm = getSystemService(SENSOR_SERVICE) as SensorManager
            val acc = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return
            val l = object : SensorEventListener {
                var sawUp = false // the phone must be turned over, not already lying face down
                var downSince = 0L
                val shakes = ArrayDeque<Long>()
                override fun onSensorChanged(e: SensorEvent) {
                    val (x, y, z) = Triple(e.values[0], e.values[1], e.values[2])
                    val now = SystemClock.elapsedRealtime()
                    if (flip) {
                        if (z > FACE_UP_Z) sawUp = true
                        if (sawUp && z < FACE_DOWN_Z && kotlin.math.abs(x) < 3f && kotlin.math.abs(y) < 3f) {
                            if (downSince == 0L) downSince = now else if (now - downSince > FLIP_HOLD_MS) { stopByTrigger(); return }
                        } else downSince = 0L
                    }
                    if (shake) {
                        val g = kotlin.math.sqrt(x * x + y * y + z * z) - SensorManager.GRAVITY_EARTH
                        if (g > SHAKE_ACCEL && (shakes.isEmpty() || now - shakes.last() > 120)) {
                            shakes.addLast(now)
                            while (shakes.isNotEmpty() && now - shakes.first() > SHAKE_WINDOW_MS) shakes.removeFirst()
                            if (shakes.size >= 3) { stopByTrigger(); return }
                        }
                    }
                }
                override fun onAccuracyChanged(s: Sensor?, a: Int) {}
            }
            sm.registerListener(l, acc, SensorManager.SENSOR_DELAY_UI)
            sensors = sm
            motion = l
        }
    }

    private fun disarmStopTriggers() {
        session?.let { try { it.isActive = false; it.release() } catch (_: Exception) {} }
        session = null
        screenRx?.let { try { unregisterReceiver(it) } catch (_: Exception) {} }
        screenRx = null
        volumeRx?.let { try { unregisterReceiver(it) } catch (_: Exception) {} }
        volumeRx = null
        motion?.let { sensors?.unregisterListener(it) }
        motion = null
        sensors = null
    }

    private fun finish(keepNote: Boolean) {
        stopPlayer()
        AdhanAlertActivity.close(this)
        val am = getSystemService(AUDIO_SERVICE) as AudioManager
        focus?.let { am.abandonAudioFocusRequest(it) }
        if (restoreVolume >= 0) { try { am.setStreamVolume(AudioManager.STREAM_ALARM, restoreVolume, 0) } catch (_: Exception) {}; restoreVolume = -1 }
        MainActivity.radio("adhanEnd")
        stopForeground(if (keepNote) STOP_FOREGROUND_DETACH else STOP_FOREGROUND_REMOVE)
        if (keepNote) afterwards?.let { after ->
            // T-99: only in place of the one still on screen; one swiped away never comes back
            val nm = getSystemService(NotificationManager::class.java)
            try { if (nm.activeNotifications.any { it.id == NOTE_ID }) nm.notify(NOTE_ID, after) } catch (_: Exception) {}
        }
        afterwards = null
        stopSelf()
    }

    override fun onDestroy() {
        if (playing || restoreVolume >= 0) finish(keepNote = false) // stopped by the user
        super.onDestroy()
    }
}
