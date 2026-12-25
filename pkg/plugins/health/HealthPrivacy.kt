package blood

import android.app.Activity
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowInsetsController
import android.webkit.RenderProcessGoneDetail
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import org.json.JSONObject

/**
 * What Health Connect's permission screen opens when a person taps the privacy policy there: the page app.json names as
 * "privacy_policy", which Google Play wants to be the one on the store's page. Only the system can open it (plugin.json).
 */
class HealthPrivacy : Activity() {
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        val address = JSONObject(assets.open("app.json").use { String(it.readBytes()) }).optString("privacy_policy")
        // A build to try things with may have none: then the app opens, as for any other way in.
        if (!address.startsWith("https://")) { startActivity(Intent(this, BloodActivity::class.java)); finish(); return }
        val page = WebView(this)
        page.settings.javaScriptEnabled = true
        page.settings.domStorageEnabled = true
        page.settings.allowFileAccess = false
        page.settings.allowContentAccess = false
        page.webViewClient = object : WebViewClient() {
            // An address to write to, or a number, is the business of another app.
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                if (request.url.scheme == "https") return false
                if (request.url.scheme == "mailto" || request.url.scheme == "tel") runCatching { startActivity(Intent(Intent.ACTION_VIEW, request.url)) }
                return true
            }
            override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean { finish(); return true }
        }
        // A web view takes no padding, so what keeps it clear of the system's bars is around it.
        val frame = FrameLayout(this)
        frame.fitsSystemWindows = true
        frame.addView(page)
        setContentView(frame)
        // The bars' icons dark, on a page taken to be light.
        if (Build.VERSION.SDK_INT >= 30) {
            val light = WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS or WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS
            window.insetsController?.setSystemBarsAppearance(light, light)
        }
        page.loadUrl(address)
    }
}
