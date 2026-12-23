package blood

import android.content.ClipData
import android.content.ClipboardManager

class ClipboardModule : Module() {
    override fun setup() {
        val board = activity.getSystemService(ClipboardManager::class.java)
        on("copy") { board.setPrimaryClip(ClipData.newPlainText("", it.args.text())) }
        on("paste") { call ->
            val words = board.primaryClip?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.coerceToText(activity)?.toString()
            if (words.isNullOrEmpty()) throw Failure("missing", "There is no text on the clipboard.")
            call.reply("text") { text(words) }
        }
    }
}
