import AVFoundation

/// A need for sound, held until it is given up. The app has one audio session and `BloodAudio` alone sets it, from all
/// that is held, so a plugin never touches it:
///
///     try answers.hold(.media) { word in ... }   // given up when the call ends or is stopped
///
/// What outlives a call, such as a view, makes its own `AudioHold`, keeps it, and says `release` when done. One that
/// is let go of without that is given up too.
@MainActor final class AudioHold {
    let need: AudioNeed
    fileprivate var id = 0
    fileprivate let hears: (AudioWord) -> Void
    /// Whether it is to stay silent just now: the microphone is open, a call is on, or it was told to `stop`.
    var paused: Bool { BloodAudio.paused(id) }

    init(_ need: AudioNeed, _ hears: @escaping (AudioWord) -> Void = { _ in }) throws {
        self.need = need
        self.hears = hears
        try BloodAudio.add(self)
    }
    func release() { BloodAudio.remove(id) }
    /// The person says play: it takes the sound again, after a call, another app or pulled headphones.
    func again() { BloodAudio.again(id) }
    deinit { Task { @MainActor in BloodAudio.sweep() } }
}

extension Answers {
    /// Holds a need for as long as this call lasts: it is given up when the call ends, is stopped or cannot begin.
    @discardableResult func hold(_ need: AudioNeed, _ hears: @escaping (AudioWord) -> Void = { _ in }) throws -> AudioHold {
        let held = try AudioHold(need, hears)
        whenOver { held.release() }
        return held
    }
}

/// The one owner of the app's audio session. What is to happen is decided in `AudioMachine` (AudioRules.swift).
@MainActor enum BloodAudio {
    private struct Weak { weak var hold: AudioHold? }
    private static var machine = AudioMachine()
    private static var holds: [Int: Weak] = [:]
    private static var applied = AudioPlan.rest
    /// Other apps' sound has been quieted or stopped since the session was last given back.
    private static var took = false
    private static var watching = false
    private static var leaving: Task<Void, Never>?

    fileprivate static func paused(_ id: Int) -> Bool { machine.paused(id) }
    fileprivate static func add(_ hold: AudioHold) throws {
        sweep()
        guard let (id, out) = machine.hold(hold.need) else { throw Failure(.unavailable, "It is recording already.") }
        watch()
        hold.id = id
        holds[id] = Weak(hold: hold)
        do { try carry(out) } catch {
            guard hold.need == .microphone else { return tell(machine.refused().first) }
            remove(id)
            throw error
        }
    }
    fileprivate static func remove(_ id: Int) {
        guard holds.removeValue(forKey: id) != nil else { return }
        follow(machine.release(id))
    }
    /// Gives up what was let go of without a word.
    fileprivate static func sweep() {
        for (id, held) in holds where held.hold == nil { remove(id) }
    }
    fileprivate static func again(_ id: Int) {
        applied = .rest
        follow(machine.again(id))
    }

    /// For what plays muted and holds nothing: left as iOS starts, the session would stop the person's music.
    static func rest() {
        if machine.needs?.isEmpty == true && applied == .rest && !took { try? AVAudioSession.sharedInstance().setCategory(.ambient) }
    }

    private static func follow(_ out: AudioMachine.Out) {
        // The phone does not give the sound: a call is on.
        do { try carry(out) } catch { tell(machine.refused().first) }
    }
    private static func carry(_ out: AudioMachine.Out) throws {
        // What has to stop or turn down does so before the session changes, and goes on after it has.
        tell(out.first)
        // As things stand now: a holder may have given something up on hearing that.
        if let needs = machine.needs { try apply(needs) }
        tell(out.then)
    }
    private static func tell(_ said: [AudioMachine.Said]) {
        for one in said { holds[one.to]?.hold?.hears(one.word) }
    }

    private static func apply(_ needs: [AudioNeed]) throws {
        leaving?.cancel()
        leaving = nil
        if needs.isEmpty {
            if applied == .rest && !took { return }
            // A moment, for the next sound of the same kind, and because a voice that has just ended still runs.
            leaving = Task {
                try? await Task.sleep(for: .seconds(0.3))
                if !Task.isCancelled { leave() }
            }
            return
        }
        let plan = AudioPlan.of(needs)
        if plan == applied { return }
        var options: AVAudioSession.CategoryOptions = []
        if plan.category != .ambient && plan.mixes { options.insert(plan.ducks ? .duckOthers : .mixWithOthers) }
        if plan.category == .playAndRecord {
            // Bluetooth headphones go on playing while the app records. Never `.allowBluetoothHFP`: it takes a headset's
            // microphone, and all sound is then as poor as a phone call for as long as the recording runs.
            options.formUnion([.defaultToSpeaker, .allowBluetoothA2DP])
            // AirPods that can record in full quality do; what cannot ignores it. A Mac has no such word.
            #if !targetEnvironment(macCatalyst)
            if #available(iOS 26, *) { options.insert(.bluetoothHighQualityRecording) }
            #endif
        }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(category(plan), mode: .default, options: options)
        try session.setActive(true)
        applied = plan
        took = took || plan.takes
    }
    private static func category(_ plan: AudioPlan) -> AVAudioSession.Category {
        switch plan.category {
        case .ambient: .ambient
        case .playback: .playback
        case .playAndRecord: .playAndRecord
        }
    }
    /// Gives the session back: other apps' sound goes on, and a sound of the app's that nobody holds mixes with it.
    private static func leave() {
        let session = AVAudioSession.sharedInstance()
        if took { try? session.setActive(false, options: .notifyOthersOnDeactivation) }
        try? session.setCategory(.ambient)
        applied = .rest
        took = false
    }

    /// Calls, alarms and pulled headphones, heard here once for everybody.
    private static func watch() {
        if watching { return }
        watching = true
        let center = NotificationCenter.default
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { note in
            let began = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue
            let resume = (note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt).map { AVAudioSession.InterruptionOptions(rawValue: $0).contains(.shouldResume) } ?? false
            MainActor.assumeIsolated { interrupted(began: began, resume: resume) }
        }
        center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { note in
            // Headphones pulled out: it should not go on aloud.
            let why = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            if why == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                MainActor.assumeIsolated { follow(machine.unplugged()) }
            }
        }
    }
    private static func interrupted(began: Bool, resume: Bool) {
        // Either way the system has taken the session from under us.
        applied = .rest
        follow(began ? machine.interrupted() : machine.over(resume: resume))
    }
}
