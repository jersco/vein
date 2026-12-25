package blood

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.util.Log

/** What another app shares with this one. */
class ReceivePlugin : Plugin() {
    override fun intent(intent: Intent) {
        if (intent.action != Intent.ACTION_SEND && intent.action != Intent.ACTION_SEND_MULTIPLE) return
        // Once: Android keeps the intent when it starts the app again, from the list of recent apps too.
        if (intent.getBooleanExtra(TAKEN, false) || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        intent.putExtra(TAKEN, true)
        val words = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString().orEmpty().trim()
        val link = if (words.startsWith("http://") || words.startsWith("https://")) words.takeIf { ' ' !in it && '\n' !in it }.orEmpty() else ""
        val given = if (intent.action == Intent.ACTION_SEND) listOfNotNull(one(intent)) else many(intent)
        // Only what an app hands over as content. A path, or an address in this app's own store, would let another app
        // have this one read its own files.
        // The host, as an authority may carry a user's number in front of it: "0@the.app.shared".
        val uris = given.filter { it.scheme == "content" && it.host?.startsWith(context.packageName) != true }
        // Copying a video takes a while.
        Thread {
            val copies = uris.mapNotNull { try { files.take(it, "received") } catch (e: Exception) { Log.w("Blood", e); null } }
            if (copies.size < uris.size) emit(ReceiveEvent.Failed(Failure("failed", "Some of what was shared could not be read.")))
            val text = if (link == "") words else ""
            if (text != "" || link != "" || copies.isNotEmpty()) emit(ReceiveEvent.Got(ReceiveShared(text, link, copies)))
        }.start()
    }
    @Suppress("DEPRECATION")
    private fun one(intent: Intent): Uri? = if (Build.VERSION.SDK_INT >= 33) intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java) else intent.getParcelableExtra(Intent.EXTRA_STREAM)
    @Suppress("DEPRECATION")
    private fun many(intent: Intent): List<Uri> = (if (Build.VERSION.SDK_INT >= 33) intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java) else intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)) ?: emptyList()

    private companion object { const val TAKEN = "blood.taken" }
}
