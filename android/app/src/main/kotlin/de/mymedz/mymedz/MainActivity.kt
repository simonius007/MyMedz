package de.mymedz.mymedz

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mymedz/haptics").setMethodCallHandler { call, result ->
            when (call.method) {
                // Wellenform: abwechselnd Dauer (ms) und Stärke (0–255) je Segment.
                "waveform" -> {
                    val timings = (call.argument<List<Int>>("timings") ?: emptyList()).map { it.toLong() }.toLongArray()
                    val amps = (call.argument<List<Int>>("amplitudes") ?: emptyList()).toIntArray()
                    vibrate(timings, amps)
                    result.success(null)
                }
                "cancel" -> {
                    vibrator()?.cancel()
                    result.success(null)
                }
                "hasAmplitude" -> result.success(vibrator()?.hasAmplitudeControl() == true)
                else -> result.notImplemented()
            }
        }
    }

    private fun vibrator(): Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }

    private fun vibrate(timings: LongArray, amps: IntArray) {
        val v = vibrator() ?: return
        if (!v.hasVibrator() || timings.isEmpty()) return
        v.cancel()
        if (v.hasAmplitudeControl() && amps.size == timings.size) {
            v.vibrate(VibrationEffect.createWaveform(timings, amps.map { it.coerceIn(0, 255) }.toIntArray(), -1))
        } else {
            // Ohne Stärkeregelung: Segmente mit Stärke > 0 an, sonst aus.
            // Das Muster beginnt laut Android immer mit einer Aus-Phase.
            val pattern = mutableListOf<Long>()
            var on = false
            var acc = 0L
            for (i in timings.indices) {
                val active = amps.getOrElse(i) { 255 } > 0
                if (active == on) {
                    acc += timings[i]
                } else {
                    pattern.add(acc)
                    acc = timings[i]
                    on = active
                }
            }
            pattern.add(acc)
            v.vibrate(VibrationEffect.createWaveform(pattern.toLongArray(), -1))
        }
    }
}
