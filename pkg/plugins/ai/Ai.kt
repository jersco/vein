package blood

import android.util.Log
import com.google.mlkit.genai.common.DownloadStatus
import com.google.mlkit.genai.common.FeatureStatus
import com.google.mlkit.genai.common.GenAiException
import com.google.mlkit.genai.prompt.Candidate
import com.google.mlkit.genai.prompt.GenerateContentRequest
import com.google.mlkit.genai.prompt.Generation
import com.google.mlkit.genai.prompt.SystemInstruction
import com.google.mlkit.genai.prompt.TextPart
import com.google.mlkit.genai.prompt.generateContentRequest
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import org.json.JSONObject

/** Gemini Nano, on the Android phones that have it, through ML Kit's Prompt API. */
class AiPlugin : Plugin(), AiCalls {
    private val model by lazy { Generation.getClient() }
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    @Volatile private var fetching = false

    override suspend fun here() = AiEvent.Here(when (status()) {
        FeatureStatus.AVAILABLE -> NativeHere.Yes
        FeatureStatus.DOWNLOADABLE, FeatureStatus.DOWNLOADING -> { fetch(); NativeHere.NotYet }
        else -> NativeHere.NoneHere
    })

    override suspend fun write(prompt: String, instructions: String, longest: Long, answers: Answers<AiEvent>) {
        ready()
        begin(answers) {
            val request = request(prompt, instructions, longest)
            val said = StringBuilder()
            var end: Int? = null
            // Each part holds only what is new.
            model.generateContentStream(request).collect { part ->
                val c = part.candidates.firstOrNull() ?: return@collect
                end = c.finishReason
                if (c.text.isEmpty()) return@collect
                answers.send(AiEvent.Writing(said.append(c.text).toString()))
            }
            // Cut off without a limit of the app's: it did not fit in what the model can hold.
            answers.send(if (end == Candidate.FinishReason.MAX_TOKENS && longest <= 0) AiEvent.TooLong else AiEvent.Done(said.toString()))
        }
    }

    /** The model only writes text here: it is asked for JSON, which `ai.heard` checks against the shape. */
    override suspend fun fill(prompt: String, instructions: String, shape: String, answers: Answers<AiEvent>) {
        val form = form(shape)
        ready()
        begin(answers) {
            val request = request("$prompt\n\nAnswer with JSON of exactly this form, and nothing else:\n$form", instructions, 0)
            val c = model.generateContent(request).candidates.firstOrNull()
            if (c?.finishReason == Candidate.FinishReason.MAX_TOKENS) answers.send(AiEvent.TooLong)
            else answers.send("written") { text(shape).text(c?.text ?: "") }
        }
    }

    private suspend fun status(): Int = try { model.checkStatus() } catch (e: CancellationException) { throw e } catch (e: Exception) {
        Log.w("Blood", "ai: ML Kit could not say whether this phone has one", e)
        FeatureStatus.UNAVAILABLE
    }

    /** The phone fetches the model once an app asks it to. */
    private fun fetch() {
        if (fetching) return
        fetching = true
        scope.launch {
            try { model.download().collect { if (it is DownloadStatus.DownloadFailed) fetching = false } }
            catch (e: Exception) { fetching = false }
        }
    }

    private suspend fun ready() {
        when (status()) {
            FeatureStatus.AVAILABLE -> {}
            FeatureStatus.DOWNLOADABLE, FeatureStatus.DOWNLOADING -> { fetch(); throw Failure("unavailable", "The phone is still getting its model. Ask again later.") }
            else -> throw Failure("unavailable", "This phone has no model to ask.")
        }
    }

    private suspend fun request(prompt: String, instructions: String, longest: Long): GenerateContentRequest {
        val apart = instructions.isNotEmpty() && model.isSystemPromptAvailable()
        val words = TextPart(if (apart || instructions.isEmpty()) prompt else "$instructions\n\n$prompt")
        val limit: GenerateContentRequest.Builder.() -> Unit = { if (longest > 0) maxOutputTokens = longest.coerceAtMost(Int.MAX_VALUE.toLong()).toInt() }
        return if (apart) generateContentRequest(SystemInstruction(instructions), words, limit) else generateContentRequest(words, limit)
    }

    /** Runs one question, which `native.stop` cancels. What goes wrong is an answer too. */
    private fun begin(answers: Answers<AiEvent>, body: suspend () -> Unit) {
        val job = scope.launch {
            try { body() } catch (e: CancellationException) { throw e } catch (e: Exception) {
                val said = said(e)
                if (said != null) answers.send(said)
                else if (e is Failure) answers.fail(e)
                else {
                    // ML Kit's words are for its own people: those go to the log.
                    Log.w("Blood", "ai: the model could not answer", e)
                    answers.fail(Failure("failed", "The phone's model could not answer this."))
                }
            }
            answers.end()
        }
        answers.onStop { job.cancel() }
    }

    /** The errors that have a case of their own. */
    private fun said(e: Exception): AiEvent? = if (e !is GenAiException) null else when (e.errorCode) {
        GenAiException.ErrorCode.REQUEST_TOO_LARGE -> AiEvent.TooLong
        GenAiException.ErrorCode.BUSY, GenAiException.ErrorCode.PER_APP_BATTERY_USE_QUOTA_EXCEEDED, GenAiException.ErrorCode.BACKGROUND_USE_BLOCKED -> AiEvent.RateLimited
        // What was asked, or what was about to be answered, did not pass Google's policy check.
        GenAiException.ErrorCode.REQUEST_PROCESSING_ERROR, GenAiException.ErrorCode.RESPONSE_GENERATION_ERROR, GenAiException.ErrorCode.RESPONSE_PROCESSING_ERROR ->
            AiEvent.Refused("The phone's model will not answer this.")
        else -> null
    }

    /** What `ai.Answer` says a struct looks like, as words a model can follow. */
    private fun form(shape: String): String {
        val said = JSONObject(shape)
        val all = said.getJSONArray("types")
        val types = (0 until all.length()).map { all.getJSONObject(it) }.associateBy { it.getString("path") }
        fun of(type: String, inside: Set<String>): String {
            if (type.endsWith("?")) return "${of(type.dropLast(1), inside)} or null"
            if (type.startsWith("[")) return "[${of(type.substring(1, type.length - 1), inside)}, ...]"
            when (type) {
                "flag" -> return "true or false"
                "int" -> return "<whole number>"
                "num" -> return "<number>"
                "text" -> return "\"<text>\""
            }
            val kind = types[type] ?: throw Failure("failed", "The model cannot write a $type.")
            if (type in inside) throw Failure("failed", "$type holds itself, which the model cannot write.")
            val note = kind.optString("doc").let { if (it.isEmpty()) "" else " ($it)" }
            val variants = kind.optJSONArray("variants")
            if (variants != null) {
                val names = (0 until variants.length()).map { variants.getJSONObject(it) }.map { v ->
                    if ((v.optJSONArray("fields")?.length() ?: 0) > 0) throw Failure("failed", "$type has variants with fields, which the model cannot write.")
                    "\"${v.getString("name")}\""
                }
                return "one of ${names.joinToString(", ")}$note"
            }
            val fields = kind.getJSONArray("fields")
            return (0 until fields.length()).map { fields.getJSONObject(it) }.joinToString(", ", "{", "}$note") { f ->
                val about = f.optString("doc").let { if (it.isEmpty()) "" else " ($it)" }
                "\"${f.getString("name")}\": ${of(f.optString("type", "text"), inside + type)}$about"
            }
        }
        return of(said.getString("of"), emptySet())
    }
}
