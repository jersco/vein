import AuthenticationServices

final class AppleidModule: Module, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    /// The sheet that is up, and the call that waits for it.
    private var waiting: (controller: ASAuthorizationController, call: Call)?

    override func setup() {
        on("here") { call in call.reply("here") { $0.flag(true) } }
        on("sign_in") { [unowned self] call in
            let name = call.args.flag(), email = call.args.flag(), nonce = call.args.text()
            guard waiting == nil else { throw Failure(.failed, "A sign-in is already under way.") }
            let request = ASAuthorizationAppleIDProvider().createRequest()
            request.requestedScopes = (name ? [.fullName] : []) + (email ? [.email] : [])
            if !nonce.isEmpty { request.nonce = nonce }
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            waiting = (controller, call)
            controller.performRequests()
        }
        on("check") { call in
            let user = call.args.text()
            ASAuthorizationAppleIDProvider().getCredentialState(forUserID: user) { state, error in
                DispatchQueue.main.async {
                    // "not found" comes with an error of its own, and is an answer all the same.
                    if let error, state != .notFound && state != .revoked { call.fail(.failed, error.localizedDescription); return }
                    call.reply("state") { $0.text(user); $0.text(state == .authorized ? "authorized" : state == .revoked ? "revoked" : "unknown") }
                }
            }
        }
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { screen?.view.window ?? ASPresentationAnchor() }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let call = waiting?.call else { return }
        waiting = nil
        guard let person = authorization.credential as? ASAuthorizationAppleIDCredential else { call.fail(.failed, "Apple answered with something else."); return }
        let name = person.fullName.map { PersonNameComponentsFormatter().string(from: $0) } ?? ""
        let text = { (d: Data?) in d.flatMap { String(data: $0, encoding: .utf8) } ?? "" }
        call.reply("signed_in") {
            $0.text(person.user); $0.text(name); $0.text(person.email ?? "")
            $0.text(text(person.identityToken)); $0.text(text(person.authorizationCode))
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        guard let call = waiting?.call else { return }
        waiting = nil
        if (error as? ASAuthorizationError)?.code == .canceled { call.fail(.cancelled, "Cancelled.") }
        else { call.fail(.unavailable, "Sign in with Apple did not work. The phone has to be signed in to an Apple account, and the app needs the capability. \(error.localizedDescription)") }
    }
}
