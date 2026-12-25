import BackgroundTasks
import UIKit

/// The scheduled run, the time to finish something, and a background URL session for transfers.
final class BackgroundPlugin: Plugin, BackgroundCalls, URLSessionDataDelegate, URLSessionDownloadDelegate {
    static weak var shared: BackgroundPlugin?
    /// What the system wants called once it has told us everything about the transfers.
    var system: (() -> Void)?
    private let bundle = Bundle.main.bundleIdentifier ?? "blood"
    private var holds: [Int: (job: Int, task: UIBackgroundTaskIdentifier)] = [:]
    private var told = false, open = 0
    private var bodies: [Int: Data] = [:]
    private lazy var session: URLSession = {
        let how = URLSessionConfiguration.background(withIdentifier: bundle + ".transfers")
        how.sessionSendsLaunchEvents = true
        how.httpCookieStorage = nil
        how.httpShouldSetCookies = false
        return URLSession(configuration: how, delegate: self, delegateQueue: .main)
    }()
    private static let kept = "blood.background.schedule"

    /// What a task is for, kept by the system with it.
    private struct Note: Codable { var name: String, file: String, up: Bool }

    override func setup() {
        BackgroundPlugin.shared = self
        // Both have to be named before the app has finished launching.
        for kind in ["refresh", "processing"] {
            BGTaskScheduler.shared.register(forTaskWithIdentifier: "\(bundle).\(kind)", using: .main) { task in
                MainActor.assumeIsolated { self.run(task) }
            }
        }
        // Takes up what was under way.
        _ = session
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
    func download(transfer: BackgroundTransfer) async throws { try await start(transfer, up: false) }
    func upload(transfer: BackgroundTransfer) async throws { try await start(transfer, up: true) }
    func cancel(name: String) async throws { await drop(name) }
    func transfers() async throws -> BackgroundEvent {
        .transfers(await session.allTasks.filter { $0.state == .running || $0.state == .suspended }.compactMap { Self.note($0)?.name })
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

    // MARK: Transfers

    private static func note(_ task: URLSessionTask) -> Note? {
        task.taskDescription.flatMap { try? JSONDecoder().decode(Note.self, from: Data($0.utf8)) }
    }
    private func drop(_ name: String) async {
        for task in await session.allTasks where Self.note(task)?.name == name { task.cancel() }
    }
    private func start(_ t: BackgroundTransfer, up: Bool) async throws {
        guard let url = URL(string: t.url), ["http", "https"].contains(url.scheme) else { throw Failure(.failed, "\"\(t.url)\" is not a web address.") }
        if up && !FileManager.default.fileExists(atPath: BloodFiles.url(t.file).path) { throw Failure(.missing, "There is no file \(t.file).") }
        var request = URLRequest(url: url)
        request.httpMethod = t.method.isEmpty ? (up ? "POST" : "GET") : t.method
        for header in t.headers { request.setValue(header.value, forHTTPHeaderField: header.name) }
        if t.wifiOnly { request.allowsCellularAccess = false; request.allowsExpensiveNetworkAccess = false }
        await drop(t.name)
        let task: URLSessionTask = up ? session.uploadTask(with: request, fromFile: BloodFiles.url(t.file)) : session.downloadTask(with: request)
        task.taskDescription = String(decoding: try JSONEncoder().encode(Note(name: t.name, file: t.file, up: up)), as: UTF8.self)
        task.resume()
    }

    private func progress(_ task: URLSessionTask, _ done: Int64, _ all: Int64) {
        guard all > 0, UIApplication.shared.applicationState == .active, let note = Self.note(task) else { return }
        emit(BackgroundEvent.progress(name: note.name, value: min(1, Double(done) / Double(all))))
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        progress(downloadTask, totalBytesWritten, totalBytesExpectedToWrite)
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        progress(task, totalBytesSent, totalBytesExpectedToSend)
    }
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        bodies[dataTask.taskIdentifier, default: Data()].append(data)
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let note = Self.note(downloadTask), ((downloadTask.response as? HTTPURLResponse)?.statusCode ?? 200) < 400 else { return }
        // It is gone when this returns.
        let to = BloodFiles.url(note.file)
        try? FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? FileManager.default.removeItem(at: to)
        try? FileManager.default.moveItem(at: location, to: to)
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        let body = bodies.removeValue(forKey: task.taskIdentifier) ?? Data()
        guard let note = Self.note(task) else { return }
        let status = (task.response as? HTTPURLResponse)?.statusCode ?? 0
        if let error = error as? URLError, error.code == .cancelled {
            // The app's own cancel says nothing. One the system made does.
            if error.userInfo[NSURLErrorBackgroundTaskCancelledReasonKey] != nil { failed(note.name, .cancelled, "The app was closed.") }
        } else if let error {
            failed(note.name, .unavailable, error.localizedDescription)
        } else if !note.up && status >= 400 {
            failed(note.name, .failed, "The server answered \(status).")
        } else if !note.up && !FileManager.default.fileExists(atPath: BloodFiles.url(note.file).path) {
            failed(note.name, .failed, "\(note.file) could not be written.")
        } else {
            tell { .transferred(name: note.name, status: status, body: body, job: $0) }
        }
    }
    private func failed(_ name: String, _ code: Failure.Code, _ words: String) {
        tell { .transferFailed(name: name, error: Failure(code, words), job: $0) }
    }
    private func tell(_ event: (Int) -> BackgroundEvent) {
        open += 1
        wake(done: { [weak self] _ in
            self?.open -= 1
            self?.settle()
        }, event)
    }
    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        told = true
        settle()
    }
    private func settle() {
        guard told, open == 0, let system else { return }
        told = false
        self.system = nil
        system()
    }
}

extension AppDelegate {
    @objc func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String, completionHandler: @escaping () -> Void) {
        guard let background = BackgroundPlugin.shared else { return completionHandler() }
        background.system = completionHandler
    }
}
