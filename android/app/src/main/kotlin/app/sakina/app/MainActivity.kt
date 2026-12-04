package app.sakina.app

import android.content.ComponentName
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private var wear: MethodChannel? = null
        private var adhanCh: MethodChannel? = null
        /** Something (adhan buttons, the watch) left a note in the inbox: tell Flutter if it's running. */
        fun poke() {
            android.os.Handler(android.os.Looper.getMainLooper()).post { try { wear?.invokeMethod("inbox", null) } catch (_: Exception) {} }
        }
    }

    private var pendingRoute: String? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        pendingRoute = intent?.getStringExtra(Adhan.EXTRA_ROUTE)?.takeIf { it.isNotEmpty() }
        super.onCreate(savedInstanceState)
        // Debug builds only: render widget-picker previews from the real widget drawing code
        // (adb shell am start -n <pkg>/app.sakina.app.MainActivity --ez awbah.renderPreviews true).
        val debuggable = (applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (debuggable && intent?.getBooleanExtra("awbah.renderPreviews", false) == true) renderPreviews()
    }

    private fun renderPreviews() {
        val out = File(filesDir, "previews").apply { mkdirs() }
        val mgr = android.appwidget.AppWidgetManager.getInstance(this)
        val jobs = listOf<Triple<String, Pair<Int, Int>, () -> Unit>>(
            Triple("ayah", 1080 to 500) { AyahWidget.render(this, mgr, intArrayOf(Int.MAX_VALUE - 1)) },
            Triple("night", 1080 to 500) { NightTimesWidget.render(this, mgr, intArrayOf(Int.MAX_VALUE - 2)) },
            Triple("qibla", 560 to 560) { QiblaWidget.render(this, mgr, intArrayOf(Int.MAX_VALUE - 3)) },
        )
        for ((name, size, run) in jobs) {
            SakinaWidgets.previewSize = size
            SakinaWidgets.previewSink = { bmp ->
                File(out, "widget_preview_$name.png").outputStream().use { bmp.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, it) }
            }
            runCatching { run() }
        }
        SakinaWidgets.previewSize = null
        SakinaWidgets.previewSink = null
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra(Adhan.EXTRA_ROUTE)?.takeIf { it.isNotEmpty() }?.let { adhanCh?.invokeMethod("route", it) }
    }

    override fun onDestroy() {
        wear = null
        adhanCh = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        wear = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sakina/wear").also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "sync" -> { WearSync.send(this, call.argument<String>("json") ?: "{}"); result.success(true) }
                    else -> result.notImplemented()
                }
            }
        }
        adhanCh = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sakina/adhan").also { ch ->
            ch.setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "schedule" -> { Adhan.schedule(this, call.argument<String>("json") ?: "{}"); result.success(true) }
                        "stop" -> {
                            stopService(Intent(this, AdhanService::class.java))
                            getSystemService(android.app.NotificationManager::class.java).cancel(AdhanService.NOTE_ID)
                            result.success(true)
                        }
                        "playing" -> result.success(AdhanService.playing)
                        "preview" -> {
                            startForegroundService(Intent(this, AdhanService::class.java).setAction("preview").putExtra("item", call.argument<String>("json") ?: "{}"))
                            result.success(true)
                        }
                        // fire a real adhan now (the "try it" buttons)
                        "fireNow" -> {
                            startForegroundService(Intent(this, AdhanService::class.java).setAction(Adhan.ACTION_FIRE).putExtra("item", call.argument<String>("json") ?: "{}"))
                            result.success(true)
                        }
                        "launchRoute" -> { result.success(pendingRoute); pendingRoute = null }
                        "dndGranted" -> result.success(getSystemService(android.app.NotificationManager::class.java).isNotificationPolicyAccessGranted)
                        "dndAccess" -> {
                            startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("ERR", e.message, null)
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sakina/files").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    // Install an APK downloaded inside Awbah. Android still asks the user to confirm installation.
                    "installApk" -> {
                        val apk = File(call.argument<String>("path") ?: "")
                        if (!apk.isFile || !apk.name.endsWith(".apk", ignoreCase = true)) {
                            result.error("INVALID_APK", "Downloaded update APK was not found.", null)
                        } else if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O &&
                            !packageManager.canRequestPackageInstalls()) {
                            startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                            result.success(false)
                        } else {
                            val uri = FileProvider.getUriForFile(this, "$packageName.sounds", apk)
                            val install = Intent(Intent.ACTION_VIEW)
                                .setDataAndType(uri, "application/vnd.android.package-archive")
                                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(install)
                            result.success(true)
                        }
                    }
                    // content:// URI for a sound file in app storage, readable by the system's notification player
                    "soundUri" -> {
                        val f = File(call.argument<String>("path")!!)
                        val uri = FileProvider.getUriForFile(this, "$packageName.sounds", f)
                        for (pkg in listOf("com.android.systemui", "android", "com.samsung.android.app.aodservice")) {
                            grantUriPermission(pkg, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        result.success(uri.toString())
                    }
                    // copy a bundled raw sound to a cache file so the in-app player can preview it
                    "rawFile" -> {
                        val name = call.argument<String>("name")!!
                        val id = resources.getIdentifier(name, "raw", packageName)
                        if (id == 0) {
                            result.success(null)
                        } else {
                            val out = File(cacheDir, "$name.mp3")
                            if (!out.exists()) resources.openRawResource(id).use { i -> out.outputStream().use { o -> i.copyTo(o) } }
                            result.success(out.absolutePath)
                        }
                    }
                    // App-open Basmala. Report why it did not play so Flutter can use its cached fallback.
                    "chime" -> {
                        val am = getSystemService(AUDIO_SERVICE) as AudioManager
                        if (am.ringerMode != AudioManager.RINGER_MODE_NORMAL) {
                            result.success("silent")
                            return@setMethodCallHandler
                        }
                        val id = resources.getIdentifier("intro_basmala", "raw", packageName)
                        if (id == 0) {
                            result.success("missing")
                        } else {
                            val mp = MediaPlayer()
                            mp.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
                            resources.openRawResourceFd(id).use { fd -> mp.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length) }
                            mp.setVolume(0.55f, 0.55f)
                            mp.setOnCompletionListener { it.release() }
                            mp.setOnErrorListener { player, _, _ -> player.release(); true }
                            mp.prepare(); mp.start()
                            result.success("played")
                        }
                    }
                    "widget" -> {
                        SakinaWidget.save(this, call.argument<String>("data") ?: "[]")
                        result.success(true)
                    }
                    // theme for every AWBAH widget (clears per-widget overrides)
                    "widgetTheme" -> {
                        val t = (call.argument<Int>("t") ?: 0).coerceIn(0, 3)
                        SakinaWidgets.setTheme(this, null, t)
                        val p = getSharedPreferences(SakinaWidgets.PREFS, MODE_PRIVATE)
                        p.edit().apply { p.all.keys.filter { it.startsWith("theme_") && it != "theme_default" }.forEach { remove(it) } }.apply()
                        SakinaWidgets.refreshAll(this)
                        result.success(true)
                    }
                    // vendor auto-start screens (Xiaomi, Oppo, Vivo, Huawei); falls back to app settings
                    "autostart" -> {
                        val targets = listOf(
                            ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
                            ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"),
                            ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"),
                            ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"),
                        )
                        var opened = false
                        for (c in targets) {
                            try {
                                startActivity(Intent().setComponent(c).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); opened = true; break
                            } catch (_: Exception) {}
                        }
                        if (!opened) startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(opened)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("ERR", e.message, null)
            }
        }
    }
}
