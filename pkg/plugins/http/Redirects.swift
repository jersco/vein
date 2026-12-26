// A redirect to another server never takes along what is a person's own. `scripts/test/redirect-test.sh` tries this.
import Foundation

private func sameServer(_ a: URL?, _ b: URL?) -> Bool {
    func server(_ url: URL?) -> String {
        guard let url, let scheme = url.scheme?.lowercased(), let host = url.host?.lowercased() else { return "" }
        return "\(scheme)://\(host):\(url.port ?? (scheme == "https" ? 443 : 80))"
    }
    return server(a) == server(b)
}

extension HttpPlugin {
    /// Apple's own following takes a Cookie to any server, and takes `Authorization` off even on the same one. Here, as
    /// on Android and the web, the headers that are a person's stay on the server that was asked, on that port and in that
    /// scheme, and once a redirect has led away they are gone for good.
    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest next: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        var next = next
        let before = task.currentRequest
        let same = sameServer(before?.url, next.url)
        for header in ["Authorization", "Cookie", "Proxy-Authorization"] {
            next.setValue(same ? before?.value(forHTTPHeaderField: header) : nil, forHTTPHeaderField: header)
        }
        completionHandler(next)
    }
}
