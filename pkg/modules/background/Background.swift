import BackgroundTasks
import UIKit

/// The scheduled run, the time to finish something, and a background URL session for transfers.
final class BackgroundModule: Module, URLSessionDataDelegate, URLSessionDownloadDelegate {
    static weak var shared: BackgroundModule?
    /// What the system wants called once it has told us everything about the transfers.
    var system: (() -> Void)?
    private let bundle = Bundle.main.bundleIdentifier ?? "blood"
    private var holds: [UInt64: (job: Int, task: UIBackgroundTaskIdentifier)] = [:]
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
        BackgroundModule.shared = self
        // Both have to be named before the app has finished launching.
        for kind in ["refresh", "processing"] {
            BGTaskScheduler.shared.register(forTaskWithIdentifier: "\(bundle).\(kind)", using: .main) { task in
                MainActor.assumeIsolated { self.run(task) }
            }
        }
        // Takes up what was under way.
        _ = session

        on("here") { call in
            #if targetEnvironment(simulator)
            call.reply("here") { $0.flag(false) }
            #else
            call.reply("here") { $0.flag(UIApplication.shared.backgroundRefreshStatus == .available) }
            #endif
        }
        on("schedule", waiting: { [unowned self] call in
            let a = call.args, every = max(15, a.num()), long = a.flag(), network = a.flag(), charging = a.flag()
            let new: [String: Any] = ["every": every, "long": long, "network": network, "charging": charging]
            let old = UserDefaults.standard.dictionary(forKey: Self.kept)
            UserDefaults.standard.set(new, forKey: Self.kept)
            // Asking again would put the next run off.
            let waits = await BGTaskScheduler.shared.pendingTaskRequests().contains { $0.identifier == "\(bundle).\(long ? "processing" : "refresh")" }
            if waits && old.map({ NSDictionary(dictionary: $0).isEqual(to: new) }) == true { return }
            cancelRuns()
            do { try submit() } catch { throw Failure(.unavailable, "This phone does not run the app in the background: \(error.localizedDescription)") }
        })
        on("unschedule") { [unowned self] _ in
            UserDefaults.standard.removeObject(forKey: Self.kept)
            cancelRuns()
        }
        on("hold") { [unowned self] call in
            let id = call.id, job = hold()
            let task = UIApplication.shared.beginBackgroundTask(withName: "blood.hold") {
                MainActor.assumeIsolated {
                    call.reply("expiring")
                    self.release(id)
                }
            }
            holds[id] = (job, task)
            call.onStop = { [unowned self] in release(id) }
            call.reply("held")
        }
        on("download", waiting: { [unowned self] call in try await start(call, up: false) })
        on("upload", waiting: { [unowned self] call in try await start(call, up: true) })
        on("cancel", waiting: { [unowned self] call in await cancel(call.args.text()) })
        on("transfers", waiting: { [unowned self] call in
            let names = await session.allTasks.filter { $0.state == .running || $0.state == .suspended }.compactMap { Self.note($0)?.name }
            call.reply("transfers") { $0.list(names) { $0.text($1) } }
        })
    }

    private func release(_ id: UInt64) {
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
        wake("due", within: task is BGProcessingTask ? 540 : 25, { w, job in w.int(job) }, done: end)
    }

    // MARK: Transfers

    private static func note(_ task: URLSessionTask) -> Note? {
        task.taskDescription.flatMap { try? JSONDecoder().decode(Note.self, from: Data($0.utf8)) }
    }
    private func cancel(_ name: String) async {
        for task in await session.allTasks where Self.note(task)?.name == name { task.cancel() }
    }
    private func start(_ call: Call, up: Bool) async throws {
        let a = call.args, name = a.text(), address = a.text(), file = a.text(), method = a.text(), wifi = a.flag()
        let headers = a.list { (a.text(), a.text()) }
        guard let url = URL(string: address), ["http", "https"].contains(url.scheme) else { throw Failure(.failed, "\"\(address)\" is not a web address.") }
        if up && !FileManager.default.fileExists(atPath: BloodFiles.url(file).path) { throw Failure(.missing, "There is no file \(file).") }
        var request = URLRequest(url: url)
        request.httpMethod = method.isEmpty ? (up ? "POST" : "GET") : method
        for (key, value) in headers { request.setValue(value, forHTTPHeaderField: key) }
        if wifi { request.allowsCellularAccess = false; request.allowsExpensiveNetworkAccess = false }
        await cancel(name)
        let task: URLSessionTask = up ? session.uploadTask(with: request, fromFile: BloodFiles.url(file)) : session.downloadTask(with: request)
        task.taskDescription = String(decoding: try JSONEncoder().encode(Note(name: name, file: file, up: up)), as: UTF8.self)
        task.resume()
    }

    private func progress(_ task: URLSessionTask, _ done: Int64, _ all: Int64) {
        guard all > 0, UIApplication.shared.applicationState == .active, let note = Self.note(task) else { return }
        emit("progress") { $0.text(note.name); $0.num(min(1, Double(done) / Double(all))) }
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
            if error.userInfo[NSURLErrorBackgroundTaskCancelledReasonKey] != nil { failed(note.name, "cancelled", "The app was closed.") }
        } else if let error {
            failed(note.name, "unavailable", error.localizedDescription)
        } else if !note.up && status >= 400 {
            failed(note.name, "failed", "The server answered \(status).")
        } else if !note.up && !FileManager.default.fileExists(atPath: BloodFiles.url(note.file).path) {
            failed(note.name, "failed", "\(note.file) could not be written.")
        } else {
            tell("finished") { w, job in w.text(note.name); w.int(status); w.data(body); w.int(job) }
        }
    }
    private func failed(_ name: String, _ code: String, _ words: String) {
        tell("transfer_failed") { w, job in w.text(name); w.text(code); w.text(words); w.int(job) }
    }
    private func tell(_ event: String, _ fill: (inout PacketWriter, Int) -> Void) {
        open += 1
        wake(event, fill) { [weak self] _ in
            self?.open -= 1
            self?.settle()
        }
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
        guard let background = BackgroundModule.shared else { return completionHandler() }
        background.system = completionHandler
    }
}
