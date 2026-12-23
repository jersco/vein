package blood

import android.Manifest
import android.content.Intent
import android.graphics.BitmapFactory
import android.media.ExifInterface
import android.os.Build
import android.provider.MediaStore
import java.util.UUID

class PhotosModule : Module() {
    override fun setup() {
        on("pick") { call ->
            val most = maxOf(1, call.args.int())
            val picker = if (Build.VERSION.SDK_INT >= 33) Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*").apply { if (most > 1) putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, minOf(most, MediaStore.getPickImagesMaxLimit())) }
                else Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*").putExtra(Intent.EXTRA_ALLOW_MULTIPLE, most > 1)
            visit(picker) { answer ->
                val from = (answer?.clipData?.let { c -> List(c.itemCount) { c.getItemAt(it).uri } } ?: listOfNotNull(answer?.data)).take(most)
                if (from.isEmpty()) call.fail("cancelled", "Nothing was picked.") else work(call) { tell(call, from.map { files.take(it, "photos") }) }
            }
        }
        on("take") { call ->
            // An app that names the camera permission has to have it, even to open the camera app.
            ask(Manifest.permission.CAMERA) { yes ->
                try {
                    if (!yes) throw Failure("denied", "The app may not use the camera.")
                    val path = "tmp:photos/${UUID.randomUUID()}.jpg"
                    files.write(path, ByteArray(0))
                    val at = files.share(path)
                    visit(Intent(MediaStore.ACTION_IMAGE_CAPTURE).putExtra(MediaStore.EXTRA_OUTPUT, at).apply { clipData = android.content.ClipData.newRawUri("", at); addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION) }) {
                        if (it == null || files.at(path).length() == 0L) call.fail("cancelled", "Nothing was picked.") else work(call) { tell(call, listOf(path)) }
                    }
                } catch (e: Exception) { call.fail(e) }
            }
        }
        on("jpeg") { call ->
            val from = call.args.text()
            val longest = maxOf(1, call.args.int())
            work(call) {
                val at = files.at(from).path
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(at, bounds)
                var step = 1
                while (maxOf(bounds.outWidth, bounds.outHeight) / (step * 2) >= longest) step *= 2
                val read = BitmapFactory.decodeFile(at, BitmapFactory.Options().apply { inSampleSize = step }) ?: throw Failure("failed", "That picture can't be read.")
                val turn = try { ExifInterface(at).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1) } catch (_: java.io.IOException) { 1 }
                val scale = minOf(1f, longest.toFloat() / maxOf(read.width, read.height))
                val upright = android.graphics.Matrix().apply {
                    postScale(scale, scale)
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
                val made = android.graphics.Bitmap.createBitmap(read, 0, 0, read.width, read.height, upright, true)
                val out = java.io.ByteArrayOutputStream()
                made.compress(android.graphics.Bitmap.CompressFormat.JPEG, 82, out)
                val path = "tmp:photos/${UUID.randomUUID()}.jpg"
                files.write(path, out.toByteArray())
                tell(call, listOf(path))
            }
        }
    }
    private fun tell(call: Call, paths: List<String>) {
        val sizes = paths.map {
            val at = files.at(it).path; val o = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(at, o)
            val turned = try { ExifInterface(at).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1) >= 5 } catch (_: java.io.IOException) { false }
            if (turned) o.outHeight to o.outWidth else o.outWidth to o.outHeight
        }
        call.reply("picked") { list(paths.zip(sizes)) { text(it.first); int(maxOf(0, it.second.first)); int(maxOf(0, it.second.second)) } }
    }
}
