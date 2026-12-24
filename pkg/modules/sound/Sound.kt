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
    private val speaking = LinkedHashMap<String, Speech>()
    private val waiting = ArrayList<Call>()
    private class Speech(val call: Call, val words: String, val voice: String, val language: String, val rate: Float, val pitch: Float, val volume: Float)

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
        on("say") { call -> read(Speech(call, call.args.text(), "", call.args.text(), 1f, 1f, 1f)) }
        on("speak") { call ->
            val a = call.args
            read(Speech(call, a.text(), a.text(), a.text(), a.num().toFloat().coerceIn(0.1f, 4f), a.num().toFloat().coerceIn(0.5f, 2f), a.num().toFloat().coerceIn(0f, 1f)))
        }
        on("voices") { call -> if (ready) tell(call) else { waiting.add(call); start() } }
    }

    private fun read(speech: Speech) {
        val id = "${speech.call.id}"
        speaking[id] = speech
        speech.call.onStop = { voice?.stop(); done(id) }
        if (ready) speak(id) else start()
    }
    /** The engine takes a moment the first time: what waits for it is done when it answers. */
    private fun start() {
        if (voice != null) return
        voice = TextToSpeech(activity) { status ->
            if (status != TextToSpeech.SUCCESS) {
                voice = null
                for (s in speaking.values.toList()) s.call.fail("unavailable", "This phone cannot speak.")
                for (c in waiting) c.fail("unavailable", "This phone cannot speak.")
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
            for (c in waiting) tell(c)
            waiting.clear()
        }
    }
    private fun tell(call: Call) {
        val all = voice?.voices?.filter { !it.isNetworkConnectionRequired }?.sortedBy { it.name } ?: emptyList()
        call.reply("voices") { list(all) { text(it.name); text(it.name); text(it.locale.toLanguageTag()) } }
    }
    private fun speak(id: String) {
        val s = speaking[id] ?: return
        val tts = voice ?: return
        if (s.voice.isEmpty()) tts.language = if (s.language.isEmpty()) Locale.getDefault() else Locale.forLanguageTag(s.language)
        else {
            val chosen = tts.voices?.firstOrNull { it.name == s.voice }
            if (chosen == null) { speaking.remove(id); s.call.onStop = null; s.call.fail("missing", "This phone has no such voice."); return }
            tts.voice = chosen
        }
        tts.setSpeechRate(s.rate); tts.setPitch(s.pitch)
        tts.speak(s.words, TextToSpeech.QUEUE_ADD, Bundle().apply { putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, s.volume) }, id)
    }
    private fun done(id: String) { val s = speaking.remove(id) ?: return; s.call.onStop = null; s.call.reply("finished") }

    /** Reports ten times a second, until `now` is null or the app stops the call. */
    private fun follow(call: Call, stop: () -> Unit, finished: () -> Unit, now: () -> Triple<Double, Double, Double>?) {
        val later = native.later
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
