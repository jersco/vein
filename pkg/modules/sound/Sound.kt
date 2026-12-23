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

class SoundModule : Module() {
    private var voice: TextToSpeech? = null
    private var ready = false
    private val speaking = LinkedHashMap<String, Triple<Call, String, String>>()

    override fun setup() {
        on("play") { call ->
            val path = call.args.text(); val volume = call.args.num().toFloat(); val again = call.args.flag()
            val player = MediaPlayer()
            player.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build())
            val at = files.at(path)
            if (!at.exists()) throw Failure("missing", "There is no file $path.")
            try { player.setDataSource(at.path); player.prepare() } catch (_: java.io.IOException) { player.release(); throw Failure("failed", "$path cannot be played.") }
            player.setVolume(volume, volume)
            player.isLooping = again
            player.start()
            // Android tells how loud it is only to an app that may use the microphone, so apps get none.
            follow(call, { player.release() }, { call.reply("finished") }) { if (player.isPlaying) Triple(player.currentPosition / 1000.0, player.duration / 1000.0, 0.0) else null }
        }
        on("record") { call -> ask(Manifest.permission.RECORD_AUDIO) { yes ->
            try {
                if (!yes) throw Failure("denied", "The app may not use the microphone.")
                val path = call.args.text(); val at = files.at(path)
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
                follow(call, { try { r.stop() } catch (_: RuntimeException) {}; r.release() }, { call.reply("recorded") { text(path) } }) { Triple((System.nanoTime() - began) / 1e9, 0.0, r.maxAmplitude / 32767.0) }
            } catch (e: Exception) { call.fail(e) }
        } }
        on("say") { call ->
            speaking["${call.id}"] = Triple(call, call.args.text(), call.args.text())
            call.onStop = { voice?.stop(); done("${call.id}") }
            if (voice == null) voice = TextToSpeech(activity) { status ->
                if (status != TextToSpeech.SUCCESS) { voice = null; for ((c) in speaking.values.toList()) c.fail("unavailable", "This phone cannot speak."); speaking.clear(); return@TextToSpeech }
                ready = true
                voice?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(id: String) {}
                    override fun onDone(id: String) { native.view.later.post { done(id) } }
                    @Deprecated("") override fun onError(id: String) = onDone(id)
                    override fun onStop(id: String, interrupted: Boolean) = onDone(id)
                })
                for (id in speaking.keys.toList()) speak(id)
            } else if (ready) speak("${call.id}")
        }
    }
    private fun speak(id: String) { val (_, words, language) = speaking[id] ?: return; voice?.language = if (language.isEmpty()) Locale.getDefault() else Locale.forLanguageTag(language); voice?.speak(words, TextToSpeech.QUEUE_ADD, Bundle(), id) }
    private fun done(id: String) { val (call) = speaking.remove(id) ?: return; call.onStop = null; call.reply("finished") }

    /** Reports ten times a second, until `now` is null or the app stops the call. */
    private fun follow(call: Call, stop: () -> Unit, finished: () -> Unit, now: () -> Triple<Double, Double, Double>?) {
        val later = native.view.later
        val tick = object : Runnable {
            override fun run() {
                val (at, length, loud) = now() ?: run { call.onStop = null; stop(); finished(); return }
                call.reply("at") { num(at); num(length); num(loud) }
                later.postDelayed(this, 100)
            }
        }
        call.onStop = { later.removeCallbacks(tick); stop(); finished() }
        later.post(tick)
    }
}
