import UIKit

/// A background URL session: the system carries the files, and starts the app to say what came of them.
final class TransfersPlugin: Plugin, TransfersCalls {
    static weak var shared: TransfersPlugin?
    /// What the system wants called once it has told us everything about the transfers.
    var system: (() -> Void)?
    private var told = false, open = 0
    private var bodies: [Int: Data] = [:]
    /// The system allows one session of this name in a process, and Vein Go makes a plugin for every project.
    private static let session: URLSession = {
        let how = URLSessionConfiguration.background(withIdentifier: (Bundle.main.bundleIdentifier ?? "blood") + ".transfers")
        how.sessionSendsLaunchEvents = true
        how.httpCookieStorage = nil
        how.httpShouldSetCookies = false
        return URLSession(configuration: how, delegate: TransferEvents(), delegateQueue: .main)
    }()
    private var session: URLSession { Self.session }

    /// What a task is for, kept by the system with it.
    private struct Note: Codable { var name: String, file: String, up: Bool, made: Double? }

    override func setup() {
        TransfersPlugin.shared = self
        // Takes up what was under way.
        _ = session
    }

    override func end() {
        // Only what was begun before now: the next project's own may be among them by the time the list is here.
        let closed = Date().timeIntervalSince1970
        Task {
            for task in await Self.session.allTasks where (Self.note(task)?.made ?? 0) < closed { task.cancel() }
        }
    }

    func download(transfer: TransfersTransfer) async throws { try await start(transfer, up: false) }
    func upload(transfer: TransfersTransfer) async throws { try await start(transfer, up: true) }
    func cancel(name: String) async throws { await drop(name) }
    func list() async throws -> TransfersEvent {
        .names(await session.allTasks.filter { $0.state == .running || $0.state == .suspended }.compactMap { Self.note($0)?.name })
    }

    private static func note(_ task: URLSessionTask) -> Note? {
        task.taskDescription.flatMap { try? JSONDecoder().decode(Note.self, from: Data($0.utf8)) }
    }
    private func drop(_ name: String) async {
        for task in await session.allTasks where Self.note(task)?.name == name { task.cancel() }
    }
    private func start(_ t: TransfersTransfer, up: Bool) async throws {
        guard let url = URL(string: t.url), ["http", "https"].contains(url.scheme) else { throw Failure(.failed, "\"\(t.url)\" is not a web address.") }
        if up && !FileManager.default.fileExists(atPath: BloodFiles.url(t.file).path) { throw Failure(.missing, "There is no file \(t.file).") }
        var request = URLRequest(url: url)
        request.httpMethod = t.method.isEmpty ? (up ? "POST" : "GET") : t.method
        for header in t.headers { request.setValue(header.value, forHTTPHeaderField: header.name) }
        if t.wifiOnly { request.allowsCellularAccess = false; request.allowsExpensiveNetworkAccess = false }
        await drop(t.name)
        let task: URLSessionTask = up ? session.uploadTask(with: request, fromFile: BloodFiles.url(t.file)) : session.downloadTask(with: request)
        task.taskDescription = String(decoding: try JSONEncoder().encode(Note(name: t.name, file: t.file, up: up, made: Date().timeIntervalSince1970)), as: UTF8.self)
        task.resume()
    }

    private func progress(_ task: URLSessionTask, _ done: Int64, _ all: Int64) {
        guard all > 0, UIApplication.shared.applicationState == .active, let note = Self.note(task) else { return }
        emit(TransfersEvent.progress(name: note.name, value: min(1, Double(done) / Double(all))))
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
        #if BLOOD_GUEST
        // With no project on screen, the file would land among Go's own.
        guard BloodFiles.guest != nil else { return }
        #endif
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
        } else if let error, bloodFull(error) {
            failed(note.name, .failed, bloodNoRoom)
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
    private func tell(_ event: (Int) -> TransfersEvent) {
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

/// The session's delegate, which hands what the system tells to the plugin of the app on screen.
// The session calls on the main queue, which it was made with.
@MainActor private final class TransferEvents: NSObject, @preconcurrency URLSessionDataDelegate, @preconcurrency URLSessionDownloadDelegate {
    private var plugin: TransfersPlugin? { TransfersPlugin.shared }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        plugin?.urlSession(session, downloadTask: downloadTask, didWriteData: didWriteData, totalBytesWritten: totalBytesWritten, totalBytesExpectedToWrite: totalBytesExpectedToWrite)
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        plugin?.urlSession(session, task: task, didSendBodyData: didSendBodyData, totalBytesSent: totalBytesSent, totalBytesExpectedToSend: totalBytesExpectedToSend)
    }
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        plugin?.urlSession(session, dataTask: dataTask, didReceive: data)
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        plugin?.urlSession(session, downloadTask: downloadTask, didFinishDownloadingTo: location)
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        plugin?.urlSession(session, task: task, didCompleteWithError: error)
    }
    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        plugin?.urlSessionDidFinishEvents(forBackgroundURLSession: session)
    }
}

extension AppDelegate {
    @objc func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String, completionHandler: @escaping () -> Void) {
        guard let transfers = TransfersPlugin.shared else { return completionHandler() }
        transfers.system = completionHandler
    }
}
