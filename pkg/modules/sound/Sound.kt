package blood

import android.Manifest
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.Locale
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

class SoundPlugin : Plugin(), SoundCalls {
    private var voice: TextToSpeech? = null
    private var ready = false
    private val speaking = LinkedHashMap<String, Speech>()
    private val waiting = ArrayList<Continuation<SoundEvent>>()
    private class Speech(val answers: Answers<SoundEvent>, val words: String, val voice: String, val language: String, val rate: Float, val pitch: Float, val volume: Float)

    override suspend fun play(path: String, volume: Double, repeats: Boolean, answers: Answers<SoundEvent>) {
        val player = MediaPlayer()
        player.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build())
        val at = files.at(path)
        if (!at.exists()) throw Failure("missing", "There is no file $path.")
        try { player.setDataSource(at.path); player.prepare() } catch (_: java.io.IOException) { player.release(); throw Failure("failed", "$path cannot be played.") }
        player.setVolume(volume.toFloat(), volume.toFloat())
        player.isLooping = repeats
        player.start()
        // Android tells how loud it is only to an app that may use the microphone, so apps get none.
        follow(answers, { player.release() }, { answers.send(SoundEvent.Finished) }) { if (player.isPlaying) Triple(player.currentPosition / 1000.0, player.duration / 1000.0, 0.0) else null }
    }

    override suspend fun record(path: String, answers: Answers<SoundEvent>) = ask(Manifest.permission.RECORD_AUDIO) { yes ->
        try {
            if (!yes) throw Failure("denied", "The app may not use the microphone.")
            val at = files.at(path)
            at.parentFile?.mkdirs()
            @Suppress("DEPRECATION")
            val r = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(activity) else MediaRecorder()
            r.setAudioSource(MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            r.setAudioSamplingRate(44100)
            r.setAudioEncodingBitRate(128_000)
            r.setOutputFile(at.path)
            try { r.prepare(); r.start() } catch (_: Exception) { r.release(); throw Failure("failed", "The microphone did not start.") }
            val began = System.nanoTime()
            // Stopped before the first sound, there is nothing to keep.
            follow(answers, { try { r.stop() } catch (_: RuntimeException) {}; r.release() }, { answers.send(SoundEvent.Recorded(path)) }) { Triple((System.nanoTime() - began) / 1e9, 0.0, r.maxAmplitude / 32767.0) }
        } catch (e: Exception) { answers.fail(e); answers.end() }
    }

    override suspend fun say(words: String, language: String, answers: Answers<SoundEvent>) = read(Speech(answers, words, "", language, 1f, 1f, 1f))

    override suspend fun speak(words: String, voice: SoundVoice, answers: Answers<SoundEvent>) =
        read(Speech(answers, words, voice.id, voice.language, voice.rate.toFloat().coerceIn(0.1f, 4f), voice.pitch.toFloat().coerceIn(0.5f, 2f), voice.volume.toFloat().coerceIn(0f, 1f)))

    override suspend fun voices(): SoundEvent = if (ready) all() else suspendCoroutine { waiting.add(it); start() }

    private fun read(speech: Speech) {
        val id = "${speech.answers.id}"
        speaking[id] = speech
        if (ready) speak(id) else start()
        speech.answers.onStop { voice?.stop(); done(id) }
    }
    /** The engine takes a moment the first time: what waits for it is done when it answers. */
    private fun start() {
        if (voice != null) return
        voice = TextToSpeech(activity) { status ->
            if (status != TextToSpeech.SUCCESS) {
                voice = null
                val cannot = Failure("unavailable", "This phone cannot speak.")
                for (s in speaking.values.toList()) { s.answers.fail(cannot); s.answers.end() }
                for (c in waiting) c.resumeWithException(cannot)
                speaking.clear(); waiting.clear()
                return@TextToSpeech
            }
            ready = true
            voice?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String) {}
                override fun onDone(id: String) { native.later.post { done(id) } }
                @Deprecated("") override fun onError(id: String) = onDone(id)
                override fun onStop(id: String, interrupted: Boolean) = onDone(id)
            })
            for (id in speaking.keys.toList()) speak(id)
            for (c in waiting) c.resume(all())
            waiting.clear()
        }
    }
    private fun all(): SoundEvent {
        val all = voice?.voices?.filter { !it.isNetworkConnectionRequired }?.sortedBy { it.name } ?: emptyList()
        return SoundEvent.Voices(all.map { SoundSpeaker(it.name, it.name, it.locale.toLanguageTag()) })
    }
    private fun speak(id: String) {
        val s = speaking[id] ?: return
        val tts = voice ?: return
        if (s.voice.isEmpty()) tts.language = if (s.language.isEmpty()) Locale.getDefault() else Locale.forLanguageTag(s.language)
        else {
            val chosen = tts.voices?.firstOrNull { it.name == s.voice }
            if (chosen == null) { speaking.remove(id); s.answers.fail(Failure("missing", "This phone has no such voice.")); s.answers.end(); return }
            tts.voice = chosen
        }
        tts.setSpeechRate(s.rate); tts.setPitch(s.pitch)
        tts.speak(s.words, TextToSpeech.QUEUE_ADD, Bundle().apply { putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, s.volume) }, id)
    }
    private fun done(id: String) { val s = speaking.remove(id) ?: return; s.answers.end(); s.answers.send(SoundEvent.Finished) }

    /** Reports ten times a second, until `now` is null or the app stops the call. */
    private fun follow(answers: Answers<SoundEvent>, stop: () -> Unit, finished: () -> Unit, now: () -> Triple<Double, Double, Double>?) {
        val later = native.later
        val tick = object : Runnable {
            override fun run() {
                val (at, length, loud) = now() ?: run { answers.end(); stop(); finished(); return }
                answers.send(SoundEvent.At(at, length, loud))
                later.postDelayed(this, 100)
            }
        }
        later.post(tick)
        answers.onStop { later.removeCallbacks(tick); stop(); finished() }
    }
}
