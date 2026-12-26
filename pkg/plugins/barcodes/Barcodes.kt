package blood

import android.graphics.ImageDecoder
import android.media.Image
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.barcode.BarcodeScannerOptions
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.common.InputImage
import java.io.IOException

/**
 * Reads the codes in a picture that is a file, and brings ML Kit and `CodeReader`, which plugin.json offers to the
 * camera as "codes". The answers are those of Barcodes.swift.
 */
class BarcodesPlugin : Plugin(), BarcodesCalls {
    private val scanner = lazy { scanner() }

    override fun end() { if (scanner.isInitialized()) scanner.value.close() }

    override suspend fun read(path: String): BarcodesEvent {
        if (oldTranslator) throw Failure("unavailable", "Codes cannot be read on an x86 device before Android 14. Use a phone, or a newer emulator.")
        val file = files.at(path)
        if (!file.exists()) throw Failure("missing", "There is no file $path.")
        return aside {
            // ImageDecoder turns the picture the way up the camera meant. No finer than a code needs.
            val picture = try {
                ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { d, info, _ ->
                    d.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                    val shrink = 4096.0 / maxOf(info.size.width, info.size.height)
                    if (shrink < 1) d.setTargetSize(maxOf(1, (info.size.width * shrink).toInt()), maxOf(1, (info.size.height * shrink).toInt()))
                }
            } catch (_: IOException) { throw Failure("failed", "That picture can't be read.") }
            val found = Tasks.await(scanner.value.process(InputImage.fromBitmap(picture, 0)))
            picture.recycle()
            BarcodesEvent.Codes(found.mapNotNull(::said))
        }
    }
}

/** A reader of the kinds Camera.swift looks for. */
private fun scanner() = BarcodeScanning.getClient(BarcodeScannerOptions.Builder().setBarcodeFormats(
    Barcode.FORMAT_QR_CODE, Barcode.FORMAT_EAN_13, Barcode.FORMAT_EAN_8, Barcode.FORMAT_UPC_A, Barcode.FORMAT_UPC_E,
    Barcode.FORMAT_CODE_39, Barcode.FORMAT_CODE_128, Barcode.FORMAT_PDF417, Barcode.FORMAT_AZTEC, Barcode.FORMAT_DATA_MATRIX).build())

/** A code as the app hears it; null for what is no whole one. */
private fun said(code: Barcode): NativeBarcode? {
    val text = code.rawValue ?: return null
    // ML Kit reads some large Aztec codes held straight as a single space, which would be a wrong code to hand on.
    if (code.format == Barcode.FORMAT_AZTEC && text == " ") return null
    val kind = when (code.format) {
        Barcode.FORMAT_QR_CODE -> NativeBarcodeKind.Qr
        Barcode.FORMAT_EAN_13, Barcode.FORMAT_UPC_A -> NativeBarcodeKind.Ean13
        Barcode.FORMAT_EAN_8 -> NativeBarcodeKind.Ean8
        Barcode.FORMAT_UPC_E -> NativeBarcodeKind.UpcE
        Barcode.FORMAT_CODE_39 -> NativeBarcodeKind.Code39
        Barcode.FORMAT_CODE_128 -> NativeBarcodeKind.Code128
        Barcode.FORMAT_PDF417 -> NativeBarcodeKind.Pdf417
        Barcode.FORMAT_AZTEC -> NativeBarcodeKind.Aztec
        Barcode.FORMAT_DATA_MATRIX -> NativeBarcodeKind.DataMatrix
        else -> return null
    }
    // An iPhone says a UPC-A as the EAN-13 it is, with a 0 in front.
    return NativeBarcode(if (code.format == Barcode.FORMAT_UPC_A) "0$text" else text, kind)
}

/**
 * Reads the QR or bar code in a camera's frame with ML Kit, the model that is in the app. The camera asks for it as
 * "codes" and calls it as the function it is.
 */
internal class CodeReader : (Image, Int, (NativeBarcode?) -> Unit) -> Unit, java.io.Closeable {
    init {
        if (oldTranslator)
            throw Failure("unavailable", "Codes cannot be read on an x86 device before Android 14. Use a phone, or a newer emulator.")
    }
    private val scanner = scanner()

    override fun invoke(image: Image, turn: Int, done: (NativeBarcode?) -> Unit) {
        scanner.process(InputImage.fromMediaImage(image, turn)).addOnCompleteListener({ it.run() }) { task ->
            done(if (task.isSuccessful) task.result.firstNotNullOfOrNull(::said) else null)
        }
    }

    override fun close() = scanner.close()
}
