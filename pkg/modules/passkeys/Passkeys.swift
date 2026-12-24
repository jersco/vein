import AuthenticationServices

/// base64url without padding, which is how the standard writes bytes in JSON.
private func written(_ data: Data?) -> String {
    (data ?? Data()).base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
}

private func read(_ value: Any?) -> Data? {
    guard let text = value as? String else { return nil }
    var s = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
    while s.count % 4 != 0 { s += "=" }
    return Data(base64Encoded: s)
}

final class PasskeysModule: Module, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    private var waiting: (controller: ASAuthorizationController, call: Call)?

    override func setup() {
        on("here") { call in call.reply("here") { $0.flag(true) } }
        on("create") { [unowned self] call in
            let o = try options(call.args.text())
            let user = o["user"] as? [String: Any]
            guard let site = (o["rp"] as? [String: Any])?["id"] as? String, let challenge = read(o["challenge"]), let id = read(user?["id"]), let name = user?["name"] as? String
            else { throw Failure(.failed, "The options need rp.id, challenge, user.id and user.name.") }
            let request = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: site).createCredentialRegistrationRequest(challenge: challenge, name: name, userID: id)
            if let shown = user?["displayName"] as? String, !shown.isEmpty { request.displayName = shown }
            if let how = (o["authenticatorSelection"] as? [String: Any])?["userVerification"] as? String { request.userVerificationPreference = .init(rawValue: how) }
            if #available(iOS 17.4, macCatalyst 17.4, *) { request.excludedCredentials = listed(o["excludeCredentials"]) }
            try start(request, call)
        }
        on("sign_in") { [unowned self] call in
            let o = try options(call.args.text())
            guard let site = o["rpId"] as? String, let challenge = read(o["challenge"]) else { throw Failure(.failed, "The options need rpId and challenge.") }
            let request = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: site).createCredentialAssertionRequest(challenge: challenge)
            request.allowedCredentials = listed(o["allowCredentials"])
            if let how = o["userVerification"] as? String { request.userVerificationPreference = .init(rawValue: how) }
            try start(request, call)
        }
    }

    private func options(_ json: String) throws -> [String: Any] {
        guard let o = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] else { throw Failure(.failed, "The options are not JSON.") }
        return o
    }

    private func listed(_ value: Any?) -> [ASAuthorizationPlatformPublicKeyCredentialDescriptor] {
        (value as? [[String: Any]] ?? []).compactMap { read($0["id"]).map { ASAuthorizationPlatformPublicKeyCredentialDescriptor(credentialID: $0) } }
    }

    private func start(_ request: ASAuthorizationRequest, _ call: Call) throws {
        guard waiting == nil else { throw Failure(.failed, "A passkey sheet is already up.") }
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        waiting = (controller, call)
        controller.performRequests()
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { screen?.view.window ?? ASPresentationAnchor() }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let call = waiting?.call else { return }
        waiting = nil
        let id: Data, event: String, response: [String: Any]
        if let made = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialRegistration {
            id = made.credentialID; event = "made"
            response = ["clientDataJSON": written(made.rawClientDataJSON), "attestationObject": written(made.rawAttestationObject), "transports": ["internal", "hybrid"]]
        } else if let used = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialAssertion {
            id = used.credentialID; event = "used"
            response = ["clientDataJSON": written(used.rawClientDataJSON), "authenticatorData": written(used.rawAuthenticatorData), "signature": written(used.signature), "userHandle": written(used.userID)]
        } else { call.fail(.failed, "The phone answered with something else."); return }
        let all: [String: Any] = ["id": written(id), "rawId": written(id), "type": "public-key", "response": response, "clientExtensionResults": [String: Any]()]
        guard let json = try? JSONSerialization.data(withJSONObject: all, options: [.sortedKeys, .withoutEscapingSlashes]) else { call.fail(.failed, "The answer could not be written."); return }
        call.reply(event) { $0.text(String(decoding: json, as: UTF8.self)) }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        guard let call = waiting?.call else { return }
        waiting = nil
        if (error as? ASAuthorizationError)?.code == .canceled { call.fail(.cancelled, "Cancelled.") }
        else { call.fail(.failed, error.localizedDescription) }
    }
}
