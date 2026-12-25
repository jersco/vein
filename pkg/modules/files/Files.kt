package blood

import android.content.Intent
import android.net.Uri

class FilesPlugin : Plugin(), FilesCalls {
    override suspend fun read(path: String) = aside { FilesEvent.Data(path, files.open(path).use { it.readBytes() }) }
    override suspend fun write(path: String, bytes: ByteArray) = aside { files.write(path, bytes); FilesEvent.Done(path) }
    override suspend fun remove(path: String) = aside { files.at(path).deleteRecursively(); FilesEvent.Done(path) }
    override suspend fun list(folder: String) = aside {
        val found = if (folder.startsWith("asset:")) context.assets.list("assets/${folder.drop(6).trim('/')}".trim('/')).orEmpty().map { FilesEntry(it, 0L, !it.contains('.')) }
            else files.at(folder).listFiles()?.map { FilesEntry(it.name, if (it.isDirectory) 0L else it.length(), it.isDirectory) } ?: throw Failure("missing", "There is no folder $folder.")
        FilesEvent.Names(folder, found.sortedBy { it.name })
    }
    override suspend fun pick(kinds: List<String>, many: Boolean): FilesEvent {
        val types = kinds.mapNotNull(::type)
        val answer = visit(Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(types.singleOrNull() ?: "*/*").putExtra(Intent.EXTRA_ALLOW_MULTIPLE, many)
            .apply { if (types.size > 1) putExtra(Intent.EXTRA_MIME_TYPES, types.toTypedArray()) })
        val from = uris(answer)
        if (from.isEmpty()) throw Failure("cancelled", "Nothing was picked.")
        return aside { FilesEvent.Picked(from.map { files.take(it, "picked") }) }
    }
    /** Apple's names for kinds of files, which apps give, as Android's. */
    private fun type(name: String): String? = when (name) {
        "public.image" -> "image/*"; "public.png" -> "image/png"; "public.jpeg" -> "image/jpeg"; "public.movie", "public.video" -> "video/*"; "public.audio" -> "audio/*"
        "com.adobe.pdf" -> "application/pdf"; "public.text" -> "text/*"; "public.plain-text" -> "text/plain"; "public.comma-separated-values-text" -> "text/csv"; "public.json" -> "application/json"
        "public.zip-archive" -> "application/zip"; "public.html" -> "text/html"; "public.item", "public.data", "public.content" -> "*/*"
        else -> if (name.contains('/')) name else null
    }
    companion object {
        fun uris(answer: Intent?): List<Uri> = answer?.clipData?.let { c -> List(c.itemCount) { c.getItemAt(it).uri } } ?: listOfNotNull(answer?.data)
    }
}
