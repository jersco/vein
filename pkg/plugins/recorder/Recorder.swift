import AVFoundation
import UIKit

final class RecorderPlugin: Plugin, RecorderCalls {
    /// The recording there is: how to end it, keeping the file or not.
    private var running: ((Bool) -> Void)?
    /// Pauses it, or goes on.
    private var holding: ((Bool) -> Void)?
    private var paused = false

    /// What is recorded goes beside the file asked for, as ADTS: see Rewrap.swift. The paths not yet made into their
    /// .m4a are kept, so that the recording an app died in the middle of is made at its next start.
    private var unfinished: String { scope + "blood.recording" }
    private var cut: [String] { UserDefaults.standard.stringArray(forKey: unfinished) ?? [] }
    private func part(_ path: String) -> URL { BloodFiles.url(path + ".recording.aac") }
    private func size(_ file: URL) -> Int64 { ((try? FileManager.default.attributesOfItem(atPath: file.path))?[.size] as? Int64) ?? 0 }

    override func setup() { for path in cut { _ = whole(path) } }

    /// Makes the .m4a at `path` of what was recorded beside it. False where it could not, such as on a full phone: what
    /// was recorded stays, and is tried again at the next start and before the next recording.
    private func whole(_ path: String) -> Bool {
        let from = part(path)
        let heard = size(from)
        // One frame is 775 bytes at most. So little that does not even open has no whole frame, now or later.
        if heard > 7 && !bloodRewrap(from, to: BloodFiles.url(path)) && heard > 775 { return false }
        forget(path)
        return true
    }
    private func forget(_ path: String) {
        try? FileManager.default.removeItem(at: part(path))
        UserDefaults.standard.set(cut.filter { $0 != path }, forKey: unfinished)
    }

    func start(path: String, answers: Answers<RecorderEvent>) async throws {
        // The stop is heard from the first line, as in `Location.watch`: one during the question below counts.
        var open = true
        var finish: ((Bool) -> Void)?
        answers.onStop { open = false; finish?(true) }
        guard await AVAudioApplication.requestRecordPermission() else { throw Failure(.denied, "The app may not use the microphone.") }
        guard open else { return }
        guard running == nil else { throw Failure(.unavailable, "It is recording already.") }
        // What an earlier one left is made first. Where this very name cannot be, recording over it would lose it.
        for left in cut { if !whole(left) && left == path { throw Failure(.failed, bloodNoRoom) } }
        // Refused before anything is touched: what was recorded under this name stays.
        let folder = BloodFiles.url(path).deletingLastPathComponent()
        // What iOS would clear away for a recording counts as room, and to ask for it takes a drawn frame's time. So
        // that is asked only when what is free as it is runs low.
        let full = { (least: Int64) -> Bool in
            if let free = try? folder.resourceValues(forKeys: [.volumeAvailableCapacityKey]).volumeAvailableCapacity, free > max(64 << 20, least) { return false }
            let room = try? folder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage
            return room.map { $0 < least } ?? false
        }
        if full(2 << 20) { throw Failure(.failed, bloodNoRoom) }
        // A call or an alarm ends it, with what there is. Where the hold or the microphone will not start,
        // the hold is given up at once, so that nothing stays held for a recording that is not there.
        let held = try answers.hold(.microphone) { [weak self] word in if word == .end { self?.running?(true) } }
        let recorder: AVAudioRecorder
        do { recorder = try AVAudioRecorder(url: part(path), settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1]) }
        catch { held.release(); throw error }
        recorder.isMeteringEnabled = true
        guard recorder.record() else { recorder.deleteRecording(); held.release(); throw Failure(.failed, "The microphone did not start.") }
        // What was under this name is replaced, from now.
        try? FileManager.default.removeItem(at: BloodFiles.url(path))
        UserDefaults.standard.set(cut.filter { $0 != path } + [path], forKey: unfinished)
        // An app that plays in the background would go on recording there too: it does only when app.json says so.
        let asked = Bundle.main.object(forInfoDictionaryKey: "BloodBackgroundRecording") as? Bool == true
        // Ended when the app is left, or when it goes on there, when the app is swiped away, and made whole at once:
        // the app may not run again before someone looks at the file.
        let ends = asked ? [UIApplication.willTerminateNotification] : [UIApplication.didEnterBackgroundNotification, UIApplication.willTerminateNotification]
        let left = ends.map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                recorder.stop()
                MainActor.assumeIsolated { self?.paused = false; _ = self?.whole(path) }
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
            if !keep { self?.forget(path) }
            else if self?.whole(path) != false { answers.send(.recorded(path)) }
            else { answers.fail(Failure(.failed, bloodNoRoom)) }
        }
        let tick = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                if self?.paused == true { return }
                guard recorder.isRecording else { return end(true) }
                // Looked at once a second: with no room left what it hears would be lost.
                ticks += 1
                // Its .m4a takes as much again, so it ends while there is still room for that.
                if ticks % 10 == 0 && full((1 << 20) + (self?.size(recorder.url) ?? 0)) { end(true); return answers.fail(Failure(.failed, "The phone has no room left, so the recording ended.")) }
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
        finish = end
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
