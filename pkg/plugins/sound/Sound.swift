import AVFoundation

final class SoundPlugin: Plugin, SoundCalls, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var speaking: [ObjectIdentifier: Answers<SoundEvent>] = [:]
    private var playing: [Int: AVAudioPlayer] = [:]
    private var pending: [Int: (to: Double, secs: Double)] = [:]

    override func setup() { synthesizer.delegate = self }
    // What it holds of the phone's sound goes with its calls, which are stopped before this.
    override func end() { synthesizer.stopSpeaking(at: .immediate) }

    func play(path: String, volume: Double, loops: Bool, answers: Answers<SoundEvent>) async throws {
        let url = BloodFiles.url(path)
        guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
        try answers.hold(.effect)
        let player = try AVAudioPlayer(contentsOf: url)
        player.volume = Float(volume)
        player.numberOfLoops = loops ? -1 : 0
        player.isMeteringEnabled = true
        guard player.play() else { throw Failure(.failed, "\(path) cannot be played.") }
        let id = answers.id
        playing[id] = player
        if let asked = pending.removeValue(forKey: id) { player.setVolume(Float(max(0, min(1, asked.to))), fadeDuration: max(0, asked.secs)) }
        answers.whenOver { [weak self] in self?.playing.removeValue(forKey: id); self?.pending.removeValue(forKey: id) }
        follow(answers, stop: { player.stop() }) {
            player.updateMeters()
            return player.isPlaying ? (player.currentTime, player.duration, player.averagePower(forChannel: 0)) : nil
        } finished: { answers.send(.finished) }
    }

    func volume(id: Int, to: Double, secs: Double) async throws {
        guard let player = playing[id] else { pending[id] = (to, secs); return }
        player.setVolume(Float(max(0, min(1, to))), fadeDuration: max(0, secs))
    }

    func speak(words: String, voice: SoundVoice, answers: Answers<SoundEvent>) async throws {
        let speech = AVSpeechUtterance(string: words)
        if !voice.id.isEmpty {
            guard let chosen = AVSpeechSynthesisVoice(identifier: voice.id) else { throw Failure(.missing, "This phone has no such voice.") }
            speech.voice = chosen
        } else if !voice.language.isEmpty { speech.voice = AVSpeechSynthesisVoice(language: voice.language) }
        // Apple's scale is not a multiple of the usual speed: above it a little goes a long way.
        let pace = Float(voice.rate), usual = AVSpeechUtteranceDefaultSpeechRate
        speech.rate = max(AVSpeechUtteranceMinimumSpeechRate, min(AVSpeechUtteranceMaximumSpeechRate, pace < 1 ? usual * pace : usual + (pace - 1) * 0.15))
        speech.pitchMultiplier = max(0.5, min(2, Float(voice.pitch)))
        speech.volume = max(0, min(1, Float(voice.volume)))
        try read(speech, answers)
    }

    func voices() async throws -> SoundEvent {
        .voices(AVSpeechSynthesisVoice.speechVoices().map { SoundSpeaker(id: $0.identifier, name: $0.name, language: $0.language) })
    }

    private func read(_ speech: AVSpeechUtterance, _ answers: Answers<SoundEvent>) throws {
        try answers.hold(.speech)
        speaking[ObjectIdentifier(speech)] = answers
        answers.onStop { [unowned self] in synthesizer.stopSpeaking(at: .immediate) }
        synthesizer.speak(speech)
    }

    /// Reports ten times a second, until `now` is nil or the app stops the call.
    private func follow(_ answers: Answers<SoundEvent>, stop: @escaping () -> Void, _ now: @escaping () -> (Double, Double, Float)?, finished: @escaping () -> Void) {
        let timer = Timer(timeInterval: 0.1, repeats: true) { timer in
            MainActor.assumeIsolated {
                guard let (at, length, decibels) = now() else {
                    timer.invalidate()
                    answers.end()
                    return finished()
                }
                answers.send(.at(seconds: at, length: length, level: pow(10, Double(decibels) / 20)))
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        answers.onStop { timer.invalidate(); stop(); finished() }
    }

    private func finished(_ speech: ObjectIdentifier) {
        guard let answers = speaking.removeValue(forKey: speech) else { return }
        answers.end()
        answers.send(.finished)
    }
    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish speech: AVSpeechUtterance) { let id = ObjectIdentifier(speech); DispatchQueue.main.async { self.finished(id) } }
    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel speech: AVSpeechUtterance) { let id = ObjectIdentifier(speech); DispatchQueue.main.async { self.finished(id) } }
}
