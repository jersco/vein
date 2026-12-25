package blood

import android.content.Context
import android.credentials.CreateCredentialException
import android.credentials.CreateCredentialRequest
import android.credentials.CreateCredentialResponse
import android.credentials.CredentialManager
import android.credentials.CredentialOption
import android.credentials.GetCredentialException
import android.credentials.GetCredentialRequest
import android.credentials.GetCredentialResponse
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.OutcomeReceiver
import org.json.JSONObject
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

class PasskeysPlugin : Plugin(), PasskeysCalls {
    override suspend fun here(): PasskeysEvent =
        PasskeysEvent.Here(if (Build.VERSION.SDK_INT >= 34 && context.getSystemService(Context.CREDENTIAL_SERVICE) != null) NativeHere.Yes else NativeHere.NoneHere)
    override suspend fun create(options: String): PasskeysEvent = if (Build.VERSION.SDK_INT >= 34) Passkeys34.create(this, options) else old()
    override suspend fun signIn(options: String): PasskeysEvent = if (Build.VERSION.SDK_INT >= 34) Passkeys34.signIn(this, options) else old()
    private fun old(): Nothing = throw Failure("unavailable", "Passkeys need Android 14 or later.")
}

/**
 * Android's own way to the password managers. The keys in the bundles are the ones AndroidX's library writes, which is
 * what the password managers read.
 */
@android.annotation.SuppressLint("NewApi")
private object Passkeys34 {
    private const val KEY = "androidx.credentials."
    private const val TYPE = KEY + "TYPE_PUBLIC_KEY_CREDENTIAL"

    private fun manager(m: Plugin) = m.context.getSystemService(CredentialManager::class.java) ?: throw Failure("unavailable", "This device keeps no passkeys.")

    private fun options(json: String): JSONObject = try { JSONObject(json) } catch (_: org.json.JSONException) { throw Failure("failed", "The options are not JSON.") }

    private fun bundle(subtype: String, json: String) = Bundle().apply {
        putString(KEY + "BUNDLE_KEY_SUBTYPE", KEY + subtype)
        putString(KEY + "BUNDLE_KEY_REQUEST_JSON", json)
        putByteArray(KEY + "BUNDLE_KEY_CLIENT_DATA_HASH", null)
    }

    suspend fun create(m: Plugin, json: String): PasskeysEvent {
        val user = options(json).optJSONObject("user") ?: throw Failure("failed", "The options need a user.")
        val wanted = bundle("BUNDLE_VALUE_SUBTYPE_CREATE_PUBLIC_KEY_CREDENTIAL_REQUEST", json)
        val data = Bundle(wanted).apply {
            putBundle(KEY + "BUNDLE_KEY_REQUEST_DISPLAY_INFO", Bundle().apply {
                putCharSequence(KEY + "BUNDLE_KEY_USER_ID", user.optString("name"))
                putCharSequence(KEY + "BUNDLE_KEY_USER_DISPLAY_NAME", user.optString("displayName"))
            })
        }
        val request = CreateCredentialRequest.Builder(TYPE, data, wanted).setAlwaysSendAppInfoToProvider(true).build()
        return suspendCoroutine { c ->
            manager(m).createCredential(m.activity, request, CancellationSignal(), m.context.mainExecutor, object : OutcomeReceiver<CreateCredentialResponse, CreateCredentialException> {
                override fun onResult(r: CreateCredentialResponse) = answer(c, r.data.getString(KEY + "BUNDLE_KEY_REGISTRATION_RESPONSE_JSON")) { PasskeysEvent.Made(it) }
                override fun onError(e: CreateCredentialException) = c.resumeWithException(failure(e.type, e.message))
            })
        }
    }

    suspend fun signIn(m: Plugin, json: String): PasskeysEvent {
        options(json)
        val wanted = bundle("BUNDLE_VALUE_SUBTYPE_GET_PUBLIC_KEY_CREDENTIAL_OPTION", json)
        val request = GetCredentialRequest.Builder(Bundle()).addCredentialOption(CredentialOption.Builder(TYPE, wanted, wanted).build()).build()
        return suspendCoroutine { c ->
            manager(m).getCredential(m.activity, request, CancellationSignal(), m.context.mainExecutor, object : OutcomeReceiver<GetCredentialResponse, GetCredentialException> {
                override fun onResult(r: GetCredentialResponse) = answer(c, r.credential.data.getString(KEY + "BUNDLE_KEY_AUTHENTICATION_RESPONSE_JSON")) { PasskeysEvent.SignedIn(it) }
                override fun onError(e: GetCredentialException) = c.resumeWithException(failure(e.type, e.message))
            })
        }
    }

    private fun answer(c: Continuation<PasskeysEvent>, json: String?, made: (String) -> PasskeysEvent) {
        if (json != null) c.resume(made(json)) else c.resumeWithException(Failure("failed", "The password manager answered with something else."))
    }

    private fun failure(type: String, words: String?): Failure {
        val code = when {
            type.endsWith("TYPE_USER_CANCELED") -> "cancelled"
            type.endsWith("TYPE_NO_CREDENTIAL") -> "missing"
            type.endsWith("TYPE_NO_CREATE_OPTIONS") -> "unavailable"
            else -> "failed"
        }
        return Failure(code, words ?: type)
    }
}
