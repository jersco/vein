package blood

import android.util.Base64
import com.google.android.play.core.integrity.IntegrityManagerFactory
import com.google.android.play.core.integrity.StandardIntegrityException
import com.google.android.play.core.integrity.StandardIntegrityManager
import com.google.android.play.core.integrity.model.StandardIntegrityErrorCode
import java.security.MessageDigest
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/** The Play Integrity API, the standard kind of request: prepared once, then quick. */
class AttestPlugin : Plugin(), AttestCalls {
    private var ready: StandardIntegrityManager.StandardIntegrityTokenProvider? = null

    /** The number of the Google Cloud project that Play answers for, from app.json. */
    private val project: Long get() = config.optJSONObject("integrity")?.optString("cloud_project")?.toLongOrNull() ?: 0

    override suspend fun here() = AttestEvent.Here(if (!store()) NativeHere.NoneHere else if (project <= 0) NativeHere.NotSetUp else NativeHere.Yes)
    override suspend fun newKey(): AttestEvent = apples()
    override suspend fun prove(key: String, challenge: String): AttestEvent = apples()
    override suspend fun sign(key: String, request: String): AttestEvent = apples()
    private fun apples(): Nothing = throw Failure("unavailable", "Keys are Apple's. On Android: check.")

    override suspend fun check(request: String): AttestEvent {
        if (project <= 0) throw Failure("unavailable", "app.json has no \"integrity\": {\"cloud_project\": \"…\"}.")
        if (!store()) throw Failure("unavailable", "This phone has no Google Play.")
        val hash = Base64.encodeToString(MessageDigest.getInstance("SHA-256").digest(request.toByteArray()), Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP)
        val kept = ready
        if (kept != null) try { return AttestEvent.Checked(ask(kept, hash)) } catch (e: StandardIntegrityException) {
            // What was prepared has a life of its own: once more with a new one.
            if (e.errorCode != StandardIntegrityErrorCode.INTEGRITY_TOKEN_PROVIDER_INVALID) throw why(e)
            ready = null
        }
        try { return AttestEvent.Checked(ask(prepare(), hash)) } catch (e: StandardIntegrityException) { throw why(e) }
    }
    private fun store() = try { context.packageManager.getPackageInfo("com.android.vending", 0); true } catch (_: android.content.pm.PackageManager.NameNotFoundException) { false }

    private suspend fun prepare(): StandardIntegrityManager.StandardIntegrityTokenProvider = suspendCoroutine { c ->
        IntegrityManagerFactory.createStandard(context).prepareIntegrityToken(StandardIntegrityManager.PrepareIntegrityTokenRequest.builder().setCloudProjectNumber(project).build())
            .addOnSuccessListener { ready = it; c.resume(it) }
            .addOnFailureListener { c.resumeWithException(it) }
    }
    private suspend fun ask(provider: StandardIntegrityManager.StandardIntegrityTokenProvider, hash: String): String = suspendCoroutine { c ->
        provider.request(StandardIntegrityManager.StandardIntegrityTokenRequest.builder().setRequestHash(hash).build())
            .addOnSuccessListener { c.resume(it.token()) }
            .addOnFailureListener { c.resumeWithException(it) }
    }
    private fun why(e: StandardIntegrityException): Failure {
        val code = when (e.errorCode) {
            StandardIntegrityErrorCode.NETWORK_ERROR, StandardIntegrityErrorCode.API_NOT_AVAILABLE, StandardIntegrityErrorCode.PLAY_STORE_NOT_FOUND,
            StandardIntegrityErrorCode.PLAY_SERVICES_NOT_FOUND, StandardIntegrityErrorCode.PLAY_STORE_VERSION_OUTDATED,
            StandardIntegrityErrorCode.PLAY_SERVICES_VERSION_OUTDATED, StandardIntegrityErrorCode.CANNOT_BIND_TO_SERVICE -> "unavailable"
            else -> "failed"
        }
        return Failure(code, e.message ?: "Google Play gave no answer.")
    }
}
