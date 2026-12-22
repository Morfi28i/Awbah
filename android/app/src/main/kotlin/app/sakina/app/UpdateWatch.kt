package app.sakina.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/**
 * Background update check. The in-app check only runs while AWBAH is open, so people who rarely
 * open the app never heard about a new release. A periodic job (every ~6 h, only on a network)
 * asks GitHub Releases and posts the same «new update» notification (channel awbah_updates, id 940)
 * the app posts itself; tapping it opens the update sheet (route "update").
 *
 * Dart hands over everything the job needs through [configure] (version, channel, dismissed and
 * already-notified versions, language) so the release rules stay the same as UpdateChecker's.
 */
object UpdateWatch {
    private const val PREFS = "awbah_update_watch"
    private const val JOB_ID = 94_001
    private const val NOTE_ID = 940
    private const val CHANNEL = "awbah_updates"
    private const val ENDPOINT = "https://api.github.com/repos/Morfi28i/Awbah/releases?per_page=25"
    private const val DOWNLOAD_PREFIX = "/Morfi28i/Awbah/releases/download/"
    private const val FIRST_AWBAH = "1.2.2.0"
    private const val PERIOD_MS = 6L * 60 * 60 * 1000

    /**
     * Saves the app's update settings and (re)schedules or cancels the periodic job.
     * Returns the last version this job already notified about, so the app does not repeat it.
     */
    fun configure(ctx: Context, json: String): String {
        val cfg = try { JSONObject(json) } catch (_: Exception) { return "" }
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val old = prefs.getString("notified", "") ?: ""
        val notified = cfg.optString("notified").ifEmpty { old }
        prefs.edit()
            .putString("version", cfg.optString("version"))
            .putString("channel", if (cfg.optString("channel") == "beta") "beta" else "stable")
            .putString("dismissed", cfg.optString("dismissed"))
            .putString("notified", if (compare(notified, old) >= 0) notified else old)
            .putString("lang", cfg.optString("lang", "ar"))
            .putBoolean("enabled", cfg.optBoolean("enabled", false))
            .apply()
        val result = prefs.getString("notified", "") ?: ""
        val js = ctx.getSystemService(JobScheduler::class.java) ?: return result
        if (!cfg.optBoolean("enabled", false)) { js.cancel(JOB_ID); return result }
        if (js.getPendingJob(JOB_ID) != null) return result
        val job = JobInfo.Builder(JOB_ID, ComponentName(ctx, UpdateWatchJob::class.java))
            .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
            .setPeriodic(PERIOD_MS)
            .setPersisted(true)
            .build()
        try { js.schedule(job) } catch (e: Exception) { android.util.Log.w("AWBAH", "update watch schedule failed", e) }
        return result
    }

    /** One check: fetch releases, pick the best newer one for the channel, notify once. */
    fun run(ctx: Context) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.getBoolean("enabled", false)) return
        // T-67: not during a Khushoo session; the next check (about 6 h) tries again
        if (Khushoo.holdsReminders(ctx)) return
        val local = prefs.getString("version", "") ?: ""
        if (parse(local) == null) return
        val beta = prefs.getString("channel", "stable") == "beta"
        val body = fetch() ?: return
        val releases = try { JSONArray(body) } catch (_: Exception) { return }
        val best = pick(releases, local, beta) ?: return
        val version = best.first
        if (version == prefs.getString("dismissed", "")) return
        if (version == prefs.getString("notified", "")) return
        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        if (!nm.areNotificationsEnabled()) return
        if (notify(ctx, nm, version, best.second, prefs.getString("lang", "ar") != "en")) {
            prefs.edit().putString("notified", version).apply()
        }
    }

    private fun fetch(): String? {
        var conn: HttpURLConnection? = null
        return try {
            conn = (URL(ENDPOINT).openConnection() as HttpURLConnection).apply {
                connectTimeout = 10_000
                readTimeout = 15_000
                setRequestProperty("Accept", "application/vnd.github+json")
                setRequestProperty("User-Agent", "AWBAH-update-watch")
            }
            if (conn.responseCode != 200) null else conn.inputStream.bufferedReader().use { it.readText() }
        } catch (_: Exception) {
            null
        } finally {
            conn?.disconnect()
        }
    }

    /** Same rules as UpdateChecker.pickBestRelease: newest non-draft release newer than [local]. */
    internal fun pick(releases: JSONArray, local: String, beta: Boolean): Pair<String, String>? {
        var best: Pair<String, String>? = null
        for (i in 0 until releases.length()) {
            val r = releases.optJSONObject(i) ?: continue
            if (r.optBoolean("draft")) continue
            val tag = r.optString("tag_name").trim().removePrefix("v")
            val isBeta = r.optBoolean("prerelease") || tag.contains("-beta")
            if (isBeta && !beta) continue
            if (parse(tag) == null) continue
            if (compare(tag, FIRST_AWBAH) < 0 || compare(tag, local) <= 0) continue
            if (!hasPhoneApk(r.optJSONArray("assets"))) continue
            if (best == null || compare(tag, best.first) > 0) best = tag to r.optString("body")
        }
        return best
    }

    private fun hasPhoneApk(assets: JSONArray?): Boolean {
        if (assets == null) return false
        for (i in 0 until assets.length()) {
            val a = assets.optJSONObject(i) ?: continue
            val name = a.optString("name").lowercase()
            val url = a.optString("browser_download_url")
            val mobile = name.contains("universal") ||
                (name.contains("phone") && !name.contains("watch") && !name.contains("wearos"))
            if (name.contains("awbah") && mobile && name.endsWith(".apk") &&
                url.startsWith("https://github.com$DOWNLOAD_PREFIX")) return true
        }
        return false
    }

    /** (numbers, isBeta, betaNumber) or null when [v] is not a release version. */
    internal fun parse(v: String): Triple<List<Int>, Boolean, Int>? {
        val m = Regex("""^v?(\d+(?:\.\d+){2,3})(-beta(?:\.(\d+))?)?$""").find(v.trim()) ?: return null
        val nums = m.groupValues[1].split('.').map { it.toIntOrNull() ?: 0 }
        val isBeta = m.groupValues[2].isNotEmpty()
        return Triple(nums, isBeta, m.groupValues[3].toIntOrNull() ?: 0)
    }

    /** Stable beats a beta of the same numbers; beta.N beats beta.M when N > M. */
    internal fun compare(a: String, b: String): Int {
        val pa = parse(a) ?: return if (parse(b) == null) 0 else -1
        val pb = parse(b) ?: return 1
        val n = maxOf(pa.first.size, pb.first.size)
        for (i in 0 until n) {
            val x = pa.first.getOrElse(i) { 0 }
            val y = pb.first.getOrElse(i) { 0 }
            if (x != y) return x.compareTo(y)
        }
        if (pa.second != pb.second) return if (pa.second) -1 else 1
        return pa.third.compareTo(pb.third)
    }

    /** First bullet of the release notes in the user's language, without markdown. */
    internal fun summary(ctx: Context, body: String, ar: Boolean): String {
        val marker = if (ar) "<!-- LANG:AR -->" else "<!-- LANG:EN -->"
        var text = body
        val at = body.indexOf(marker)
        if (at >= 0) {
            text = body.substring(at + marker.length)
            val next = text.indexOf("<!-- LANG:")
            if (next >= 0) text = text.substring(0, next)
        }
        for (raw in text.lines()) {
            val line = raw.trim()
            if (!line.startsWith("- ") && !line.startsWith("* ")) continue
            val clean = line.substring(2).replace("**", "").replace("`", "").trim()
            if (clean.isNotEmpty()) return clean
        }
        return NativeText.t(ctx, "updBody", if (ar) "اضغط لتحميل أحدث إصدار من أوبة ومشاهدة المميزات الجديدة" else "Tap to get the latest AWBAH and see what’s new")
    }

    private fun notify(ctx: Context, nm: NotificationManager, version: String, body: String, ar: Boolean): Boolean {
        return try {
            if (nm.getNotificationChannel(CHANNEL) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(CHANNEL, NativeText.t(ctx, "updCh", "تحديثات أوبة"), NotificationManager.IMPORTANCE_HIGH).apply {
                        description = NativeText.t(ctx, "updDesc", "تنبيهات عند نزول إصدار جديد من تطبيق أوبة")
                    },
                )
            }
            val title = NativeText.t(ctx, "updTitle", if (ar) "نزل تحديث جديد لأوبة" else "A new AWBAH update") + " · v$version"
            val text = summary(ctx, body, ar)
            val open = PendingIntent.getActivity(
                ctx, 8996,
                Intent(ctx, MainActivity::class.java)
                    .putExtra(Adhan.EXTRA_ROUTE, "update")
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val note = Notification.Builder(ctx, CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_awbah)
                .setColor(0xFF819595.toInt())
                .setContentTitle(title)
                .setContentText(text)
                .setStyle(Notification.BigTextStyle().bigText(text))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build()
            nm.notify(NOTE_ID, note)
            true
        } catch (_: Exception) {
            false
        }
    }
}

/** Runs [UpdateWatch.run] off the main thread whenever JobScheduler fires the periodic job. */
class UpdateWatchJob : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        Thread {
            try { UpdateWatch.run(applicationContext) } catch (_: Exception) {}
            jobFinished(params, false)
        }.start()
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean = true
}
