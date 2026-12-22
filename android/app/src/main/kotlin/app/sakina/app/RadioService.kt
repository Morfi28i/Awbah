package app.sakina.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/**
 * T-75: keeps the live Qur'an radio playing with the screen off. The stream itself is played by
 * the app's own player (lib/services/radio.dart); this holds the process, the network and a
 * lock-screen notification whose only button stops the radio.
 */
class RadioService : Service() {
    companion object {
        const val ACTION_START = "app.sakina.app.RADIO_START"
        const val ACTION_STOP = "app.sakina.app.RADIO_STOP"
        private const val NOTE_ID = 5070
        private const val CHANNEL = "radio_live"
        private const val MAX_MS = 6 * 60 * 60_000L

        fun start(ctx: Context, name: String, sub: String, stop: String, channel: String) {
            ctx.startForegroundService(
                Intent(ctx, RadioService::class.java).setAction(ACTION_START)
                    .putExtra("name", name.take(80)).putExtra("sub", sub.take(80))
                    .putExtra("stop", stop.take(24)).putExtra("channel", channel.take(40)),
            )
        }

        fun stop(ctx: Context) { ctx.stopService(Intent(ctx, RadioService::class.java)) }
    }

    private var wake: PowerManager.WakeLock? = null
    private var wifi: WifiManager.WifiLock? = null
    private var session: MediaSession? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> show(intent)
            else -> { MainActivity.radio("stop"); stopSelf() }
        }
        return START_NOT_STICKY
    }

    private fun show(i: Intent) {
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL, i.getStringExtra("channel") ?: "راديو القرآن", NotificationManager.IMPORTANCE_LOW).apply { setShowBadge(false) },
        )
        val name = i.getStringExtra("name") ?: ""
        val sub = i.getStringExtra("sub") ?: ""
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val open = PendingIntent.getActivity(this, 8980, Intent(this, MainActivity::class.java).putExtra(Adhan.EXTRA_ROUTE, "radio").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP), flags)
        val stop = PendingIntent.getService(this, 8981, Intent(this, RadioService::class.java).setAction(ACTION_STOP), flags)
        val ms = session ?: MediaSession(this, "awbah_radio").also { s ->
            s.setCallback(object : MediaSession.Callback() {
                override fun onStop() = MainActivity.radio("stop")
                override fun onPause() = MainActivity.radio("stop")
            })
            session = s
        }
        ms.setMetadata(MediaMetadata.Builder().putString(MediaMetadata.METADATA_KEY_TITLE, name).putString(MediaMetadata.METADATA_KEY_ARTIST, sub).putLong(MediaMetadata.METADATA_KEY_DURATION, -1L).build())
        ms.setPlaybackState(PlaybackState.Builder().setActions(PlaybackState.ACTION_STOP or PlaybackState.ACTION_PAUSE).setState(PlaybackState.STATE_PLAYING, PlaybackState.PLAYBACK_POSITION_UNKNOWN, 1f).build())
        ms.isActive = true
        val b = Notification.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_awbah)
            .setContentTitle(name)
            .setContentText(sub)
            .setColor(0xFF819595.toInt())
            .setCategory(Notification.CATEGORY_TRANSPORT)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(open)
            .setOngoing(true)
            .addAction(Notification.Action.Builder(android.graphics.drawable.Icon.createWithResource(this, android.R.drawable.ic_media_pause), i.getStringExtra("stop") ?: "إيقاف", stop).build())
            .setStyle(Notification.MediaStyle().setMediaSession(ms.sessionToken).setShowActionsInCompactView(0))
        if (Build.VERSION.SDK_INT >= 31) b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        val note = b.build()
        if (Build.VERSION.SDK_INT >= 29) startForeground(NOTE_ID, note, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK) else startForeground(NOTE_ID, note)
        hold()
    }

    @Suppress("DEPRECATION")
    private fun hold() {
        if (wake == null) {
            wake = (getSystemService(POWER_SERVICE) as PowerManager).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "awbah:radio").apply { setReferenceCounted(false) }
        }
        wake?.acquire(MAX_MS)
        if (wifi == null) {
            val mode = if (Build.VERSION.SDK_INT >= 29) WifiManager.WIFI_MODE_FULL_LOW_LATENCY else WifiManager.WIFI_MODE_FULL_HIGH_PERF
            wifi = try { (applicationContext.getSystemService(WIFI_SERVICE) as WifiManager).createWifiLock(mode, "awbah:radio").apply { setReferenceCounted(false); acquire() } } catch (_: Exception) { null }
        }
    }

    /** Swiped away from Recents: the player dies with the app, so the notification goes too. */
    override fun onTaskRemoved(rootIntent: Intent?) { stopSelf() }

    override fun onDestroy() {
        try { wake?.let { if (it.isHeld) it.release() } } catch (_: Exception) {}
        try { wifi?.let { if (it.isHeld) it.release() } } catch (_: Exception) {}
        session?.release()
        session = null
        super.onDestroy()
    }
}
