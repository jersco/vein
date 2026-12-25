// Draws the pictures in this folder, with ZXing's own writers: `sh pkg/modules/barcodes/test/run.sh make`.
import com.google.zxing.BarcodeFormat
import com.google.zxing.EncodeHintType
import com.google.zxing.MultiFormatWriter
import java.awt.RenderingHints
import java.awt.image.BufferedImage
import java.io.File
import javax.imageio.ImageIO

private const val W = 640
private const val H = 480

private class Code(val name: String, val kind: BarcodeFormat, val words: String, val reads: String = words, val flat: Boolean = false)

private val codes = listOf(
    Code("qr", BarcodeFormat.QR_CODE, "https://blood-lang.org/qr"),
    Code("ean13", BarcodeFormat.EAN_13, "4006381333931", flat = true),
    // A UPC-A is an EAN-13 that starts with 0, and both phones say all 13 digits.
    Code("upca", BarcodeFormat.UPC_A, "036000291452", reads = "0036000291452", flat = true),
    Code("ean8", BarcodeFormat.EAN_8, "96385074", flat = true),
    Code("upce", BarcodeFormat.UPC_E, "0425261", reads = "04252614", flat = true),
    Code("code128", BarcodeFormat.CODE_128, "BLOOD-128", flat = true),
    Code("code39", BarcodeFormat.CODE_39, "BLOOD 39", flat = true),
    Code("pdf417", BarcodeFormat.PDF_417, "Blood PDF417", flat = true),
    Code("aztec", BarcodeFormat.AZTEC, "Blood Aztec"),
    Code("datamatrix", BarcodeFormat.DATA_MATRIX, "Blood Matrix"),
)

/** The code in black on a white card in the middle of a grey picture, turned by `degrees`. */
private fun draw(c: Code, degrees: Double, dark: Int, light: Int, around: Int): BufferedImage {
    val wide = if (c.flat) 440 else 300
    val tall = if (c.flat) 180 else 300
    val bits = MultiFormatWriter().encode(c.words, c.kind, wide, tall, mapOf(EncodeHintType.MARGIN to if (c.flat) 12 else 3))
    // The writers give the smallest picture that holds the code when that is larger, and never a smaller one.
    val times = maxOf(1, minOf(wide / bits.width, tall / bits.height))
    val w = bits.width * times
    val h = bits.height * times
    val out = BufferedImage(W, H, BufferedImage.TYPE_BYTE_GRAY)
    val r = out.raster
    for (y in 0 until H) for (x in 0 until W) r.setSample(x, y, 0, around)
    val card = BufferedImage(w + 40, h + 40, BufferedImage.TYPE_BYTE_GRAY)
    val cr = card.raster
    for (y in 0 until card.height) for (x in 0 until card.width) {
        val bx = (x - 20) / times
        val by = (y - 20) / times
        val on = x >= 20 && y >= 20 && bx < bits.width && by < bits.height && bits.get(bx, by)
        cr.setSample(x, y, 0, if (on) dark else light)
    }
    val g = out.createGraphics()
    g.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR)
    g.translate(W / 2.0, H / 2.0)
    g.rotate(Math.toRadians(degrees))
    // Grey goes into a grey picture as it is: drawImage would take it for another colour space and lighten it.
    val turned = g.transform
    g.dispose()
    val back = turned.createInverse()
    val from = DoubleArray(2)
    val to = DoubleArray(2)
    for (y in 0 until H) for (x in 0 until W) {
        // Four looks at each pixel, so a slanted edge is as soft as a camera makes it.
        var sum = 0
        for (dy in listOf(0.25, 0.75)) for (dx in listOf(0.25, 0.75)) {
            to[0] = x + dx; to[1] = y + dy
            back.transform(to, 0, from, 0, 1)
            val cx = from[0] + card.width / 2.0
            val cy = from[1] + card.height / 2.0
            sum += if (cx >= 0 && cy >= 0 && cx < card.width && cy < card.height) cr.getSample(cx.toInt(), cy.toInt(), 0) else around
        }
        r.setSample(x, y, 0, sum / 4)
    }
    return out
}

fun main(args: Array<String>) {
    val dir = File(args[0])
    val list = StringBuilder()
    fun keep(name: String, picture: BufferedImage, reads: String) {
        ImageIO.write(picture, "png", File(dir, "$name.png"))
        list.append("$name.png\t$reads\n")
    }
    for (c in codes) {
        keep("${c.name}-straight", draw(c, 0.0, 0, 255, 200), c.reads)
        keep("${c.name}-turned", draw(c, 90.0, 0, 255, 200), c.reads)
        // A hand is never quite straight.
        keep("${c.name}-tilted", draw(c, 40.0, 0, 255, 200), c.reads)
        keep("${c.name}-dim", draw(c, 0.0, 38, 82, 60), c.reads)
    }
    // At these slants a piece of the longer bar codes passes for a short one, which must never be said.
    for (c in codes.filter { it.name == "code128" || it.name == "code39" }) for (d in listOf(38, 52))
        keep("${c.name}-slant$d", draw(c, d.toDouble(), 0, 255, 200), c.reads)
    val none = BufferedImage(W, H, BufferedImage.TYPE_BYTE_GRAY)
    for (y in 0 until H) for (x in 0 until W) none.raster.setSample(x, y, 0, 60 + x / 4)
    keep("none-blank", none, "-")
    // Bars and blocks that are no code.
    for (y in 0 until H) for (x in 0 until W) none.raster.setSample(x, y, 0, if ((x / 17 + y / 41) % 2 == 0) 30 else 220)
    keep("none-blocks", none, "-")
    File(dir, "expected.tsv").writeText(list.toString())
    println("${list.lines().size - 1} pictures")
}
