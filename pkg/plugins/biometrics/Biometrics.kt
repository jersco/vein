package blood

import android.app.KeyguardManager
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

class BiometricsPlugin : Plugin(), BiometricsCalls {
    override suspend fun confirm(prompt: BiometricsPrompt): BiometricsEvent = suspendCoroutine { c ->
        val make = BiometricPrompt.Builder(activity).setTitle(native.view.config.optString("name")).setDescription(prompt.reason)
        // The button that gives up is told to its own listener, and only there.
        var answered = false
        if (!prompt.passcode) {
            if (Build.VERSION.SDK_INT >= 30) make.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_WEAK)
            make.setNegativeButton(prompt.cancel.ifEmpty { activity.getString(android.R.string.cancel) }, activity.mainExecutor) { _, _ ->
                if (!answered) { answered = true; c.resumeWithException(Failure("cancelled", "Cancelled.")) }
            }
        }
        // A finger, a face, or the code of the phone, which brings a button of its own.
        else if (Build.VERSION.SDK_INT >= 30) make.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_WEAK or BiometricManager.Authenticators.DEVICE_CREDENTIAL)
        else @Suppress("DEPRECATION") make.setDeviceCredentialAllowed(true)
        make.build().authenticate(CancellationSignal(), activity.mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult) {
                if (!answered) { answered = true; c.resume(BiometricsEvent.Passed) }
            }
            override fun onAuthenticationError(code: Int, words: CharSequence) {
                if (answered) return
                answered = true
                c.resumeWithException(Failure(when (code) {
                    BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED, BiometricPrompt.BIOMETRIC_ERROR_CANCELED -> "cancelled"
                    BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT, BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT, BiometricPrompt.BIOMETRIC_ERROR_TIMEOUT -> "denied"
                    else -> "unavailable"
                }, words.toString()))
            }
        })
    }
    // A finger or a face needs a screen lock, and the lock alone will do.
    override suspend fun here() = BiometricsEvent.Here(if (activity.getSystemService(KeyguardManager::class.java).isDeviceSecure) NativeHere.Yes else NativeHere.TurnedOff)
    override suspend fun kind(): BiometricsEvent {
        val has = { x: String -> activity.packageManager.hasSystemFeature(x) }; val manager = activity.getSystemService(BiometricManager::class.java)
        @Suppress("DEPRECATION")
        val works = (if (Build.VERSION.SDK_INT >= 30) manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK) else manager.canAuthenticate()) == BiometricManager.BIOMETRIC_SUCCESS
        return BiometricsEvent.Kind(if (!works) "" else if (has(PackageManager.FEATURE_FINGERPRINT)) "Fingerprint" else if (Build.VERSION.SDK_INT >= 29 && has(PackageManager.FEATURE_FACE)) "Face" else "Biometrics")
    }
}
