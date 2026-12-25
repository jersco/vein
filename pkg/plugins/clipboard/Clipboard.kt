package blood

import android.content.ClipData
import android.content.ClipboardManager

class ClipboardPlugin : Plugin(), ClipboardCalls {
    private val board get() = context.getSystemService(ClipboardManager::class.java)

    override suspend fun copy(words: String) { board.setPrimaryClip(ClipData.newPlainText("", words)) }
    override suspend fun paste(): ClipboardEvent {
        val words = board.primaryClip?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.coerceToText(context)?.toString()
        if (words.isNullOrEmpty()) throw Failure("missing", "There is no text on the clipboard.")
        return ClipboardEvent.Text(words)
    }
    // Another app reads the file through the app's own provider, which lets it for as long as it is on the clipboard.
    override suspend fun copyPicture(path: String) { board.setPrimaryClip(ClipData.newUri(context.contentResolver, "", files.share(path))) }
    override suspend fun pastePicture(): ClipboardEvent {
        val uri = board.primaryClip?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.uri
        if (uri == null || context.contentResolver.getType(uri)?.startsWith("image/") != true) throw Failure("missing", "There is no picture on the clipboard.")
        return aside { ClipboardEvent.Picture(files.take(uri, "pasted")) }
    }
}
