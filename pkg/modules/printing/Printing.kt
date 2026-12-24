package blood

import android.content.Context
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.pdf.PdfDocument
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.webkit.WebView
import android.webkit.WebViewClient
import java.io.File
import java.io.FileOutputStream
import java.util.UUID
import kotlin.math.ceil
import kotlin.math.roundToInt

class PrintingModule : Module() {
    private class Sheet(a: Reads) {
        val width = maxOf(1, a.num().roundToInt()); val height = maxOf(1, a.num().roundToInt()); val margin = maxOf(0, a.num().roundToInt())
    }
    /** Pages that are kept alive until their PDF or their dialog is done. */
    private val pages = HashSet<WebView>()

    override fun setup() {
        on("page") { call ->
            val html = call.args.text()
            web(html, null) { view -> dialog(call, view.createPrintDocumentAdapter("Page")) { pages -= view } }
        }
        on("file") { call ->
            val path = call.args.text()
            val file = files.at(path)
            if (!file.exists()) throw Failure("missing", "There is no file $path.")
            work(call) {
                val pdf = if (file.extension.lowercase() == "pdf") file else File(activity.cacheDir, "print-${UUID.randomUUID()}.pdf").also { pictures(listOf(path), it, 595, 842, 36) }
                activity.runOnUiThread { try { dialog(call, copying(pdf)) {} } catch (e: Exception) { call.fail(e) } }
            }
        }
        on("pdf") { call ->
            val html = call.args.text(); val path = call.args.text(); val sheet = Sheet(call.args)
            web(html, sheet) { view ->
                try {
                    // The page is laid out at its width in points, and drawn a sheet at a time.
                    val scale = view.resources.displayMetrics.density
                    val wide = sheet.width - 2 * sheet.margin; val high = sheet.height - 2 * sheet.margin
                    val tall = view.contentHeight
                    view.layout(0, 0, view.measuredWidth, (maxOf(tall, high) * scale).roundToInt())
                    val count = maxOf(1, ceil(tall.toDouble() / high).toInt())
                    val document = PdfDocument()
                    for (n in 0 until count) {
                        val page = document.startPage(PdfDocument.PageInfo.Builder(sheet.width, sheet.height, n + 1).create())
                        val c: Canvas = page.canvas
                        c.translate(sheet.margin.toFloat(), sheet.margin.toFloat())
                        c.clipRect(0, 0, wide, high)
                        c.translate(0f, -(n * high).toFloat())
                        c.scale(1 / scale, 1 / scale)
                        view.draw(c)
                        document.finishPage(page)
                    }
                    files.write(path) { document.writeTo(it) }
                    document.close()
                    call.reply("made") { text(path); int(count) }
                } catch (e: Exception) { call.fail(e) } finally { pages -= view }
            }
        }
        on("pictures") { call ->
            val a = call.args
            val paths = a.list { a.text() }; val path = a.text(); val sheet = Sheet(a)
            if (paths.isEmpty()) throw Failure("failed", "There are no pictures to put in it.")
            work(call) {
                val made = File(activity.cacheDir, "made-${UUID.randomUUID()}.pdf")
                try {
                    pictures(paths, made, sheet.width, sheet.height, sheet.margin)
                    files.write(path) { to -> made.inputStream().use { it.copyTo(to) } }
                } finally { made.delete() }
                call.reply("made") { text(path); int(paths.size) }
            }
        }
    }

    private fun pictures(paths: List<String>, into: File, width: Int, height: Int, margin: Int) {
        val document = PdfDocument()
        val wide = (width - 2 * margin).toFloat(); val high = (height - 2 * margin).toFloat()
        for ((n, path) in paths.withIndex()) {
            val at = files.at(path).path
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(at, bounds)
            // Twice the points on the page is sharp in print, and much smaller than the camera's picture.
            var step = 1
            while (maxOf(bounds.outWidth, bounds.outHeight) / (step * 2) >= maxOf(width, height) * 2) step *= 2
            val picture = BitmapFactory.decodeFile(at, BitmapFactory.Options().apply { inSampleSize = step }) ?: throw Failure("missing", "There is no picture $path.")
            val turn = try { android.media.ExifInterface(at).getAttributeInt(android.media.ExifInterface.TAG_ORIENTATION, 1) } catch (_: java.io.IOException) { 1 }
            val upright = if (turn == 3 || turn == 6 || turn == 8) android.graphics.Bitmap.createBitmap(picture, 0, 0, picture.width, picture.height, android.graphics.Matrix().apply { postRotate(if (turn == 3) 180f else if (turn == 6) 90f else 270f) }, true) else picture
            val page = document.startPage(PdfDocument.PageInfo.Builder(width, height, n + 1).create())
            val fit = minOf(wide / upright.width, high / upright.height)
            val w = upright.width * fit; val h = upright.height * fit
            page.canvas.drawBitmap(upright, null, android.graphics.RectF((width - w) / 2, (height - h) / 2, (width + w) / 2, (height + h) / 2), android.graphics.Paint(android.graphics.Paint.FILTER_BITMAP_FLAG))
            document.finishPage(page)
        }
        into.outputStream().use(document::writeTo)
        document.close()
    }

    /** A page that is not on screen, ready to print or draw. */
    private fun web(html: String, sheet: Sheet?, ready: (WebView) -> Unit) {
        if (sheet != null) WebView.enableSlowWholeDocumentDraw()
        val view = WebView(activity)
        pages += view
        view.settings.useWideViewPort = false
        if (sheet != null) {
            val scale = view.resources.displayMetrics.density
            val wide = ((sheet.width - 2 * sheet.margin) * scale).roundToInt()
            view.measure(android.view.View.MeasureSpec.makeMeasureSpec(wide, android.view.View.MeasureSpec.EXACTLY), android.view.View.MeasureSpec.makeMeasureSpec(0, android.view.View.MeasureSpec.UNSPECIFIED))
            view.layout(0, 0, wide, (sheet.height * scale).roundToInt())
        }
        view.webViewClient = object : WebViewClient() {
            private var told = false
            override fun onPageFinished(w: WebView, url: String) {
                if (told) return
                told = true
                // Its pictures and letters are drawn a moment after it says it is done. A view that is not on screen
                // keeps what is posted to it for when it is, so this waits elsewhere.
                Handler(Looper.getMainLooper()).postDelayed({ ready(w) }, 120)
            }
        }
        view.loadDataWithBaseURL(null, html, "text/html", "utf-8", null)
    }

    private fun copying(pdf: File) = object : PrintDocumentAdapter() {
        override fun onLayout(old: PrintAttributes?, new: PrintAttributes, cancel: CancellationSignal, to: LayoutResultCallback, extras: Bundle?) {
            if (cancel.isCanceled) return to.onLayoutCancelled()
            to.onLayoutFinished(PrintDocumentInfo.Builder(pdf.name).setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).build(), old != new)
        }
        override fun onWrite(pages: Array<out PageRange>, to: ParcelFileDescriptor, cancel: CancellationSignal, done: WriteResultCallback) {
            try {
                pdf.inputStream().use { from -> FileOutputStream(to.fileDescriptor).use(from::copyTo) }
                done.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
            } catch (e: java.io.IOException) { done.onWriteFailed(e.message) }
        }
    }

    private fun dialog(call: Call, adapter: PrintDocumentAdapter, done: () -> Unit) {
        val manager = activity.getSystemService(Context.PRINT_SERVICE) as PrintManager
        var job: android.print.PrintJob? = null
        val watched = object : PrintDocumentAdapter() {
            override fun onStart() = adapter.onStart()
            override fun onLayout(old: PrintAttributes?, new: PrintAttributes, cancel: CancellationSignal, to: LayoutResultCallback, extras: Bundle?) = adapter.onLayout(old, new, cancel, to, extras)
            override fun onWrite(pages: Array<out PageRange>, to: ParcelFileDescriptor, cancel: CancellationSignal, to2: WriteResultCallback) = adapter.onWrite(pages, to, cancel, to2)
            override fun onFinish() {
                adapter.onFinish()
                // A dialog that was closed leaves a job that does not yet say it was cancelled: ask what did happen.
                call.reply("printed") { flag(job?.let { it.isQueued || it.isStarted || it.isBlocked || it.isCompleted } ?: false) }
                done()
            }
        }
        job = manager.print(activity.applicationInfo.loadLabel(activity.packageManager).toString(), watched, null)
    }
}
