// What audio focus Android is asked for with every one and every two needs, and what holders hear as things happen one
// after the other: pkg/native/android/AudioRules.kt. The same sequences as audio-test.swift.
import blood.*

fun main() {
    fun focus(focus: AudioFocus, vararg held: AudioNeed) {
        check(audioFocus(held.toList()) == focus) { "${held.toList()} asks ${audioFocus(held.toList())}, not $focus" }
        check(audioFocus(held.reversed()) == focus) { "the order of ${held.toList()} matters" }
    }
    val (effect, speech, media, microphone) = AudioNeed.values()
    check(AudioNeed.values().size == 4) { "a new need: add its pairs" }
    focus(AudioFocus.none)
    // Alone.
    focus(AudioFocus.none, effect); focus(AudioFocus.mayDuck, speech); focus(AudioFocus.gain, media); focus(AudioFocus.transient, microphone)
    // Every pair, two of a kind included.
    focus(AudioFocus.none, effect, effect); focus(AudioFocus.mayDuck, effect, speech); focus(AudioFocus.gain, effect, media); focus(AudioFocus.transient, effect, microphone)
    focus(AudioFocus.mayDuck, speech, speech); focus(AudioFocus.gain, speech, media); focus(AudioFocus.transient, speech, microphone)
    focus(AudioFocus.gain, media, media); focus(AudioFocus.transient, media, microphone)
    focus(AudioFocus.transient, microphone, microphone)

    for (need in AudioNeed.values()) {
        for (held in AudioNeed.values()) {
            check(audioRefused(need, listOf(held)) == (need == microphone && held == microphone))
            val state = audioState(need, listOf(need, held), called = false)
            check(state.paused == (need == media && held == microphone)) { "$need beside $held" }
            check(state.quiet == (need == media && held == speech)) { "$need beside $held" }
        }
        check(audioState(need, listOf(need), called = true).paused == (need == media))
    }
    // Words over the music do not turn down what the microphone has paused.
    check(!audioState(media, listOf(media, speech, microphone), called = false).quiet)
    sequences()
    println("✓ audio rules, Android")
}

fun sequences() {
    var wrong = 0
    var m = AudioMachine()
    /** What was said, to whom, and what the focus is to be for: "keep" leaves it. */
    fun expect(out: AudioOut, said: String, needs: String, whenThat: String) {
        val got = (out.first + out.then).joinToString(" ") { "${it.to}:${it.word}" }
        val focus = out.needs?.let { if (it.isEmpty()) "none" else it.joinToString(",") } ?: "keep"
        if (got != said || focus != needs) { println("✗ $whenThat: said '$got' for $focus, not '$said' for $needs"); wrong++ }
    }
    fun hold(need: AudioNeed, said: String, needs: String, whenThat: String) = expect(m.hold(need)!!.second, said, needs, whenThat)
    fun fresh(vararg needs: AudioNeed) { m = AudioMachine(); for (need in needs) m.hold(need) }
    val (effect, speech, media, microphone) = AudioNeed.values()

    fresh(media)
    expect(m.interrupted(), "1:pause", "keep", "a call during music")
    expect(m.over(resume = true), "1:goOn", "media", "the call over")

    fresh(media); m.interrupted()
    hold(effect, "", "keep", "a click during a call")
    expect(m.release(2), "", "keep", "the click over, the call not")
    hold(speech, "", "keep", "words during a call")
    expect(m.release(3), "", "keep", "the words over, the call not")
    expect(m.over(resume = true), "1:goOn", "media", "the call over after clicks")

    fresh(media)
    expect(m.lost(), "1:stop", "none", "another music app")
    hold(effect, "", "effect", "a click after another music app")
    expect(m.release(2), "", "none", "that click over")
    expect(m.again(1), "", "media", "play again")

    fresh(media); m.interrupted()
    expect(m.over(resume = false), "1:stop", "none", "iPhone: the other sound over, not to go on")
    hold(effect, "", "effect", "a click after that")

    fresh(media); m.interrupted()
    expect(m.lost(), "1:stop", "none", "another app takes it for good during a call")
    expect(m.over(resume = true), "", "none", "the call over: nothing starts by itself")
    check(m.paused(1))
    expect(m.again(1), "", "media", "until the person says play")
    check(!m.paused(1))

    fresh(media)
    expect(m.unplugged(), "1:stop", "media", "headphones pulled")
    hold(microphone, "", "media,microphone", "a recording after that")
    expect(m.release(2), "", "media", "the recording over: it stays quiet")
    expect(m.again(1), "", "media", "play after headphones")

    fresh(media)
    hold(speech, "1:quieter", "media,speech", "words over music")
    hold(microphone, "1:pause 1:louder", "media,speech,microphone", "a recording over both")
    expect(m.release(2), "", "media,microphone", "the words over")
    expect(m.release(3), "1:goOn", "media", "the recording over")

    fresh(media)
    expect(m.release(1), "", "none", "a track replaced")
    hold(media, "", "media", "by the next")
    fresh(media); m.interrupted()
    expect(m.release(1), "", "none", "a track given up during a call")
    hold(media, "", "media", "another asked for")
    expect(m.refused(), "2:pause", "keep", "the phone says no")
    expect(m.over(resume = true), "2:goOn", "media", "and later that it is over")

    fresh(media, effect)
    expect(m.interrupted(), "1:pause", "keep", "a call over music and a click")
    expect(m.release(2), "", "keep", "the click released while called")
    expect(m.release(1), "", "none", "the track released while called")

    fresh(media)
    expect(m.refused(), "1:pause", "keep", "refused")
    expect(m.again(1), "1:goOn", "media", "the person tries again")
    expect(m.refused(), "1:pause", "keep", "refused again")

    fresh(media); m.interrupted()
    hold(microphone, "", "media,microphone", "a recording asked for in a call")
    expect(m.refused(), "2:end", "keep", "and refused")

    fresh(media)
    hold(microphone, "1:pause", "media,microphone", "a recording over music")
    expect(m.again(1), "", "media,microphone", "play while recording waits")
    check(m.hold(microphone) == null && m.paused(1))
    expect(m.interrupted(), "2:end", "keep", "a call during the recording")
    expect(m.release(2), "", "keep", "the recording kept")
    expect(m.over(resume = true), "1:goOn", "media", "then the call over")

    // Android answers at once. After a no, as during a call, nothing may go on, not even for a moment.
    fresh(media); m.interrupted()
    val tried = m.again(1)
    check(tried.after(granted = true).any { it.word == AudioWord.goOn } && tried.after(granted = false).none { it.word == AudioWord.goOn }) { "it goes on into a call" }

    // What a request that no longer stands says is not listened to. One the phone turned down does not take the place
    // of the one before it, which may still say that the call is over.
    val old = m.ask(); m.keep(old)
    val failed = m.ask()
    check(!m.stale(old) && m.stale(failed)) { "a refused request takes the place of the one that stands" }
    m.keep(failed)
    check(m.stale(old)) { "an old request is listened to" }
    m.keep(0)
    check(m.stale(failed)) { "a request given up is listened to" }

    check(wrong == 0) { "$wrong wrong" }
}
