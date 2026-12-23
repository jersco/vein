package blood

import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator

class HapticsModule : Module() {
    private val motor by lazy { activity.getSystemService(Vibrator::class.java) }
    private fun play(effect: Int) = motor.vibrate(VibrationEffect.createPredefined(effect))
    /** Clean taps of any strength, where the phone's motor can do them. */
    private fun taps(vararg parts: Triple<Int, Float, Int>): Boolean {
        if (Build.VERSION.SDK_INT < 30 || !motor.areAllPrimitivesSupported(*parts.map { it.first }.toIntArray())) return false
        val all = VibrationEffect.startComposition()
        for ((kind, strength, wait) in parts) all.addPrimitive(kind, strength, wait)
        motor.vibrate(all.compose())
        return true
    }
    override fun setup() {
        // Light, medium, heavy, soft, rigid.
        on("tap") { call ->
            val style = call.args.int(); val strength = floatArrayOf(0.45f, 0.7f, 1f, 0.35f, 0.9f).getOrElse(style) { 0.7f }
            if (Build.VERSION.SDK_INT < 30 || !taps(Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, strength, 0)))
                play(when (style) { 0, 3 -> VibrationEffect.EFFECT_TICK; 2 -> VibrationEffect.EFFECT_HEAVY_CLICK; else -> VibrationEffect.EFFECT_CLICK })
        }
        on("tick") { if (Build.VERSION.SDK_INT < 30 || !taps(Triple(VibrationEffect.Composition.PRIMITIVE_TICK, 0.6f, 0))) play(VibrationEffect.EFFECT_TICK) }
        // Success, warning, error.
        on("outcome") { call ->
            motor.vibrate(when (call.args.int()) {
                0 -> VibrationEffect.createWaveform(longArrayOf(0, 18, 110, 26), intArrayOf(0, 120, 0, 220), -1)
                1 -> VibrationEffect.createWaveform(longArrayOf(0, 26, 150, 18), intArrayOf(0, 220, 0, 120), -1)
                else -> VibrationEffect.createWaveform(longArrayOf(0, 18, 70, 18, 70, 30), intArrayOf(0, 160, 0, 160, 0, 240), -1)
            })
        }
    }
}
