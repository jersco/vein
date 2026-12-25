package blood

import android.Manifest
import android.content.Context
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.PublicKey
import java.security.spec.MGF1ParameterSpec
import java.security.spec.X509EncodedKeySpec
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.OAEPParameterSpec
import javax.crypto.spec.PSource
import javax.crypto.spec.SecretKeySpec
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/** Secrets are kept in the app's own folder, locked with a key that never leaves the phone's safe hardware. */
class SecurePlugin : Plugin(), SecureCalls {
    private val kept by lazy { context.getSharedPreferences("blood.secure", Context.MODE_PRIVATE) }
    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey("blood.secure", null) as? SecretKey)?.let { return it }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").apply {
            init(KeyGenParameterSpec.Builder("blood.secure", KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT).setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).setKeySize(256).build())
        }.generateKey()
    }
    override suspend fun put(key: String, value: String): SecureEvent {
        val lock = Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.ENCRYPT_MODE, key()); updateAAD(key.toByteArray()) }
        val sealed = lock.doFinal(value.toByteArray())
        if (!kept.edit().putString(key, Base64.encodeToString(byteArrayOf(lock.iv.size.toByte()) + lock.iv + sealed, Base64.NO_WRAP)).commit()) throw Failure("failed", "The secret could not be written.")
        locked.edit().remove(key).apply()
        return SecureEvent.Kept(key)
    }
    override suspend fun get(key: String): SecureEvent {
        val value = kept.getString(key, null)?.let {
            val b = Base64.decode(it, 0); val n = b[0].toInt()
            try { Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, b, 1, n)); updateAAD(key.toByteArray()) }.doFinal(b, 1 + n, b.size - 1 - n) }
            // The key is gone, after a restore on another phone for one. So is the secret.
            catch (_: java.security.GeneralSecurityException) { null }
        }
        if (value == null && locked.contains(key)) throw Failure("failed", "\"$key\" is locked: read it with secure.get_locked.")
        return SecureEvent.Value(key, value?.let { String(it) })
    }
    override suspend fun seed() = SecureEvent.Seed(SecureDice(ByteArray(32).also(java.security.SecureRandom()::nextBytes)))
    override suspend fun remove(key: String) { kept.edit().remove(key).apply(); locked.edit().remove(key).apply() }

    // Behind a face or a finger. Each value has a key of its own, sealed to a pair whose private half only opens after a
    // face or a finger: so keeping a value asks nothing, and reading it does.
    private val locked by lazy { context.getSharedPreferences("blood.locked", Context.MODE_PRIVATE) }
    private val keys get() = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
    private val sealing = OAEPParameterSpec("SHA-256", "MGF1", MGF1ParameterSpec.SHA1, PSource.PSpecified.DEFAULT)
    private fun wrap() = Cipher.getInstance("RSA/ECB/OAEPWithSHA-256AndMGF1Padding")

    override suspend fun putLocked(key: String, value: String): SecureEvent {
        canLock()
        val once = KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()
        val lock = Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.ENCRYPT_MODE, once); updateAAD(key.toByteArray()) }
        val sealed = lock.doFinal(value.toByteArray())
        val wrapped = wrap().apply { init(Cipher.ENCRYPT_MODE, publicHalf(), sealing) }.doFinal(once.encoded)
        // The wrapped key, which is 256 bytes, 12 of iv, then the value.
        if (!locked.edit().putString(key, Base64.encodeToString(wrapped + lock.iv + sealed, Base64.NO_WRAP)).commit()) throw Failure("failed", "The secret could not be written.")
        kept.edit().remove(key).apply()
        return SecureEvent.Kept(key)
    }
    override suspend fun getLocked(key: String, reason: String): SecureEvent {
        val said = locked.getString(key, null)
        if (said == null) {
            if (kept.contains(key)) throw Failure("failed", "\"$key\" is not locked: read it with secure.get.")
            return SecureEvent.Value(key, null)
        }
        // A face or a finger was added since, or the screen lock was removed: what was locked is gone for good.
        val opener = opener()
        if (opener == null) { locked.edit().remove(key).apply(); return SecureEvent.Value(key, null) }
        canLock()
        val open = asked(reason, opener)
        val all = Base64.decode(said, 0)
        val once = SecretKeySpec(open.doFinal(all, 0, 256), "AES")
        val lock = Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.DECRYPT_MODE, once, GCMParameterSpec(128, all, 256, 12)); updateAAD(key.toByteArray()) }
        return SecureEvent.Value(key, String(lock.doFinal(all, 268, all.size - 268)))
    }
    private fun canLock() {
        if (!has(Manifest.permission.USE_BIOMETRIC)) throw Failure("unavailable", "A locked secret needs `biometrics` in package.blood.")
        val manager = context.getSystemService(BiometricManager::class.java)
        @Suppress("DEPRECATION")
        val works = (if (Build.VERSION.SDK_INT >= 30) manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG) else manager.canAuthenticate()) == BiometricManager.BIOMETRIC_SUCCESS
        if (!works) throw Failure("unavailable", "There is no fingerprint, or face good enough for this, set up on this phone.")
    }
    /** The private half, ready to open once the person has shown who they are. Null when the system has thrown it away. */
    private fun opener(): Cipher? {
        val half = keys.getKey("blood.locked", null) as PrivateKey? ?: return null
        return try { wrap().apply { init(Cipher.DECRYPT_MODE, half, sealing) } } catch (_: KeyPermanentlyInvalidatedException) { null }
    }
    private fun publicHalf(): PublicKey {
        // A pair that no longer opens would take what nobody can read: a new one, and what the old one locked is gone.
        if (keys.containsAlias("blood.locked") && opener() == null) { keys.deleteEntry("blood.locked"); locked.edit().clear().apply() }
        if (!keys.containsAlias("blood.locked")) {
            val spec = KeyGenParameterSpec.Builder("blood.locked", KeyProperties.PURPOSE_DECRYPT).setDigests(KeyProperties.DIGEST_SHA256)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_RSA_OAEP).setKeySize(2048).setUserAuthenticationRequired(true).setInvalidatedByBiometricEnrollment(true)
            if (Build.VERSION.SDK_INT >= 30) spec.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
            KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_RSA, "AndroidKeyStore").apply { initialize(spec.build()) }.generateKeyPair()
        }
        // Taken out of the store's hands, or it would ask for a face to seal too.
        val half = keys.getCertificate("blood.locked").publicKey
        return KeyFactory.getInstance(half.algorithm).generatePublic(X509EncodedKeySpec(half.encoded))
    }
    private suspend fun asked(reason: String, opener: Cipher): Cipher = suspendCoroutine { c ->
        // Two listeners, and only one answer: the button that gives up has its own.
        var answered = false
        fun failed(why: String, words: String) { if (!answered) { answered = true; c.resumeWithException(Failure(why, words)) } }
        val make = BiometricPrompt.Builder(activity).setTitle(native.view.config.optString("name")).setDescription(reason)
            .setNegativeButton(activity.getString(android.R.string.cancel), activity.mainExecutor) { _, _ -> failed("cancelled", "Cancelled.") }
        if (Build.VERSION.SDK_INT >= 30) make.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
        make.build().authenticate(BiometricPrompt.CryptoObject(opener), CancellationSignal(), activity.mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult) { if (!answered) { answered = true; c.resume(r.cryptoObject.cipher!!) } }
            override fun onAuthenticationError(code: Int, words: CharSequence) = failed(when (code) {
                BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED, BiometricPrompt.BIOMETRIC_ERROR_CANCELED -> "cancelled"
                BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT, BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT, BiometricPrompt.BIOMETRIC_ERROR_TIMEOUT -> "denied"
                else -> "unavailable"
            }, words.toString())
        })
    }
}
