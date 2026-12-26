// What the iPhone's audio session is for every one and every two needs, and what holders hear as things happen one after
// the other: pkg/native/ios/AudioRules.swift. The same sequences as audio-test.kt.
import Foundation

@main struct Test {
    static func main() {
        let ambient = AudioPlan.rest
        let mixing = AudioPlan(category: .playback, mixes: true, ducks: false)
        let ducking = AudioPlan(category: .playback, mixes: true, ducks: true)
        let alone = AudioPlan(category: .playback, mixes: false, ducks: false)
        let record = AudioPlan(category: .playAndRecord, mixes: false, ducks: false)
        func check(_ held: [AudioNeed], _ plan: AudioPlan) {
            precondition(AudioPlan.of(held) == plan, "\(held) gives \(AudioPlan.of(held)), not \(plan)")
            precondition(AudioPlan.of(held.reversed()) == plan, "the order of \(held) matters")
        }
        check([], ambient)
        // Alone.
        check([.effect], mixing); check([.speech], ducking); check([.media], alone); check([.microphone], record)
        // Every pair, two of a kind included.
        check([.effect, .effect], mixing); check([.effect, .speech], ducking); check([.effect, .media], alone); check([.effect, .microphone], record)
        check([.speech, .speech], ducking); check([.speech, .media], alone); check([.speech, .microphone], record)
        check([.media, .media], alone); check([.media, .microphone], record)
        check([.microphone, .microphone], record)
        precondition(AudioNeed.allCases.count == 4, "a new need: add its pairs")
        precondition(!ambient.takes && !mixing.takes && ducking.takes && alone.takes && record.takes)

        for need in AudioNeed.allCases {
            for held in AudioNeed.allCases {
                precondition(AudioPlan.refused(need, among: [held]) == (need == .microphone && held == .microphone))
                let state = AudioState.of(need, among: [need, held], called: false)
                precondition(state.paused == (need == .media && held == .microphone), "\(need) beside \(held)")
                precondition(state.quiet == (need == .media && held == .speech), "\(need) beside \(held)")
            }
            precondition(AudioState.of(need, among: [need], called: true).paused == (need == .media))
        }
        // Words over the music do not turn down what the microphone has paused.
        precondition(!AudioState.of(.media, among: [.media, .speech, .microphone], called: false).quiet)
        sequences()
        print("✓ audio rules, iPhone")
    }

    static func sequences() {
        var wrong = 0, m = AudioMachine()
        /// What was said, to whom, and what the session is to be for: "keep" leaves it.
        func expect(_ out: AudioMachine.Out, _ said: String, _ needs: String, _ when: String) {
            let got = (out.first + out.then).map { "\($0.to):\($0.word)" }.joined(separator: " ")
            let session = out.needs.map { $0.isEmpty ? "none" : $0.map { "\($0)" }.joined(separator: ",") } ?? "keep"
            if got != said || session != needs { print("✗ \(when): said '\(got)' for \(session), not '\(said)' for \(needs)"); wrong += 1 }
        }
        func hold(_ need: AudioNeed, _ said: String, _ needs: String, _ when: String) { expect(m.hold(need)!.out, said, needs, when) }
        func fresh(_ needs: AudioNeed...) { m = AudioMachine(); for need in needs { _ = m.hold(need) } }

        fresh(.media)
        expect(m.interrupted(), "1:pause", "keep", "a call during music")
        expect(m.over(resume: true), "1:goOn", "media", "the call over")

        fresh(.media); _ = m.interrupted()
        hold(.effect, "", "keep", "a click during a call")
        expect(m.release(2), "", "keep", "the click over, the call not")
        hold(.speech, "", "keep", "words during a call")
        expect(m.release(3), "", "keep", "the words over, the call not")
        expect(m.over(resume: true), "1:goOn", "media", "the call over after clicks")

        fresh(.media)
        expect(m.lost(), "1:stop", "none", "another music app")
        hold(.effect, "", "effect", "a click after another music app")
        expect(m.release(2), "", "none", "that click over")
        expect(m.again(1), "", "media", "play again")

        fresh(.media); _ = m.interrupted()
        expect(m.over(resume: false), "1:stop", "none", "iPhone: the other sound over, not to go on")
        hold(.effect, "", "effect", "a click after that")

        fresh(.media); _ = m.interrupted()
        expect(m.lost(), "1:stop", "none", "another app takes it for good during a call")
        expect(m.over(resume: true), "", "none", "the call over: nothing starts by itself")
        precondition(m.paused(1))
        expect(m.again(1), "", "media", "until the person says play")
        precondition(!m.paused(1))

        fresh(.media)
        expect(m.unplugged(), "1:stop", "media", "headphones pulled")
        hold(.microphone, "", "media,microphone", "a recording after that")
        expect(m.release(2), "", "media", "the recording over: it stays quiet")
        expect(m.again(1), "", "media", "play after headphones")

        fresh(.media)
        hold(.speech, "1:quieter", "media,speech", "words over music")
        hold(.microphone, "1:pause 1:louder", "media,speech,microphone", "a recording over both")
        expect(m.release(2), "", "media,microphone", "the words over")
        expect(m.release(3), "1:goOn", "media", "the recording over")

        fresh(.media)
        expect(m.release(1), "", "none", "a track replaced")
        hold(.media, "", "media", "by the next")
        fresh(.media); _ = m.interrupted()
        expect(m.release(1), "", "none", "a track given up during a call")
        hold(.media, "", "media", "another asked for")
        expect(m.refused(), "2:pause", "keep", "the phone says no")
        expect(m.over(resume: true), "2:goOn", "media", "and later that it is over")

        fresh(.media, .effect)
        expect(m.interrupted(), "1:pause", "keep", "a call over music and a click")
        expect(m.release(2), "", "keep", "the click released while called")
        expect(m.release(1), "", "none", "the track released while called")

        fresh(.media)
        expect(m.refused(), "1:pause", "keep", "refused")
        expect(m.again(1), "1:goOn", "media", "the person tries again")
        expect(m.refused(), "1:pause", "keep", "refused again")

        fresh(.media); _ = m.interrupted()
        hold(.microphone, "", "media,microphone", "a recording asked for in a call")
        expect(m.refused(), "2:end", "keep", "and refused")

        fresh(.media)
        hold(.microphone, "1:pause", "media,microphone", "a recording over music")
        expect(m.again(1), "", "media,microphone", "play while recording waits")
        precondition(m.hold(.microphone) == nil && m.paused(1))
        expect(m.interrupted(), "2:end", "keep", "a call during the recording")
        expect(m.release(2), "", "keep", "the recording kept")
        expect(m.over(resume: true), "1:goOn", "media", "then the call over")

        if wrong > 0 { print("\(wrong) wrong"); exit(1) }
    }
}
