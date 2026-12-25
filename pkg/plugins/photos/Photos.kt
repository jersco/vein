package blood

import android.content.ContentValues
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Environment
import android.os.ext.SdkExtensions
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import java.util.UUID
import kotlin.math.roundToInt

class PhotosPlugin : Plugin(), PhotosCalls {
    override suspend fun pick(limit: Long, what: PhotosMedia): PhotosEvent {
        val found = choose(limit, what)
        return aside { PhotosEvent.Picked(found.map { (path, video) -> if (video) film(path) else picture(path) }) }
    }

    // An app may add to the person's pictures without any permission, from Android 10.
    override suspend fun save(path: String): PhotosEvent = aside {
        val file = files.at(path)
        if (!file.exists()) throw Failure("missing", "There is no file $path.")
        val type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(file.extension.lowercase()) ?: "image/jpeg"
        val video = type.startsWith("video/")
        val shelf = if (video) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val about = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, file.name)
            put(MediaStore.MediaColumns.MIME_TYPE, type)
            put(MediaStore.MediaColumns.RELATIVE_PATH, if (video) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES)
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
        PhotosEvent.Saved(path)
    }

    override suspend fun frame(path: String, seconds: Double, longest: Long): PhotosEvent = aside {
        val file = files.at(path)
        if (!file.exists()) throw Failure("missing", "There is no such video.")
        val reader = MediaMetadataRetriever()
        val still = try {
            reader.setDataSource(file.path)
            reader.getFrameAtTime((maxOf(0.0, seconds) * 1e6).toLong(), MediaMetadataRetriever.OPTION_CLOSEST)
        } catch (_: RuntimeException) { null } finally { reader.release() } ?: throw Failure("failed", "That video can't be read there.")
        val scale = if (longest > 0) minOf(1f, longest.toFloat() / maxOf(still.width, still.height)) else 1f
        val made = if (scale < 1f) Bitmap.createScaledBitmap(still, (still.width * scale).roundToInt(), (still.height * scale).roundToInt(), true) else still
        one(save(made, false, 85), made)
    }

    override suspend fun edit(path: String, change: PhotosEdit): PhotosEvent = aside {
        val turn = change.turn.toFloat(); val mirror = change.mirror
        val cx = change.crop?.x?.toInt() ?: 0; val cy = change.crop?.y?.toInt() ?: 0
        val cw = change.crop?.width?.toInt() ?: 0; val ch = change.crop?.height?.toInt() ?: 0
        val longest = change.longest.toInt(); val width = change.width.toInt(); val height = change.height.toInt()
        val at = files.at(path).path
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(at, bounds)
        if (bounds.outWidth <= 0) throw Failure("failed", "That picture can't be read.")
        // A large picture is read smaller when what is asked for is small enough to lose nothing by it.
        val part = if (cw > 0 && ch > 0) maxOf(cw, ch) else maxOf(bounds.outWidth, bounds.outHeight)
        val asked = if (width > 0 || height > 0) maxOf(width, height) else longest
        var step = 1
        while (asked > 0 && part / (step * 2) >= asked) step *= 2
        val read = BitmapFactory.decodeFile(at, BitmapFactory.Options().apply { inSampleSize = step }) ?: throw Failure("failed", "That picture can't be read.")
        val upright = upright(at).apply { if (mirror) postScale(-1f, 1f); postRotate(turn) }
        var made = Bitmap.createBitmap(read, 0, 0, read.width, read.height, upright, true)
        if (cw > 0 && ch > 0) {
            val x = (cx / step).coerceIn(0, made.width); val y = (cy / step).coerceIn(0, made.height)
            val w = minOf((cx + cw) / step, made.width) - x; val h = minOf((cy + ch) / step, made.height) - y
            if (w <= 0 || h <= 0) throw Failure("failed", "Nothing of the picture is in that crop.")
            made = Bitmap.createBitmap(made, x, y, w, h)
        }
        var w = made.width; var h = made.height
        if (width > 0 || height > 0) {
            w = if (width > 0) width else (made.width.toDouble() * height / made.height).roundToInt()
            h = if (height > 0) height else (made.height.toDouble() * width / made.width).roundToInt()
        } else if (longest > 0 && maxOf(w, h) > longest) {
            val scale = longest.toDouble() / maxOf(w, h)
            w = (w * scale).roundToInt(); h = (h * scale).roundToInt()
        }
        if (w != made.width || h != made.height) made = Bitmap.createScaledBitmap(made, maxOf(1, w), maxOf(1, h), true)
        one(save(made, change.png, (change.quality.coerceIn(0.0, 1.0) * 100).roundToInt()), made)
    }

    override suspend fun jpeg(path: String, longest: Long): PhotosEvent = aside {
        val most = maxOf(1, longest.toInt())
        val at = files.at(path).path
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(at, bounds)
        var step = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / (step * 2) >= most) step *= 2
        val read = BitmapFactory.decodeFile(at, BitmapFactory.Options().apply { inSampleSize = step }) ?: throw Failure("failed", "That picture can't be read.")
        val scale = minOf(1f, most.toFloat() / maxOf(read.width, read.height))
        val made = Bitmap.createBitmap(read, 0, 0, read.width, read.height, upright(at).apply { preScale(scale, scale) }, true)
        one(save(made, false, 82), made)
    }

    /** What the person chose, copied, and whether each is a video. */
    private suspend fun choose(limit: Long, what: PhotosMedia): List<Pair<String, Boolean>> {
        val type = when (what) { PhotosMedia.Pictures -> "image/*"; PhotosMedia.Videos -> "video/*"; PhotosMedia.Both -> null }
        // The photo picker: from Android 13, and on 11 and 12 where an update of the system brought it.
        val modern = Build.VERSION.SDK_INT >= 33 || (Build.VERSION.SDK_INT >= 30 && SdkExtensions.getExtensionVersion(Build.VERSION_CODES.R) >= 2)
        // 0 is as many as the system lets.
        val most = if (limit == 0L) Int.MAX_VALUE else maxOf(1, limit.toInt())
        val picker = if (modern) Intent(MediaStore.ACTION_PICK_IMAGES).apply {
            // Said nothing, it offers pictures and videos.
            if (type != null) setType(type)
            if (most > 1) putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, minOf(most, MediaStore.getPickImagesMaxLimit()))
        } else Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(type ?: "*/*").putExtra(Intent.EXTRA_ALLOW_MULTIPLE, most > 1)
            .apply { if (type == null) putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/*", "video/*")) }
        val answer = visit(picker)
        val from = (answer?.clipData?.let { c -> List(c.itemCount) { c.getItemAt(it).uri } } ?: listOfNotNull(answer?.data)).take(most)
        if (from.isEmpty()) throw Failure("cancelled", "Nothing was picked.")
        return aside { from.map { files.take(it, "photos") to (context.contentResolver.getType(it)?.startsWith("video/") == true) } }
    }
    /** What the app is told of a file: its size in bytes and what is in it. */
    private fun described(path: String, width: Int, height: Int, mime: String, length: Double = 0.0) =
        PhotosPhoto(path, maxOf(0, width).toLong(), maxOf(0, height).toLong(), length, files.at(path).length(), mime)
    private fun one(path: String, made: Bitmap) = PhotosEvent.Picked(listOf(described(path, made.width, made.height, if (path.endsWith(".png")) "image/png" else "image/jpeg")))
    /** What turns the file's pixels the way up the camera meant. */
    private fun upright(at: String): Matrix {
        val turn = try { ExifInterface(at).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1) } catch (_: java.io.IOException) { 1 }
        return Matrix().apply {
            when (turn) {
                2 -> postScale(-1f, 1f)
                3 -> postRotate(180f)
                4 -> postScale(1f, -1f)
                5 -> { postRotate(90f); postScale(-1f, 1f) }
                6 -> postRotate(90f)
                7 -> { postRotate(270f); postScale(-1f, 1f) }
                8 -> postRotate(270f)
            }
        }
    }
    private fun save(picture: Bitmap, png: Boolean, quality: Int): String {
        val path = "tmp:photos/${UUID.randomUUID()}.${if (png) "png" else "jpg"}"
        files.write(path) { picture.compress(if (png) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG, quality, it) }
        return path
    }
    private fun film(path: String): PhotosPhoto {
        val reader = MediaMetadataRetriever()
        return try {
            reader.setDataSource(files.at(path).path)
            fun read(key: Int) = reader.extractMetadata(key)?.toIntOrNull() ?: 0
            val w = read(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH); val h = read(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
            val turned = read(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION) % 180 != 0
            val length = (reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L) / 1000.0
            described(path, if (turned) h else w, if (turned) w else h, reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_MIMETYPE) ?: "", length)
        } catch (_: RuntimeException) { described(path, 0, 0, "") } finally { reader.release() }
    }
    private fun picture(path: String): PhotosPhoto {
        val at = files.at(path).path; val o = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(at, o)
        val turned = try { ExifInterface(at).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1) >= 5 } catch (_: java.io.IOException) { false }
        return described(path, if (turned) o.outHeight else o.outWidth, if (turned) o.outWidth else o.outHeight, o.outMimeType ?: "")
    }
}
