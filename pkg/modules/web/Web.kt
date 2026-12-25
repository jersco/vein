package blood

import android.Manifest
import android.annotation.SuppressLint
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Color
import android.net.Uri
import android.net.http.SslError
import android.os.Bundle
import android.webkit.CookieManager
import android.webkit.GeolocationPermissions
import android.webkit.JavascriptInterface
import android.webkit.PermissionRequest
import android.webkit.SslErrorHandler
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import java.io.ByteArrayInputStream
import java.lang.ref.WeakReference
import java.util.UUID
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

class WebPlugin : Plugin(), WebCalls, WebViews {
    /** What to say when the app is in front again. */
    private var away: ((String?) -> Unit)? = null
    private var returns: String? = null // the scheme a sign-in waits for
    private var left = false
    /** The pages on screen, by the name the app tells them things by. */
    internal val pages = HashMap<String, WeakReference<PageView>>()
    /** How many private pages there are: cookies are refused while there is one. */
    internal var hidden = 0

    override fun page(): WebPageView = PageView(this)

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

    override suspend fun tell(page: String, what: WebDo) { pages[page]?.get()?.told(what) }

    override suspend fun outside(url: String) {
        val at = Uri.parse(url)
        if (verdict(at, emptyList()) == Verdict.Refused) throw Failure("failed", "\"$url\" cannot be opened.")
        try { activity.startActivity(Intent(Intent.ACTION_VIEW, at)) } catch (_: android.content.ActivityNotFoundException) { throw Failure("unavailable", "Nothing on this device opens it.") }
    }

    /** The browser's own page over the app, in the browsers that have one. Others open it their usual way. */
    private fun show(link: String, alone: Boolean) {
        val at = Uri.parse(link)
        if (!isWeb(at)) throw Failure("failed", "\"$link\" is not a web address.")
        val page = Intent(Intent.ACTION_VIEW, at).putExtras(Bundle().apply { putBinder("android.support.customtabs.extra.SESSION", null); putBoolean("androidx.browser.customtabs.extra.ENABLE_EPHEMERAL_BROWSING", alone) })
        try { activity.startActivity(page) } catch (_: android.content.ActivityNotFoundException) { throw Failure("unavailable", "There is no browser on this device.") }
    }

    /** What the person's own browser is called. */
    internal val browser: String by lazy {
        val found = context.packageManager.resolveActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://example.com")), 0)
        val name = found?.takeIf { it.activityInfo.packageName != "android" }?.loadLabel(context.packageManager)?.toString()
        name ?: "Chrome"
    }

    private fun back(link: String?) { val f = away ?: return; away = null; f(link) }
    override fun active(on: Boolean) { if (!on) left = away != null else if (left) { left = false; native.later.postDelayed({ back(null) }, 300) } }
    override fun intent(intent: Intent) {
        val link = intent.data?.toString() ?: return
        if (away != null && returns?.let { link.startsWith("$it:", ignoreCase = true) } == true) intent.putExtra("blood.answered", true)
        back(link)
    }
}

internal enum class Verdict { Here, Out, Refused }

private fun isWeb(url: Uri) = url.scheme?.lowercase() == "http" || url.scheme?.lowercase() == "https"

/** What `web.judge` says in Blood, for the links Blood never sees. `hosts` come from it in the form compared here. */
private fun verdict(url: Uri, hosts: kotlin.collections.List<String>): Verdict {
    val kind = url.scheme?.lowercase() ?: ""
    if (kind in setOf("", "javascript", "data", "file", "blob", "vbscript", "about", "content", "intent")) return Verdict.Refused
    if (kind != "http" && kind != "https") return Verdict.Out
    if (hosts.isEmpty()) return Verdict.Here
    val host = (url.host ?: "").lowercase().trimEnd('.')
    return if (hosts.any { host == it || host.endsWith(".$it") }) Verdict.Here else Verdict.Out
}

@SuppressLint("ViewConstructor", "SetJavaScriptEnabled")
class PageView(private val web: WebPlugin) : WebPageView(web) {
    private var page: WebView? = null
    private var name = ""
    private var source = ""
    @Volatile private var rules = WebRules(emptyList(), false, false, false, false)
    /** The address of the page that is there, which is not yet the one being loaded. */
    private var committed = ""
    private var loading = false
    private var broken = false
    private var slow = false
    private var last = ""
    private var tucked = false
    private var anchor = 0
    private var looked = ""
    /** Known only to the page itself: what has it, speaks for the page and not for something in a frame of it. */
    private val word = UUID.randomUUID().toString()
    private val late = Runnable { if (loading && (page?.progress ?: 100) < 50) { slow = true; tellState() } }

    override fun update(name: String, url: String, rules: WebRules) {
        this.rules = rules
        val page = page ?: make()
        if (name != this.name) { this.name = name; web.pages.entries.removeAll { it.value.get() == null }; web.pages[name] = WeakReference(this) }
        if (url == source) return
        source = url
        load(url)
    }

    private fun own() = source.startsWith("<")
    private fun shim() = "window.webkit={messageHandlers:{app:{postMessage:function(t){__blood.post('$word',String(t))}}}}"

    private fun make(): WebView {
        val page = WebView(context)
        val night = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        setBackgroundColor(if (night) Color.BLACK else Color.WHITE)
        // Nothing of it shows before there is a page, so that there is no white flash in the dark.
        page.alpha = 0f
        page.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = !rules.private
            allowFileAccess = false
            allowContentAccess = false
            @Suppress("DEPRECATION") allowFileAccessFromFileURLs = false
            @Suppress("DEPRECATION") allowUniversalAccessFromFileURLs = false
            javaScriptCanOpenWindowsAutomatically = false
            setGeolocationEnabled(rules.location)
            builtInZoomControls = true
            displayZoomControls = false
            useWideViewPort = true
            loadWithOverviewMode = true
            if (rules.private) cacheMode = WebSettings.LOAD_NO_CACHE
        }
        if (rules.private && web.hidden++ == 0) CookieManager.getInstance().setAcceptCookie(false)
        page.addJavascriptInterface(object {
            @JavascriptInterface fun post(token: String, words: String) { if (token == word) post { say(WebEvent.Said(words)) } }
        }, "__blood")
        page.webViewClient = client
        page.webChromeClient = chrome
        // A download is the system browser's to do.
        page.setDownloadListener { url, _, _, _, _ -> val at = Uri.parse(url); if (isWeb(at)) leave(at) }
        page.setOnScrollChangeListener { _, _, y, _, _ -> scrolled(y) }
        addView(page, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        this.page = page
        return page
    }

    private fun load(text: String) {
        val page = page ?: return
        broken = false
        // Loaded this way no rule of the client is asked, so they are asked here.
        if (text.startsWith("<")) { page.loadDataWithBaseURL(null, "<script>${shim()}</script>$text", "text/html", "utf-8", null); return }
        val at = Uri.parse(text)
        when (verdict(at, rules.hosts)) {
            Verdict.Here -> page.loadUrl(text)
            Verdict.Out -> leave(at)
            Verdict.Refused -> broke(WebCause.Refused, "", text)
        }
    }

    fun told(what: WebDo) {
        val page = page ?: return
        when (what) {
            is WebDo.Back -> page.goBack()
            is WebDo.Forward -> page.goForward()
            is WebDo.Reload -> if (committed == "") load(source) else { broken = false; page.reload() }
            is WebDo.Stop -> { page.stopLoading(); loading = false; tellState() }
            is WebDo.Go -> load(what.value)
            is WebDo.Find -> if (what.value == looked) page.findNext(true) else { looked = what.value; page.findAllAsync(looked) }
            is WebDo.Unfind -> { looked = ""; page.clearMatches() }
        }
    }

    private fun leave(at: Uri) {
        try { module.activity.startActivity(Intent(Intent.ACTION_VIEW, at)) } catch (_: Exception) { return }
        say(WebEvent.Left(at.toString()))
    }

    private fun broke(cause: WebCause, words: String, url: String) = say(WebEvent.Broke(WebTrouble(cause, words, url)))

    private fun tellState() {
        val page = page ?: return
        val secure = !broken && committed.startsWith("https:") && page.certificate != null
        val at = WebPage(committed, page.title ?: "", (page.progress / 10) / 10.0, loading, page.canGoBack(), page.canGoForward(), secure, slow && loading, web.browser)
        val now = listOf(at.url, at.title, at.progress, at.loading, at.back, at.forward, at.secure, at.slow).joinToString("\u0000")
        if (now == last) return
        last = now
        say(WebEvent.Changed(at))
    }

    /** Told only when the direction turns, after enough of a scroll that it is meant. */
    private fun scrolled(y: Int) {
        val page = page ?: return
        val step = (40 * module.scale).toInt()
        @Suppress("DEPRECATION") val end = (page.contentHeight * page.scale).toInt() - page.height
        var down = tucked
        if (y <= 0) { down = false; anchor = 0 }
        else if (end < 5 * step || y > end - 2 * step) return
        else if (tucked) { anchor = maxOf(anchor, y); if (anchor - y > step) down = false }
        else { anchor = minOf(anchor, y); if (y - anchor > step) down = true }
        if (down == tucked) return
        tucked = down
        anchor = y
        say(WebEvent.Scrolled(down))
    }

    private val client = object : WebViewClient() {
        /** Links, redirects and new windows. */
        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
            val at = request.url
            val kind = at.scheme?.lowercase() ?: ""
            if (!request.isForMainFrame) {
                if (kind in setOf("file", "javascript", "content", "intent")) return true
                if (isWeb(at) || kind == "about" || kind == "data" || kind == "blob") return false
                if (request.hasGesture()) leave(at)
                return true
            }
            return when (verdict(at, rules.hosts)) {
                Verdict.Here -> false
                // Another app is opened only by a tap; a page does not send the person to one by itself.
                Verdict.Out -> { if (isWeb(at) || request.hasGesture()) leave(at); true }
                Verdict.Refused -> true
            }
        }

        /** A form sent with POST asks nothing above; here its request is stopped before it goes. Not on the main thread. */
        override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? {
            val at = request.url
            if (!request.isForMainFrame || !isWeb(at) || verdict(at, rules.hosts) == Verdict.Here) return null
            view.post { leave(at) }
            return WebResourceResponse("text/plain", "utf-8", 204, "No Content", emptyMap(), ByteArrayInputStream(ByteArray(0)))
        }

        override fun onPageStarted(view: WebView, url: String, favicon: Bitmap?) {
            // Whatever way it came, a page that may not be here is not.
            if (!own() && verdict(Uri.parse(url), rules.hosts) != Verdict.Here) {
                view.stopLoading()
                if (view.canGoBack()) view.goBack()
                return
            }
            loading = true
            broken = false
            slow = false
            removeCallbacks(late)
            postDelayed(late, 10_000)
            tellState()
        }

        /** The page is there: its address is the one to tell. A page that moves about by itself comes here too. */
        override fun doUpdateVisitedHistory(view: WebView, url: String, reload: Boolean) {
            val next = if (own()) "about:blank" else url
            if (Uri.parse(next).host != Uri.parse(committed).host) { anchor = 0; if (tucked) { tucked = false; say(WebEvent.Scrolled(false)) } }
            committed = next
            tellState()
        }

        override fun onPageCommitVisible(view: WebView, url: String) {
            view.alpha = 1f
            view.evaluateJavascript(shim(), null)
            tellState()
        }

        override fun onPageFinished(view: WebView, url: String) {
            loading = false
            removeCallbacks(late)
            view.alpha = 1f
            view.evaluateJavascript(shim(), null)
            tellState()
        }

        override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) {
            if (!request.isForMainFrame) return
            val words = error.description.toString()
            // Stopped, or given to another to deal with.
            if ("ERR_ABORTED" in words) return
            broken = true
            loading = false
            val cause = when {
                "ERR_NAME_NOT_RESOLVED" in words -> WebCause.NotFound
                "ERR_CERT" in words || "ERR_SSL" in words -> WebCause.Certificate
                "ERR_INTERNET_DISCONNECTED" in words || "ERR_CONNECTION" in words || "ERR_TIMED_OUT" in words || "ERR_ADDRESS_UNREACHABLE" in words || "ERR_NETWORK" in words -> WebCause.Offline
                else -> WebCause.Other
            }
            tellState()
            broke(cause, words, request.url.toString())
        }

        /** A certificate that is wrong is never passed over. */
        override fun onReceivedSslError(view: WebView, handler: SslErrorHandler, error: SslError) {
            handler.cancel()
            // Of a part of the page, the page goes without it. Of the page itself, there is nothing to show.
            if (error.url == view.url || error.url == source) { broken = true; loading = false; tellState(); broke(WebCause.Certificate, "", error.url) }
        }
    }

    private val chrome = object : WebChromeClient() {
        override fun onProgressChanged(view: WebView, progress: Int) = tellState()
        override fun onReceivedTitle(view: WebView, title: String) = tellState()

        override fun onPermissionRequest(request: PermissionRequest) {
            val wanted = request.resources.mapNotNull { when (it) { PermissionRequest.RESOURCE_VIDEO_CAPTURE -> it to Manifest.permission.CAMERA; PermissionRequest.RESOURCE_AUDIO_CAPTURE -> it to Manifest.permission.RECORD_AUDIO; else -> null } }
            if (!rules.camera || wanted.isEmpty()) return request.deny()
            web.ask(*wanted.map { it.second }.toTypedArray()) { yes -> if (yes) request.grant(wanted.map { it.first }.toTypedArray()) else request.deny() }
        }

        override fun onGeolocationPermissionsShowPrompt(origin: String, callback: GeolocationPermissions.Callback) {
            if (!rules.location) return callback.invoke(origin, false, false)
            web.ask(Manifest.permission.ACCESS_FINE_LOCATION) { yes -> callback.invoke(origin, yes, false) }
        }
    }

    override fun gone() {
        removeCallbacks(late)
        if (page != null && rules.private && --web.hidden == 0) CookieManager.getInstance().setAcceptCookie(true)
        page?.destroy()
        page = null
    }
}
