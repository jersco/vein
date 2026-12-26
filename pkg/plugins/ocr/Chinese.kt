package blood

import com.google.mlkit.vision.text.TextRecognizerOptionsInterface
import com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions

/** In the app only when app.json says "ocr": ["chinese"]: plugin.json brings this file, the model and the name. */
internal class OcrChinese : () -> TextRecognizerOptionsInterface {
    override fun invoke(): TextRecognizerOptionsInterface = ChineseTextRecognizerOptions.Builder().build()
}
