import AuthenticationServices
import SafariServices

final class WebPlugin: Plugin, WebCalls, SFSafariViewControllerDelegate, ASWebAuthenticationPresentationContextProviding {
    private var sheets: [ObjectIdentifier: (SFSafariViewController, CheckedContinuation<WebEvent, Never>)] = [:]
    private var session: ASWebAuthenticationSession?
    private var signing: SigningIn?

    func open(url: String) async throws -> WebEvent {
        guard let link = URL(string: url), isWeb(link) else { throw Failure(.failed, "\"\(url)\" is not a web address.") }
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let sheet = SFSafariViewController(url: link)
        sheet.delegate = self
        // Over the app, not in its place: taken out of the window the app would hear nothing until the page closed, and
        // could not be the one to close it.
        sheet.modalPresentationStyle = .overFullScreen
        return await withCheckedContinuation { done in
            sheets[ObjectIdentifier(sheet)] = (sheet, done)
            screen.present(sheet, animated: true)
        }
    }

    func signIn(url: String, scheme: String, `private`: Bool) async throws -> WebEvent {
        try needsWindow()
        guard let link = URL(string: url) else { throw Failure(.failed, "\"\(url)\" is not a web address.") }
        return try await withCheckedThrowingContinuation { continuation in
            let done = SigningIn(continuation)
            let session = ASWebAuthenticationSession(url: link, callbackURLScheme: scheme) { @Sendable back, error in
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        if let back { done.end(.success(.back(back.absoluteString))) }
                        else if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin { done.end(.failure(Failure(.cancelled, "Cancelled."))) }
                        else { done.end(.failure(error ?? Failure(.failed, "The page did not answer."))) }
                    }
                }
            }
            signing = done
            session.prefersEphemeralWebBrowserSession = `private`
            session.presentationContextProvider = self
            self.session = session
            if !session.start() { done.end(.failure(Failure(.unavailable, "The sign-in page did not open."))) }
        }
    }

    func prepare(answers: Answers<WebEvent>) async throws {} // an app opens its sheet whenever it likes

    func returnAddress(scheme: String) async throws -> WebEvent { .returnAddress("\(scheme)://sign-in") }

    func finish() async throws {
        // A page the app closes does not say so by itself.
        session?.cancel()
        signing?.end(.failure(Failure(.cancelled, "Cancelled.")))
        for (sheet, done) in sheets.values {
            sheet.dismiss(animated: true)
            done.resume(returning: .closed)
        }
        sheets = [:]
    }

    func safariViewControllerDidFinish(_ sheet: SFSafariViewController) { sheets.removeValue(forKey: ObjectIdentifier(sheet))?.1.resume(returning: .closed) }
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { screen?.view.window ?? ASPresentationAnchor() }
}

/// A sign-in that is answered once, by the page or by the app closing it.
@MainActor private final class SigningIn {
    private var waiting: CheckedContinuation<WebEvent, Error>?
    init(_ waiting: CheckedContinuation<WebEvent, Error>) { self.waiting = waiting }
    func end(_ answer: Result<WebEvent, Error>) {
        waiting?.resume(with: answer)
        waiting = nil
    }
}

private func isWeb(_ url: URL) -> Bool { ["http", "https"].contains(url.scheme?.lowercased() ?? "") }
