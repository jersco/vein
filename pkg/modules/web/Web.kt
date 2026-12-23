package blood

import android.annotation.SuppressLint
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.webkit.JavascriptInterface
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient

class WebModule : Module() {
    override fun view(kind: String) = if (kind == "page") PageView(this) else null
    /** What to say when the app is in front again. */
    private var away: ((String?) -> Unit)? = null

    override fun setup() {
        on("open") { call -> show(call.args.text(), false); away = { call.reply("closed") } }
        on("sign_in") { call ->
            val link = call.args.text(); val scheme = call.args.text()
            show(link, call.args.flag())
            away = { back -> if (back != null && back.startsWith("$scheme:")) call.reply("back") { text(back) } else call.fail("cancelled", "Cancelled.") }
        }
    }
    /** The browser's own page over the app, in the browsers that have one. Others open it their usual way. */
    private fun show(link: String, alone: Boolean) {
        val at = Uri.parse(link)
        if (at.scheme != "http" && at.scheme != "https") throw Failure("failed", "\"$link\" is not a web address.")
        val page = Intent(Intent.ACTION_VIEW, at).putExtras(Bundle().apply { putBinder("android.support.customtabs.extra.SESSION", null); putBoolean("androidx.browser.customtabs.extra.ENABLE_EPHEMERAL_BROWSING", alone) })
        try { activity.startActivity(page) } catch (_: android.content.ActivityNotFoundException) { throw Failure("unavailable", "There is no browser on this device.") }
    }
    private fun back(link: String?) { val f = away ?: return; away = null; f(link) }
    private var left = false
    override fun active(on: Boolean) { if (!on) left = away != null else if (left) { left = false; native.view.later.postDelayed({ back(null) }, 300) } }
    override fun intent(intent: Intent) { intent.data?.let { back(it.toString()) } }
}

@SuppressLint("ViewConstructor", "SetJavaScriptEnabled")
class PageView(module: Module) : NativeView(module) {
    private val page = WebView(context)
    private var source = ""
    init {
        page.settings.javaScriptEnabled = true
        page.settings.domStorageEnabled = true
        page.webViewClient = object : WebViewClient() {
            override fun onPageFinished(w: WebView, url: String) = say("loaded") { text(if (url.startsWith("data:")) "about:blank" else url); text(w.title ?: "") }
            override fun onReceivedError(w: WebView, r: WebResourceRequest, e: WebResourceError) { if (r.isForMainFrame) say("problem") { text(e.description.toString()) } }
        }
        page.addJavascriptInterface(object { @JavascriptInterface fun postMessage(words: String) = say("said") { text(words) } }, "app")
        addView(page, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }
    override fun update(r: Reads) {
        val next = r.text()
        if (next == source) return
        source = next
        // The name a page calls on Apple devices works here too.
        if (next.startsWith("<")) page.loadDataWithBaseURL(null, "<script>window.webkit={messageHandlers:{app}}</script>$next", "text/html", "utf-8", null)
        else if (Uri.parse(next).scheme != null) page.loadUrl(next)
        else say("problem") { text("\"$next\" is not a web address.") }
    }
    override fun gone() = page.destroy()
}
