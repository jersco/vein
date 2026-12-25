import AuthenticationServices
import SafariServices

final class WebPlugin: Plugin, WebCalls, SFSafariViewControllerDelegate, ASWebAuthenticationPresentationContextProviding {
    private var sheets: [ObjectIdentifier: CheckedContinuation<WebEvent, Never>] = [:]
    private var session: ASWebAuthenticationSession?

    func open(url: String) async throws -> WebEvent {
        guard let link = URL(string: url), isWeb(link) else { throw Failure(.failed, "\"\(url)\" is not a web address.") }
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let sheet = SFSafariViewController(url: link)
        sheet.delegate = self
        return await withCheckedContinuation { done in
            sheets[ObjectIdentifier(sheet)] = done
            screen.present(sheet, animated: true)
        }
    }

    func signIn(url: String, scheme: String, `private`: Bool) async throws -> WebEvent {
        guard let link = URL(string: url) else { throw Failure(.failed, "\"\(url)\" is not a web address.") }
        return try await withCheckedThrowingContinuation { done in
            let session = ASWebAuthenticationSession(url: link, callbackURLScheme: scheme) { @Sendable back, error in
                DispatchQueue.main.async {
                    if let back { done.resume(returning: .back(back.absoluteString)) }
                    else if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin { done.resume(throwing: Failure(.cancelled, "Cancelled.")) }
                    else { done.resume(throwing: error ?? Failure(.failed, "The page did not answer.")) }
                }
            }
            session.prefersEphemeralWebBrowserSession = `private`
            session.presentationContextProvider = self
            self.session = session
            if !session.start() { done.resume(throwing: Failure(.unavailable, "The sign-in page did not open.")) }
        }
    }

    func outside(url: String) async throws {
        // Never what could run code or read a file of the app's.
        let refused = ["", "javascript", "data", "file", "blob", "vbscript", "about", "content", "intent"]
        guard let link = URL(string: url), !refused.contains(link.scheme?.lowercased() ?? "") else { throw Failure(.failed, "\"\(url)\" cannot be opened.") }
        _ = await UIApplication.shared.open(link)
    }

    func safariViewControllerDidFinish(_ sheet: SFSafariViewController) { sheets.removeValue(forKey: ObjectIdentifier(sheet))?.resume(returning: .closed) }
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { screen?.view.window ?? ASPresentationAnchor() }
}

private func isWeb(_ url: URL) -> Bool { ["http", "https"].contains(url.scheme?.lowercased() ?? "") }
