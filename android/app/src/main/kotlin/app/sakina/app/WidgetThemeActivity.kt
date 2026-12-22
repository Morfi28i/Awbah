package app.sakina.app

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.widget.CheckBox
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Picks a theme for one home-screen widget — shown when the widget is placed
 * (optional) and from the launcher's «reconfigure». OLED Obsidian is the
 * default, so backing out simply keeps it.
 */
class WidgetThemeActivity : Activity() {
    private var widgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        widgetId = intent?.extras?.getInt(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            ?: AppWidgetManager.INVALID_APPWIDGET_ID
        // backing out still keeps the widget (with the default theme)
        setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        // exported for the launcher: only accept widget ids that are really AWBAH's
        val info = AppWidgetManager.getInstance(this).getAppWidgetInfo(widgetId)
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID || info?.provider?.packageName != packageName) { finish(); return }

        val dp = resources.displayMetrics.density
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding((24 * dp).toInt(), (48 * dp).toInt(), (24 * dp).toInt(), (24 * dp).toInt())
            setBackgroundColor(Color.BLACK)
            layoutDirection = if (NativeText.rtl(this@WidgetThemeActivity)) LinearLayout.LAYOUT_DIRECTION_RTL else LinearLayout.LAYOUT_DIRECTION_LTR
        }
        root.addView(TextView(this).apply {
            text = NativeText.t(this@WidgetThemeActivity, "themeTitle", "ثيم الويدجت")
            textSize = 24f
            setTextColor(0xFFF2F5F5.toInt())
        })
        root.addView(TextView(this).apply {
            text = NativeText.t(this@WidgetThemeActivity, "themeHint", "اختار شكل الويدجت دي، وتقدر تغيّره بعدين من اللانشر أو من تخصيص الواجهة.")
            textSize = 14f
            setTextColor(0xFF9FA8AB.toInt())
            setPadding(0, (6 * dp).toInt(), 0, (18 * dp).toInt())
        })
        val all = CheckBox(this).apply {
            text = NativeText.t(this@WidgetThemeActivity, "themeAll", "طبّقه على كل ويدجتس أوبة")
            setTextColor(0xFFEDF3F3.toInt())
        }
        val themes = listOf(
            Triple(AwbahWidgets.THEME_OBSIDIAN, NativeText.t(this@WidgetThemeActivity, "themeObsidian", "أسود OLED"), intArrayOf(0xFF000000.toInt(), 0xFF161A1E.toInt())),
            Triple(AwbahWidgets.THEME_CRYSTAL, NativeText.t(this@WidgetThemeActivity, "themeCrystal", "زجاج نهاري فاتح"), intArrayOf(0xFFF8FBFB.toInt(), 0xFFDFE9E9.toInt())),
            Triple(AwbahWidgets.THEME_CLEAR, NativeText.t(this@WidgetThemeActivity, "themeClear", "شفاف على الخلفية"), intArrayOf(0x55FFFFFF, 0x22FFFFFF)),
            Triple(AwbahWidgets.THEME_SKY, NativeText.t(this@WidgetThemeActivity, "themeSky", "سماء أوبة الليلية"), intArrayOf(0xFF050816.toInt(), 0xFF2C4656.toInt())),
        )
        val current = AwbahWidgets.themeFor(this, widgetId)
        for ((t, label, colors) in themes) {
            root.addView(TextView(this).apply {
                text = if (t == current) "✓  $label" else label
                textSize = 17f
                gravity = Gravity.CENTER_VERTICAL or Gravity.START
                setTextColor(if (t == AwbahWidgets.THEME_CRYSTAL) 0xFF0E1015.toInt() else 0xFFF2F5F5.toInt())
                setPadding((18 * dp).toInt(), 0, (18 * dp).toInt(), 0)
                minHeight = (64 * dp).toInt()
                background = GradientDrawable(GradientDrawable.Orientation.TL_BR, colors).apply {
                    cornerRadius = 22 * dp
                    setStroke((1.3f * dp).toInt(), 0x99C8D6D6.toInt())
                }
                layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
                    .apply { bottomMargin = (12 * dp).toInt() }
                setOnClickListener {
                    AwbahWidgets.setTheme(this@WidgetThemeActivity, if (all.isChecked) null else widgetId, t)
                    if (all.isChecked) {
                        // clear per-widget overrides so every widget follows the default
                        val p = getSharedPreferences(AwbahWidgets.PREFS, MODE_PRIVATE)
                        p.edit().apply { p.all.keys.filter { it.startsWith("theme_") && it != "theme_default" }.forEach { remove(it) } }.apply()
                    }
                    AwbahWidgets.refreshAll(this@WidgetThemeActivity)
                    finish()
                }
            })
        }
        root.addView(all)
        setContentView(root)
    }
}
