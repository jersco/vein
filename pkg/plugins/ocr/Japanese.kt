package blood

import com.google.mlkit.vision.text.TextRecognizerOptionsInterface
import com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions

/** In the app only when app.json says "ocr": ["japanese"]: plugin.json brings this file, the model and the name. */
internal class OcrJapanese : () -> TextRecognizerOptionsInterface {
    override fun invoke(): TextRecognizerOptionsInterface = JapaneseTextRecognizerOptions.Builder().build()
}
