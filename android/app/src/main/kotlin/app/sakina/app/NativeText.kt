package app.sakina.app

import android.content.Context
import org.json.JSONObject

/**
 * T-50 (phase 2): the app-language words for what Android draws by itself, published by Dart
 * (`lib/data/native_text.dart`) into FlutterSharedPreferences. Every lookup falls back to the
 * Arabic the caller passes, so nothing breaks before the app has run once in a new language.
 */
object NativeText {
    private const val KEY = "flutter.awbah.native.text"

    private fun read(ctx: Context): JSONObject? = try {
        ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString(KEY, null)?.let { JSONObject(it) }
    } catch (_: Exception) { null }

    /** The translated text for [key], or [ar] (AWBAH's default language). */
    fun t(ctx: Context, key: String, ar: String): String =
        read(ctx)?.optJSONObject("s")?.optString(key, "")?.takeIf { it.isNotBlank() }?.take(200) ?: ar

    /** Right-to-left unless the app language is a left-to-right one. */
    fun rtl(ctx: Context): Boolean = read(ctx)?.optBoolean("rtl", true) ?: true

    /** The widget words (`w` in the published JSON), read once per widget render. */
    fun words(ctx: Context): JSONObject? = read(ctx)?.optJSONObject("w")

    fun lang(ctx: Context): String = read(ctx)?.optString("lang", "ar")?.takeIf { it.isNotBlank() } ?: "ar"
}
