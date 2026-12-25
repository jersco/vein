// Who holds what, what audio focus the app is to ask for, and what each holder is to hear. The rules of Audio.kt, which
// only carries them out and passes on what the phone says: nothing of Android in them, so that scripts/test/audio-test.sh runs them on any computer.
package blood

/** What a sound needs of the phone while it lasts. */
enum class AudioNeed {
    /** A short sound over whatever else plays. */
    effect,
    /** Words read aloud: other apps' sound is quieter meanwhile. */
    speech,
    /** What the person listens to, such as music or a talk: other apps' sound stops. */
    media,
    /** The app listens or records: other apps' sound stops and comes back after. */
    microphone,
}

/** What the owner tells a holder. */
enum class AudioWord {
    /** Stop for now: the microphone is open or a call is on. `goOn` follows. */
    pause,
    /** Stop until the person says play: another app took the sound for good, or the headphones were pulled. */
    stop,
    /** What paused it is over. */
    goOn,
    /** Words are read over it, and then no more. */
    quieter, louder,
    /** A call or an alarm took the microphone: finish with what there is. */
    end,
}

/** The one focus the app asks Android for. */
enum class AudioFocus { none, mayDuck, gain, transient }

fun audioFocus(held: Collection<AudioNeed>) = when {
    AudioNeed.microphone in held -> AudioFocus.transient
    AudioNeed.media in held -> AudioFocus.gain
    AudioNeed.speech in held -> AudioFocus.mayDuck
    else -> AudioFocus.none
}

/** There is one microphone: a second holder of it is refused. */
fun audioRefused(need: AudioNeed, held: Collection<AudioNeed>) = need == AudioNeed.microphone && AudioNeed.microphone in held

/** How a holder is to be now. Only the app's own media gives way to the app's own sounds. */
data class AudioState(val paused: Boolean = false, val quiet: Boolean = false)

fun audioState(need: AudioNeed, held: Collection<AudioNeed>, called: Boolean): AudioState {
    if (need != AudioNeed.media) return AudioState()
    val paused = called || AudioNeed.microphone in held
    return AudioState(paused, !paused && AudioNeed.speech in held)
}

data class AudioSaid(val to: Int, val word: AudioWord)

/** What to do, in this order: say `first`, ask focus for `needs` (null leaves it: a call has it), say `then`. */
class AudioOut(val first: MutableList<AudioSaid>, val needs: List<AudioNeed>?, val then: MutableList<AudioSaid> = mutableListOf()) {
    /** `then`, where the phone said no to what was asked: nothing goes on, not even for a moment. */
    fun after(granted: Boolean) = if (granted) then else then.filter { it.word != AudioWord.goOn }
}

class AudioMachine {
    /** `stopped`: silent until the person says otherwise. `lost`: the sound is another app's, so it does not count. */
    private class Held(val id: Int, val need: AudioNeed, var stopped: Boolean = false, var lost: Boolean = false, var told: AudioState = AudioState())
    private val holds = ArrayList<Held>()
    private var last = 0
    /** A call, or another app that will give the sound back. */
    private var called = false
    private var asking = 0
    private var current = 0

    private val counted get() = holds.filter { !it.lost }.map { it.need }
    val needs get() = if (called) null else counted
    fun paused(id: Int) = holds.any { it.id == id && (it.stopped || it.told.paused) }

    /** The number of a new request for focus. */
    fun ask() = ++asking
    /** The request that stands now, or 0 for none. What another one says is not listened to. */
    fun keep(request: Int) { current = request }
    fun stale(from: Int) = from != current

    /** null where there is one microphone and it is held. */
    fun hold(need: AudioNeed): Pair<Int, AudioOut>? {
        if (audioRefused(need, holds.map { it.need })) return null
        // Listening is a claim of its own, which the phone answers. An effect or words are not: a call goes on.
        if (need == AudioNeed.microphone) called = false
        holds.add(Held(++last, need))
        return last to settle()
    }
    fun release(id: Int): AudioOut {
        holds.removeAll { it.id == id }
        return settle()
    }
    /** The person says play. */
    fun again(id: Int): AudioOut {
        holds.find { it.id == id }?.let { it.stopped = false; it.lost = false }
        called = false
        return settle()
    }
    /** A call or another app has the sound and may give it back. */
    fun interrupted(): AudioOut {
        called = true
        return settle(ending())
    }
    /** The phone would not give the sound: a call is on. */
    fun refused() = interrupted()
    fun over(resume: Boolean): AudioOut {
        called = false
        return settle(if (resume) emptyList() else stop(lose = true))
    }
    fun lost(): AudioOut {
        called = false
        return settle(ending() + stop(lose = true))
    }
    /** Headphones pulled: what plays should not go on aloud. The sound is still the app's. */
    fun unplugged() = settle(stop(lose = false))

    private fun ending() = holds.filter { it.need == AudioNeed.microphone }.map { AudioSaid(it.id, AudioWord.end) }
    private fun stop(lose: Boolean): List<AudioSaid> {
        val said = ArrayList<AudioSaid>()
        for (h in holds) {
            if (h.need != AudioNeed.media) continue
            if (!h.stopped) said.add(AudioSaid(h.id, AudioWord.stop))
            h.stopped = true
            h.told = h.told.copy(paused = false)
            if (lose) h.lost = true
        }
        return said
    }
    private fun settle(said: List<AudioSaid> = emptyList()): AudioOut {
        // Nothing left that a call holds back: nobody may ever say it is over.
        if (counted.isEmpty()) called = false
        val out = AudioOut(said.toMutableList(), needs)
        for (h in holds) {
            val was = h.told
            var now = audioState(h.need, counted, called)
            if (h.stopped) now = now.copy(paused = false)
            if (now.paused && !was.paused) out.first.add(AudioSaid(h.id, AudioWord.pause))
            if (now.quiet && !was.quiet) out.first.add(AudioSaid(h.id, AudioWord.quieter))
            if (!now.paused && was.paused) out.then.add(AudioSaid(h.id, AudioWord.goOn))
            if (!now.quiet && was.quiet) out.then.add(AudioSaid(h.id, AudioWord.louder))
            h.told = now
        }
        return out
    }
}
