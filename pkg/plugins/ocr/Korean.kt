package blood

import com.google.mlkit.vision.text.TextRecognizerOptionsInterface
import com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions

/** In the app only when app.json says "ocr": ["korean"]: plugin.json brings this file, the model and the name. */
internal class OcrKorean : () -> TextRecognizerOptionsInterface {
    override fun invoke(): TextRecognizerOptionsInterface = KoreanTextRecognizerOptions.Builder().build()
}
