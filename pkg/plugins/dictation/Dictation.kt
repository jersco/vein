package blood

import android.Manifest
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import java.util.Locale
import kotlin.math.PI
import kotlin.math.max
import kotlin.math.sin

/** Listens with the phone's own recognizer. It stops at every pause, so a talk is several rounds, one after the other. */
class DictationPlugin : Plugin(), DictationCalls {
    private val ears = LinkedHashMap<Long, Ears>()
    private val later get() = native.later

    /** What a build made for development hears instead of the microphone, or "". */
    private val practice get() = if (native.config.optBoolean("dev")) native.config.optString("dictation") else ""

    override suspend fun here() = DictationEvent.Here(if (practice.isNotEmpty() || SpeechRecognizer.isRecognitionAvailable(activity)) NativeHere.Yes else NativeHere.NoneHere)

    override suspend fun listen(language: String, answers: Answers<DictationEvent>) {
        val spoken = language.ifEmpty { Locale.getDefault().toLanguageTag() }
        if (practice.isNotEmpty()) hear(Practice(answers, practice, spoken))
        else if (!SpeechRecognizer.isRecognitionAvailable(activity)) throw Failure("unavailable", "Speech cannot be recognized on this phone.")
        else {
            var stopped = false
            answers.onStop { stopped = true }
            ask(Manifest.permission.RECORD_AUDIO) { yes ->
                if (!stopped) {
                    if (yes) hear(Phone(answers, spoken)) else { answers.end(); answers.fail(denied()) }
                }
            }
        }
    }

    override suspend fun finish(id: Long) { ears[id]?.finish() }

    override suspend fun access(): DictationEvent = DictationEvent.Access(when {
        has(Manifest.permission.RECORD_AUDIO) -> NativeAccess.Allowed
        canAsk(Manifest.permission.RECORD_AUDIO) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })
    override suspend fun ask(): DictationEvent {
        allow(Manifest.permission.RECORD_AUDIO)
        return access()
    }
    private fun denied() = Failure("denied", "The app may not use the microphone.")

    private fun hear(e: Ears) {
        // One microphone, one listener.
        for (other in ears.values) { other.stop(); other.answers.end() }
        ears.clear()
        val id = e.answers.id
        ears[id] = e
        e.answers.onStop { ears.remove(id); e.stop() }
        e.start()
    }

    private abstract inner class Ears(val answers: Answers<DictationEvent>) {
        var over = false
        abstract fun start()
        /** No more sound. The last words settle, then "ended". */
        abstract fun finish()
        /** At once, without another word. */
        open fun stop() { over = true }
        fun level(db: Double) { if (!over) answers.send(DictationEvent.Level(db)) }
        fun words(settled: String, unsure: String, language: String) { if (!over) answers.send(DictationEvent.Words(settled, unsure, language)) }
        fun end(code: String? = null, why: String = "") {
            if (over) return
            stop()
            ears.remove(answers.id)
            answers.end()
            if (code == null) answers.send(DictationEvent.Ended) else answers.fail(Failure(code, why))
        }
    }

    private inner class Phone(answers: Answers<DictationEvent>, val language: String) : Ears(answers), RecognitionListener {
        private var recognizer: SpeechRecognizer? = null
        private var settled = ""
        private var unsure = ""
        private var finishing = false
        private var here = false
        /** Whether this round got as far as listening, and how many in a row did not. */
        private var ready = false
        private var misses = 0
        private val enough = Runnable { keep(); end() }
        private val sound = activity.getSystemService(AudioManager::class.java)
        /** The recognizer takes focus over the app's own, so a call may come unheard: the phone's mode tells. */
        private val calls = object : Runnable {
            override fun run() { if (!over) if (sound.mode != AudioManager.MODE_NORMAL) finish() else later.postDelayed(this, 500) }
        }

        override fun start() {
            // The recognizer asks for focus itself, which looks the same as losing it: only a call ends this.
            try { answers.hold(AudioNeed.microphone) { if (it == AudioWord.end && sound.mode != AudioManager.MODE_NORMAL) finish() } }
            catch (e: Failure) { return end(e.code, e.message.orEmpty()) }
            here = Build.VERSION.SDK_INT >= 31 && SpeechRecognizer.isOnDeviceRecognitionAvailable(activity)
            make()
            round()
            later.postDelayed(calls, 500)
        }
        private fun make() {
            recognizer?.destroy()
            recognizer = (if (here && Build.VERSION.SDK_INT >= 31) SpeechRecognizer.createOnDeviceSpeechRecognizer(activity) else SpeechRecognizer.createSpeechRecognizer(activity)).also { it.setRecognitionListener(this) }
        }
        private fun round() {
            if (over) return
            ready = false
            recognizer?.startListening(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                if (Build.VERSION.SDK_INT >= 33) putExtra(RecognizerIntent.EXTRA_ENABLE_FORMATTING, RecognizerIntent.FORMATTING_OPTIMIZE_QUALITY)
            })
        }
        override fun finish() {
            if (finishing || over) return
            finishing = true
            recognizer?.stopListening()
            // It does not always answer after silence.
            later.postDelayed(enough, 3000)
        }
        override fun stop() {
            super.stop()
            later.removeCallbacks(enough)
            later.removeCallbacks(calls)
            recognizer?.destroy()
            recognizer = null
        }

        private fun best(b: Bundle?) = b?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.trim().orEmpty()
        private fun keep() {
            if (unsure.isEmpty()) return
            settled = listOf(settled, unsure).filter { it.isNotEmpty() }.joinToString(" ")
            unsure = ""
            words(settled, "", language)
        }
        /** The round is over: listen on, or that was it. */
        private fun next() { keep(); if (finishing) end() else later.post { round() } }

        override fun onReadyForSpeech(b: Bundle?) { ready = true; misses = 0; level(-50.0) }
        /** Android's scale is about -2 for quiet to 10 for loud. */
        override fun onRmsChanged(rms: Float) { if (!finishing) level(-50.0 + (rms + 2.0) * 3.5) }
        override fun onPartialResults(b: Bundle?) { val w = best(b); if (w.isNotEmpty() && !over) { unsure = w; words(settled, unsure, language) } }
        override fun onResults(b: Bundle?) { if (over) return; val w = best(b); if (w.isNotEmpty()) unsure = w; next() }
        override fun onError(error: Int) {
            if (over) return
            when (error) {
                // Nobody spoke for a while.
                SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> next()
                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> { stop(); ears.remove(answers.id); answers.end(); answers.fail(denied()) }
                SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED, SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE -> elsewhere("missing", "Speech in this language cannot be recognized.")
                else -> {
                    if (finishing) return next()
                    misses += 1
                    if (!ready && here) elsewhere("failed", "")
                    else if (misses > 2) { keep(); end("failed", "Speech recognition stopped.") }
                    else later.postDelayed({ if (!over) { keep(); make(); round() } }, 200)
                }
            }
        }
        /** The recognizer on the phone may lack a language the ordinary one has. */
        private fun elsewhere(code: String, why: String) { if (here) { here = false; later.post { if (!over) { make(); round() } } } else end(code, why) }
        override fun onBeginningOfSpeech() {}
        override fun onBufferReceived(b: ByteArray?) {}
        override fun onEndOfSpeech() {}
        override fun onEvent(type: Int, b: Bundle?) {}
    }

    /** The voice app.json names, for emulators: each word unsure until two more came. It finishes by itself. */
    private inner class Practice(answers: Answers<DictationEvent>, text: String, val language: String) : Ears(answers) {
        private inner class Said(val word: String, val start: Double, val length: Double)
        private val said = ArrayList<Said>()
        private var until = 0.35
        private var began = 0L
        private var at = -1
        private var finishing = false
        init {
            for (w in text.split(Regex("\\s+")).filter { it.isNotEmpty() }) {
                val length = 0.2 + 0.035 * w.length
                said.add(Said(w, until, length))
                until += length + if (w.endsWith(",")) 0.26 else 0.07
            }
            until += 0.55
        }
        private val tick = object : Runnable {
            override fun run() {
                val now = (SystemClock.uptimeMillis() - began) / 1000.0
                if (now >= until) return finish()
                val quiet = -52 + 3 * sin(now * 9)
                val w = said.find { now >= it.start && now < it.start + it.length }
                level(if (w == null) quiet else quiet + (38 + 6 * sin(w.start * 5)) * sin((now - w.start) / w.length * PI) * (0.75 + 0.25 * sin(now * 38) * sin(now * 13.7)))
                val saying = said.indexOfLast { it.start <= now }
                if (saying != at) { at = saying; val from = max(0, saying - 1); words(join(0, from), join(from, saying + 1), language) }
                later.postDelayed(this, 33)
            }
        }
        private fun join(from: Int, to: Int) = said.subList(from, to).joinToString(" ") { it.word }
        private val settle = Runnable { if (at >= 0) words(join(0, at + 1), "", language); end() }
        override fun start() { began = SystemClock.uptimeMillis(); later.post(tick) }
        override fun finish() { if (finishing || over) return; finishing = true; later.removeCallbacks(tick); later.postDelayed(settle, 900) }
        override fun stop() { super.stop(); later.removeCallbacks(tick); later.removeCallbacks(settle) }
    }
}
