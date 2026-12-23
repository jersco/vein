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
    }
    private fun share(call: Call, fill: Intent.() -> Unit) {
        val told = PendingIntent.getBroadcast(activity, 0, Intent(activity, Chosen::class.java), PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        Chosen.app = ""
        // Android does not say when the sheet closes without a choice, only that the app is in front again.
        visit(Intent.createChooser(Intent(Intent.ACTION_SEND).apply(fill), null, told.intentSender)) { native.view.later.postDelayed({ call.reply("done") { flag(Chosen.app != ""); text(Chosen.app) } }, 200) }
    }
}
