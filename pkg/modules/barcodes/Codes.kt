package blood

import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.MultiFormatReader
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.ReaderException
import com.google.zxing.Result
import com.google.zxing.common.HybridBinarizer
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * The QR or bar code in a grey picture, of the kinds Camera.swift looks for, read by ZXing. Camera.kt finds it by its
 * name, `blood.CodeReader`, in an app that has this package, and calls it as the function it is. Nothing of Android is
 * in here, so that test/run.sh can try it on saved pictures.
 */
internal class CodeReader : (ByteArray, Int, Int, Int) -> String? {
    // UPC-A is not in the list, so ZXing says it as the EAN-13 with a 0 in front, as the iPhone does.
    private val reader = MultiFormatReader().apply {
        setHints(mapOf(DecodeHintType.TRY_HARDER to true, DecodeHintType.POSSIBLE_FORMATS to listOf(
            BarcodeFormat.QR_CODE, BarcodeFormat.EAN_13, BarcodeFormat.EAN_8, BarcodeFormat.CODE_128, BarcodeFormat.CODE_39,
            BarcodeFormat.UPC_E, BarcodeFormat.PDF_417, BarcodeFormat.AZTEC, BarcodeFormat.DATA_MATRIX)))
    }
    private var looks = 0
    private var turned = ByteArray(0)
    private var leant = ByteArray(0)

    /**
     * `grey` holds `height` rows of `stride` bytes, the first `width` of each the picture. ZXing reads most kinds only
     * when they stand near straight, so each call looks at the picture another way: as it is, turned a quarter (a code
     * that stands straight or on its side is read within two), then the middle of it turned by one of LEANS, so that
     * one held at any angle is read after a few seconds.
     */
    override fun invoke(grey: ByteArray, width: Int, height: Int, stride: Int): String? {
        val n = looks++
        val slant = LEANS[n / 3 % LEANS.size]
        val found = when (n % 3) {
            0 -> look(grey, width, height, stride)
            1 -> look(quarter(grey, width, height, stride), height, width, height)
            else -> min(width, height).let { side -> look(lean(grey, width, height, stride, slant, side), side, side, side) }
        } ?: return null
        if (found.barcodeFormat in CHECKED) return found.text
        // A bar code has little to check itself by: at some slant, a piece of one passes for a shorter one. That happens
        // only within a degree or so, where a real code is read across many. So a bar code is looked at twice more, turned
        // a little each way, and counts if it says the same both times. PDF417, which has been seen to say nonsense, needs
        // one of the two: it is read only near straight. The whole picture this time.
        val side = max(width, height)
        val angle = intArrayOf(0, 90, slant)[n % 3]
        fun again(by: Int) = look(lean(grey, width, height, stride, angle + by, side), side, side, side)?.text == found.text
        val same = if (found.barcodeFormat == BarcodeFormat.PDF_417) again(3) || again(-3) else again(3) && again(-3)
        return found.text.takeIf { same }
    }

    private fun look(grey: ByteArray, width: Int, height: Int, stride: Int): Result? {
        val source = PlanarYUVLuminanceSource(grey, stride, height, 0, 0, width, height, false)
        return try { reader.decodeWithState(BinaryBitmap(HybridBinarizer(source))) }
            catch (_: ReaderException) { null }
            // ZXing fails this way on some pictures with nothing in them.
            catch (_: RuntimeException) { null }
            finally { reader.reset() }
    }

    private fun quarter(grey: ByteArray, width: Int, height: Int, stride: Int): ByteArray {
        if (turned.size != width * height) turned = ByteArray(width * height)
        for (y in 0 until height) { val row = y * stride; for (x in 0 until width) turned[x * height + height - 1 - y] = grey[row + x] }
        return turned
    }

    /** The middle `side` by `side` of the picture, turned about its centre. Outside the picture is grey. */
    private fun lean(grey: ByteArray, width: Int, height: Int, stride: Int, degrees: Int, side: Int): ByteArray {
        if (leant.size < side * side) leant = ByteArray(side * side)
        // In 65536ths of a pixel: a step along a row of the new picture is (c, -s) in the old one.
        val c = (cos(Math.toRadians(degrees.toDouble())) * 65536).toInt()
        val s = (sin(Math.toRadians(degrees.toDouble())) * 65536).toInt()
        val half = side / 2
        var i = 0
        for (y in 0 until side) {
            var fromX = (width shl 15) - half * c + (y - half) * s
            var fromY = (height shl 15) + half * s + (y - half) * c
            for (x in 0 until side) {
                val px = fromX shr 16
                val py = fromY shr 16
                leant[i++] = if (px >= 0 && px < width && py >= 0 && py < height) grey[py * stride + px] else 128.toByte()
                fromX += c
                fromY -= s
            }
        }
        return leant
    }

    companion object {
        /** Kinds whose own correction can be trusted, so one look is enough. */
        private val CHECKED = setOf(BarcodeFormat.QR_CODE, BarcodeFormat.AZTEC, BarcodeFormat.DATA_MATRIX)

        // Nine degrees apart, so one of them leaves a code less than five from straight, and in an order that does not
        // creep. Past 90 too: a PDF417 code has to come out lying flat, not standing.
        val LEANS = intArrayOf(45, 135, 18, 108, 63, 153, 27, 117, 72, 162, 9, 99, 54, 144, 36, 126, 81, 171)
    }
}
