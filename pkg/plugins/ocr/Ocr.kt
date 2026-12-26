package blood

import android.content.res.Resources
import android.graphics.ImageDecoder
import android.graphics.Point
import android.icu.util.ULocale
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.TextRecognizerOptionsInterface
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.io.IOException
import java.util.Locale

/**
 * Reads the words in a picture with ML Kit, with the models that are in the app: the one for Latin letters, and those
 * app.json asks for, whose files plugin.json brings with the model. The answers are those of Ocr.swift.
 */
class OcrPlugin : Plugin(), OcrCalls {
    // One for each alphabet read so far: making one loads its model.
    private val readers = HashMap<String, TextRecognizer>()

    override fun end() { readers.values.forEach { it.close() }; readers.clear() }

    override suspend fun here(): OcrEvent = OcrEvent.Here(if (oldTranslator) NativeHere.NoneHere else NativeHere.Yes)

    override suspend fun read(path: String, languages: List<String>): OcrEvent {
        if (oldTranslator) throw Failure("unavailable", "Pictures cannot be read on an x86 device before Android 14. Use a phone, or a newer emulator.")
        val (alphabet, readAs) = chosen(languages)
        val reader = readers.getOrPut(alphabet) { TextRecognition.getClient(options(alphabet)) }
        return aside { OcrEvent.Read(page(path, reader, readAs)) }
    }

    /** The alphabet besides Latin to read, "" for none, and the languages that makes. */
    private fun chosen(asked: List<String>): Pair<String, List<String>> {
        if (asked.isEmpty()) {
            val set = Resources.getSystem().configuration.locales
            val mine = List(set.size()) { set[it].toLanguageTag() }
            val other = mine.mapNotNull(::alphabet).firstOrNull { it != "" && provided("ocr_$it") != null } ?: ""
            val read = mine.filter { alphabet(it) == "" || (other != "" && alphabet(it) == other) }
            return other to if (read.any { alphabet(it) == "" }) read else read + "en"
        }
        val none = asked.filter { alphabet(it) == null }
        if (none.isNotEmpty()) throw Failure("unavailable", "An Android phone has no model that reads ${named(none)}.")
        val others = asked.mapNotNull(::alphabet).filter { it != "" }.distinct()
        if (others.size > 1) throw Failure("unavailable", "Android reads one alphabet besides Latin at a time: ask for ${others.joinToString(" or ")} alone.")
        val other = others.firstOrNull() ?: ""
        if (other != "" && provided("ocr_$other") == null)
            throw Failure("missing", "This app does not carry the model that reads ${named(asked.filter { alphabet(it) == other })}. Add \"$other\" to \"ocr\" in app.json.")
        return other to asked
    }

    /** The alphabet a language is written in, as ML Kit's models are divided: the word app.json says for it, "" for
     * Latin, null where there is no model. */
    private fun alphabet(language: String): String? = when (ULocale.addLikelySubtags(ULocale.forLanguageTag(language)).script) {
        "Latn" -> ""
        "Jpan", "Hira", "Kana" -> "japanese"
        "Hans", "Hant", "Hani", "Bopo" -> "chinese"
        "Kore", "Hang" -> "korean"
        "Deva" -> "devanagari"
        else -> null
    }

    private fun named(languages: List<String>) = languages.joinToString(", ") { Locale.forLanguageTag(it).getDisplayName(Locale.ENGLISH).ifEmpty { it } }

    @Suppress("UNCHECKED_CAST")
    private fun options(alphabet: String): TextRecognizerOptionsInterface =
        if (alphabet == "") TextRecognizerOptions.DEFAULT_OPTIONS else (provided("ocr_$alphabet") as () -> TextRecognizerOptionsInterface)()

    private fun page(path: String, reader: TextRecognizer, languages: List<String>): OcrPage {
        val file = files.at(path)
        if (!file.exists()) throw Failure("missing", "There is no file $path.")
        var width = 0
        var height = 0
        // ImageDecoder turns the picture the way up the camera meant. No finer than the reading gains from: a photo's
        // every pixel takes much memory.
        val picture = try {
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { d, info, _ ->
                d.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                width = info.size.width
                height = info.size.height
                val shrink = 4096.0 / maxOf(width, height)
                if (shrink < 1) d.setTargetSize(maxOf(1, (width * shrink).toInt()), maxOf(1, (height * shrink).toInt()))
            }
        } catch (_: IOException) { throw Failure("failed", "That picture can't be read.") }
        val found = Tasks.await(reader.process(InputImage.fromBitmap(picture, 0)))
        val across = width.toDouble() / picture.width
        val down = height.toDouble() / picture.height
        picture.recycle()
        fun corners(four: Array<Point>?): OcrCorners {
            val p = List(4) { four?.getOrNull(it)?.let { at -> OcrPoint(at.x * across, at.y * down) } ?: OcrPoint(0.0, 0.0) }
            return OcrCorners(p[0], p[1], p[2], p[3])
        }
        return OcrPage(width.toLong(), height.toLong(), languages, found.textBlocks.flatMap { it.lines }.map { line ->
            OcrLine(line.text, corners(line.cornerPoints), line.elements.map { OcrWord(it.text, corners(it.cornerPoints)) })
        })
    }
}
