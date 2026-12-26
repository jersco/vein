import BackgroundTasks
import UIKit

/// The scheduled run and the time to finish something.
final class BackgroundPlugin: Plugin, BackgroundCalls {
    static weak var shared: BackgroundPlugin?
    private static var named = false
    private let bundle = Bundle.main.bundleIdentifier ?? "blood"
    private var holds: [Int: (job: Int, task: UIBackgroundTaskIdentifier)] = [:]
    private static let kept = "blood.background.schedule"

    override func setup() {
        BackgroundPlugin.shared = self
        // Both have to be named before the app has finished launching, and naming one again ends the app. Vein Go makes a
        // plugin for every project.
        if Self.named { return }
        Self.named = true
        for kind in ["refresh", "processing"] {
            BGTaskScheduler.shared.register(forTaskWithIdentifier: "\(bundle).\(kind)", using: .main) { task in
                MainActor.assumeIsolated {
                    guard let plugin = BackgroundPlugin.shared else { return task.setTaskCompleted(success: false) }
                    plugin.run(task)
                }
            }
        }
    }
    override func end() {
        UserDefaults.standard.removeObject(forKey: Self.kept)
        cancelRuns()
    }

    func here() async throws -> BackgroundEvent {
        #if targetEnvironment(simulator)
        return .here(.noneHere)
        #else
        let may: NativeHere = switch UIApplication.shared.backgroundRefreshStatus {
        case .available: .yes
        case .denied: .turnedOff
        default: .noneHere
        }
        return .here(may)
        #endif
    }
    func schedule(schedule s: BackgroundSchedule) async throws {
        let long = s.long
        let new: [String: Any] = ["every": max(15, s.every), "long": long, "network": s.network, "charging": s.charging]
        let old = UserDefaults.standard.dictionary(forKey: Self.kept)
        UserDefaults.standard.set(new, forKey: Self.kept)
        // Asking again would put the next run off.
        let waits = await BGTaskScheduler.shared.pendingTaskRequests().contains { $0.identifier == "\(bundle).\(long ? "processing" : "refresh")" }
        if waits && old.map({ NSDictionary(dictionary: $0).isEqual(to: new) }) == true { return }
        cancelRuns()
        do { try submit() } catch { throw Failure(.unavailable, "This phone does not run the app in the background: \(error.localizedDescription)") }
    }
    func unschedule() async throws {
        UserDefaults.standard.removeObject(forKey: Self.kept)
        cancelRuns()
    }
    func hold(answers: Answers<BackgroundEvent>) async throws {
        let id = answers.id, job = hold()
        let task = UIApplication.shared.beginBackgroundTask(withName: "blood.hold") {
            MainActor.assumeIsolated {
                answers.send(.expiring)
                self.release(id)
            }
        }
        holds[id] = (job, task)
        answers.onStop { [unowned self] in release(id) }
        answers.send(.held)
    }

    private func release(_ id: Int) {
        guard let held = holds.removeValue(forKey: id) else { return }
        finish(held.job)
        UIApplication.shared.endBackgroundTask(held.task)
    }

    // MARK: The schedule

    private func cancelRuns() {
        for kind in ["refresh", "processing"] { BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: "\(bundle).\(kind)") }
    }
    private func submit() throws {
        guard let s = UserDefaults.standard.dictionary(forKey: Self.kept) else { return }
        let long = s["long"] as? Bool ?? false
        let request: BGTaskRequest
        if long {
            let processing = BGProcessingTaskRequest(identifier: "\(bundle).processing")
            processing.requiresNetworkConnectivity = s["network"] as? Bool ?? false
            processing.requiresExternalPower = s["charging"] as? Bool ?? false
            request = processing
        } else {
            request = BGAppRefreshTaskRequest(identifier: "\(bundle).refresh")
        }
        request.earliestBeginDate = Date(timeIntervalSinceNow: (s["every"] as? Double ?? 60) * 60)
        try BGTaskScheduler.shared.submit(request)
    }
    private func run(_ task: BGTask) {
        // The system forgets a request once it has run it.
        try? submit()
        var over = false
        let end = { (ok: Bool) in if !over { over = true; task.setTaskCompleted(success: ok) } }
        task.expirationHandler = { DispatchQueue.main.async { end(false) } }
        wake(within: task is BGProcessingTask ? 540 : 25, done: end) { BackgroundEvent.due(job: $0) }
    }
}
