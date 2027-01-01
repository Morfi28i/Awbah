package app.sakina.app

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import java.io.File
import java.io.InputStream
import java.security.MessageDigest

/**
 * T-77: installing an update downloaded by AWBAH.
 *
 * The APK is checked while it sits in the app's private storage, moved to the phone's Download folder,
 * handed to Android's installer, and removed once the new version is in (MY_PACKAGE_REPLACED).
 * Every way it can fail has its own word, so the screen never blames the internet for something else.
 */
object UpdateInstall {
    private const val PREFS = "awbah_update"
    private const val ACTION = "app.awbah.UPDATE_STATUS"
    private const val APK = "application/vnd.android.package-archive"

    /** Told how the installation ended («ok», or one of the words below). Lives as long as the screen. */
    @Volatile var onStatus: ((String) -> Unit)? = null

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    private fun tell(s: String) { UpdateService.stop(); Handler(Looper.getMainLooper()).post { onStatus?.invoke(s) } }

    // ── checking ────────────────────────────────────────────────────────────

    /**
     * «ok», or why Android would refuse this APK:
     * corrupt (not the file GitHub published) · untrusted (not AWBAH) · otherKey (the installed copy was
     * signed with a key this one does not descend from) · older (its build number is below the installed one).
     */
    fun check(ctx: Context, apk: File, sha256: String?): String {
        if (!sha256.isNullOrBlank() && !sha256.equals(apk.inputStream().use(::digest), ignoreCase = true)) return "corrupt"
        val pm = ctx.packageManager
        // Android 9, 10 and 13 only read an APK file's certificates when GET_SIGNATURES is asked for too:
        // with GET_SIGNING_CERTIFICATES alone a good update looked unsigned and was thrown away.
        @Suppress("DEPRECATION")
        val flags = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES or PackageManager.GET_SIGNATURES
            else PackageManager.GET_SIGNATURES
        // T-112: a file that matches GitHub's SHA-256 is whole. If this phone can't read its details, Android's
        // own installer decides (it checks the signature again); it is never thrown away for that.
        val whole = !sha256.isNullOrBlank()
        val theirs = pm.getPackageArchiveInfo(apk.path, flags) ?: return if (whole) "ok" else "corrupt"
        val mine = pm.getPackageInfo(ctx.packageName, flags)
        if (theirs.packageName != ctx.packageName) return "untrusted"
        val their = signers(theirs)
        val our = signers(mine)
        if (their.isEmpty()) return if (whole) "ok" else "untrusted"
        // the update must be signed by the installed copy's current key, or by a key rotated from it
        if (our.isEmpty() || our.last() !in their) return "otherKey"
        if (code(theirs) < code(mine)) return "older"
        return "ok"
    }

    @Suppress("DEPRECATION")
    private fun code(p: android.content.pm.PackageInfo) = if (Build.VERSION.SDK_INT >= 28) p.longVersionCode else p.versionCode.toLong()

    /** Certificates, oldest first (the last one is the current key). */
    @Suppress("DEPRECATION")
    private fun signers(p: android.content.pm.PackageInfo): List<String> {
        if (Build.VERSION.SDK_INT >= 28) p.signingInfo?.let { s ->
            val c = if (s.hasMultipleSigners()) s.apkContentsSigners else s.signingCertificateHistory
            if (!c.isNullOrEmpty()) return c.map { it.toCharsString() }
        }
        return p.signatures?.map { it.toCharsString() } ?: emptyList()
    }

    private fun digest(input: InputStream): String {
        val d = MessageDigest.getInstance("SHA-256")
        val buf = ByteArray(1 shl 16)
        while (true) { val n = input.read(buf); if (n < 0) break; d.update(buf, 0, n) }
        return d.digest().joinToString("") { "%02x".format(it) }
    }

    // ── the Download folder ─────────────────────────────────────────────────

    /** Moves a checked APK to the phone's Download folder. Returns where it is now (its old path if that was not possible). */
    @Suppress("DEPRECATION")
    fun publish(ctx: Context, apk: File, name: String, version: String, sha256: String?): String {
        clear(ctx)
        val where: String = try {
            if (Build.VERSION.SDK_INT >= 29) {
                val cr = ctx.contentResolver
                val v = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, name)
                    put(MediaStore.Downloads.MIME_TYPE, APK)
                    put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val uri = cr.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, v)!!
                try {
                    cr.openOutputStream(uri)!!.use { out -> apk.inputStream().use { it.copyTo(out, 1 shl 16) } }
                    cr.update(uri, ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }, null, null)
                } catch (e: Exception) { cr.delete(uri, null, null); throw e }
                uri.toString()
            } else {
                val dir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS).apply { mkdirs() }
                val f = File(dir, name)
                apk.copyTo(f, overwrite = true)
                Uri.fromFile(f).toString()
            }
        } catch (_: Exception) { Uri.fromFile(apk).toString() } // no room or no permission: install from private storage
        if (where != Uri.fromFile(apk).toString()) apk.delete()
        prefs(ctx).edit().putString("uri", where).putString("version", version).putString("sha", sha256 ?: "")
            .putLong("at", System.currentTimeMillis()).apply()
        return where
    }

    /** The update already waiting for [version], if its file is still there. */
    fun saved(ctx: Context, version: String): String? {
        val uri = prefs(ctx).getString("uri", null) ?: return null
        if (prefs(ctx).getString("version", null) != version) return null
        return if (size(ctx, Uri.parse(uri)) > 0) uri else null
    }

    private fun size(ctx: Context, uri: Uri): Long = try {
        if (uri.scheme == "file") File(uri.path!!).length()
        else ctx.contentResolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)?.use { if (it.moveToFirst()) it.getLong(0) else 0L } ?: 0L
    } catch (_: Exception) { 0L }

    /** Removes the downloaded APK: called when the new version is in, or when a newer one replaces it. */
    fun clear(ctx: Context) {
        val uri = prefs(ctx).getString("uri", null) ?: return
        try {
            val u = Uri.parse(uri)
            if (u.scheme == "file") File(u.path!!).delete() else ctx.contentResolver.delete(u, null, null)
        } catch (_: Exception) {}
        prefs(ctx).edit().clear().apply()
    }

    /**
     * T-112: some phones never tell AWBAH that it was updated, and the APK stayed in Downloads. When AWBAH opens,
     * a file kept before the last update has done its job. (Files kept by older versions carry no time: 0.)
     */
    private fun tidy(ctx: Context) {
        val p = prefs(ctx)
        if (p.getString("uri", null) == null) return
        try {
            if (ctx.packageManager.getPackageInfo(ctx.packageName, 0).lastUpdateTime > p.getLong("at", 0L)) clear(ctx)
        } catch (_: Exception) {}
    }

    // ── installing ──────────────────────────────────────────────────────────

    /** AWBAH's screen while it is visible. Android silently drops a window opened from the background. */
    private var front: java.lang.ref.WeakReference<Activity>? = null
    private var held: Intent? = null

    fun shown(a: Activity) {
        front = java.lang.ref.WeakReference(a)
        UpdateService.clearReady(a)
        tidy(a)
        val i = held ?: return
        held = null
        try { a.startActivity(i) } catch (_: Exception) { tell("blocked") }
    }

    fun hidden(a: Activity) { if (front?.get() === a) front = null }

    /** Opens an installer window now, or as soon as AWBAH is back on screen. */
    private fun show(ctx: Context, i: Intent) = Handler(Looper.getMainLooper()).post {
        val a = front?.get()
        if (a == null) { held = i; UpdateService.ready(ctx); tell("asking") }
        else try { a.startActivity(i); tell("asking") } catch (_: Exception) { tell("blocked") }
    }

    /** T-112: Xiaomi's Android refuses installer sessions from other apps («Permission Denied», «User rejected»). */
    fun sessionsRefused(maker: String, brand: String) =
        listOf(maker, brand).any { it.lowercase() in setOf("xiaomi", "redmi", "poco", "blackshark") }

    /** Hands the saved APK to Android. The answer comes through [onStatus]; Android asks the user to confirm. */
    fun install(ctx: Context, version: String) {
        val uri = saved(ctx, version)?.let(Uri::parse) ?: return tell("missing")
        if (sessionsRefused(Build.MANUFACTURER, Build.BRAND)) return ordinary(ctx, version, "blocked")
        val want = prefs(ctx).getString("sha", "") ?: ""
        val pi = ctx.packageManager.packageInstaller
        try {
            pi.mySessions.forEach { try { pi.abandonSession(it.sessionId) } catch (_: Exception) {} }
            val total = size(ctx, uri)
            val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
                setAppPackageName(ctx.packageName)
                setSize(total)
            }
            val id = pi.createSession(params)
            pi.openSession(id).use { s ->
                // checked again on its way in: the Download folder is a shared place
                val d = MessageDigest.getInstance("SHA-256")
                s.openWrite("awbah.apk", 0, total).use { out ->
                    ctx.contentResolver.openInputStream(uri)!!.use { input ->
                        val buf = ByteArray(1 shl 16)
                        while (true) { val n = input.read(buf); if (n < 0) break; d.update(buf, 0, n); out.write(buf, 0, n) }
                    }
                    s.fsync(out)
                }
                val got = d.digest().joinToString("") { "%02x".format(it) }
                if (want.isNotEmpty() && !want.equals(got, ignoreCase = true)) {
                    s.abandon(); clear(ctx); return tell("corrupt")
                }
                val back = Intent(ctx, UpdateStatusReceiver::class.java).setAction(ACTION)
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
                s.commit(PendingIntent.getBroadcast(ctx, id, back, flags).intentSender)
            }
        } catch (e: Exception) {
            val full = e is java.io.IOException && (e.message ?: "").let { it.contains("ENOSPC") || it.contains("space", true) }
            if (full) tell("storage") else ordinary(ctx, version, "failed")
        }
    }

    /** The phone's ordinary installer, by itself: the user never has to look for the file. */
    private fun ordinary(ctx: Context, version: String, orElse: String) {
        try { show(ctx, fileIntent(ctx, version) ?: return tell("missing")) } catch (_: Exception) { tell(orElse) }
    }

    /** The other way in, for phones whose maker blocks installer sessions: open the APK like any file. */
    fun openFile(activity: Activity, version: String): Boolean {
        activity.startActivity(fileIntent(activity, version) ?: return false)
        return true
    }

    private fun fileIntent(ctx: Context, version: String): Intent? {
        val uri = saved(ctx, version)?.let(Uri::parse) ?: return null
        val view = if (uri.scheme == "file") {
            val f = File(uri.path!!)
            androidx.core.content.FileProvider.getUriForFile(ctx, "${ctx.packageName}.sounds", f)
        } else uri
        return Intent(Intent.ACTION_VIEW).setDataAndType(view, APK)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
    }

    fun handle(ctx: Context, i: Intent) {
        when (val st = i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val ask = if (Build.VERSION.SDK_INT >= 33) i.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
                    else i.getParcelableExtra(Intent.EXTRA_INTENT)
                if (ask == null) tell("blocked") else show(ctx, ask.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            PackageInstaller.STATUS_SUCCESS -> { clear(ctx); tell("ok") }
            // Android also says «aborted» when its own check of the file failed or ran out of time: nobody cancelled
            PackageInstaller.STATUS_FAILURE_ABORTED ->
                tell(if ((i.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: "").contains("VERIFICATION")) "failed" else "cancelled")
            PackageInstaller.STATUS_FAILURE_STORAGE -> tell("storage")
            PackageInstaller.STATUS_FAILURE_CONFLICT -> tell("otherKey")
            else -> {
                val m = i.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: ""
                when {
                    m.contains("DOWNGRADE") -> tell("older")
                    m.contains("UPDATE_INCOMPATIBLE") || m.contains("signature", true) -> tell("otherKey")
                    // the file was checked already, so it is the session that was refused: the ordinary way is tried at once
                    else -> ordinary(ctx, prefs(ctx).getString("version", "") ?: "",
                        if (st == PackageInstaller.STATUS_FAILURE_BLOCKED || st == PackageInstaller.STATUS_FAILURE_INCOMPATIBLE) "blocked" else "failed")
                }
            }
        }
    }
}

/** How an installation is going (only Android's installer and this app can reach it). */
class UpdateStatusReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, i: Intent) = UpdateInstall.handle(ctx, i)
}

/** The new version is in: its APK leaves the Download folder at once, AWBAH opened or not. */
class UpdateDoneReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, i: Intent) {
        if (i.action == Intent.ACTION_MY_PACKAGE_REPLACED) UpdateInstall.clear(ctx)
    }
}
