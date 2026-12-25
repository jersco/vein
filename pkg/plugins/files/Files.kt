package blood

import android.content.Intent
import android.net.Uri
import android.webkit.MimeTypeMap
import java.nio.ByteBuffer
import java.nio.charset.CharacterCodingException

class FilesPlugin : Plugin(), FilesCalls {
    override suspend fun read(path: String) = aside { FilesEvent.Data(path, files.open(path).use { it.readBytes() }) }
    override suspend fun readText(path: String) = aside {
        val bytes = files.open(path).use { it.readBytes() }
        val text = try { Charsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(bytes)).toString() } catch (_: CharacterCodingException) { throw Failure("failed", "$path is not UTF-8 text.") }
        FilesEvent.Text(path, text.removePrefix("\uFEFF"))
    }
    override suspend fun write(path: String, bytes: ByteArray) = aside { files.write(path, bytes); FilesEvent.Done(path) }
    override suspend fun remove(path: String) = aside { files.at(path).deleteRecursively(); FilesEvent.Done(path) }
    override suspend fun list(folder: String) = aside {
        val found = if (folder.startsWith("asset:")) context.assets.list("assets/${folder.drop(6).trim('/')}".trim('/')).orEmpty().map { FilesEntry(it, 0L, !it.contains('.')) }
            else files.at(folder).listFiles()?.map { FilesEntry(it.name, if (it.isDirectory) 0L else it.length(), it.isDirectory) } ?: throw Failure("missing", "There is no folder $folder.")
        FilesEvent.Names(folder, found.sortedBy { it.name })
    }
    private fun mime(name: String) = ours(MimeTypeMap.getSingleton().getMimeTypeFromExtension(name.substringAfterLast('.', "").lowercase()) ?: "")
    // Android has names of its own for three kinds. A file is told by the name an iPhone and a browser give it, and the
    // picker is asked for both: asked only for theirs, it shows such a file greyed out.
    private val android = mapOf("text/csv" to "text/comma-separated-values", "application/xml" to "text/xml", "audio/wav" to "audio/x-wav")
    private fun ours(type: String) = android.entries.firstOrNull { it.value == type }?.key ?: type
    override suspend fun info(path: String) = aside {
        // What is in `assets` can be copied out only file by file.
        val folder = if (path.startsWith("asset:")) context.assets.list("assets/${path.drop(6).trim('/')}".trim('/')).orEmpty().isNotEmpty() else files.at(path).isDirectory
        val file = if (folder) null else files.at(path).takeIf { it.isFile }
        FilesEvent.Info(FilesInfo(path, folder || file != null, folder, file?.length() ?: 0L, if (file != null) mime(file.name) else "",
            if (path.startsWith("asset:")) 0.0 else files.at(path).lastModified() / 1000.0))
    }
    override suspend fun copy(from: String, to: String) = aside { relocate(from, to, false); FilesEvent.Done(to) }
    override suspend fun rename(from: String, to: String) = aside { relocate(from, to, true); FilesEvent.Done(to) }
    private fun relocate(from: String, to: String, moving: Boolean) {
        if (to.startsWith("asset:") || moving && from.startsWith("asset:")) throw Failure("denied", "Files in assets cannot be changed.")
        val old = files.at(from); val new = files.at(to)
        if (!old.exists()) throw Failure("missing", "There is no file $from.")
        if (new.exists()) throw Failure("failed", "There is already a file at $to.")
        // Copying would go round for ever.
        if (new.path.startsWith(old.path + "/")) throw Failure("failed", "A folder cannot go into itself.")
        new.parentFile?.mkdirs()
        if (moving && old.renameTo(new)) return
        // Beside it first: a copy that was cut off is never taken for the whole.
        val part = java.io.File("${new.path}.part")
        part.deleteRecursively()
        try { if (!old.copyRecursively(part) || !part.renameTo(new)) throw Failure("failed", "$to could not be written.") } finally { part.deleteRecursively() }
        if (moving) old.deleteRecursively()
    }
    override suspend fun pick(kinds: List<String>, many: Boolean): FilesEvent {
        val asked = kinds + kinds.mapNotNull { android[it] }
        val answer = visit(Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(asked.singleOrNull() ?: "*/*").putExtra(Intent.EXTRA_ALLOW_MULTIPLE, many)
            .apply { if (asked.size > 1) putExtra(Intent.EXTRA_MIME_TYPES, asked.toTypedArray()) })
        val from = uris(answer)
        if (from.isEmpty()) throw Failure("cancelled", "Nothing was picked.")
        return aside {
            FilesEvent.Picked(from.map {
                // A folder of its own, so that the path ends in the file's name.
                val path = files.take(it, "picked/${java.util.UUID.randomUUID().toString().take(8)}", own = true)
                val file = files.at(path)
                FilesPicked(path, file.name, file.length(), context.contentResolver.getType(it)?.let(::ours) ?: mime(file.name))
            })
        }
    }
    companion object {
        fun uris(answer: Intent?): List<Uri> = answer?.clipData?.let { c -> List(c.itemCount) { c.getItemAt(it).uri } } ?: listOfNotNull(answer?.data)
    }
}
