import Foundation

final class HttpModule: Module, URLSessionDownloadDelegate, URLSessionWebSocketDelegate {
    private lazy var session: URLSession = {
        // An app signs in with a header. A cookie that comes along makes servers treat it as a browser.
        let how = URLSessionConfiguration.default
        how.httpCookieStorage = nil
        how.httpShouldSetCookies = false
        return URLSession(configuration: how, delegate: self, delegateQueue: .main)
    }()
    private struct Download { let call: Call, file: URL }
    private var downloads: [Int: Download] = [:], sockets: [UInt64: URLSessionWebSocketTask] = [:], socketCalls: [Int: Call] = [:]

    override func setup() {
        on("send") { [unowned self] call in
            let a = call.args, address = a.text()
            guard let url = URL(string: address), url.scheme != nil else { throw Failure(.failed, "\"\(address)\" is not a web address.") }
            var request = URLRequest(url: url)
            request.httpMethod = a.text()
            let body = a.data()
            if !body.isEmpty { request.httpBody = body }
            request.timeoutInterval = a.num()
            let path = a.text()
            for (name, value) in a.list({ (a.text(), a.text()) }) { request.setValue(value, forHTTPHeaderField: name) }

            let task: URLSessionTask
            if path.isEmpty {
                task = session.dataTask(with: request) { data, answer, error in
                    MainActor.assumeIsolated {
                        call.onStop = nil
                        if let error { HttpModule.fail(call, error) } else { HttpModule.answer(call, answer, data ?? Data()) }
                    }
                }
            } else {
                task = session.downloadTask(with: request)
                downloads[task.taskIdentifier] = Download(call: call, file: BloodFiles.url(path))
            }
            call.onStop = { task.cancel() }
            task.resume()
        }
        on("socket") { [unowned self] call in
            guard let url = URL(string: call.args.text()), ["ws", "wss"].contains(url.scheme) else { throw Failure(.failed, "A socket address starts with wss://.") }
            var request = URLRequest(url: url)
            for (name, value) in call.args.list({ (call.args.text(), call.args.text()) }) { request.setValue(value, forHTTPHeaderField: name) }
            let task = session.webSocketTask(with: request)
            sockets[call.id] = task
            socketCalls[task.taskIdentifier] = call
            call.onStop = { [unowned self] in
                task.cancel(with: .normalClosure, reason: nil)
                forget(task)
            }
            task.resume()
            listen(task, call)
        }
        on("say") { [unowned self] call in
            sockets[UInt64(call.args.int())]?.send(.string(call.args.text())) { error in
                if let error { DispatchQueue.main.async { MainActor.assumeIsolated { call.fail(error) } } }
            }
        }
    }

    private static func answer(_ call: Call, _ answer: URLResponse?, _ body: Data) {
        let http = answer as? HTTPURLResponse
        call.reply("got") {
            $0.int(http?.statusCode ?? 200)
            $0.list(Array(http?.allHeaderFields ?? [:])) { $0.text("\($1.key)".lowercased()); $0.text("\($1.value)") }
            $0.data(body)
        }
    }
    private static func fail(_ call: Call, _ error: Error) {
        switch (error as? URLError)?.code {
        case .cancelled: call.fail(.cancelled, "Cancelled.")
        case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .timedOut: call.fail(.unavailable, error.localizedDescription)
        default: call.fail(error)
        }
    }

    private func listen(_ task: URLSessionWebSocketTask, _ call: Call) {
        task.receive { [weak self] result in
            DispatchQueue.main.async {
                guard let self, self.sockets[call.id] != nil else { return }
                switch result {
                case .success(.string(let words)): call.reply("message") { $0.text(words) }
                case .success(.data(let bytes)): call.reply("bytes") { $0.data(bytes) }
                case .failure: return // didClose or didComplete says why.
                @unknown default: break
                }
                self.listen(task, call)
            }
        }
    }
    private func forget(_ task: URLSessionTask) {
        guard let call = socketCalls.removeValue(forKey: task.taskIdentifier) else { return }
        sockets[call.id] = nil
    }

    nonisolated func urlSession(_ session: URLSession, webSocketTask task: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        MainActor.assumeIsolated { socketCalls[task.taskIdentifier]?.reply("opened") }
    }
    nonisolated func urlSession(_ session: URLSession, webSocketTask task: URLSessionWebSocketTask, didCloseWith code: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        MainActor.assumeIsolated {
            let call = socketCalls[task.taskIdentifier]
            forget(task)
            call?.onStop = nil
            call?.reply("closed")
        }
    }
    nonisolated func urlSession(_ session: URLSession, downloadTask task: URLSessionDownloadTask, didWriteData new: Int64, totalBytesWritten done: Int64, totalBytesExpectedToWrite all: Int64) {
        if all > 0 { MainActor.assumeIsolated { downloads[task.taskIdentifier]?.call.reply("progress") { $0.num(Double(done) / Double(all)) } } }
    }
    nonisolated func urlSession(_ session: URLSession, downloadTask task: URLSessionDownloadTask, didFinishDownloadingTo place: URL) {
        MainActor.assumeIsolated {
            guard let d = downloads.removeValue(forKey: task.taskIdentifier) else { return }
            d.call.onStop = nil
            do {
                try FileManager.default.createDirectory(at: d.file.deletingLastPathComponent(), withIntermediateDirectories: true)
                try? FileManager.default.removeItem(at: d.file)
                try FileManager.default.moveItem(at: place, to: d.file)
                HttpModule.answer(d.call, task.response, Data())
            } catch { d.call.fail(error) }
        }
    }
    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error else { return }
        MainActor.assumeIsolated {
            let call = downloads.removeValue(forKey: task.taskIdentifier)?.call ?? socketCalls[task.taskIdentifier]
            let refused = task is URLSessionWebSocketTask ? (task.response as? HTTPURLResponse)?.statusCode : nil
            forget(task)
            call?.onStop = nil
            guard let call else { return }
            if refused == 401 || refused == 403 { call.fail(.denied, "The server refused: \(refused!).") } else { HttpModule.fail(call, error) }
        }
    }
}
