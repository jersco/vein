// A redirect to another server never takes along what is a person's own. `scripts/test/redirect-test.sh` tries this.
import Foundation

private func sameServer(_ a: URL?, _ b: URL?) -> Bool {
    func server(_ url: URL?) -> String {
        guard let url, let scheme = url.scheme?.lowercased(), let host = url.host?.lowercased() else { return "" }
        return "\(scheme)://\(host):\(url.port ?? (scheme == "https" ? 443 : 80))"
    }
    return server(a) == server(b)
}

/// The headers nobody's secret, the only ones a redirect to another server keeps. `If-*` are among them by their prefix.
private func keptOnAnotherServer(_ header: String) -> Bool {
    let name = header.lowercased()
    if name.hasPrefix("if-") { return true }
    return ["accept", "accept-language", "accept-encoding", "content-type", "content-length", "range", "user-agent"].contains(name)
}

extension HttpPlugin {
    /// Apple's own following takes a Cookie to any server, and takes `Authorization` off even on the same one. Here, as
    /// on Android and the web, the headers that are a person's stay on the server that was asked, on that port and in that
    /// scheme, and once a redirect has led away they are gone for good. On another server only the headers above are
    /// kept: a header of the app's own, such as `x-api-key`, is nobody's business there.
    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest next: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        var next = next
        let before = task.currentRequest
        let same = sameServer(before?.url, next.url)
        if same {
            for header in ["Authorization", "Cookie", "Proxy-Authorization"] {
                next.setValue(before?.value(forHTTPHeaderField: header), forHTTPHeaderField: header)
            }
        } else {
            if let fields = next.allHTTPHeaderFields {
                for header in fields.keys where !keptOnAnotherServer(header) {
                    next.setValue(nil, forHTTPHeaderField: header)
                }
            }
        }
        completionHandler(next)
    }
}
