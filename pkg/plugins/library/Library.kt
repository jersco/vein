package blood

import android.Manifest
import android.app.PendingIntent
import android.content.ContentUris
import android.content.ContentValues
import android.content.pm.PackageManager
import android.database.Cursor
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import java.io.ByteArrayOutputStream
import java.io.File
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

class LibraryPlugin : Plugin(), LibraryCalls {
    override suspend fun save(path: String, album: String): LibraryEvent = aside {
        if (album.isEmpty()) throw Failure("failed", "library.save needs the name of an album: photos.save adds one without.")
        val file = files.at(path)
        if (!file.exists()) throw Failure("missing", "There is no file $path.")
        val type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(file.extension.lowercase()) ?: "image/jpeg"
        val video = type.startsWith("video/")
        val shelf = if (video) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val folder = (if (video) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES) + "/${album.replace('/', '-')}"
        val about = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, file.name)
            put(MediaStore.MediaColumns.MIME_TYPE, type)
            put(MediaStore.MediaColumns.RELATIVE_PATH, folder)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val store = context.contentResolver
        val at = store.insert(shelf, about) ?: throw Failure("failed", "The library did not take $path.")
        try {
            (store.openOutputStream(at) ?: throw Failure("failed", "The library did not take $path.")).use { to -> file.inputStream().use { it.copyTo(to) } }
            store.update(at, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
        } catch (e: Exception) {
            store.delete(at, null, null)
            throw e
        }
        LibraryEvent.Saved(path)
    }

    // Reading

    // Only an app that declares them asks: Google Play wants a reason from every app that does, and one that only saves
    // has none.
    private fun declared(): List<String> {
        val all = context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS).requestedPermissions.orEmpty()
        val wanted = if (Build.VERSION.SDK_INT >= 33) listOf(Manifest.permission.READ_MEDIA_IMAGES, Manifest.permission.READ_MEDIA_VIDEO) +
            (if (Build.VERSION.SDK_INT >= 34) listOf(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) else emptyList())
            else listOf(Manifest.permission.READ_EXTERNAL_STORAGE)
        return wanted.filter { it in all }
    }
    private fun held(name: String) = context.checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED
    /** What the app sees now: all, some, or with null nothing. */
    private fun seen(): NativeAccess? {
        if (Build.VERSION.SDK_INT < 33) return if (held(Manifest.permission.READ_EXTERNAL_STORAGE)) NativeAccess.Allowed else null
        if (held(Manifest.permission.READ_MEDIA_IMAGES) || held(Manifest.permission.READ_MEDIA_VIDEO)) return NativeAccess.Allowed
        return if (Build.VERSION.SDK_INT >= 34 && held(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED)) NativeAccess.Partly else null
    }
    private fun names(): Array<String> {
        val names = declared()
        if (names.isEmpty()) throw Failure("unavailable", "To show the library, add READ_MEDIA_IMAGES, READ_MEDIA_VIDEO, READ_MEDIA_VISUAL_USER_SELECTED and READ_EXTERNAL_STORAGE to android.permissions in app.json.")
        return names.toTypedArray()
    }
    private fun may(): NativeAccess = seen() ?: if (canAsk(*names())) NativeAccess.CanAsk else NativeAccess.SettingsOnly
    private suspend fun asked(): NativeAccess {
        allow(*names())
        return may()
    }
    private suspend fun read() {
        if (seen() == null) { asked(); if (seen() == null) throw Failure("denied", "The app may not see your photos.") }
    }

    override suspend fun here() = LibraryEvent.Here(if (declared().isEmpty()) NativeHere.NotSetUp else NativeHere.Yes)
    override suspend fun access(): LibraryEvent = LibraryEvent.Access(may())
    // With some pictures chosen, asking again would show the choice each time: `choose` is for that.
    override suspend fun ask(): LibraryEvent = LibraryEvent.Access(seen() ?: asked())
    // Asking again is how Android shows the choice of pictures again.
    override suspend fun choose(): LibraryEvent = LibraryEvent.Access(if (seen() == NativeAccess.Allowed) NativeAccess.Allowed else asked())

    // Changing. Android asks the person about other apps' files, with a screen of its own. Android 10 has that question
    // too, but its delete only forgets the file and leaves it lying there. So on 10 the app keeps the older kind of access
    // to the storage (plugin.json), for which the person is asked once, and then changes the files itself.

    private suspend fun agree(question: PendingIntent) {
        val answer = suspendCoroutine { c -> visit(question.intentSender) { c.resume(it) } }
        if (answer == null) throw Failure("cancelled", "The person said no.")
    }
    /** Before Android 10 changes `items`: nothing to ask for what the app saved itself. */
    private suspend fun mayChange(items: List<Uri>) {
        if (aside { items.all { first(it, MediaStore.MediaColumns.OWNER_PACKAGE_NAME) == context.packageName } }) return
        // An app that was updated to this on the phone may not have got the older access: a reinstall gives it.
        if (!Environment.isExternalStorageLegacy()) throw Failure("failed", "Android 10 does not let this app change other apps' pictures until it is installed anew.")
        if (!allow(Manifest.permission.WRITE_EXTERNAL_STORAGE)) throw Failure("denied", "The app may not change your photos.")
    }
    private fun first(at: Uri, column: String): String? = context.contentResolver.query(at, arrayOf(column), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) else null }
    /** Those of `ids` that are there, each with where it is. */
    private suspend fun existing(ids: List<String>): List<Pair<String, Uri>> = aside {
        ids.map { it to uri(it) }.filter { (_, at) -> context.contentResolver.query(at, arrayOf(MediaStore.MediaColumns._ID), null, null, null)?.use { it.moveToFirst() } == true }
    }.ifEmpty { throw Failure("missing", "There is no such item.") }

    override suspend fun delete(ids: List<String>): LibraryEvent {
        read()
        val items = existing(ids)
        // Where each lies, to see afterwards that it is gone.
        val paths = aside { items.map { (_, at) -> first(at, MediaStore.MediaColumns.DATA) } }
        if (Build.VERSION.SDK_INT >= 30) agree(MediaStore.createDeleteRequest(context.contentResolver, items.map { it.second }))
        else {
            mayChange(items.map { it.second })
            aside { for ((_, at) in items) context.contentResolver.delete(at, null, null) }
        }
        // `Deleted` names only what is really gone, from the library and from the storage.
        val gone = aside { items.indices.filter { first(items[it].second, MediaStore.MediaColumns._ID) == null && paths[it]?.let { path -> File(path).exists() } != true }.map { items[it].first } }
        if (gone.isEmpty()) throw Failure("failed", "Android did not delete it.")
        return LibraryEvent.Deleted(gone)
    }

    override suspend fun favorite(id: String, on: Boolean): LibraryEvent {
        read()
        if (Build.VERSION.SDK_INT < 30) throw Failure("unavailable", "Android 10 has no favorites.")
        agree(MediaStore.createFavoriteRequest(context.contentResolver, existing(listOf(id)).map { it.second }, on))
        return LibraryEvent.Changed
    }

    // An album is a folder here: what goes into one moves there.
    override suspend fun addTo(album: String, ids: List<String>): LibraryEvent {
        read()
        val folder = aside {
            if (album.isEmpty()) null else query(album, arrayOf(MediaStore.MediaColumns.RELATIVE_PATH)).use { if (it.moveToFirst()) it.getString(0) else null }
        } ?: throw Failure("missing", "There is no such album.")
        val items = existing(ids).map { it.second }
        if (Build.VERSION.SDK_INT >= 30) agree(MediaStore.createWriteRequest(context.contentResolver, items)) else mayChange(items)
        val move = ContentValues().apply { put(MediaStore.MediaColumns.RELATIVE_PATH, folder) }
        for (at in items) {
            try { aside { context.contentResolver.update(at, move, null, null) } }
            catch (e: IllegalArgumentException) { throw Failure("failed", "Android does not let this one go into that folder.") }
        }
        return LibraryEvent.Changed
    }

    private val everything: Uri get() = MediaStore.Files.getContentUri("external")
    private val kinds = "${MediaStore.Files.FileColumns.MEDIA_TYPE} IN (${MediaStore.Files.FileColumns.MEDIA_TYPE_IMAGE}, ${MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO})"
    private fun query(album: String, columns: Array<String>): Cursor {
        val where = if (album.isEmpty()) kinds else "$kinds AND ${MediaStore.MediaColumns.BUCKET_ID} = ?"
        return context.contentResolver.query(everything, columns, where, if (album.isEmpty()) null else arrayOf(album),
            "${MediaStore.MediaColumns.DATE_ADDED} DESC, ${MediaStore.MediaColumns._ID} DESC") ?: throw Failure("failed", "The library did not answer.")
    }
    /** An item's id says what kind it is: the two kinds are looked up in different places. */
    private fun id(kind: Int, row: Long) = "$kind-$row"
    private fun uri(id: String): Uri {
        val row = id.substringAfter('-').toLongOrNull() ?: throw Failure("missing", "There is no such item.")
        val video = id.substringBefore('-') == "${MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO}"
        return ContentUris.withAppendedId(if (video) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI, row)
    }

    override suspend fun albums(): LibraryEvent {
        read()
        return aside {
            val titles = LinkedHashMap<String, Triple<String, Long, String>>()
            query("", arrayOf(MediaStore.MediaColumns._ID, MediaStore.Files.FileColumns.MEDIA_TYPE, MediaStore.MediaColumns.BUCKET_ID, MediaStore.MediaColumns.BUCKET_DISPLAY_NAME)).use { c ->
                while (c.moveToNext()) {
                    val album = c.getString(2) ?: continue
                    val before = titles[album]
                    // Files that lie at the top of the storage are in a folder without a name.
                    titles[album] = if (before == null) Triple(c.getString(3) ?: "Other", 1L, id(c.getInt(1), c.getLong(0))) else before.copy(second = before.second + 1)
                }
            }
            LibraryEvent.Albums(titles.map { (album, about) -> LibraryAlbum(album, about.first, about.second, about.third) })
        }
    }

    override suspend fun page(album: String, from: Long, count: Long): LibraryEvent {
        read()
        return aside {
            val columns = arrayOf(MediaStore.MediaColumns._ID, MediaStore.Files.FileColumns.MEDIA_TYPE, MediaStore.MediaColumns.WIDTH, MediaStore.MediaColumns.HEIGHT,
                MediaStore.MediaColumns.ORIENTATION, MediaStore.MediaColumns.DATE_TAKEN, MediaStore.MediaColumns.DATE_ADDED, MediaStore.MediaColumns.DURATION) +
                // Android 10 has no favorites, and refuses to be asked about them.
                (if (Build.VERSION.SDK_INT >= 30) arrayOf(MediaStore.MediaColumns.IS_FAVORITE) else emptyArray())
            query(album, columns).use { c ->
                val start = from.coerceIn(0, c.count.toLong()).toInt(); val end = minOf(c.count.toLong(), start + maxOf(0, count)).toInt()
                val items = (start until end).map { i ->
                    c.moveToPosition(i)
                    val kind = c.getInt(1); val turned = c.getInt(4) % 180 != 0
                    val taken = c.getLong(5)
                    LibraryItem(id(kind, c.getLong(0)), kind == MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO, c.getLong(if (turned) 3 else 2), c.getLong(if (turned) 2 else 3),
                        if (taken > 0) taken / 1000 else c.getLong(6), c.getLong(7) / 1000.0, Build.VERSION.SDK_INT >= 30 && c.getInt(8) == 1)
                }
                LibraryEvent.Page(album, start.toLong(), items, end < c.count)
            }
        }
    }

    override suspend fun copy(id: String): LibraryEvent {
        read()
        return aside {
            val path = try { files.take(uri(id), "library") } catch (e: java.io.IOException) { throw Failure("missing", "There is no such item.") }
            LibraryEvent.Copied(id, path)
        }
    }

    override fun picture(key: String, width: Int, height: Int): ByteArray? {
        if (seen() == null) return null
        val small = context.contentResolver.loadThumbnail(uri(key), android.util.Size(width, height), null)
        return ByteArrayOutputStream().also { small.compress(Bitmap.CompressFormat.JPEG, 85, it) }.toByteArray()
    }
}
