import AuthenticationServices

/// base64url without padding, which is how the standard writes bytes in JSON.
private func written(_ data: Data?) -> String {
    (data ?? Data()).base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
}

private func bytes(_ value: Any?) -> Data? {
    guard let text = value as? String else { return nil }
    var s = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
    while s.count % 4 != 0 { s += "=" }
    return Data(base64Encoded: s)
}

final class PasskeysPlugin: Plugin, PasskeysCalls, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    private var waiting: (controller: ASAuthorizationController, done: CheckedContinuation<PasskeysEvent, Error>)?

    func here() async throws -> PasskeysEvent { .here(.yes) }

    func create(options json: String) async throws -> PasskeysEvent {
        let o = try read(json)
        let user = o["user"] as? [String: Any]
        guard let site = (o["rp"] as? [String: Any])?["id"] as? String, let challenge = bytes(o["challenge"]), let id = bytes(user?["id"]), let name = user?["name"] as? String
        else { throw Failure(.failed, "The options need rp.id, challenge, user.id and user.name.") }
        let request = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: site).createCredentialRegistrationRequest(challenge: challenge, name: name, userID: id)
        if let shown = user?["displayName"] as? String, !shown.isEmpty { request.displayName = shown }
        if let how = (o["authenticatorSelection"] as? [String: Any])?["userVerification"] as? String { request.userVerificationPreference = .init(rawValue: how) }
        if #available(iOS 17.4, macCatalyst 17.4, *) { request.excludedCredentials = listed(o["excludeCredentials"]) }
        return try await start(request)
    }

    func signIn(options json: String) async throws -> PasskeysEvent {
        let o = try read(json)
        guard let site = o["rpId"] as? String, let challenge = bytes(o["challenge"]) else { throw Failure(.failed, "The options need rpId and challenge.") }
        let request = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: site).createCredentialAssertionRequest(challenge: challenge)
        request.allowedCredentials = listed(o["allowCredentials"])
        if let how = o["userVerification"] as? String { request.userVerificationPreference = .init(rawValue: how) }
        return try await start(request)
    }

    private func read(_ json: String) throws -> [String: Any] {
        guard let o = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] else { throw Failure(.failed, "The options are not JSON.") }
        return o
    }

    private func listed(_ value: Any?) -> [ASAuthorizationPlatformPublicKeyCredentialDescriptor] {
        (value as? [[String: Any]] ?? []).compactMap { bytes($0["id"]).map { ASAuthorizationPlatformPublicKeyCredentialDescriptor(credentialID: $0) } }
    }

    private func start(_ request: ASAuthorizationRequest) async throws -> PasskeysEvent {
        try needsWindow()
        guard waiting == nil else { throw Failure(.failed, "A passkey sheet is already up.") }
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        return try await withCheckedThrowingContinuation { done in
            waiting = (controller, done)
            controller.performRequests()
        }
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { screen?.view.window ?? ASPresentationAnchor() }

    private func finish(_ result: Result<PasskeysEvent, Error>) {
        guard let done = waiting?.done else { return }
        waiting = nil
        done.resume(with: result)
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        let id: Data, made: Bool, response: [String: Any]
        if let new = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialRegistration {
            id = new.credentialID; made = true
            response = ["clientDataJSON": written(new.rawClientDataJSON), "attestationObject": written(new.rawAttestationObject), "transports": ["internal", "hybrid"]]
        } else if let used = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialAssertion {
            id = used.credentialID; made = false
            response = ["clientDataJSON": written(used.rawClientDataJSON), "authenticatorData": written(used.rawAuthenticatorData), "signature": written(used.signature), "userHandle": written(used.userID)]
        } else { return finish(.failure(Failure(.failed, "The phone answered with something else."))) }
        let all: [String: Any] = ["id": written(id), "rawId": written(id), "type": "public-key", "response": response, "clientExtensionResults": [String: Any]()]
        guard let json = try? JSONSerialization.data(withJSONObject: all, options: [.sortedKeys, .withoutEscapingSlashes]) else { return finish(.failure(Failure(.failed, "The answer could not be written."))) }
        let text = String(decoding: json, as: UTF8.self)
        finish(.success(made ? .made(text) : .signedIn(text)))
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        if (error as? ASAuthorizationError)?.code == .canceled { finish(.failure(Failure(.cancelled, "Cancelled."))) }
        else { finish(.failure(Failure(.failed, error.localizedDescription))) }
    }
}
