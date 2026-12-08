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
        val quietAfterMs = plan.optInt("quietPrayerAfter", 5).coerceIn(0, 30) * 60_000L
        val quietDurMs = plan.optInt("quietPrayerDur", 20).coerceIn(5, 90) * 60_000L
        val now = System.currentTimeMillis()
        var n = 0
        for (i in 0 until items.length()) {
            val it = items.optJSONObject(i) ?: continue
            val t = it.optLong("t", 0L)
            if (t <= now || n >= MAX) continue
            val fire = Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_FIRE).putExtra("item", it.toString())
            val pi = PendingIntent.getBroadcast(ctx, 9000 + n, fire, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val show = PendingIntent.getActivity(ctx, 8999, Intent(ctx, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
            try {
                am.setAlarmClock(AlarmManager.AlarmClockInfo(t, show), pi)
            } catch (_: SecurityException) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi)
            }
            if (quietOn) {
                val startAt = t + quietAfterMs
                val endAt = startAt + quietDurMs
                val qs = PendingIntent.getBroadcast(ctx, 9200 + n, Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_QUIET_START).putExtra("mode", quietMode), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                val qe = PendingIntent.getBroadcast(ctx, 9300 + n, Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_QUIET_END), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                try {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, startAt, qs)
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, endAt, qe)
                } catch (_: SecurityException) {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, startAt, qs)
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, endAt, qe)
                }
            }
            n++
        }
    }

    /** Enters quiet mode during prayer, remembering the user's previous ringer mode to restore afterwards. */
    fun enterQuiet(ctx: Context, mode: Int) {
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = ctx.getSystemService(NotificationManager::class.java)
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.contains("prev_ringer")) {
            prefs.edit().putInt("prev_ringer", am.ringerMode).apply()
        }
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
    }

    /** Restores the ringer mode saved before prayer. */
    fun exitQuiet(ctx: Context) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.contains("prev_ringer")) return
        val prev = prefs.getInt("prev_ringer", AudioManager.RINGER_MODE_NORMAL)
        prefs.edit().remove("prev_ringer").apply()
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        try {
            am.ringerMode = prev
        } catch (_: Exception) {}
    }

    fun config(ctx: Context): JSONObject? = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("adhan", null)?.let { try { JSONObject(it) } catch (_: Exception) { null } }

    fun channel(ctx: Context, vibrate: Boolean, en: Boolean = false): String {
        val id = if (vibrate) "adhan_live_v" else "adhan_live_n"
        val nm = ctx.getSystemService(NotificationManager::class.java)
        val name = if (en) "Adhan" else "الأذان"
        val desc = if (en) "The floating adhan: tap for the adhan screen, swipe to stop" else "إشعار الأذان العائم: اضغط للشاشة، اسحبه للإيقاف"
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
            }
            Adhan.ACTION_STOP -> ctx.stopService(Intent(ctx, AdhanService::class.java))
            Adhan.ACTION_PRAYED -> {
                val prayer = Adhan.safePrayer(intent.getStringExtra("prayer"), "")
                if (prayer.isNotEmpty()) Adhan.inbox(ctx, "prayed", prayer)
                ctx.stopService(Intent(ctx, AdhanService::class.java))
                ctx.getSystemService(NotificationManager::class.java).cancel(AdhanService.NOTE_ID)
            }
            Adhan.ACTION_QUIET_START -> Adhan.enterQuiet(ctx, intent.getIntExtra("mode", 0))
            Adhan.ACTION_QUIET_END -> Adhan.exitQuiet(ctx)
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED, "android.intent.action.QUICKBOOT_POWERON" -> {
                Adhan.arm(ctx)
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
            val c = NotificationChannel(id, if (item.optBoolean("en")) "Adhan (backup)" else "الأذان (احتياطي)", NotificationManager.IMPORTANCE_HIGH)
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
        val note = notification(item, prayer, vibrate && !preview, preview)
        if (Build.VERSION.SDK_INT >= 29) startForeground(NOTE_ID, note, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK) else startForeground(NOTE_ID, note)
        if (!preview) WearSync.adhanNow(this, prayer)

        val am = getSystemService(AUDIO_SERVICE) as AudioManager
        val nm = getSystemService(NotificationManager::class.java)
        val quietPhone = am.ringerMode != AudioManager.RINGER_MODE_NORMAL || nm.currentInterruptionFilter > NotificationManager.INTERRUPTION_FILTER_ALL
        if (quietPhone && !loud && !preview) {
            // the owner chose to respect silent / Do Not Disturb: the notification (and its vibration) only
            stopForeground(STOP_FOREGROUND_DETACH)
            stopSelf()
            return
        }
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
            if (preview) android.os.Handler(mainLooper).postDelayed({ if (player === mp) finish(keepNote = false) }, 20000)
        } catch (e: Exception) {
            finish(keepNote = true)
        }
    }

    private fun notification(item: JSONObject, prayer: String, vibrate: Boolean, preview: Boolean): Notification {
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
            .addAction(Notification.Action.Builder(null, item.optString("stop", "سكّت النداء").take(24), stop).build())
        if (!preview) {
            b.addAction(Notification.Action.Builder(null, item.optString("prayed", "صلّيتها ✓").take(24), prayed).build())
            b.setFullScreenIntent(open, true) // locked: the adhan screen; in use: a floating heads-up
        }
        if (Build.VERSION.SDK_INT >= 31) b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        return b.build()
    }

    private fun stopPlayer() {
        player?.let { try { it.stop() } catch (_: Exception) {}; it.release() }
        player = null
        playing = false
    }

    private fun finish(keepNote: Boolean) {
        stopPlayer()
        val am = getSystemService(AUDIO_SERVICE) as AudioManager
        focus?.let { am.abandonAudioFocusRequest(it) }
        if (restoreVolume >= 0) { try { am.setStreamVolume(AudioManager.STREAM_ALARM, restoreVolume, 0) } catch (_: Exception) {}; restoreVolume = -1 }
        stopForeground(if (keepNote) STOP_FOREGROUND_DETACH else STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        if (playing || restoreVolume >= 0) finish(keepNote = false) // stopped by the user
        super.onDestroy()
    }
}
