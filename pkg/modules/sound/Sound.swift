import AVFoundation

final class SoundModule: Module, AVSpeechSynthesizerDelegate {
    private let voice = AVSpeechSynthesizer()
    private var speaking: [ObjectIdentifier: Call] = [:]

    override func setup() {
        voice.delegate = self
        on("play") { [unowned self] call in
            let path = call.args.text(), url = BloodFiles.url(path)
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
            try AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = Float(call.args.num())
            player.numberOfLoops = call.args.flag() ? -1 : 0
            player.isMeteringEnabled = true
            guard player.play() else { throw Failure(.failed, "\(path) cannot be played.") }
            follow(call, stop: { player.stop() }) {
                player.updateMeters()
                return player.isPlaying ? (player.currentTime, player.duration, player.averagePower(forChannel: 0)) : nil
            } finished: { call.reply("finished") }
        }
        on("record", waiting: { [unowned self] call in
            guard await AVAudioApplication.requestRecordPermission() else { throw Failure(.denied, "The app may not use the microphone.") }
            let path = call.args.text()
            try AVAudioSession.sharedInstance().setCategory(.playAndRecord, options: .defaultToSpeaker)
            try AVAudioSession.sharedInstance().setActive(true)
            let recorder = try AVAudioRecorder(url: BloodFiles.url(path), settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1])
            recorder.isMeteringEnabled = true
            guard recorder.record() else { throw Failure(.failed, "The microphone did not start.") }
            follow(call, stop: { recorder.stop() }) {
                recorder.updateMeters()
                return recorder.isRecording ? (recorder.currentTime, 0, recorder.averagePower(forChannel: 0)) : nil
            } finished: { call.reply("recorded") { $0.text(path) } }
        })
        on("say") { [unowned self] call in
            let speech = AVSpeechUtterance(string: call.args.text()), language = call.args.text()
            if !language.isEmpty { speech.voice = AVSpeechSynthesisVoice(language: language) }
            try read(speech, call)
        }
        on("speak") { [unowned self] call in
            let speech = AVSpeechUtterance(string: call.args.text()), id = call.args.text(), language = call.args.text()
            if !id.isEmpty {
                guard let chosen = AVSpeechSynthesisVoice(identifier: id) else { throw Failure(.missing, "This phone has no such voice.") }
                speech.voice = chosen
            } else if !language.isEmpty { speech.voice = AVSpeechSynthesisVoice(language: language) }
            // Apple's scale is not a multiple of the usual speed: above it a little goes a long way.
            let pace = Float(call.args.num()), usual = AVSpeechUtteranceDefaultSpeechRate
            speech.rate = max(AVSpeechUtteranceMinimumSpeechRate, min(AVSpeechUtteranceMaximumSpeechRate, pace < 1 ? usual * pace : usual + (pace - 1) * 0.15))
            speech.pitchMultiplier = max(0.5, min(2, Float(call.args.num())))
            speech.volume = max(0, min(1, Float(call.args.num())))
            try read(speech, call)
        }
        on("voices") { call in
            let all = AVSpeechSynthesisVoice.speechVoices()
            call.reply("voices") { $0.list(all) { $0.text($1.identifier); $0.text($1.name); $0.text($1.language) } }
        }
    }

    private func read(_ speech: AVSpeechUtterance, _ call: Call) throws {
        try AVAudioSession.sharedInstance().setCategory(.playback, options: .duckOthers)
        speaking[ObjectIdentifier(speech)] = call
        call.onStop = { [unowned self] in voice.stopSpeaking(at: .immediate) }
        voice.speak(speech)
    }

    /// Reports ten times a second, until `now` is nil or the app stops the call.
    private func follow(_ call: Call, stop: @escaping () -> Void, _ now: @escaping () -> (Double, Double, Float)?, finished: @escaping () -> Void) {
        let timer = Timer(timeInterval: 0.1, repeats: true) { timer in
            MainActor.assumeIsolated {
                guard let (at, length, decibels) = now() else {
                    timer.invalidate()
                    call.onStop = nil
                    return finished()
                }
                call.reply("at") { $0.num(at); $0.num(length); $0.num(pow(10, Double(decibels) / 20)) }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        call.onStop = { timer.invalidate(); stop(); finished() }
    }

    private func finished(_ speech: ObjectIdentifier) {
        guard let call = speaking.removeValue(forKey: speech) else { return }
        call.onStop = nil
        call.reply("finished")
    }
    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish speech: AVSpeechUtterance) { let id = ObjectIdentifier(speech); DispatchQueue.main.async { self.finished(id) } }
    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel speech: AVSpeechUtterance) { let id = ObjectIdentifier(speech); DispatchQueue.main.async { self.finished(id) } }
}
