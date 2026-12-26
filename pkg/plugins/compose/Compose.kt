package blood

import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.text.Html
import android.webkit.MimeTypeMap

class ComposePlugin : Plugin(), ComposeCalls {
    private fun apps(uri: String) = activity.packageManager.queryIntentActivities(Intent(Intent.ACTION_SENDTO, Uri.parse(uri)), 0).map { it.activityInfo.packageName }.distinct()
    private fun someone(uri: String) = apps(uri).isNotEmpty()

    override suspend fun here(): ComposeEvent {
        val texts = (Build.VERSION.SDK_INT >= 33 && activity.packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY_MESSAGING)) || someone("smsto:")
        fun said(yes: Boolean) = if (yes) NativeHere.Yes else NativeHere.NoneHere
        return ComposeEvent.Here(ComposeHere(said(someone("mailto:")), said(texts)))
    }
    override suspend fun mail(mail: ComposeMail): ComposeEvent {
        val attached = ArrayList(mail.files.map { files.share(it) })
        val write = Intent(if (attached.size > 1) Intent.ACTION_SEND_MULTIPLE else Intent.ACTION_SEND)
            .putExtra(Intent.EXTRA_EMAIL, mail.to.toTypedArray()).putExtra(Intent.EXTRA_CC, mail.cc.toTypedArray()).putExtra(Intent.EXTRA_BCC, mail.bcc.toTypedArray())
            .putExtra(Intent.EXTRA_SUBJECT, mail.subject)
            .putExtra(Intent.EXTRA_TEXT, if (mail.html) Html.fromHtml(mail.body, Html.FROM_HTML_MODE_COMPACT) else mail.body)
        if (mail.html) write.putExtra(Intent.EXTRA_HTML_TEXT, mail.body)
        if (attached.size == 1) write.putExtra(Intent.EXTRA_STREAM, attached[0]) else if (attached.size > 1) write.putParcelableArrayListExtra(Intent.EXTRA_STREAM, attached)
        if (attached.isNotEmpty()) {
            write.clipData = ClipData.newRawUri("", attached[0]).apply { for (more in attached.drop(1)) addItem(ClipData.Item(more)) }
            write.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        // Only apps that take "mailto:" are offered, or every app that shares would be. A selector says that, but with a
        // type on the intent, which files need, it matches no app at all: then each mail app is named instead.
        val none = "No app on this phone writes email."
        if (attached.isEmpty()) {
            write.selector = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:"))
            return start(write, none)
        }
        write.type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(mail.files[0].substringAfterLast('.').lowercase()) ?: "application/octet-stream"
        val each = apps("mailto:").map { Intent(write).setPackage(it) }
        if (each.isEmpty()) throw Failure("unavailable", none)
        return start(if (each.size == 1) each[0] else Intent.createChooser(each[0], null).putExtra(Intent.EXTRA_INITIAL_INTENTS, each.drop(1).toTypedArray()), none)
    }
    override suspend fun message(message: ComposeMessage): ComposeEvent {
        val to = message.to; val body = message.body; val paths = message.files
        if (paths.isEmpty()) return start(Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:${Uri.encode(to.joinToString(";"), ";,+")}")).putExtra("sms_body", body), "This device cannot send messages.")
        val uri = files.share(paths[0])
        val write = Intent(Intent.ACTION_SEND).setType(MimeTypeMap.getSingleton().getMimeTypeFromExtension(paths[0].substringAfterLast('.').lowercase()) ?: "application/octet-stream")
            .putExtra(Intent.EXTRA_STREAM, uri).putExtra("sms_body", body).putExtra("address", to.joinToString(";")).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        write.clipData = ClipData.newRawUri("", uri)
        android.provider.Telephony.Sms.getDefaultSmsPackage(activity)?.let { write.setPackage(it) } ?: throw Failure("unavailable", "This device cannot send messages.")
        return start(write, "This device cannot send that file in a message.")
    }

    // Android does not say what became of it.
    private suspend fun start(intent: Intent, none: String): ComposeEvent {
        try { visit(intent) } catch (_: Failure) { throw Failure("unavailable", none) }
        return ComposeEvent.Done(ComposeOutcome.Unknown)
    }
}
