@preconcurrency import AVFoundation
@preconcurrency import Speech

/// Listens with the phone's own recognizer: `SpeechAnalyzer` from iOS 26, `SFSpeechRecognizer` before.
final class DictationPlugin: Plugin, DictationCalls {
    private var ears: [Int: Ears] = [:]

    func here() async throws -> DictationEvent { .here(Practice.words != nil || SFSpeechRecognizer() != nil ? .yes : .noneHere) }
    func access() async throws -> DictationEvent {
        let words = SFSpeechRecognizer.authorizationStatus(), sound = AVAudioApplication.shared.recordPermission
        let may: NativeAccess = words == .restricted ? .forbidden : words == .denied || sound == .denied ? .settingsOnly
            : words == .authorized && sound == .granted ? .allowed : .canAsk
        return .access(may)
    }
    func ask() async throws -> DictationEvent {
        if await recognized() { _ = await AVAudioApplication.requestRecordPermission() }
        return try await access()
    }
    private func recognized() async -> Bool {
        await withCheckedContinuation { done in SFSpeechRecognizer.requestAuthorization { @Sendable in done.resume(returning: $0 == .authorized) } }
    }

    func listen(language: String, answers: Answers<DictationEvent>) async throws {
        let locale = language.isEmpty ? Locale.current : Locale(identifier: language)
        if let words = Practice.words { return hear(answers, PracticeEars(words: words, language: locale.identifier(.bcp47))) }
        // Stopped while the phone asks: there is nothing to start any more.
        var stopped = false
        answers.onStop { stopped = true }
        let recognition = await recognized()
        guard !stopped else { return }
        guard recognition else { answers.end(); return answers.fail(Failure(.denied, "The app may not use speech recognition.")) }
        let microphone = await AVAudioApplication.requestRecordPermission()
        guard !stopped else { return }
        guard microphone else { answers.end(); return answers.fail(Failure(.denied, "The app may not use the microphone.")) }
        if #available(iOS 26, macCatalyst 26, *) { hear(answers, AnalyzerEars(locale)) } else { hear(answers, RecognizerEars(locale)) }
    }

    func finish(id: Int) async throws { ears[id]?.finish() }

    private func hear(_ answers: Answers<DictationEvent>, _ e: Ears) {
        // One microphone, one listener.
        for (id, other) in ears { other.stop(); other.dropped(); ears[id] = nil }
        let id = answers.id
        ears[id] = e
        var last = -1.0
        e.onLevel = { level in
            let now = CACurrentMediaTime()
            guard now - last > 0.03 else { return }
            last = now
            answers.send(.level(level))
        }
        e.onWords = { settled, unsure, language in answers.send(.words(settled: settled, unsure: unsure, language: language)) }
        e.onEnd = { [weak self] failure in
            self?.ears[id] = nil
            answers.end()
            if let failure { answers.fail(failure) } else { answers.send(.ended) }
        }
        answers.onStop { [weak self] in
            self?.ears[id] = nil
            e.stop()
        }
        e.dropped = { answers.end() }
        // A call or an alarm: what was heard is kept.
        e.claim = { [weak e] in try answers.hold(.microphone) { word in if word == .end { e?.finish() } } }
        e.start()
    }
}

/// Something that listens. It calls back on the main thread, and `onEnd` once.
@MainActor private class Ears {
    var onLevel: (Double) -> Void = { _ in }
    var onWords: (_ settled: String, _ unsure: String, _ language: String) -> Void = { _, _, _ in }
    var onEnd: (Error?) -> Void = { _ in }
    /// Takes the microphone for as long as the call lasts. Throws where a recording has it.
    var claim: () throws -> Void = {}
    /// Another listener has taken this one's place: its call is over.
    var dropped: () -> Void = {}
    fileprivate var ended = false

    func start() {}
    /// No more sound. The last words settle, then `onEnd`.
    func finish() {}
    /// At once, without another word.
    func stop() { ended = true }

    fileprivate func end(_ error: Error? = nil) {
        guard !ended else { return }
        ended = true
        onEnd(error)
    }
}

/// The microphone, and how loud it is.
private final class Microphone: @unchecked Sendable {
    private let engine = AVAudioEngine()
    /// What the microphone gives by itself.
    let format: AVAudioFormat

    init() throws {
        format = engine.inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw Failure(.unavailable, "There is no microphone.") }
    }
    /// `heard` runs on the audio thread.
    func start(_ heard: @escaping @Sendable (AVAudioPCMBuffer, Double) -> Void) throws {
        engine.inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { @Sendable buffer, _ in heard(buffer, Self.level(buffer)) }
        engine.prepare()
        try engine.start()
    }
    func stop() {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
    }
    private static func level(_ b: AVAudioPCMBuffer) -> Double {
        guard let s = b.floatChannelData?[0], b.frameLength > 0 else { return -120 }
        var sum: Float = 0
        for i in 0..<Int(b.frameLength) { sum += s[i] * s[i] }
        return Double(20 * log10(max((sum / Float(b.frameLength)).squareRoot(), 0.000_001)))
    }
}

@available(iOS 26, macCatalyst 26, *)
@MainActor private final class AnalyzerEars: Ears {
    private let locale: Locale
    private var microphone: Microphone?
    private var analyzer: SpeechAnalyzer?
    private var sound: AsyncStream<AnalyzerInput>.Continuation?
    private var results: Task<Void, Never>?
    private var settled = ""
    private var finishing = false

    init(_ locale: Locale) { self.locale = locale }

    override func start() {
        Task {
            do { try await listen() } catch {
                close()
                end(error is Failure ? error : Failure(.unavailable, error.localizedDescription))
            }
        }
    }

    private func listen() async throws {
        let module: any Speech.SpeechModule, language: String
        if SpeechTranscriber.isAvailable, let l = await SpeechTranscriber.supportedLocale(equivalentTo: locale) {
            let t = SpeechTranscriber(locale: l, transcriptionOptions: [], reportingOptions: [.volatileResults, .fastResults], attributeOptions: [])
            (module, language) = (t, l.identifier(.bcp47))
            results = Task { [weak self] in await self?.read(t.results, language) { ($0.text, $0.isFinal) } }
        } else if let l = await DictationTranscriber.supportedLocale(equivalentTo: locale) {
            let t = DictationTranscriber(locale: l, preset: .progressiveLongDictation)
            (module, language) = (t, l.identifier(.bcp47))
            results = Task { [weak self] in await self?.read(t.results, language) { ($0.text, $0.isFinal) } }
        } else { throw Failure(.missing, "Speech in this language cannot be recognized.") }
        // The first time a language is used, its model comes over the network.
        if let l = (module as? any LocaleDependentSpeechModule)?.selectedLocales.first { _ = try? await AssetInventory.reserve(locale: l) }
        if let need = try await AssetInventory.assetInstallationRequest(supporting: [module]) { try await need.downloadAndInstall() }
        guard !ended else { return close() }

        try claim()
        let microphone = try Microphone()
        self.microphone = microphone
        var best = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module], considering: microphone.format)
        if best == nil { best = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module]) }
        guard let format = best else { throw Failure(.unavailable, "Speech cannot be recognized on this device.") }
        let analyzer = SpeechAnalyzer(modules: [module])
        try await analyzer.prepareToAnalyze(in: format)
        let (stream, sound) = AsyncStream.makeStream(of: AnalyzerInput.self)
        try await analyzer.start(inputSequence: stream)
        self.analyzer = analyzer
        self.sound = sound
        guard !ended else { return close() }
        let converter = Converter(from: microphone.format, to: format)
        try microphone.start { [weak self] buffer, level in
            if let b = converter.convert(buffer) { sound.yield(AnalyzerInput(buffer: b)) }
            Task { @MainActor in self?.heard(level) }
        }
        if finishing { settle() }
    }

    private func heard(_ level: Double) { if !ended && !finishing { onLevel(level) } }

    private func read<S: AsyncSequence>(_ results: S, _ language: String, _ part: (S.Element) -> (AttributedString, Bool)) async {
        do {
            for try await r in results {
                let (text, final) = part(r), words = String(text.characters)
                if final { settled += words }
                if !ended { onWords(settled.trimmingCharacters(in: .whitespaces), final ? "" : words.trimmingCharacters(in: .whitespaces), language) }
            }
        } catch {
            if ended { return }
            close()
            end(Failure(.failed, error.localizedDescription))
        }
    }

    override func finish() {
        guard !finishing, !ended else { return }
        finishing = true
        if analyzer != nil { settle() }
    }
    private func settle() {
        microphone?.stop()
        microphone = nil
        sound?.finish()
        sound = nil
        Task {
            try? await analyzer?.finalizeAndFinishThroughEndOfInput()
            await results?.value
            guard !ended else { return }
            close()
            end()
        }
    }
    override func stop() { super.stop(); close() }

    private func close() {
        microphone?.stop()
        microphone = nil
        sound?.finish()
        sound = nil
        results?.cancel()
        results = nil
        if let a = analyzer { Task { await a.cancelAndFinishNow() } }
        analyzer = nil
    }

    /// The microphone's sound as the recognizer wants it. Used on the audio thread only.
    private final class Converter: @unchecked Sendable {
        private let converter: AVAudioConverter?, format: AVAudioFormat
        init(from: AVAudioFormat, to: AVAudioFormat) {
            format = to
            converter = from == to ? nil : AVAudioConverter(from: from, to: to)
            converter?.primeMethod = .none
        }
        func convert(_ b: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
            guard let converter else { return b }
            let room = AVAudioFrameCount((Double(b.frameLength) * format.sampleRate / b.format.sampleRate).rounded(.up)) + 1
            guard let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: room) else { return nil }
            var given = false, error: NSError?
            let status = converter.convert(to: out, error: &error) { _, state in
                state.pointee = given ? .noDataNow : .haveData
                defer { given = true }
                return given ? nil : b
            }
            return status == .error || out.frameLength == 0 ? nil : out
        }
    }
}

/// Before iOS 26. It listens for about a minute at a time, so a longer talk is several requests, one after the other.
@MainActor private final class RecognizerEars: Ears {
    private let locale: Locale
    private var microphone: Microphone?
    private var recognizer: SFSpeechRecognizer?
    private var task: SFSpeechRecognitionTask?
    private let request = Current()
    private var settled = "", unsure = "", turn = 0, finishing = false

    /// The request that gets the sound now. The audio thread reads it.
    private final class Current: @unchecked Sendable {
        private let lock = NSLock()
        private var request: SFSpeechAudioBufferRecognitionRequest?
        func set(_ r: SFSpeechAudioBufferRecognitionRequest?) { lock.withLock { request?.endAudio(); request = r } }
        func add(_ b: AVAudioPCMBuffer) { lock.withLock { request?.append(b) } }
    }

    init(_ locale: Locale) { self.locale = locale }

    override func start() {
        do {
            guard let r = SFSpeechRecognizer(locale: locale) else { throw Failure(.missing, "Speech in this language cannot be recognized.") }
            guard r.isAvailable else { throw Failure(.unavailable, "Speech cannot be recognized now.") }
            recognizer = r
            try claim()
            let m = try Microphone()
            microphone = m
            next()
            try m.start { [weak self, request] buffer, level in
                request.add(buffer)
                Task { @MainActor in self?.heard(level) }
            }
        } catch {
            close()
            // `start` runs inside the call. Its answer waits for it.
            Task { end(error is Failure ? error : Failure(.unavailable, error.localizedDescription)) }
        }
    }
    private func heard(_ level: Double) { if !ended && !finishing { onLevel(level) } }

    private func next() {
        guard let recognizer else { return }
        let r = SFSpeechAudioBufferRecognitionRequest()
        r.shouldReportPartialResults = true
        r.addsPunctuation = true
        r.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        turn += 1
        let mine = turn, language = locale.identifier(.bcp47)
        request.set(r)
        task = recognizer.recognitionTask(with: r) { [weak self] result, error in
            let words = result?.bestTranscription.formattedString, final = result?.isFinal ?? false, failed = error != nil
            Task { @MainActor in self?.result(mine, words, final, failed, language) }
        }
    }
    private func result(_ of: Int, _ words: String?, _ final: Bool, _ failed: Bool, _ language: String) {
        guard of == turn, !ended else { return }
        if let words { unsure = words }
        if final || failed {
            settled = [settled, unsure].filter { !$0.isEmpty }.joined(separator: " ")
            unsure = ""
        }
        if words != nil || final { onWords(settled, unsure, language) }
        guard final || failed else { return }
        if finishing { close(); end() } else { next() }
    }

    override func finish() {
        guard !finishing, !ended else { return }
        finishing = true
        microphone?.stop()
        microphone = nil
        request.set(nil)
        // It does not always answer after silence.
        Task {
            try? await Task.sleep(for: .seconds(3))
            guard !ended else { return }
            close()
            end()
        }
    }
    override func stop() { super.stop(); close() }
    private func close() {
        turn += 1
        request.set(nil)
        task?.cancel()
        task = nil
        microphone?.stop()
        microphone = nil
    }
}

/// The voice app.json names, for simulators. Only builds made for development have it.
@MainActor private enum Practice {
    static let words: String? = {
        #if DEBUG
        guard let packed = Bundle.main.object(forInfoDictionaryKey: "VeinPracticeDictation") as? String, let data = Data(base64Encoded: packed), !data.isEmpty else { return nil }
        return String(decoding: data, as: UTF8.self)
        #else
        return nil
        #endif
    }()
}

/// Says the words at a talking pace, each unsure until two more came, and finishes by itself.
@MainActor private final class PracticeEars: Ears {
    private let said: [(word: String, start: Double, length: Double)], end: Double, language: String
    private var timer: Timer?, began = 0.0, at = -1, finishing = false

    init(words: String, language: String) {
        var clock = 0.35, said: [(String, Double, Double)] = []
        for w in words.split(whereSeparator: \.isWhitespace) {
            let length = 0.2 + 0.035 * Double(w.count)
            said.append((String(w), clock, length))
            clock += length + (w.last == "," ? 0.26 : 0.07)
        }
        self.said = said
        self.language = language
        end = clock + 0.55
    }
    override func start() {
        began = CACurrentMediaTime()
        let t = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
    private func tick() {
        let now = CACurrentMediaTime() - began
        guard now < end else { return finish() }
        // A quiet room, and through each word a swell with a flutter on it.
        let quiet = -52 + 3 * sin(now * 9)
        if let w = said.first(where: { now >= $0.start && now < $0.start + $0.length }) {
            let swell = sin((now - w.start) / w.length * .pi), flutter = 0.75 + 0.25 * sin(now * 38) * sin(now * 13.7)
            onLevel(quiet + (38 + 6 * sin(w.start * 5)) * swell * flutter)
        } else { onLevel(quiet) }
        let saying = said.lastIndex { $0.start <= now } ?? -1
        if saying == at { return }
        at = saying
        let unsure = max(0, saying - 1)
        onWords(said[..<unsure].map(\.word).joined(separator: " "), said[unsure...saying].map(\.word).joined(separator: " "), language)
    }
    override func finish() {
        guard !finishing, !ended else { return }
        finishing = true
        timer?.invalidate()
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            guard !ended else { return }
            if at >= 0 { onWords(said[...at].map(\.word).joined(separator: " "), "", language) }
            end()
        }
    }
    override func stop() { super.stop(); timer?.invalidate() }
}
