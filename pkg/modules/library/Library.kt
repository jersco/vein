package blood

import android.content.ContentValues
import android.os.Environment
import android.provider.MediaStore
import android.webkit.MimeTypeMap

class LibraryModule : Module() {
    override fun setup() {
        on("save") { call ->
            val path = call.args.text(); val album = call.args.text()
            work(call) {
                val file = files.at(path)
                if (!file.exists()) throw Failure("missing", "There is no file $path.")
                val type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(file.extension.lowercase()) ?: "image/jpeg"
                val video = type.startsWith("video/")
                val shelf = if (video) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                val folder = (if (video) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES) + if (album.isEmpty()) "" else "/${album.replace('/', '-')}"
                val about = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, file.name)
                    put(MediaStore.MediaColumns.MIME_TYPE, type)
                    put(MediaStore.MediaColumns.RELATIVE_PATH, folder)
                    put(MediaStore.MediaColumns.IS_PENDING, 1)
                }
                val store = activity.contentResolver
                val at = store.insert(shelf, about) ?: throw Failure("failed", "The library did not take $path.")
                try {
                    (store.openOutputStream(at) ?: throw Failure("failed", "The library did not take $path.")).use { to -> file.inputStream().use { it.copyTo(to) } }
                    store.update(at, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
                } catch (e: Exception) {
                    store.delete(at, null, null)
                    throw e
                }
                call.reply("saved") { text(path) }
            }
        }
    }
}
