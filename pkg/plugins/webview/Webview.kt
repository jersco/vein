package blood

import android.Manifest
import android.annotation.SuppressLint
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Color
import android.net.Uri
import android.net.http.SslError
import android.os.SystemClock
import android.webkit.CookieManager
import android.webkit.GeolocationPermissions
import android.webkit.JavascriptInterface
import android.webkit.MimeTypeMap
import android.webkit.PermissionRequest
import android.webkit.RenderProcessGoneDetail
import android.webkit.SslErrorHandler
import android.webkit.ValueCallback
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

class WebviewPlugin : Plugin(), WebviewCalls, WebviewViews {
    /** The pages on screen, by the name the app tells them things by. */
    internal val pages = HashMap<String, WeakReference<PageView>>()
    /** How many private pages there are: cookies are refused while there is one. */
    internal var hidden = 0

    override fun page(): WebviewPageView = PageView(this)

    override suspend fun tell(page: String, what: WebviewDo) { pages[page]?.get()?.told(what) }

    /** What the person's own browser is called. */
    internal val browser: String by lazy {
        val found = context.packageManager.resolveActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://example.com")), 0)
        val name = found?.takeIf { it.activityInfo.packageName != "android" }?.loadLabel(context.packageManager)?.toString()
        name ?: "Chrome"
    }
}

internal enum class Verdict { Here, Out, Refused }

private fun isWeb(url: Uri) = url.scheme?.lowercase() == "http" || url.scheme?.lowercase() == "https"

/** What `webview.judge` says in Blood, for the links Blood never sees. `hosts` come from it in the form compared here. */
private fun verdict(url: Uri, hosts: kotlin.collections.List<String>, refused: kotlin.collections.List<String>): Verdict {
    val kind = url.scheme?.lowercase() ?: ""
    if (kind in refused) return Verdict.Refused
    if (kind != "http" && kind != "https") return Verdict.Out
    if (hosts.isEmpty()) return Verdict.Here
    val host = (url.host ?: "").lowercase().trimEnd('.')
    return if (hosts.any { host == it || host.endsWith(".$it") }) Verdict.Here else Verdict.Out
}

@SuppressLint("ViewConstructor", "SetJavaScriptEnabled")
class PageView(private val web: WebviewPlugin) : WebviewPageView(web) {
    private var page: WebView? = null
    private var name = ""
    @Volatile private var refused: kotlin.collections.List<String> = emptyList()
    private var source = ""
    @Volatile private var rules = WebviewRules(emptyList(), false, false, false, false)
    /** The address of the page that is there, which is not yet the one being loaded. */
    private var committed = ""
    private var loading = false
    private var broken = false
    /** A page has come whole, so there is one to go back to when the next cannot be had. */
    private var had = false
    /** The title of the last page that came, not of Android's own about a failure. That one's title is there before
     * the failure is said, so a title is taken only once a page has come. */
    private var title = ""
    private var come = false
    /** Going back to it. The app has heard of the failure and hears nothing of the way. */
    private var returning = false
    private var slow = false
    private var last = ""
    private var tucked = false
    private var anchor = 0
    private var looked = ""
    /** When the page's renderer last went, to tell a page that ends it again and again. */
    private var ended = -60_000L
    /** Known only to the page itself: what has it, speaks for the page and not for something in a frame of it. */
    private val word = UUID.randomUUID().toString()
    private val late = Runnable { if (loading && (page?.progress ?: 100) < 50) { slow = true; tellState() } }

    override fun update(name: String, url: String, rules: WebviewRules, refused: kotlin.collections.List<String>) {
        this.rules = rules
        this.refused = refused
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
            @JavascriptInterface fun post(token: String, words: String) { if (token == word) post { say(WebviewEvent.Said(words)) } }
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
        returning = false
        // Loaded this way no rule of the client is asked, so they are asked here.
        if (text.startsWith("<")) { page.loadDataWithBaseURL(null, "<script>${shim()}</script>$text", "text/html", "utf-8", null); return }
        val at = Uri.parse(text)
        when (verdict(at, rules.hosts, refused)) {
            Verdict.Here -> page.loadUrl(text)
            Verdict.Out -> leave(at)
            Verdict.Refused -> broke(WebviewCause.Refused, "", text)
        }
    }

    fun told(what: WebviewDo) {
        val page = page ?: return
        when (what) {
            is WebviewDo.Outside -> {
                val at = Uri.parse(what.value)
                if (isWeb(at)) try { plugin.activity.startActivity(Intent(Intent.ACTION_VIEW, at)) } catch (_: android.content.ActivityNotFoundException) {}
            }
            is WebviewDo.Back -> page.goBack()
            is WebviewDo.Forward -> page.goForward()
            is WebviewDo.Reload -> if (committed == "") load(source) else { broken = false; page.reload() }
            is WebviewDo.Stop -> { page.stopLoading(); loading = false; tellState() }
            is WebviewDo.Go -> load(what.value)
            is WebviewDo.Find -> if (what.value == looked) page.findNext(true) else { looked = what.value; page.findAllAsync(looked) }
            is WebviewDo.Unfind -> { looked = ""; page.clearMatches() }
        }
    }

    private fun leave(at: Uri) {
        try { plugin.activity.startActivity(Intent(Intent.ACTION_VIEW, at)) } catch (_: Exception) { return }
        say(WebviewEvent.Left(at.toString()))
    }

    private fun broke(cause: WebviewCause, words: String, url: String) = say(WebviewEvent.Broke(WebviewTrouble(cause, words, url)))

    private fun tellState() {
        val page = page ?: return
        if (returning) return
        if (come && !broken) title = page.title ?: ""
        val secure = !broken && committed.startsWith("https:") && page.certificate != null
        val at = WebviewPage(committed, title, (page.progress / 10) / 10.0, loading, page.canGoBack(), page.canGoForward(), secure, slow && loading, web.browser)
        val now = listOf(at.url, at.title, at.progress, at.loading, at.back, at.forward, at.secure, at.slow).joinToString("\u0000")
        if (now == last) return
        last = now
        say(WebviewEvent.Changed(at))
    }

    /** Told only when the direction turns, after enough of a scroll that it is meant. */
    private fun scrolled(y: Int) {
        val page = page ?: return
        val step = (40 * plugin.scale).toInt()
        @Suppress("DEPRECATION") val end = (page.contentHeight * page.scale).toInt() - page.height
        var down = tucked
        if (y <= 0) { down = false; anchor = 0 }
        else if (end < 5 * step || y > end - 2 * step) return
        else if (tucked) { anchor = maxOf(anchor, y); if (anchor - y > step) down = false }
        else { anchor = minOf(anchor, y); if (y - anchor > step) down = true }
        if (down == tucked) return
        tucked = down
        anchor = y
        say(WebviewEvent.Scrolled(down))
    }

    private val client = object : WebViewClient() {
        /** Links, redirects and new windows. */
        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
            val at = request.url
            val kind = at.scheme?.lowercase() ?: ""
            if (!request.isForMainFrame) {
                if (isWeb(at) || kind == "about" || kind == "data" || kind == "blob") return false
                if (kind in refused) return true
                if (request.hasGesture()) leave(at)
                return true
            }
            return when (verdict(at, rules.hosts, refused)) {
                Verdict.Here -> false
                // Another app is opened only by a tap; a page does not send the person to one by itself.
                Verdict.Out -> { if (isWeb(at) || request.hasGesture()) leave(at); true }
                Verdict.Refused -> true
            }
        }

        /** A form sent with POST asks nothing above; here its request is stopped before it goes. Not on the main thread. */
        override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? {
            val at = request.url
            if (!request.isForMainFrame || !isWeb(at) || verdict(at, rules.hosts, refused) == Verdict.Here) return null
            view.post { leave(at) }
            return WebResourceResponse("text/plain", "utf-8", 204, "No Content", emptyMap(), ByteArrayInputStream(ByteArray(0)))
        }

        override fun onPageStarted(view: WebView, url: String, favicon: Bitmap?) {
            // Whatever way it came, a page that may not be here is not.
            if (!own() && verdict(Uri.parse(url), rules.hosts, refused) != Verdict.Here) {
                view.stopLoading()
                if (view.canGoBack()) view.goBack()
                return
            }
            loading = true
            broken = false
            come = false
            slow = false
            removeCallbacks(late)
            postDelayed(late, 10_000)
            tellState()
        }

        /** The page is there: its address is the one to tell. A page that moves about by itself comes here too. */
        override fun doUpdateVisitedHistory(view: WebView, url: String, reload: Boolean) {
            // Android's page about the failure is not one of the app's.
            if (broken) return
            val next = if (own()) "about:blank" else url
            if (Uri.parse(next).host != Uri.parse(committed).host) { anchor = 0; if (tucked) { tucked = false; say(WebviewEvent.Scrolled(false)) } }
            committed = next
            tellState()
        }

        override fun onPageCommitVisible(view: WebView, url: String) {
            view.alpha = if (broken) 0f else 1f
            come = !broken
            view.evaluateJavascript(shim(), null)
            tellState()
        }

        override fun onPageFinished(view: WebView, url: String) {
            loading = false
            removeCallbacks(late)
            // Where a page could not be had Android shows one of its own, with the address on it. An iPhone keeps what
            // it showed before, or its ground: that page is hidden, and the last whole one is put back.
            if (broken) {
                if (had && !returning && view.canGoBack()) { returning = true; view.goBack() } else returning = false
                return
            }
            had = true
            come = true
            returning = false
            view.alpha = 1f
            view.evaluateJavascript(shim(), null)
            tellState()
        }

        override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) {
            if (!request.isForMainFrame) return
            val words = error.description.toString()
            // Stopped, or given to another to deal with.
            if ("ERR_ABORTED" in words) return
            view.alpha = 0f
            broken = true
            loading = false
            // The last one is not to be had either: the ground stays.
            if (returning) return
            val cause = when {
                "ERR_NAME_NOT_RESOLVED" in words -> WebviewCause.NotFound
                "ERR_CERT" in words || "ERR_SSL" in words -> WebviewCause.Certificate
                "ERR_INTERNET_DISCONNECTED" in words || "ERR_CONNECTION" in words || "ERR_TIMED_OUT" in words || "ERR_ADDRESS_UNREACHABLE" in words || "ERR_NETWORK" in words -> WebviewCause.Offline
                // The server, or the way to it, was lost before the page was whole.
                "ERR_CONTENT_LENGTH_MISMATCH" in words || "ERR_INCOMPLETE_CHUNKED_ENCODING" in words || "ERR_EMPTY_RESPONSE" in words -> WebviewCause.Offline
                else -> WebviewCause.Other
            }
            tellState()
            broke(cause, words, request.url.toString())
        }

        /**
         * The system ended the page's renderer, to have its memory back or because it crashed. The app would close with
         * it unless this says that it is dealt with. The dead view can do nothing more, so a new one takes its place and
         * loads where it was; not twice in a row, which a page that ends it by itself would ask for.
         */
        override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
            if (view !== page) return true
            val at = if (own()) source else committed.ifEmpty { source }
            val again = SystemClock.elapsedRealtime() - ended < 30_000
            ended = SystemClock.elapsedRealtime()
            removeCallbacks(late)
            drop()
            make()
            committed = ""; last = ""; loading = false; broken = again
            if (again) broke(WebviewCause.Other, if (detail.didCrash()) "The page crashed." else "The system ended the page to free memory.", at)
            else load(at)
            return true
        }

        /** A certificate that is wrong is never passed over. */
        override fun onReceivedSslError(view: WebView, handler: SslErrorHandler, error: SslError) {
            handler.cancel()
            // Of a part of the page, the page goes without it. Of the page itself, there is nothing to show.
            if (error.url == view.url || error.url == source) { broken = true; loading = false; tellState(); broke(WebviewCause.Certificate, "", error.url) }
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

        /** `<input type="file">`. The page waits until it hears something, files or none, so it always does. */
        override fun onShowFileChooser(view: WebView, chosen: ValueCallback<Array<Uri>>, params: FileChooserParams): Boolean {
            val pick = Intent(Intent.ACTION_GET_CONTENT).addCategory(Intent.CATEGORY_OPENABLE)
            val kinds = kinds(params.acceptTypes)
            pick.type = kinds.singleOrNull() ?: "*/*"
            if (kinds.size > 1) pick.putExtra(Intent.EXTRA_MIME_TYPES, kinds.toTypedArray())
            if (params.mode == FileChooserParams.MODE_OPEN_MULTIPLE) pick.putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            try {
                web.visit(pick) { answer ->
                    val many = answer?.clipData?.let { c -> List(c.itemCount) { c.getItemAt(it).uri } }
                    val files = many ?: listOfNotNull(answer?.data)
                    chosen.onReceiveValue(if (files.isEmpty()) null else files.toTypedArray())
                }
            } catch (_: Failure) { chosen.onReceiveValue(null) }
            return true
        }

        /** What `accept` names, as the picker knows it: types stay, ".pdf" becomes its type, and what nothing knows means all. */
        private fun kinds(accept: Array<String>): kotlin.collections.List<String> {
            val named = accept.flatMap { it.split(',') }.map { it.trim().lowercase() }.filter { it.isNotEmpty() }
            val known = named.map { if ('/' in it) it else MimeTypeMap.getSingleton().getMimeTypeFromExtension(it.removePrefix(".")) }
            return if (known.any { it == null }) emptyList() else known.filterNotNull().distinct()
        }

        override fun onGeolocationPermissionsShowPrompt(origin: String, callback: GeolocationPermissions.Callback) {
            if (!rules.location) return callback.invoke(origin, false, false)
            web.ask(Manifest.permission.ACCESS_FINE_LOCATION) { yes -> callback.invoke(origin, yes, false) }
        }
    }

    override fun gone() {
        removeCallbacks(late)
        drop()
    }

    private fun drop() {
        val old = page ?: return
        page = null
        had = false
        returning = false
        title = ""
        come = false
        if (rules.private && --web.hidden == 0) CookieManager.getInstance().setAcceptCookie(true)
        removeView(old)
        old.destroy()
    }
}
