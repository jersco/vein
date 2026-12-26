package blood

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import java.lang.ref.WeakReference

/**
 * A need for sound, held until it is given up. `BloodAudio` alone asks Android for audio focus, from all that is held,
 * so a plugin never does:
 *
 *     answers.hold(AudioNeed.media) { word -> ... }   // given up when the call ends or is stopped
 *
 * What outlives a call, such as a view, uses `BloodAudio.hold`, keeps what it gives, and says `release` when done.
 */
class AudioHold internal constructor(val need: AudioNeed, internal val id: Int, internal val hears: (AudioWord) -> Unit) {
    /** Whether it is to stay silent just now: the microphone is open, a call is on, or it was told to `stop`. */
    val paused get() = BloodAudio.paused(id)
    fun release() = BloodAudio.remove(id)
    /** The person says play: it takes the sound again, after a call, another app or pulled headphones. */
    fun again() = BloodAudio.again(id)
}

/** The one owner of the app's audio focus, on the main thread. What is to happen is decided in `AudioMachine`. */
object BloodAudio {
    private val machine = AudioMachine()
    private val holds = HashMap<Int, WeakReference<AudioHold>>()
    private var context: Context? = null
    private var asked = AudioFocus.none
    private var request: AudioFocusRequest? = null
    private var unplugged: BroadcastReceiver? = null
    private val later by lazy { Handler(Looper.getMainLooper()) }
    private val leave = Runnable { give() }

    fun hold(context: Context, need: AudioNeed, hears: (AudioWord) -> Unit = {}): AudioHold {
        sweep()
        val (id, out) = machine.hold(need) ?: throw Failure("unavailable", "It is recording already.")
        this.context = context.applicationContext
        val hold = AudioHold(need, id, hears)
        holds[id] = WeakReference(hold)
        if (!carry(out) && need == AudioNeed.microphone) {
            remove(id)
            throw Failure("unavailable", "A call is on.")
        }
        return hold
    }
    internal fun paused(id: Int) = machine.paused(id)
    internal fun remove(id: Int) {
        if (holds.remove(id) != null) carry(machine.release(id))
    }
    /** Gives up what was let go of without a word. */
    private fun sweep() {
        for (id in holds.filterValues { it.get() == null }.keys.toList()) remove(id)
    }
    internal fun again(id: Int) {
        give()
        carry(machine.again(id))
    }

    /** Says and asks what the machine says. False where the phone would not give the sound. */
    private fun carry(out: AudioOut): Boolean {
        // What has to stop or turn down does so before others are quieted, and goes on after.
        tell(out.first)
        // As things stand now: a holder may have given something up on hearing that.
        val granted = machine.needs?.let(::apply) ?: true
        tell(out.after(granted))
        if (!granted) tell(machine.refused().first)
        return granted
    }
    private fun tell(said: List<AudioSaid>) {
        for (one in said) holds[one.to]?.get()?.hears?.invoke(one.word)
    }

    private fun apply(needs: List<AudioNeed>): Boolean {
        later.removeCallbacks(leave)
        unplugging(AudioNeed.media in needs)
        val focus = audioFocus(needs)
        // A moment, for the next sound of the same kind.
        if (focus == AudioFocus.none) { if (asked != AudioFocus.none) later.postDelayed(leave, 300); return true }
        if (focus == asked) return true
        val manager = context!!.getSystemService(AudioManager::class.java)
        val gain = when (focus) {
            AudioFocus.gain -> AudioManager.AUDIOFOCUS_GAIN
            AudioFocus.transient -> AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
            else -> AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
        }
        val sound = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(if (focus == AudioFocus.gain) AudioAttributes.CONTENT_TYPE_MUSIC else AudioAttributes.CONTENT_TYPE_SPEECH).build()
        val mine = machine.ask()
        val next = AudioFocusRequest.Builder(gain).setAudioAttributes(sound)
            .setOnAudioFocusChangeListener({ if (!machine.stale(mine)) heard(it) }, later)
            // During a call, music is told when it may begin.
            .setAcceptsDelayedFocusGain(focus == AudioFocus.gain).build()
        // The new one before the old one goes, so that nothing of another app's starts in between.
        val answer = manager.requestAudioFocus(next)
        // Turned down on the spot, as during a call: the one before stays, and says when that is over.
        if (answer == AudioManager.AUDIOFOCUS_REQUEST_FAILED) return false
        machine.keep(mine)
        request?.let { manager.abandonAudioFocusRequest(it) }
        request = next
        asked = focus
        return answer == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }
    private fun give() {
        later.removeCallbacks(leave)
        // Whatever the one given up still says is not listened to.
        machine.keep(0)
        request?.let { context?.getSystemService(AudioManager::class.java)?.abandonAudioFocusRequest(it) }
        request = null
        asked = AudioFocus.none
    }

    /** A call, an alarm or another app. A short sound that only asks to turn ours down, Android turns down itself. */
    private fun heard(change: Int) {
        when (change) {
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> carry(machine.interrupted())
            AudioManager.AUDIOFOCUS_LOSS -> { give(); carry(machine.lost()) }
            AudioManager.AUDIOFOCUS_GAIN -> carry(machine.over(resume = true))
        }
    }

    /** Headphones pulled out: what plays should not go on aloud. */
    private fun unplugging(listening: Boolean) {
        val c = context ?: return
        if (listening && unplugged == null) {
            unplugged = object : BroadcastReceiver() {
                override fun onReceive(c: Context, i: Intent) { carry(machine.unplugged()) }
            }.also { c.registerReceiver(it, IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)) }
        } else if (!listening) unplugged?.let { c.unregisterReceiver(it); unplugged = null }
    }
}
