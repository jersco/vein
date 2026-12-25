package blood

import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator

class HapticsPlugin : Plugin(), HapticsCalls {
    private val motor by lazy { activity.getSystemService(Vibrator::class.java) }
    /** As a touch, so that the person's own setting for touch feedback says whether it is felt. */
    private fun feel(effect: VibrationEffect) {
        if (Build.VERSION.SDK_INT >= 33) motor.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH))
        // Before Android 13 a sound's use says it: this one counts as touch feedback.
        else @Suppress("DEPRECATION") motor.vibrate(effect, AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
    }
    private fun play(effect: Int) = feel(VibrationEffect.createPredefined(effect))
    /** Clean taps of any strength, where the phone's motor can do them. */
    private fun taps(vararg parts: Triple<Int, Float, Int>): Boolean {
        if (Build.VERSION.SDK_INT < 30 || !motor.areAllPrimitivesSupported(*parts.map { it.first }.toIntArray())) return false
        val all = VibrationEffect.startComposition()
        for ((kind, strength, wait) in parts) all.addPrimitive(kind, strength, wait)
        feel(all.compose())
        return true
    }
    override suspend fun tap(weight: HapticsWeight) {
        val (strength, plain) = when (weight) {
            HapticsWeight.Light -> 0.45f to VibrationEffect.EFFECT_TICK
            HapticsWeight.Medium -> 0.7f to VibrationEffect.EFFECT_CLICK
            HapticsWeight.Heavy -> 1f to VibrationEffect.EFFECT_HEAVY_CLICK
            HapticsWeight.Soft -> 0.35f to VibrationEffect.EFFECT_TICK
            HapticsWeight.Rigid -> 0.9f to VibrationEffect.EFFECT_CLICK
        }
        if (Build.VERSION.SDK_INT < 30 || !taps(Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, strength, 0))) play(plain)
    }
    override suspend fun here() = HapticsEvent.Here(if (motor.hasVibrator()) NativeHere.Yes else NativeHere.NoneHere)
    override suspend fun tick() {
        if (Build.VERSION.SDK_INT < 30 || !taps(Triple(VibrationEffect.Composition.PRIMITIVE_TICK, 0.6f, 0))) play(VibrationEffect.EFFECT_TICK)
    }
    override suspend fun outcome(how: HapticsOutcome) {
        feel(when (how) {
            HapticsOutcome.Success -> VibrationEffect.createWaveform(longArrayOf(0, 18, 110, 26), intArrayOf(0, 120, 0, 220), -1)
            HapticsOutcome.Warning -> VibrationEffect.createWaveform(longArrayOf(0, 26, 150, 18), intArrayOf(0, 220, 0, 120), -1)
            HapticsOutcome.Error -> VibrationEffect.createWaveform(longArrayOf(0, 18, 70, 18, 70, 30), intArrayOf(0, 160, 0, 160, 0, 240), -1)
        })
    }
}
