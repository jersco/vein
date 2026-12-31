package blood

import android.content.Context
import android.net.Uri
import android.provider.OpenableColumns
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream
import java.util.UUID

/**
 * How plugins name files. A path is relative to the app's documents, `tmp:` paths are temporary, and `asset:` paths are
 * files in the app's `assets` folder.
 */
class Files(private val context: Context) {
    val documents = File(context.filesDir, "documents").apply { mkdirs() }
    private val temporary = File(context.cacheDir, "tmp").apply { mkdirs() }

    /** A place on disk. For a file in `assets` it is a copy, which is made the first time. */
    fun at(path: String): File {
        if (path.startsWith("asset:")) {
            val name = path.drop(6).trim('/'); val copies = File(context.cacheDir, "assets-${context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime}"); val copy = File(copies, name).canonicalFile
            if (copy != copies.canonicalFile && !copy.path.startsWith(copies.canonicalPath + "/")) throw Failure("denied", "$path is outside the app's folder.")
            if (!copy.exists()) {
                copy.parentFile?.mkdirs()
                val part = File("${copy.path}.part")
                try { open(path).use { from -> part.outputStream().use(from::copyTo) } } catch (_: IOException) { return copy }
                part.renameTo(copy)
            }
            return copy
        }
        val root = if (path.startsWith("tmp:")) temporary else documents
        val file = File(root, path.removePrefix("tmp:")).canonicalFile
        if (file != root.canonicalFile && !file.path.startsWith(root.canonicalPath + "/")) throw Failure("denied", "$path is outside the app's folder.")
        return file
    }
    fun open(path: String): InputStream = try {
        if (path.startsWith("asset:")) context.assets.open("assets/${path.drop(6).trim('/')}") else at(path).inputStream()
    } catch (_: FileNotFoundException) { throw Failure("missing", "There is no file $path.") }
    fun write(path: String, data: ByteArray) = write(path) { it.write(data) }
    /** In one step: the old file stays until the new one is complete. */
    fun write(path: String, fill: (java.io.OutputStream) -> Unit) {
        if (path.startsWith("asset:")) throw Failure("denied", "Files in assets cannot be changed.")
        val file = at(path); val part = File("${file.path}.part")
        file.parentFile?.mkdirs()
        try { part.outputStream().use(fill); if (!part.renameTo(file)) throw IOException("$path could not be written.") } finally { part.delete() }
    }
    /** Copies what another app gave to a temporary file, and returns its path. */
    fun take(uri: Uri, folder: String, own: Boolean = false): String {
        var name = context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) else null } ?: "file"
        name = name.replace('/', '-').filter { it != '\u001E' && it != '\u001F' }
        // These two are folders.
        if (name.isEmpty() || name == "." || name == "..") name = "file"
        val path = "tmp:$folder/${if (own) "" else UUID.randomUUID().toString().take(8) + "-"}$name"
        write(path) { to -> (context.contentResolver.openInputStream(uri) ?: throw Failure("missing", "$name is gone.")).use { it.copyTo(to) } }
        return path
    }
    /** A copy of what was dragged in, under its own name: two of one name are two folders. */
    fun dropped(uri: Uri) = take(uri, "dropped/${UUID.randomUUID().toString().take(8)}", own = true)
    /** An address other apps can read this file at, for as long as they were given it. */
    fun share(path: String): Uri {
        val file = at(path)
        if (!file.exists()) throw Failure("missing", "There is no file $path.")
        return Shared.address(context, file)
    }
}
