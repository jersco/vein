import AVFoundation
import UIKit

final class RecorderPlugin: Plugin, RecorderCalls {
    /// The recording there is: how to end it, keeping the file or not.
    private var running: ((Bool) -> Void)?
    /// Pauses it, or goes on.
    private var holding: ((Bool) -> Void)?
    private var paused = false

    func start(path: String, answers: Answers<RecorderEvent>) async throws {
        guard await AVAudioApplication.requestRecordPermission() else { throw Failure(.denied, "The app may not use the microphone.") }
        guard running == nil else { throw Failure(.unavailable, "It is recording already.") }
        // Refused before anything is touched: what was recorded under this name stays.
        let folder = BloodFiles.url(path).deletingLastPathComponent()
        let full = { (least: Int64) -> Bool in
            let room = try? folder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage
            return room.map { $0 < least } ?? false
        }
        if full(2 << 20) { throw Failure(.failed, bloodNoRoom) }
        // A call or an alarm ends it, with what there is.
        try answers.hold(.microphone) { [weak self] word in if word == .end { self?.running?(true) } }
        let recorder = try AVAudioRecorder(url: BloodFiles.url(path), settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1])
        recorder.isMeteringEnabled = true
        guard recorder.record() else { throw Failure(.failed, "The microphone did not start.") }
        // An app that plays in the background would go on recording there too: it does only when app.json says so.
        let asked = Bundle.main.object(forInfoDictionaryKey: "BloodBackgroundRecording") as? Bool == true
        // Ended when the app is left, or when it goes on there, when the app is swiped away: a file that is not
        // closed does not play. Swiped away from the front it may not be left first, so both are listened for.
        let ends = asked ? [UIApplication.willTerminateNotification] : [UIApplication.didEnterBackgroundNotification, UIApplication.willTerminateNotification]
        let left = ends.map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                recorder.stop()
                MainActor.assumeIsolated { self?.paused = false }
            }
        }
        var over = false
        var ticks = 0
        var timer: Timer?
        let end = { [weak self] (keep: Bool) in
            guard !over else { return }
            over = true
            timer?.invalidate()
            // A call or another app can have taken the microphone: the file is finished then too.
            recorder.stop()
            for one in left { NotificationCenter.default.removeObserver(one) }
            self?.running = nil
            self?.holding = nil
            self?.paused = false
            answers.end()
            if keep { answers.send(.recorded(path)) } else { recorder.deleteRecording() }
        }
        let tick = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                if self?.paused == true { return }
                guard recorder.isRecording else { return end(true) }
                // Looked at once a second: with no room left what it hears would be lost.
                ticks += 1
                if ticks % 10 == 0 && full(1 << 20) { end(true); return answers.fail(Failure(.failed, "The phone has no room left, so the recording ended.")) }
                recorder.updateMeters()
                answers.send(.at(seconds: recorder.currentTime, level: pow(10, Double(recorder.averagePower(forChannel: 0)) / 20)))
            }
        }
        timer = tick
        RunLoop.main.add(tick, forMode: .common)
        running = end
        holding = { [weak self] on in
            self?.paused = on
            if on { recorder.pause() } else { recorder.record() }
        }
        answers.onStop { end(true) }
    }

    func finish() async throws { try ending(keep: true) }
    func cancel() async throws { try ending(keep: false) }
    func pause() async throws { try hold(true) }
    func resume() async throws { try hold(false) }
    private func hold(_ on: Bool) throws {
        guard let holding else { throw Failure(.unavailable, "Nothing is being recorded.") }
        holding(on)
    }
    private func ending(keep: Bool) throws {
        guard let running else { throw Failure(.unavailable, "Nothing is being recorded.") }
        running(keep)
    }

    func here() async throws -> RecorderEvent { .here(AVCaptureDevice.default(for: .audio) == nil ? .noneHere : .yes) }
    func access() async throws -> RecorderEvent {
        let may: NativeAccess = switch AVAudioApplication.shared.recordPermission {
        case .undetermined: .canAsk
        case .granted: .allowed
        default: .settingsOnly
        }
        return .access(may)
    }
    func ask() async throws -> RecorderEvent {
        _ = await AVAudioApplication.requestRecordPermission()
        return try await access()
    }
}
