import AuthenticationServices

final class AppleidPlugin: Plugin, AppleidCalls, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    /// The sheet that is up, and the call that waits for it.
    private var waiting: (controller: ASAuthorizationController, done: CheckedContinuation<AppleidEvent, Error>)?

    func here() async throws -> AppleidEvent { .here(.yes) }

    func signIn(wanted: AppleidWanted) async throws -> AppleidEvent {
        try needsWindow()
        guard waiting == nil else { throw Failure(.failed, "A sign-in is already under way.") }
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = (wanted.name ? [.fullName] : []) + (wanted.email ? [.email] : [])
        if !wanted.nonce.isEmpty { request.nonce = wanted.nonce }
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        return try await withCheckedThrowingContinuation { done in
            waiting = (controller, done)
            controller.performRequests()
        }
    }

    func check(user: String) async throws -> AppleidEvent {
        try await withCheckedThrowingContinuation { done in
            ASAuthorizationAppleIDProvider().getCredentialState(forUserID: user) { state, error in
                // "not found" comes with an error of its own, and is an answer all the same.
                if let error, state != .notFound && state != .revoked { done.resume(throwing: Failure(.failed, error.localizedDescription)); return }
                done.resume(returning: .checked(user, state == .authorized ? .authorized : state == .revoked ? .revoked : .unknown))
            }
        }
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { screen?.view.window ?? ASPresentationAnchor() }

    private func finish(_ result: Result<AppleidEvent, Error>) {
        guard let done = waiting?.done else { return }
        waiting = nil
        done.resume(with: result)
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let person = authorization.credential as? ASAuthorizationAppleIDCredential else { return finish(.failure(Failure(.failed, "Apple answered with something else."))) }
        let name = person.fullName.map { PersonNameComponentsFormatter().string(from: $0) } ?? ""
        let text = { (d: Data?) in d.flatMap { String(data: $0, encoding: .utf8) } ?? "" }
        finish(.success(.signedIn(AppleidPerson(user: person.user, name: name, email: person.email ?? "", token: text(person.identityToken), code: text(person.authorizationCode)))))
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        if (error as? ASAuthorizationError)?.code == .canceled { finish(.failure(Failure(.cancelled, "Cancelled."))) }
        else { finish(.failure(Failure(.unavailable, "Sign in with Apple did not work. The phone has to be signed in to an Apple account, and the app needs the capability. \(error.localizedDescription)"))) }
    }
}
