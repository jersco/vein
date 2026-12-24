package blood

import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.text.Html
import android.webkit.MimeTypeMap

class ComposeModule : Module() {
    private fun someone(uri: String) = activity.packageManager.queryIntentActivities(Intent(Intent.ACTION_SENDTO, Uri.parse(uri)), 0).isNotEmpty()

    override fun setup() {
        on("here") { call ->
            val texts = activity.packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY_MESSAGING) || someone("smsto:")
            call.reply("can") { flag(someone("mailto:")); flag(texts) }
        }
        on("mail") { call ->
            val a = call.args
            val to = a.list { a.text() }; val cc = a.list { a.text() }; val bcc = a.list { a.text() }
            val subject = a.text(); val body = a.text(); val html = a.flag(); val paths = a.list { a.text() }
            val attached = ArrayList(paths.map { files.share(it) })
            val write = Intent(if (attached.size > 1) Intent.ACTION_SEND_MULTIPLE else Intent.ACTION_SEND)
                .putExtra(Intent.EXTRA_EMAIL, to.toTypedArray()).putExtra(Intent.EXTRA_CC, cc.toTypedArray()).putExtra(Intent.EXTRA_BCC, bcc.toTypedArray())
                .putExtra(Intent.EXTRA_SUBJECT, subject)
                .putExtra(Intent.EXTRA_TEXT, if (html) Html.fromHtml(body, Html.FROM_HTML_MODE_COMPACT) else body)
                .setType(if (attached.isEmpty()) "message/rfc822" else MimeTypeMap.getSingleton().getMimeTypeFromExtension(paths[0].substringAfterLast('.').lowercase()) ?: "application/octet-stream")
            if (html) write.putExtra(Intent.EXTRA_HTML_TEXT, body)
            if (attached.size == 1) write.putExtra(Intent.EXTRA_STREAM, attached[0]) else if (attached.size > 1) write.putParcelableArrayListExtra(Intent.EXTRA_STREAM, attached)
            if (attached.isNotEmpty()) {
                write.clipData = ClipData.newRawUri("", attached[0]).apply { for (more in attached.drop(1)) addItem(ClipData.Item(more)) }
                write.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            // Only apps that take "mailto:" are offered, or every app that shares would be.
            write.selector = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:"))
            start(call, write, "No app on this phone writes email.")
        }
        on("message") { call ->
            val a = call.args
            val to = a.list { a.text() }; val body = a.text(); val paths = a.list { a.text() }
            if (paths.isEmpty()) start(call, Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:${Uri.encode(to.joinToString(";"), ";,+")}")).putExtra("sms_body", body), "This device cannot send messages.")
            else {
                val uri = files.share(paths[0])
                val write = Intent(Intent.ACTION_SEND).setType(MimeTypeMap.getSingleton().getMimeTypeFromExtension(paths[0].substringAfterLast('.').lowercase()) ?: "application/octet-stream")
                    .putExtra(Intent.EXTRA_STREAM, uri).putExtra("sms_body", body).putExtra("address", to.joinToString(";")).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                write.clipData = ClipData.newRawUri("", uri)
                android.provider.Telephony.Sms.getDefaultSmsPackage(activity)?.let { write.setPackage(it) } ?: throw Failure("unavailable", "This device cannot send messages.")
                start(call, write, "This device cannot send that file in a message.")
            }
        }
    }

    // Android does not say what became of it.
    private fun start(call: Call, intent: Intent, none: String) {
        try { visit(intent) { call.reply("done") { int(3) } } } catch (_: Failure) { throw Failure("unavailable", none) }
    }
}
