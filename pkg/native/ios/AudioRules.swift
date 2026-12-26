// Who holds what, what the app's audio session is to be for, and what each holder is to hear. The rules of Audio.swift,
// which only carries them out and passes on what the phone says: nothing of the phone in them, so that scripts/test/audio-test.sh runs them on any Mac.

/// What a sound needs of the phone while it lasts.
enum AudioNeed: CaseIterable {
    /// A short sound over whatever else plays.
    case effect
    /// Words read aloud: other apps' sound is quieter meanwhile.
    case speech
    /// What the person listens to, such as music or a talk: other apps' sound stops.
    case media
    /// The app listens or records: other apps' sound stops and comes back after.
    case microphone
}

/// What the owner tells a holder.
enum AudioWord {
    /// Stop for now: the microphone is open or a call is on. `goOn` follows.
    case pause
    /// Stop until the person says play: another app took the sound for good, or the headphones were pulled.
    case stop
    /// What paused it is over.
    case goOn
    /// Words are read over it, and then no more.
    case quieter, louder
    /// A call or an alarm took the microphone: finish with what there is.
    case end
}

/// The session an iPhone is put into.
struct AudioPlan: Equatable {
    enum Category { case ambient, playback, playAndRecord }
    var category: Category, mixes: Bool, ducks: Bool
    /// Whether it quiets or stops other apps' sound, so that giving it back has to tell them.
    var takes: Bool { !mixes || ducks }

    static let rest = AudioPlan(category: .ambient, mixes: true, ducks: false)
    static func of(_ held: [AudioNeed]) -> AudioPlan {
        if held.contains(.microphone) { return AudioPlan(category: .playAndRecord, mixes: false, ducks: false) }
        if held.contains(.media) { return AudioPlan(category: .playback, mixes: false, ducks: false) }
        if held.contains(.speech) { return AudioPlan(category: .playback, mixes: true, ducks: true) }
        if held.contains(.effect) { return AudioPlan(category: .playback, mixes: true, ducks: false) }
        return rest
    }
    /// There is one microphone: a second holder of it is refused.
    static func refused(_ need: AudioNeed, among held: [AudioNeed]) -> Bool { need == .microphone && held.contains(.microphone) }
}

/// How a holder is to be now. Only the app's own media gives way to the app's own sounds.
struct AudioState: Equatable {
    var paused = false, quiet = false
    static func of(_ need: AudioNeed, among held: [AudioNeed], called: Bool) -> AudioState {
        guard need == .media else { return AudioState() }
        let paused = called || held.contains(.microphone)
        return AudioState(paused: paused, quiet: !paused && held.contains(.speech))
    }
}

struct AudioMachine {
    struct Said: Equatable { let to: Int, word: AudioWord }
    /// What to do, in this order: say `first`, set the session for `needs` (nil leaves it: a call has it), say `then`.
    struct Out { var first: [Said], needs: [AudioNeed]?, then: [Said] = [] }
    /// `stopped`: silent until the person says otherwise. `lost`: the sound is another app's, so it does not count.
    private struct Held { let id: Int, need: AudioNeed; var stopped = false, lost = false, told = AudioState() }
    private var holds: [Held] = []
    private var last = 0
    /// A call, or another app that will give the sound back.
    private var called = false

    private var counted: [AudioNeed] { holds.filter { !$0.lost }.map(\.need) }
    var needs: [AudioNeed]? { called ? nil : counted }
    func paused(_ id: Int) -> Bool { holds.contains { $0.id == id && ($0.stopped || $0.told.paused) } }

    /// nil where there is one microphone and it is held.
    mutating func hold(_ need: AudioNeed) -> (id: Int, out: Out)? {
        if AudioPlan.refused(need, among: holds.map(\.need)) { return nil }
        // Listening is a claim of its own, which the phone answers. An effect or words are not: a call goes on.
        if need == .microphone { called = false }
        last += 1
        holds.append(Held(id: last, need: need))
        return (last, settle())
    }
    mutating func release(_ id: Int) -> Out {
        holds.removeAll { $0.id == id }
        return settle()
    }
    /// The person says play.
    mutating func again(_ id: Int) -> Out {
        if let i = holds.firstIndex(where: { $0.id == id }) { (holds[i].stopped, holds[i].lost) = (false, false) }
        called = false
        return settle()
    }
    /// A call or another app has the sound and may give it back.
    mutating func interrupted() -> Out {
        called = true
        return settle(ending())
    }
    /// The phone would not give the sound: a call is on.
    mutating func refused() -> Out { interrupted() }
    mutating func over(resume: Bool) -> Out {
        called = false
        return settle(resume ? [] : stop(lose: true))
    }
    mutating func lost() -> Out {
        called = false
        return settle(ending() + stop(lose: true))
    }
    /// Headphones pulled: what plays should not go on aloud. The sound is still the app's.
    mutating func unplugged() -> Out { settle(stop(lose: false)) }

    private func ending() -> [Said] { holds.filter { $0.need == .microphone }.map { Said(to: $0.id, word: .end) } }
    private mutating func stop(lose: Bool) -> [Said] {
        var said: [Said] = []
        for i in holds.indices where holds[i].need == .media {
            if !holds[i].stopped { said.append(Said(to: holds[i].id, word: .stop)) }
            holds[i].stopped = true
            holds[i].told.paused = false
            if lose { holds[i].lost = true }
        }
        return said
    }
    private mutating func settle(_ said: [Said] = []) -> Out {
        // Nothing left that a call holds back: nobody may ever say it is over.
        if counted.isEmpty { called = false }
        var out = Out(first: said, needs: needs)
        for i in holds.indices {
            let id = holds[i].id, was = holds[i].told
            var now = AudioState.of(holds[i].need, among: counted, called: called)
            if holds[i].stopped { now.paused = false }
            if now.paused && !was.paused { out.first.append(Said(to: id, word: .pause)) }
            if now.quiet && !was.quiet { out.first.append(Said(to: id, word: .quieter)) }
            if !now.paused && was.paused { out.then.append(Said(to: id, word: .goOn)) }
            if !now.quiet && was.quiet { out.then.append(Said(to: id, word: .louder)) }
            holds[i].told = now
        }
        return out
    }
}
