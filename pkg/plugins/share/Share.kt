package blood

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.webkit.MimeTypeMap
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

/** Hears which app the person chose. */
class Chosen : BroadcastReceiver() {
    companion object { var app = "" }
    @Suppress("DEPRECATION")
    override fun onReceive(context: Context, intent: Intent) { app = intent.getParcelableExtra<android.content.ComponentName>(Intent.EXTRA_CHOSEN_COMPONENT)?.packageName ?: "" }
}

class SharePlugin : Plugin(), ShareCalls {
    override suspend fun text(words: String) = share { putExtra(Intent.EXTRA_TEXT, words).type = "text/plain" }
    override suspend fun link(url: String) = text(url)
    override suspend fun file(path: String) = share {
        val at = this@SharePlugin.files.share(path)
        putExtra(Intent.EXTRA_STREAM, at)
        type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(path.substringAfterLast('.', "").lowercase()) ?: "application/octet-stream"
        clipData = ClipData.newRawUri("", at)
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
    override suspend fun files(paths: List<String>) = share(Intent.ACTION_SEND_MULTIPLE) {
        val at = ArrayList(paths.map { this@SharePlugin.files.share(it) })
        putParcelableArrayListExtra(Intent.EXTRA_STREAM, at)
        type = "*/*"
        clipData = ClipData.newRawUri("", at.firstOrNull())
        at.drop(1).forEach { uri -> clipData?.addItem(ClipData.Item(uri)) }
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
    private suspend fun share(action: String = Intent.ACTION_SEND, fill: Intent.() -> Unit): ShareEvent {
        val told = PendingIntent.getBroadcast(activity, 0, Intent(activity, Chosen::class.java), PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        Chosen.app = ""
        // Android does not say when the sheet closes without a choice, only that the app is in front again.
        visit(Intent.createChooser(Intent(action).apply(fill), null, told.intentSender))
        // Which app was chosen is told a moment later.
        suspendCoroutine { c -> Handler(Looper.getMainLooper()).postDelayed({ c.resume(Unit) }, 200) }
        return ShareEvent.Done(Chosen.app != "", Chosen.app)
    }
}
