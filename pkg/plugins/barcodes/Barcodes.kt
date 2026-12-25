package blood

import android.media.Image
import android.os.Build
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.barcode.BarcodeScannerOptions
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.common.InputImage

/** The package only brings ML Kit and `CodeReader`, which plugin.json offers as "codes". Every package with Kotlin has a plugin. */
class BarcodesPlugin : Plugin()

/**
 * Reads the QR or bar code in a camera's frame with ML Kit, the model that is in the app. The camera asks for it as
 * "codes" and calls it as the function it is. The kinds and what they say are those of Camera.swift.
 */
internal class CodeReader : (Image, Int, (String?) -> Unit) -> Unit, java.io.Closeable {
    init {
        // Before Android 14 the translator that runs a phone's code on an x86 processor cannot run ML Kit: the app would die.
        if (Build.VERSION.SDK_INT < 34 && Build.SUPPORTED_ABIS.firstOrNull()?.startsWith("x86") == true)
            throw Failure("unavailable", "Codes cannot be read on an x86 device before Android 14. Use a phone, or a newer emulator.")
    }
    private val scanner = BarcodeScanning.getClient(BarcodeScannerOptions.Builder().setBarcodeFormats(
        Barcode.FORMAT_QR_CODE, Barcode.FORMAT_EAN_13, Barcode.FORMAT_EAN_8, Barcode.FORMAT_UPC_A, Barcode.FORMAT_UPC_E,
        Barcode.FORMAT_CODE_39, Barcode.FORMAT_CODE_128, Barcode.FORMAT_PDF417, Barcode.FORMAT_AZTEC, Barcode.FORMAT_DATA_MATRIX).build())

    override fun invoke(image: Image, turn: Int, done: (String?) -> Unit) {
        scanner.process(InputImage.fromMediaImage(image, turn)).addOnCompleteListener({ it.run() }) { task ->
            // ML Kit reads some large Aztec codes held straight as a single space, which would be a wrong code to hand on.
            val code = if (task.isSuccessful) task.result.firstOrNull { it.rawValue != null && !(it.format == Barcode.FORMAT_AZTEC && it.rawValue == " ") } else null
            // An iPhone says a UPC-A as the EAN-13 it is, with a 0 in front.
            done(code?.let { if (it.format == Barcode.FORMAT_UPC_A) "0${it.rawValue}" else it.rawValue })
        }
    }

    override fun close() = scanner.close()
}
