package blood

import com.google.mlkit.vision.text.TextRecognizerOptionsInterface
import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions

/** In the app only when app.json says "ocr": ["devanagari"]: plugin.json brings this file, the model and the name. */
internal class OcrDevanagari : () -> TextRecognizerOptionsInterface {
    override fun invoke(): TextRecognizerOptionsInterface = DevanagariTextRecognizerOptions.Builder().build()
}
