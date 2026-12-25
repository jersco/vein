package blood

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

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
        return SecureEvent.Kept(key)
    }
    override suspend fun get(key: String): SecureEvent {
        val value = kept.getString(key, null)?.let {
            val b = Base64.decode(it, 0); val n = b[0].toInt()
            try { Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, b, 1, n)); updateAAD(key.toByteArray()) }.doFinal(b, 1 + n, b.size - 1 - n) }
            // The key is gone, after a restore on another phone for one. So is the secret.
            catch (_: java.security.GeneralSecurityException) { null }
        }
        return SecureEvent.Value(key, value?.let { String(it) })
    }
    override suspend fun seed() = SecureEvent.Seed(SecureDice(ByteArray(32).also(java.security.SecureRandom()::nextBytes)))
    override suspend fun remove(key: String) { kept.edit().remove(key).apply() }
}
