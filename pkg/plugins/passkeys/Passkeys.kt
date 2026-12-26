package blood

import android.content.Context
import android.os.Build
import androidx.credentials.CreatePublicKeyCredentialRequest
import androidx.credentials.CreatePublicKeyCredentialResponse
import androidx.credentials.CredentialManager
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetPublicKeyCredentialOption
import androidx.credentials.PublicKeyCredential
import androidx.credentials.exceptions.CreateCredentialCancellationException
import androidx.credentials.exceptions.CreateCredentialException
import androidx.credentials.exceptions.CreateCredentialNoCreateOptionException
import androidx.credentials.exceptions.CreateCredentialProviderConfigurationException
import androidx.credentials.exceptions.CreateCredentialUnsupportedException
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import androidx.credentials.exceptions.GetCredentialProviderConfigurationException
import androidx.credentials.exceptions.GetCredentialUnsupportedException
import androidx.credentials.exceptions.NoCredentialException
import androidx.credentials.playservices.CredentialProviderPlayServicesImpl
import org.json.JSONObject

/** AndroidX's library asks Android's password managers from 14, and Google Play services before it. */
class PasskeysPlugin : Plugin(), PasskeysCalls {
    override suspend fun here(): PasskeysEvent = PasskeysEvent.Here(if (there()) NativeHere.Yes else NativeHere.NoneHere)

    // The library's own question: whether Play services is there and new enough.
    @android.annotation.SuppressLint("RestrictedApi")
    private fun there() = (Build.VERSION.SDK_INT >= 34 && context.getSystemService(Context.CREDENTIAL_SERVICE) != null) ||
        CredentialProviderPlayServicesImpl(context).isAvailableOnDevice()

    override suspend fun create(options: String): PasskeysEvent {
        if (json(options).optJSONObject("user") == null) throw Failure("failed", "The options need a user.")
        val request = try { CreatePublicKeyCredentialRequest(options) } catch (e: IllegalArgumentException) { throw Failure("failed", e.message ?: "The options are not right.") }
        val made = try { CredentialManager.create(context).createCredential(activity, request) } catch (e: CreateCredentialException) { throw failure(e, e.errorMessage ?: e.type) }
        return PasskeysEvent.Made((made as? CreatePublicKeyCredentialResponse)?.registrationResponseJson ?: other())
    }

    override suspend fun signIn(options: String): PasskeysEvent {
        json(options)
        val request = try { GetCredentialRequest(listOf(GetPublicKeyCredentialOption(options))) } catch (e: IllegalArgumentException) { throw Failure("failed", e.message ?: "The options are not right.") }
        val used = try { CredentialManager.create(context).getCredential(activity, request) } catch (e: GetCredentialException) { throw failure(e, e.errorMessage ?: e.type) }
        return PasskeysEvent.SignedIn((used.credential as? PublicKeyCredential)?.authenticationResponseJson ?: other())
    }

    private fun json(options: String) = try { JSONObject(options) } catch (_: org.json.JSONException) { throw Failure("failed", "The options are not JSON.") }

    private fun other(): Nothing = throw Failure("failed", "The password manager answered with something else.")

    private fun failure(e: Exception, words: CharSequence) = Failure(when (e) {
        is CreateCredentialCancellationException, is GetCredentialCancellationException -> "cancelled"
        is NoCredentialException -> "missing"
        is CreateCredentialNoCreateOptionException, is CreateCredentialProviderConfigurationException, is CreateCredentialUnsupportedException,
        is GetCredentialProviderConfigurationException, is GetCredentialUnsupportedException -> "unavailable"
        else -> "failed"
    }, words.toString())
}
