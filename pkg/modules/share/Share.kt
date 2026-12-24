package blood

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.webkit.MimeTypeMap

/** Hears which app the person chose. */
class Chosen : BroadcastReceiver() {
    companion object { var app = "" }
    @Suppress("DEPRECATION")
    override fun onReceive(context: Context, intent: Intent) { app = intent.getParcelableExtra<android.content.ComponentName>(Intent.EXTRA_CHOSEN_COMPONENT)?.packageName ?: "" }
}

class ShareModule : Module() {
    override fun setup() {
        on("text") { share(it) { putExtra(Intent.EXTRA_TEXT, it.args.text()).type = "text/plain" } }
        on("link") { share(it) { putExtra(Intent.EXTRA_TEXT, it.args.text()).type = "text/plain" } }
        on("file") { share(it) {
            val path = it.args.text(); val at = files.share(path)
            putExtra(Intent.EXTRA_STREAM, at)
            type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(path.substringAfterLast('.', "").lowercase()) ?: "application/octet-stream"
            clipData = ClipData.newRawUri("", at)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        } }
        on("files") { share(it, Intent.ACTION_SEND_MULTIPLE) {
            val paths = List(it.args.int().coerceAtLeast(0)) { _ -> it.args.text() }
            val at = ArrayList(paths.map { path -> files.share(path) })
            putParcelableArrayListExtra(Intent.EXTRA_STREAM, at)
            type = "*/*"
            clipData = ClipData.newRawUri("", at.firstOrNull())
            at.drop(1).forEach { uri -> clipData?.addItem(ClipData.Item(uri)) }
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        } }
    }
    private fun share(call: Call, action: String = Intent.ACTION_SEND, fill: Intent.() -> Unit) {
        val told = PendingIntent.getBroadcast(activity, 0, Intent(activity, Chosen::class.java), PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        Chosen.app = ""
        // Android does not say when the sheet closes without a choice, only that the app is in front again.
        visit(Intent.createChooser(Intent(action).apply(fill), null, told.intentSender)) { native.later.postDelayed({ call.reply("done") { flag(Chosen.app != ""); text(Chosen.app) } }, 200) }
    }
}
