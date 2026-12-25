// Files, words and links dragged in from another app: see `pkg/ui/drop.blood`. An app hears of them in split screen,
// or wherever else Android lets one app drag to another.
package blood

import android.content.ClipData
import android.content.ClipDescription
import android.provider.DocumentsContract
import android.util.Log
import android.view.DragEvent
import kotlin.concurrent.thread
import kotlin.math.roundToInt

// `ui.EV_CARRY`, and what happened.
private const val Carry = 271
private const val CarryOver = 0
private const val CarryAway = 1
private const val CarryDrop = 2

private val uti = mapOf("image/png" to "public.png", "image/jpeg" to "public.jpeg", "application/pdf" to "com.adobe.pdf", "text/plain" to "public.plain-text", "application/json" to "public.json", "text/csv" to "public.comma-separated-values-text", "application/zip" to "public.zip-archive")
private val wider = mapOf("image" to "public.image", "video" to "public.movie", "audio" to "public.audio", "text" to "public.text")

/** What a file of a MIME type is, as `View.on_drop` may name it. */
private fun conforms(mime: String) = listOfNotNull(mime, uti[mime], wider[mime.substringBefore('/')], "public.item", "public.data").joinToString(" ")

private fun clean(words: String) = words.replace("\u001E", "").replace("\u001F", "")
private fun thing(sort: Char, types: String, value: String = "") = "$sort ${clean(types)}\u001F${clean(value)}"
private fun addressItem(value: String = "") = thing('l', "public.url", value)
private fun wordsItem(value: String = "") = thing('w', "public.plain-text", value)

private fun BloodView.carry(what: Int, x: Float, y: Float, things: List<String>) =
    send(Carry, what, (x / scale * 16).roundToInt(), (y / scale * 16).roundToInt(), things.joinToString("\u001E").toByteArray())

/** What is held, as far as Android tells before it is let go: the kinds of all of it together. */
private fun held(d: ClipDescription): List<String> {
    val all = (0 until d.mimeTypeCount).map { d.getMimeType(it) }
    val addresses = all.filter { it == ClipDescription.MIMETYPE_TEXT_URILIST || it == "text/x-uri" }
    val files = all - addresses.toSet() - listOf(ClipDescription.MIMETYPE_TEXT_PLAIN, ClipDescription.MIMETYPE_TEXT_HTML, DocumentsContract.Document.MIME_TYPE_DIR).toSet()
    return when {
        files.isNotEmpty() -> files.map { thing('f', conforms(it)) }
        addresses.isNotEmpty() -> listOf(addressItem())
        all.any { it == ClipDescription.MIMETYPE_TEXT_PLAIN || it == ClipDescription.MIMETYPE_TEXT_HTML } -> listOf(wordsItem())
        else -> emptyList()
    }
}

internal fun BloodView.dragged(e: DragEvent): Boolean {
    when (e.action) {
        DragEvent.ACTION_DRAG_STARTED -> return true
        DragEvent.ACTION_DRAG_LOCATION -> e.clipDescription?.let { carry(CarryOver, e.x, e.y, held(it)) }
        DragEvent.ACTION_DRAG_EXITED, DragEvent.ACTION_DRAG_ENDED -> carry(CarryAway, 0f, 0f, emptyList())
        DragEvent.ACTION_DROP -> return dropped(e.clipData ?: return false, e, e.x, e.y)
    }
    return true
}

/** Takes what was let go, when the target there takes it. Files are copied off the main thread, and the app hears when
 *  all of them are there. */
private fun BloodView.dropped(clip: ClipData, e: DragEvent, x: Float, y: Float): Boolean {
    val resolver = activity.contentResolver
    val there = ArrayList<String>()
    val files = ArrayList<Pair<android.net.Uri, String>>()
    for (i in 0 until clip.itemCount) {
        val item = clip.getItemAt(i)
        val uri = item.uri
        when (uri?.scheme) {
            "content" -> {
                val mime = resolver.getType(uri) ?: "application/octet-stream"
                if (mime != DocumentsContract.Document.MIME_TYPE_DIR) files.add(uri to mime)
            }
            "http", "https" -> there.add(addressItem(uri.toString()))
            else -> {
                val text = item.coerceToText(activity)?.toString() ?: continue
                val address = clip.description.hasMimeType(ClipDescription.MIMETYPE_TEXT_URILIST) && text.startsWith("http")
                there.add(if (address) addressItem(text) else wordsItem(text))
            }
        }
    }
    // Asked again with what is really there: a text file looks like words until now.
    carry(CarryOver, x, y, there + files.map { thing('f', conforms(it.second)) })
    if (!takesDrop) { carry(CarryAway, 0f, 0f, emptyList()); return false }
    if (files.isEmpty()) return carry(CarryDrop, x, y, there)
    val permission = activity.requestDragAndDropPermissions(e)
    thread {
        val copied = files.mapNotNull { (uri, mime) ->
            try { thing('f', conforms(mime), native.files.dropped(uri)) } catch (error: Exception) { Log.w("Blood", error); null }
        }
        permission?.release()
        later.post { carry(CarryDrop, x, y, there + copied) }
    }
    return true
}
