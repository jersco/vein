package blood

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

class WebPlugin : Plugin(), WebCalls {
    /** What to say when the app is in front again. */
    private var away: ((String?) -> Unit)? = null
    private var returns: String? = null // the scheme a sign-in waits for
    private var left = false

    override suspend fun open(url: String): WebEvent {
        show(url, false)
        return suspendCoroutine { done -> back(null); returns = null; away = { done.resume(WebEvent.Closed) } }
    }

    override suspend fun signIn(url: String, scheme: String, private: Boolean): WebEvent {
        show(url, private)
        return suspendCoroutine { done ->
            back(null)
            returns = scheme
            away = { link -> if (link != null && link.startsWith("$scheme:")) done.resume(WebEvent.Back(link)) else done.resumeWithException(Failure("cancelled", "Cancelled.")) }
        }
    }

    override suspend fun outside(url: String) {
        val at = Uri.parse(url)
        // Never what could run code or read a file of the app's.
        val refused = setOf("", "javascript", "data", "file", "blob", "vbscript", "about", "content", "intent")
        if ((at.scheme?.lowercase() ?: "") in refused) throw Failure("failed", "\"$url\" cannot be opened.")
        try { activity.startActivity(Intent(Intent.ACTION_VIEW, at)) } catch (_: android.content.ActivityNotFoundException) { throw Failure("unavailable", "Nothing on this device opens it.") }
    }

    /** The browser's own page over the app, in the browsers that have one. Others open it their usual way. */
    private fun show(link: String, alone: Boolean) {
        val at = Uri.parse(link)
        if (!isWeb(at)) throw Failure("failed", "\"$link\" is not a web address.")
        val page = Intent(Intent.ACTION_VIEW, at).putExtras(Bundle().apply { putBinder("android.support.customtabs.extra.SESSION", null); putBoolean("androidx.browser.customtabs.extra.ENABLE_EPHEMERAL_BROWSING", alone) })
        try { activity.startActivity(page) } catch (_: android.content.ActivityNotFoundException) { throw Failure("unavailable", "There is no browser on this device.") }
    }

    private fun back(link: String?) { val f = away ?: return; away = null; f(link) }
    override fun active(on: Boolean) { if (!on) left = away != null else if (left) { left = false; native.later.postDelayed({ back(null) }, 300) } }
    override fun intent(intent: Intent) {
        val link = intent.data?.toString() ?: return
        if (away != null && returns?.let { link.startsWith("$it:", ignoreCase = true) } == true) intent.putExtra("blood.answered", true)
        back(link)
    }
}

private fun isWeb(url: Uri) = url.scheme?.lowercase() == "http" || url.scheme?.lowercase() == "https"
