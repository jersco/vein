import AVFoundation

final class SoundPlugin: Plugin, SoundCalls, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var speaking: [ObjectIdentifier: Answers<SoundEvent>] = [:]

    override func setup() { synthesizer.delegate = self }
    // The audio session is the process's: what it was set to would stay.
    override func end() {
        synthesizer.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        try? AVAudioSession.sharedInstance().setCategory(.soloAmbient)
    }

    func play(path: String, volume: Double, repeats: Bool, answers: Answers<SoundEvent>) async throws {
        let url = BloodFiles.url(path)
        guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
        try AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
        let player = try AVAudioPlayer(contentsOf: url)
        player.volume = Float(volume)
        player.numberOfLoops = repeats ? -1 : 0
        player.isMeteringEnabled = true
        guard player.play() else { throw Failure(.failed, "\(path) cannot be played.") }
        follow(answers, stop: { player.stop() }) {
            player.updateMeters()
            return player.isPlaying ? (player.currentTime, player.duration, player.averagePower(forChannel: 0)) : nil
        } finished: { answers.send(.finished) }
    }

    func record(path: String, answers: Answers<SoundEvent>) async throws {
        guard await AVAudioApplication.requestRecordPermission() else { throw Failure(.denied, "The app may not use the microphone.") }
        try AVAudioSession.sharedInstance().setCategory(.playAndRecord, options: .defaultToSpeaker)
        try AVAudioSession.sharedInstance().setActive(true)
        let recorder = try AVAudioRecorder(url: BloodFiles.url(path), settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1])
        recorder.isMeteringEnabled = true
        guard recorder.record() else { throw Failure(.failed, "The microphone did not start.") }
        // An app that plays in the background would go on recording there too: it does only when app.json says so.
        let asked = Bundle.main.object(forInfoDictionaryKey: "BloodBackgroundRecording") as? Bool == true
        // One that goes on ends when the app is swiped away, so that the file is whole.
        let ends = asked ? UIApplication.willTerminateNotification : UIApplication.didEnterBackgroundNotification
        let left = NotificationCenter.default.addObserver(forName: ends, object: nil, queue: .main) { _ in recorder.stop() }
        follow(answers, stop: { recorder.stop() }) {
            recorder.updateMeters()
            return recorder.isRecording ? (recorder.currentTime, 0, recorder.averagePower(forChannel: 0)) : nil
        } finished: {
            // A call or another app can take the microphone: the file is finished then too.
            recorder.stop()
            NotificationCenter.default.removeObserver(left)
            answers.send(.recorded(path))
        }
    }

    func say(words: String, language: String, answers: Answers<SoundEvent>) async throws {
        let speech = AVSpeechUtterance(string: words)
        if !language.isEmpty { speech.voice = AVSpeechSynthesisVoice(language: language) }
        try read(speech, answers)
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
        try AVAudioSession.sharedInstance().setCategory(.playback, options: .duckOthers)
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
