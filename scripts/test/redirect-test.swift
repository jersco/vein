// What a redirect takes along on an iPhone and a Mac (pkg/plugins/http/Redirects.swift), against the servers of
// redirect-test.mjs.
import Foundation

final class HttpPlugin: NSObject, URLSessionTaskDelegate {}

private struct Got: Decodable { let method: String, authorization: String, cookie: String, x_api_key: String, accept: String, body: String }

@main struct RedirectTest {
    static func main() async throws {
        let servers = Array(CommandLine.arguments.dropFirst())
        let (near, far, otherPort) = (servers[0], servers[1], servers[2])
        // As Http.swift sets its own up: no cookies of the system's.
        let how = URLSessionConfiguration.ephemeral
        how.httpCookieStorage = nil
        how.httpShouldSetCookies = false
        let session = URLSession(configuration: how, delegate: HttpPlugin(), delegateQueue: .main)
        var failed = false

        func ask(_ address: String, _ method: String = "GET", _ body: String = "") async throws -> Got {
            var request = URLRequest(url: URL(string: address)!)
            request.httpMethod = method
            request.setValue("Bearer abc", forHTTPHeaderField: "Authorization")
            request.setValue("session=abc", forHTTPHeaderField: "Cookie")
            request.setValue("secret-abc", forHTTPHeaderField: "X-Api-Key")
            request.setValue("text/plain", forHTTPHeaderField: "Accept")
            if !body.isEmpty { request.httpBody = Data(body.utf8) }
            let (data, _) = try await session.data(for: request)
            return try JSONDecoder().decode(Got.self, from: data)
        }
        func to(_ server: String, _ at: String, _ code: Int = 302) -> String {
            "\(server)/to?code=\(code)&at=\(at.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!)"
        }
        func check(_ ok: Bool, _ what: String) { if !ok { print("✗ \(what)"); failed = true } }
        func whole(_ got: Got) -> Bool { got.authorization == "Bearer abc" && got.cookie == "session=abc" && got.x_api_key == "secret-abc" }
        func bare(_ got: Got) -> Bool { got.authorization.isEmpty && got.cookie.isEmpty && got.x_api_key.isEmpty }

        check(whole(try await ask("\(near)/echo")), "a request carries its headers")
        check(whole(try await ask(to(near, "\(near)/echo"))), "a redirect on the same server keeps them")
        check(bare(try await ask(to(near, "\(far)/echo"))), "a redirect to another host drops them")
        check(try await ask(to(near, "\(far)/echo")).accept == "text/plain", "and keeps only the headers nobody's secret")
        check(bare(try await ask(to(near, "\(otherPort)/echo"))), "a redirect to another port drops them")
        check(bare(try await ask(to(near, to(far, "\(far)/echo")))), "and they stay dropped on the next one there")
        check(bare(try await ask(to(near, to(far, "\(near)/echo")))), "and they do not come back")
        let kept = try await ask(to(near, "\(far)/echo", 307), "POST", "hello")
        check(bare(kept) && kept.method == "POST" && kept.body == "hello", "a 307 keeps what was sent, not the headers")
        if failed { exit(1) }
        print("✓ iPhone and Mac: redirects")
    }
}
