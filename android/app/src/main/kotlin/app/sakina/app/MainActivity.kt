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
        private const val ASK_INSTALL = 7707
        private const val PICK_BACKUP = 7708
        private var wear: MethodChannel? = null
        private var adhanCh: MethodChannel? = null
        private var radioCh: MethodChannel? = null
        /** T-75: «stop», «adhanStart» or «adhanEnd» for the live radio, if Flutter is running. */
        fun radio(event: String) {
            android.os.Handler(android.os.Looper.getMainLooper()).post { try { radioCh?.invokeMethod(event, null) } catch (_: Exception) {} }
        }
        /** Something (adhan buttons, the watch) left a note in the inbox: tell Flutter if it's running. */
        fun poke() {
            android.os.Handler(android.os.Looper.getMainLooper()).post { try { wear?.invokeMethod("inbox", null) } catch (_: Exception) {} }
        }
    }

    private var pendingRoute: String? = null
    private var chimePlayer: MediaPlayer? = null

    private fun stopChime() {
        chimePlayer?.let { p ->
            try { p.stop() } catch (_: Exception) {}
            try { p.release() } catch (_: Exception) {}
        }
        chimePlayer = null
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        pendingRoute = intent?.getStringExtra(Adhan.EXTRA_ROUTE)?.takeIf { it.isNotEmpty() }
        super.onCreate(savedInstanceState)
        // Debug builds only: render widget-picker previews from the real widget drawing code
        // (adb shell am start -n <pkg>/app.sakina.app.MainActivity --ez awbah.renderPreviews true).
        val debuggable = (applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (debuggable && intent?.getBooleanExtra("awbah.renderPreviews", false) == true) renderPreviews()
    }

    private fun renderPreviews() {
        // `--es awbah.previewDp 165x100,165x210`: every widget at those cell sizes instead (3 px per dp),
        // to see how small each one can really go.
        val at = intent?.getStringExtra("awbah.previewDp")?.split(',')?.mapNotNull { one ->
            one.split('x').mapNotNull { it.trim().toIntOrNull() }.takeIf { it.size == 2 }?.let { it[0] * 3 to it[1] * 3 }
        }.orEmpty()
        if (at.isEmpty()) renderPreviews(null) else at.forEach { renderPreviews(it) }
    }

    private fun renderPreviews(all: Pair<Int, Int>?) {
        val out = File(filesDir, if (all == null) "previews" else "previews/${all.first / 3}x${all.second / 3}").apply { mkdirs() }
        val mgr = android.appwidget.AppWidgetManager.getInstance(this)
        val fake = intArrayOf(Int.MAX_VALUE - 1)
        // previews always show each widget's first face
        getSharedPreferences(AwbahWidgets.PREFS, MODE_PRIVATE).edit()
            .remove("face_hijri")
            .remove("face_line")
            .remove("face_ayah")
            .remove("face_wird")
            .remove("face_night")
            .apply()
        // T-03: every one of the 13 widgets, at the size of its picker preview, from the real drawing code.
        val jobs = listOf<Triple<String, Pair<Int, Int>, () -> Unit>>(
            Triple("five", 1080 to 290) { FivePrayersWidget.render(this, mgr, fake) },
            Triple("prayed", 1080 to 290) { PrayedWidget.render(this, mgr, fake) },
            Triple("sun", 1080 to 560) { SunPathWidget.render(this, mgr, fake) },
            Triple("today", 1200 to 1396) { TodayWidget.render(this, mgr, fake) },
            Triple("hijri", 560 to 560) { HijriWidget.render(this, mgr, fake) },
            Triple("line", 1080 to 270) { TransparentLineWidget.render(this, mgr, fake) },
            Triple("dhikr", 1080 to 500) { DhikrWidget.render(this, mgr, fake) },
            Triple("tasbih", 560 to 560) { TasbihWidget.render(this, mgr, fake) },
            Triple("wird", 1080 to 500) { WirdWidget.render(this, mgr, fake) },
            Triple("ayah", 1080 to 500) { AyahWidget.render(this, mgr, fake) },
            Triple("night", 1080 to 500) { NightTimesWidget.render(this, mgr, fake) },
            Triple("qibla", 560 to 560) { QiblaWidget.render(this, mgr, fake) },
        )
        for ((name, size, run) in jobs) {
            AwbahWidgets.previewSize = all ?: size
            var first = true
            AwbahWidgets.previewSink = { bmp ->
                if (first) {
                    first = false
                    File(out, "widget_preview_$name.png").outputStream().use { bmp.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, it) }
                }
            }
            runCatching { run() }.onFailure { android.util.Log.w("AWBAH", "preview $name", it) }
        }
        // "next" overlays a live Chronometer over the Canvas card: inflate RemoteViews and draw the whole view.
        fun remoteShot(name: String, w: Int, h: Int, run: () -> Unit) {
            AwbahWidgets.previewSize = w to h
            AwbahWidgets.previewSink = null
            AwbahWidgets.previewRemote = { rv ->
                val view = rv.apply(this, android.widget.FrameLayout(this))
                view.measure(android.view.View.MeasureSpec.makeMeasureSpec(w, android.view.View.MeasureSpec.EXACTLY), android.view.View.MeasureSpec.makeMeasureSpec(h, android.view.View.MeasureSpec.EXACTLY))
                view.layout(0, 0, w, h)
                val bmp = android.graphics.Bitmap.createBitmap(w, h, android.graphics.Bitmap.Config.ARGB_8888)
                view.draw(android.graphics.Canvas(bmp))
                File(out, "widget_preview_$name.png").outputStream().use { bmp.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, it) }
            }
            runCatching { run() }.onFailure { android.util.Log.w("AWBAH", "preview $name", it) }
        }
        remoteShot("next", all?.first ?: 900, all?.second ?: 560) { SakinaWidget.render(this, mgr, fake) }
        // the smallest «اليوم» carries a live countdown too
        if (all != null) remoteShot("today", all.first, all.second) { TodayWidget.render(this, mgr, fake) }
        AwbahWidgets.previewRemote = null
        AwbahWidgets.previewSize = null
        AwbahWidgets.previewSink = null
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra(Adhan.EXTRA_ROUTE)?.takeIf { it.isNotEmpty() }?.let { adhanCh?.invokeMethod("route", it) }
    }

    /**
     * T-110: back on the first page leaves AWBAH in the background. Android itself only does
     * that when it was opened from its icon; opened from a widget or a notification it closed
     * the app, and the next opening began again from the intro.
     */
    override fun popSystemNavigator(): Boolean = moveTaskToBack(true)

    override fun setFrameworkHandlesBack(frameworkHandlesBack: Boolean) = super.setFrameworkHandlesBack(true)

    // T-112: the update's installer window opens only while AWBAH is on screen
    override fun onStart() { super.onStart(); UpdateInstall.shown(this) }

    override fun onStop() { UpdateInstall.hidden(this); super.onStop() }

    override fun onDestroy() {
        RadioService.stop(this) // its player lives in this activity's engine
        stopChime()
        wear = null
        adhanCh = null
        radioCh = null
        super.onDestroy()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        // With a keyboard Android draws a bright frame round the whole page: Flutter shows its own focus.
        if (android.os.Build.VERSION.SDK_INT >= 26) {
            findViewById<android.view.View>(FLUTTER_VIEW_ID)?.defaultFocusHighlightEnabled = false
        }
    }

    /** T-79: Mushaf, Tasmee, Adhkar and Qibla behind a long press on the icon, in the app's language. */
    private fun setShortcuts(call: io.flutter.plugin.common.MethodCall) {
        val icons = listOf(
            "mushaf" to R.drawable.ic_shortcut_mushaf,
            "tasmee" to R.drawable.ic_shortcut_tasmee,
            "adhkar" to R.drawable.ic_shortcut_adhkar,
            "tab:3" to R.drawable.ic_shortcut_qibla,
        )
        val list = icons.mapNotNull { (route, icon) ->
            val label = call.argument<String>(route)?.takeIf { it.isNotBlank() } ?: return@mapNotNull null
            android.content.pm.ShortcutInfo.Builder(this, route)
                .setShortLabel(label)
                .setIcon(android.graphics.drawable.Icon.createWithResource(this, icon))
                .setIntent(
                    Intent(this, MainActivity::class.java).setAction(Intent.ACTION_VIEW)
                        .putExtra(Adhan.EXTRA_ROUTE, route)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                )
                .build()
        }
        getSystemService(android.content.pm.ShortcutManager::class.java)?.dynamicShortcuts = list
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        wear = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "awbah/wear").also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "sync" -> { WearSync.send(this, call.argument<String>("json") ?: "{}"); result.success(true) }
                    // on the main thread, like the widgets' own receivers: nothing can land in between
                    "takeInbox" -> {
                        val sp = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                        val raw = sp.getString("flutter.sakina.inbox.native", null)
                        if (raw != null) sp.edit().remove("flutter.sakina.inbox.native").apply()
                        result.success(raw)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        radioCh = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "awbah/radio").also { ch ->
            ch.setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "start" -> {
                            RadioService.start(this, call.argument<String>("name") ?: "", call.argument<String>("sub") ?: "", call.argument<String>("stop") ?: "إيقاف", call.argument<String>("channel") ?: "راديو القرآن")
                            result.success(true)
                        }
                        "stop" -> { RadioService.stop(this); result.success(true) }
                        // why did the sound stop? 0 = the network, 1 = another app is playing, 2 = a call
                        "busy" -> {
                            val am = getSystemService(AUDIO_SERVICE) as android.media.AudioManager
                            result.success(if (am.mode != android.media.AudioManager.MODE_NORMAL) 2 else if (am.isMusicActive) 1 else 0)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("ERR", e.message, null)
                }
            }
        }
        adhanCh = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "awbah/adhan").also { ch ->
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
                        // background update check (UpdateWatch.kt): settings in, last notified version out
                        "updateWatch" -> result.success(UpdateWatch.configure(this, call.argument<String>("json") ?: "{}"))
                        "shortcuts" -> { setShortcuts(call); result.success(true) }
                        // T-11: floating dhikr pill (opt-in, see SideDhikr.kt)
                        "sideDhikr" -> { SideDhikr.configure(this, call.argument<String>("json") ?: "{}"); result.success(true) }
                        "salawat" -> { Salawat.configure(this, call.argument<String>("json") ?: "{}"); result.success(true) }
                        "sideDhikrPreview" -> { SideDhikr.show(this, force = true); result.success(null) }
                        "overlayGranted" -> result.success(SideDhikr.canDraw(this))
                        // T-24: real motor pulses (clamped in Buzz)
                        "buzz" -> result.success(Buzz.play(this, call.argument<List<Int>>("t"), call.argument<List<Int>>("a")))
                        "overlayAccess" -> {
                            startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                            result.success(true)
                        }
                        "dndGranted" -> result.success(getSystemService(android.app.NotificationManager::class.java).isNotificationPolicyAccessGranted)
                        "dndAccess" -> {
                            startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                            result.success(true)
                        }
                        // T-67: Khushoo for the whole phone
                        "khushooOn" -> result.success(
                            Khushoo.enter(
                                this,
                                call.argument<Int>("ringer") ?: 0,
                                call.argument<Boolean>("dnd") ?: false,
                                call.argument<Boolean>("calls") ?: true,
                                call.argument<Boolean>("hold") ?: true,
                                (call.argument<Number>("endAt") ?: 0).toLong(),
                                call.argument<String>("label") ?: "Khushoo",
                            ),
                        )
                        "khushooOff" -> { Khushoo.exit(this); result.success(true) }
                        "keepScreen" -> {
                            val on = call.argument<Boolean>("on") ?: false
                            if (on) {
                                window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            } else {
                                window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            }
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("ERR", e.message, null)
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "awbah/files").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    // T-77: updates (UpdateInstall.kt). May AWBAH install apps? Asked before the download, not after it.
                    "canInstall" -> result.success(mayInstall())
                    "askInstall" -> {
                        if (mayInstall()) result.success(true) else {
                            askInstall?.success(false)
                            askInstall = result
                            @Suppress("DEPRECATION")
                            startActivityForResult(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")), ASK_INSTALL)
                        }
                    }
                    "savedUpdate" -> result.success(UpdateInstall.saved(this, call.argument<String>("version") ?: ""))
                    // checks a finished download and moves it to the Download folder: «ok» or the reason it can't be used
                    "keepUpdate" -> {
                        val apk = ownedFile(call.argument<String>("path"))
                        val version = (call.argument<String>("version") ?: "").replace(Regex("[^0-9A-Za-z._-]"), "")
                        val sha = call.argument<String>("sha256")
                        if (apk == null || !apk.isFile) result.success("missing") else inBackground(result) {
                            val why = UpdateInstall.check(this, apk, sha)
                            if (why == "ok") UpdateInstall.publish(this, apk, "AWBAH-$version.apk", call.argument<String>("version") ?: "", sha)
                            else apk.delete()
                            why
                        }
                    }
                    "installUpdate" -> {
                        val version = call.argument<String>("version") ?: ""
                        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "awbah/files")
                        UpdateInstall.onStatus = { st -> try { ch.invokeMethod("updateStatus", st) } catch (_: Exception) {} }
                        inBackground(result) { UpdateInstall.install(applicationContext, version); true }
                    }
                    // T-103: the weekly backup file (AutoBackup.kt); null when no folder was picked
                    "pickBackupFolder" -> {
                        pickBackup?.success(null)
                        pickBackup = null
                        backupOld = call.argument<String>("old") ?: ""
                        @Suppress("DEPRECATION")
                        startActivityForResult(AutoBackup.picker(), PICK_BACKUP)
                        pickBackup = result
                    }
                    "writeBackup" -> {
                        val src = ownedFile(call.argument<String>("path"))
                        val uri = call.argument<String>("uri") ?: ""
                        val name = call.argument<String>("name") ?: ""
                        val keep = call.argument<Int>("keep") ?: 4
                        val same = call.argument<Boolean>("unchanged") == true
                        if (src == null || !src.isFile) result.success("failed")
                        else inBackground(result) { AutoBackup.write(applicationContext, uri, src, name, keep, same) }
                    }
                    // T-112: the download goes on, and is seen, after the user leaves AWBAH (UpdateService.kt)
                    "updateNote" -> {
                        val a = { k: String -> call.argument<String>(k) ?: "" }
                        when (val pct = call.argument<Int>("pct")) {
                            null -> if (a("title").isEmpty()) UpdateService.stop()
                                else UpdateService.start(applicationContext, a("title"), a("ready"), a("tap"), a("channel"))
                            else -> UpdateService.progress(pct)
                        }
                        result.success(true)
                    }
                    "openUpdateFile" -> result.success(UpdateInstall.openFile(this, call.argument<String>("version") ?: ""))
                    // content:// URI for a sound file in app storage, readable by the system's notification player
                    "soundUri" -> {
                        val f = ownedFile(call.argument<String>("path"))
                        if (f == null || !f.isFile) {
                            result.error("INVALID_PATH", "Sound file is outside app storage.", null)
                            return@setMethodCallHandler
                        }
                        val uri = FileProvider.getUriForFile(this, "$packageName.sounds", f)
                        for (pkg in listOf("com.android.systemui", "android", "com.samsung.android.app.aodservice")) {
                            grantUriPermission(pkg, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        result.success(uri.toString())
                    }
                    // copy a bundled raw sound to a cache file so the in-app player can preview it
                    "rawFile" -> {
                        val name = call.argument<String>("name") ?: ""
                        // T-07: a raw resource name is [a-z0-9_] only, so it can never walk out of cacheDir.
                        val id = if (RAW_NAME.matches(name)) resources.getIdentifier(name, "raw", packageName) else 0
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
                            stopChime()
                            val mp = MediaPlayer()
                            chimePlayer = mp
                            mp.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                            resources.openRawResourceFd(id).use { fd -> mp.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length) }
                            mp.setVolume(0.65f, 0.65f)
                            mp.setOnCompletionListener {
                                if (chimePlayer === it) chimePlayer = null
                                try { it.release() } catch (_: Exception) {}
                            }
                            mp.setOnErrorListener { player, _, _ ->
                                if (chimePlayer === player) chimePlayer = null
                                try { player.release() } catch (_: Exception) {}
                                true
                            }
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
                        AwbahWidgets.setTheme(this, null, t)
                        val p = getSharedPreferences(AwbahWidgets.PREFS, MODE_PRIVATE)
                        p.edit().apply { p.all.keys.filter { it.startsWith("theme_") && it != "theme_default" }.forEach { remove(it) } }.apply()
                        AwbahWidgets.refreshAll(this)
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

    // ── T-07 hardening ──────────────────────────────────────────────────────
    /** The file only if its canonical path sits inside this app's own files/ or cache/ (blocks `../` traversal and symlinks out). */
    private fun ownedFile(path: String?): File? {
        if (path.isNullOrBlank()) return null
        return try {
            val f = File(path).canonicalFile
            val roots = listOf(filesDir, cacheDir).map { it.canonicalPath + File.separator }
            if (roots.any { f.path.startsWith(it) }) f else null
        } catch (_: Exception) { null }
    }

    // ── T-77 updates ────────────────────────────────────────────────────────
    private var askInstall: MethodChannel.Result? = null
    private var pickBackup: MethodChannel.Result? = null
    private var backupOld = ""

    private fun mayInstall() =
        android.os.Build.VERSION.SDK_INT < android.os.Build.VERSION_CODES.O || packageManager.canRequestPackageInstalls()

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == ASK_INSTALL) {
            askInstall?.success(mayInstall())
            askInstall = null
            return
        }
        if (requestCode == PICK_BACKUP) {
            val answer = pickBackup
            pickBackup = null
            val tree = if (resultCode == RESULT_OK) data?.data else null
            answer?.success(tree?.let { runCatching { AutoBackup.take(this, it, backupOld) }.getOrNull() })
            return
        }
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    /** Runs [work] off the main thread and answers Flutter on it. */
    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        Thread {
            val r = runCatching(work)
            runOnUiThread {
                r.fold({ result.success(it) }, { result.error("ERR", it.message, null) })
            }
        }.start()
    }

    private val RAW_NAME = Regex("^[a-z0-9_]{1,64}$")

}
