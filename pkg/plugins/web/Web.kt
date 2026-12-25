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
    private var closing = false // `finish` was asked, and the page has not gone yet
    private var held = 0 // while the page covers the app, its answers reach it all the same: one of them may say `finish`

    override suspend fun open(url: String): WebEvent {
        show(url, false)
        return suspendCoroutine { done -> back(null); returns = null; held = hold(); away = { done.resume(WebEvent.Closed) } }
    }

    override suspend fun signIn(url: String, scheme: String, private: Boolean): WebEvent {
        show(url, private)
        return suspendCoroutine { done ->
            back(null)
            returns = scheme
            held = hold()
            away = { link -> if (link != null && link.startsWith("$scheme:")) done.resume(WebEvent.Back(link)) else done.resumeWithException(Failure("cancelled", "Cancelled.")) }
        }
    }

    override suspend fun prepare(answers: Answers<WebEvent>) {} // an app opens its sheet whenever it likes

    override suspend fun finish() {
        closing = away != null
        clear()
    }

    /** The app's own screen, brought forward, takes away the browser's page that lies on it. Coming back answers it. */
    private fun clear() {
        if (closing && away != null) activity.startActivity(Intent(activity, activity.javaClass).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP))
    }

    override suspend fun returnAddress(scheme: String) = WebEvent.ReturnAddress("$scheme://sign-in")

    /** The browser's own page over the app, in the browsers that have one. Others open it their usual way. */
    private fun show(link: String, alone: Boolean) {
        closing = false
        val at = Uri.parse(link)
        if (!isWeb(at)) throw Failure("failed", "\"$link\" is not a web address.")
        val page = Intent(Intent.ACTION_VIEW, at).putExtras(Bundle().apply { putBinder("android.support.customtabs.extra.SESSION", null); putBoolean("androidx.browser.customtabs.extra.ENABLE_EPHEMERAL_BROWSING", alone) })
        try { activity.startActivity(page) } catch (_: android.content.ActivityNotFoundException) { throw Failure("unavailable", "There is no browser on this device.") }
    }

    private fun back(link: String?) {
        closing = false
        val f = away ?: return
        away = null
        if (held != 0) finish(held)
        held = 0
        f(link)
    }
    override fun active(on: Boolean) {
        if (!on) {
            left = away != null
            // `finish` can come before the browser's page is up, and then there was nothing to take away: again, once it is.
            if (closing) native.later.postDelayed({ clear() }, 700)
        } else if (left) { left = false; native.later.postDelayed({ back(null) }, 300) }
    }
    override fun intent(intent: Intent) {
        val link = intent.data?.toString() ?: return
        if (away != null && returns?.let { link.startsWith("$it:", ignoreCase = true) } == true) intent.putExtra("blood.answered", true)
        back(link)
    }
}

private fun isWeb(url: Uri) = url.scheme?.lowercase() == "http" || url.scheme?.lowercase() == "https"
