package app.sakina.app

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * T-24: drives the phone's vibration motor directly, with real duration and amplitude,
 * instead of Flutter's HapticFeedback (which many phones drop, or mute when the system
 * "touch feedback" switch is off). Inputs are clamped, so the channel cannot be used
 * to run the motor for long: at most 8 segments and 400 ms in total.
 */
object Buzz {
    private const val MAX_TOTAL_MS = 400L
    private const val MAX_SEGMENTS = 8

    private fun vibrator(ctx: Context): Vibrator? =
        if (Build.VERSION.SDK_INT >= 31) ctx.getSystemService(VibratorManager::class.java)?.defaultVibrator
        else @Suppress("DEPRECATION") ctx.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator

    /** [timings] alternate off/on in ms (first is a delay); [amps] 0..255 per segment. */
    fun play(ctx: Context, timings: List<Int>?, amps: List<Int>?): Boolean {
        val v = vibrator(ctx) ?: return false
        if (!v.hasVibrator()) return false
        val t = (timings ?: return false).take(MAX_SEGMENTS).map { it.coerceIn(0, 200).toLong() }
        if (t.isEmpty() || t.sum() == 0L) return false
        var budget = MAX_TOTAL_MS
        val clipped = t.map { val x = minOf(it, budget); budget -= x; x }.toLongArray()
        val a = (amps ?: emptyList()).take(clipped.size).map { it.coerceIn(0, 255) }
            .let { it + List(clipped.size - it.size) { 0 } }.toIntArray()
        return try {
            val effect = if (v.hasAmplitudeControl()) VibrationEffect.createWaveform(clipped, a, -1)
            else VibrationEffect.createWaveform(clipped, -1)
            // Media usage: still felt with the system's touch-feedback switch off; the app's
            // own «Haptics» switch (checked in Dart) stays the master control.
            if (Build.VERSION.SDK_INT >= 33) v.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA))
            else @Suppress("DEPRECATION") v.vibrate(effect, AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build())
            true
        } catch (_: Exception) { false }
    }
}
