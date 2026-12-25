import Foundation

final class HttpPlugin: Plugin, HttpCalls, URLSessionDownloadDelegate, URLSessionWebSocketDelegate {
    private lazy var session: URLSession = {
        // An app signs in with a header. A cookie that comes along makes servers treat it as a browser.
        let how = URLSessionConfiguration.default
        how.httpCookieStorage = nil
        how.httpShouldSetCookies = false
        #if BLOOD_GUEST
        // No answer or password one project got is kept for the next.
        how.urlCache = nil
        how.urlCredentialStorage = nil
        #endif
        return URLSession(configuration: how, delegate: self, delegateQueue: .main)
    }()
    private struct Download { let answers: Answers<HttpEvent>, file: URL }
    private var downloads: [Int: Download] = [:], sockets: [Int: URLSessionWebSocketTask] = [:], socketAnswers: [Int: Answers<HttpEvent>] = [:]

    func send(request asked: HttpRequest, answers: Answers<HttpEvent>) async throws {
        guard let url = URL(string: asked.url), url.scheme != nil else { throw Failure(.failed, "\"\(asked.url)\" is not a web address.") }
        var request = URLRequest(url: url)
        request.httpMethod = asked.method
        if !asked.body.isEmpty { request.httpBody = asked.body }
        request.timeoutInterval = asked.timeout
        for header in asked.headers { request.setValue(header.value, forHTTPHeaderField: header.name) }

        let task: URLSessionTask
        if asked.saveTo.isEmpty {
            task = session.dataTask(with: request) { data, answer, error in
                MainActor.assumeIsolated {
                    if let error { HttpPlugin.fail(answers, error) } else { HttpPlugin.got(answers, answer, data ?? Data()) }
                }
            }
        } else {
            task = session.downloadTask(with: request)
            downloads[task.taskIdentifier] = Download(answers: answers, file: BloodFiles.url(asked.saveTo))
        }
        answers.onStop { task.cancel() }
        task.resume()
    }
    func socket(url address: String, headers: [HttpHeader], answers: Answers<HttpEvent>) async throws {
        guard let url = URL(string: address), ["ws", "wss"].contains(url.scheme) else { throw Failure(.failed, "A socket address starts with wss://.") }
        var request = URLRequest(url: url)
        for header in headers { request.setValue(header.value, forHTTPHeaderField: header.name) }
        let task = session.webSocketTask(with: request)
        sockets[answers.id] = task
        socketAnswers[task.taskIdentifier] = answers
        answers.onStop { [unowned self] in
            task.cancel(with: .normalClosure, reason: nil)
            forget(task)
        }
        task.resume()
        listen(task, answers)
    }
    func write(socket: Int, words: String) async throws {
        guard let task = sockets[socket], let answers = socketAnswers[task.taskIdentifier] else { return }
        task.send(.string(words)) { error in
            if let error { DispatchQueue.main.async { MainActor.assumeIsolated { answers.fail(error) } } }
        }
    }

    private static func got(_ answers: Answers<HttpEvent>, _ answer: URLResponse?, _ body: Data) {
        let http = answer as? HTTPURLResponse
        let headers = (http?.allHeaderFields ?? [:]).map { HttpHeader(name: "\($0.key)".lowercased(), value: "\($0.value)") }
        answers.send(.got(HttpResponse(status: http?.statusCode ?? 200, headers: headers, body: body)))
        answers.end()
    }
    private static func fail(_ answers: Answers<HttpEvent>, _ error: Error) {
        switch (error as? URLError)?.code {
        case .cancelled: answers.fail(Failure(.cancelled, "Cancelled."))
        case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .timedOut: answers.fail(Failure(.unavailable, error.localizedDescription))
        default: answers.fail(error)
        }
        answers.end()
    }

    private func listen(_ task: URLSessionWebSocketTask, _ answers: Answers<HttpEvent>) {
        task.receive { [weak self] result in
            DispatchQueue.main.async {
                guard let self, self.sockets[answers.id] != nil else { return }
                switch result {
                case .success(.string(let words)): answers.send(.message(words))
                case .success(.data(let bytes)): answers.send(.bytes(bytes))
                case .failure: return // didClose or didComplete says why.
                @unknown default: break
                }
                self.listen(task, answers)
            }
        }
    }
    private func forget(_ task: URLSessionTask) {
        guard let answers = socketAnswers.removeValue(forKey: task.taskIdentifier) else { return }
        sockets[answers.id] = nil
    }

    nonisolated func urlSession(_ session: URLSession, webSocketTask task: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        MainActor.assumeIsolated { socketAnswers[task.taskIdentifier]?.send(.opened) }
    }
    nonisolated func urlSession(_ session: URLSession, webSocketTask task: URLSessionWebSocketTask, didCloseWith code: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        MainActor.assumeIsolated {
            let answers = socketAnswers[task.taskIdentifier]
            forget(task)
            answers?.send(.closed)
            answers?.end()
        }
    }
    nonisolated func urlSession(_ session: URLSession, downloadTask task: URLSessionDownloadTask, didWriteData new: Int64, totalBytesWritten done: Int64, totalBytesExpectedToWrite all: Int64) {
        if all > 0 { MainActor.assumeIsolated { downloads[task.taskIdentifier]?.answers.send(.progress(Double(done) / Double(all))) } }
    }
    nonisolated func urlSession(_ session: URLSession, downloadTask task: URLSessionDownloadTask, didFinishDownloadingTo place: URL) {
        MainActor.assumeIsolated {
            guard let d = downloads.removeValue(forKey: task.taskIdentifier) else { return }
            do {
                try FileManager.default.createDirectory(at: d.file.deletingLastPathComponent(), withIntermediateDirectories: true)
                try? FileManager.default.removeItem(at: d.file)
                try FileManager.default.moveItem(at: place, to: d.file)
                HttpPlugin.got(d.answers, task.response, Data())
            } catch {
                d.answers.fail(error)
                d.answers.end()
            }
        }
    }
    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error else { return }
        MainActor.assumeIsolated {
            let answers = downloads.removeValue(forKey: task.taskIdentifier)?.answers ?? socketAnswers[task.taskIdentifier]
            let refused = task is URLSessionWebSocketTask ? (task.response as? HTTPURLResponse)?.statusCode : nil
            forget(task)
            guard let answers else { return }
            if refused == 401 || refused == 403 {
                answers.fail(Failure(.denied, "The server refused: \(refused!)."))
                answers.end()
            } else { HttpPlugin.fail(answers, error) }
        }
    }
}
