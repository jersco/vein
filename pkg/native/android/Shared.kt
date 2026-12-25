package blood

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import java.io.File
import java.io.FileNotFoundException

/** Lets another app read one of this app's files, when the app hands it over. */
class Shared : ContentProvider() {
    companion object {
        private fun roots(context: Context) = mapOf("files" to context.filesDir, "cache" to context.cacheDir)
        fun address(context: Context, file: File): Uri {
            val (name, root) = roots(context).entries.first { file.canonicalPath.startsWith(it.value.canonicalPath + "/") }
            return Uri.Builder().scheme("content").authority("${context.packageName}.shared").appendPath(name).appendEncodedPath(Uri.encode(file.canonicalPath.removePrefix(root.canonicalPath + "/"), "/")).build()
        }
    }
    private fun file(uri: Uri): File {
        val parts = uri.pathSegments; val root = roots(context!!)[parts.firstOrNull()] ?: throw FileNotFoundException()
        val file = File(root, parts.drop(1).joinToString("/")).canonicalFile
        if (!file.path.startsWith(root.canonicalPath + "/")) throw FileNotFoundException()
        return file
    }
    override fun onCreate() = true
    override fun getType(uri: Uri): String = MimeTypeMap.getSingleton().getMimeTypeFromExtension(file(uri).extension.lowercase()) ?: "application/octet-stream"
    override fun query(uri: Uri, columns: Array<out String>?, where: String?, args: Array<out String>?, order: String?): Cursor {
        val f = file(uri); val names = columns ?: arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE)
        return MatrixCursor(names).apply { addRow(names.map { when (it) { OpenableColumns.DISPLAY_NAME -> f.name; OpenableColumns.SIZE -> f.length(); else -> null } }) }
    }
    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        val write = mode.contains('w')
        return ParcelFileDescriptor.open(file(uri), if (write) ParcelFileDescriptor.MODE_WRITE_ONLY or ParcelFileDescriptor.MODE_CREATE or ParcelFileDescriptor.MODE_TRUNCATE else ParcelFileDescriptor.MODE_READ_ONLY)
    }
    override fun insert(uri: Uri, values: ContentValues?) = null
    override fun delete(uri: Uri, where: String?, args: Array<out String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, where: String?, args: Array<out String>?) = 0
}
