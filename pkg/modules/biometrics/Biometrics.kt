package blood

import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal

class BiometricsModule : Module() {
    override fun setup() {
        on("ask") { call ->
            val make = BiometricPrompt.Builder(activity).setTitle(native.view.config.optString("name")).setDescription(call.args.text())
            // A finger, a face, or the code of the phone.
            if (Build.VERSION.SDK_INT >= 30) make.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_WEAK or BiometricManager.Authenticators.DEVICE_CREDENTIAL)
            else @Suppress("DEPRECATION") make.setDeviceCredentialAllowed(true)
            make.build().authenticate(CancellationSignal(), activity.mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult) = call.reply("passed")
                override fun onAuthenticationError(code: Int, words: CharSequence) = call.fail(when (code) {
                    BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED, BiometricPrompt.BIOMETRIC_ERROR_CANCELED -> "cancelled"
                    BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT, BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT, BiometricPrompt.BIOMETRIC_ERROR_TIMEOUT -> "denied"
                    else -> "unavailable"
                }, words.toString())
            })
        }
        on("kind") { call ->
            val has = { x: String -> activity.packageManager.hasSystemFeature(x) }; val manager = activity.getSystemService(BiometricManager::class.java)
            @Suppress("DEPRECATION")
            val works = (if (Build.VERSION.SDK_INT >= 30) manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK) else manager.canAuthenticate()) == BiometricManager.BIOMETRIC_SUCCESS
            call.reply("kind") { text(if (!works) "" else if (has(PackageManager.FEATURE_FINGERPRINT)) "Fingerprint" else if (Build.VERSION.SDK_INT >= 29 && has(PackageManager.FEATURE_FACE)) "Face" else "Biometrics") }
        }
    }
}
