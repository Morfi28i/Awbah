package app.sakina.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/**
 * T-112: keeps an update downloading after the user leaves AWBAH. Without it Android freezes the app and cuts
 * its network, and the download ended with «the internet dropped» while the internet was fine. The download
 * itself is lib/services/update_job.dart; this holds the process and shows how far it got.
 */
class UpdateService : Service() {
    companion object {
        private const val NOTE_ID = 5080
        private const val READY_ID = 5081
        private const val CHANNEL = "update_download"
        private const val MAX_MS = 60 * 60_000L
        private var live: UpdateService? = null
        private var wanted = false
        private var title = ""
        private var readyTitle = ""
        private var readyBody = ""
        private var channel = ""

        fun start(ctx: Context, title: String, readyTitle: String, readyBody: String, channel: String) {
            this.title = title.take(80); this.readyTitle = readyTitle.take(80)
            this.readyBody = readyBody.take(120); this.channel = channel.take(40)
            wanted = true
            ctx.getSystemService(NotificationManager::class.java).cancel(READY_ID)
            // refused (battery rules, a very strict phone): the download still runs while AWBAH is open
            try { ctx.startForegroundService(Intent(ctx, UpdateService::class.java)) } catch (_: Exception) { wanted = false }
        }

        fun progress(pct: Int) {
            val s = live ?: return
            if (wanted) s.getSystemService(NotificationManager::class.java).notify(NOTE_ID, s.note(pct.coerceIn(0, 100)))
        }

        /** Never stops a service that has not shown itself yet: Android closes the app for that. */
        fun stop() { wanted = false; live?.stopSelf() }

        /** The download is in, but the user is elsewhere: one tap brings them to the installer. */
        fun ready(ctx: Context) {
            stop()
            if (readyTitle.isEmpty()) return
            val nm = ctx.getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(NotificationChannel(CHANNEL, channel, NotificationManager.IMPORTANCE_LOW).apply { setShowBadge(false) })
            try {
                nm.notify(READY_ID, Notification.Builder(ctx, CHANNEL).setSmallIcon(R.drawable.ic_stat_awbah).setColor(0xFF819595.toInt())
                    .setContentTitle(readyTitle).setContentText(readyBody).setContentIntent(open(ctx)).setAutoCancel(true).build())
            } catch (_: Exception) {}
        }

        fun clearReady(ctx: Context) = ctx.getSystemService(NotificationManager::class.java).cancel(READY_ID)

        private fun open(ctx: Context) = PendingIntent.getActivity(
            ctx, 8990, Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private var wake: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    private fun note(pct: Int): Notification = Notification.Builder(this, CHANNEL)
        .setSmallIcon(R.drawable.ic_stat_awbah).setColor(0xFF819595.toInt())
        .setContentTitle(title).setProgress(100, pct, pct == 0)
        .setOnlyAlertOnce(true).setOngoing(true).setContentIntent(open(this)).build()

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(CHANNEL, channel.ifEmpty { "AWBAH" }, NotificationManager.IMPORTANCE_LOW).apply { setShowBadge(false) },
        )
        if (Build.VERSION.SDK_INT >= 29) startForeground(NOTE_ID, note(0), ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC) else startForeground(NOTE_ID, note(0))
        live = this
        if (!wanted) stopSelf()
        else if (wake == null) wake = (getSystemService(POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "awbah:update").apply { setReferenceCounted(false); acquire(MAX_MS) }
        return START_NOT_STICKY
    }

    /** Android 15 gives this kind of service six hours a day. */
    override fun onTimeout(startId: Int, fgsType: Int) { stopSelf() }

    /** Swiped away from Recents: the download stops with the app, and carries on from there next time. */
    override fun onTaskRemoved(rootIntent: Intent?) { stopSelf() }

    override fun onDestroy() {
        live = null
        try { wake?.let { if (it.isHeld) it.release() } } catch (_: Exception) {}
        super.onDestroy()
    }
}
