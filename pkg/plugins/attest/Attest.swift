import CryptoKit
import DeviceCheck

/// App Attest. What is sent to Apple's chip is the SHA-256 of the words, so your server works out the same from them.
final class AttestPlugin: Plugin, AttestCalls {
    private var service: DCAppAttestService { .shared }

    func here() async throws -> AttestEvent { .here(service.isSupported ? .yes : .noneHere) }
    func newKey() async throws -> AttestEvent {
        try can()
        do { return .key(try await service.generateKey()) } catch { throw why(error) }
    }
    func prove(key: String, challenge: String) async throws -> AttestEvent {
        try can()
        do { return .proof(try await service.attestKey(key, clientDataHash: hash(challenge)).base64EncodedString()) } catch { throw why(error) }
    }
    func sign(key: String, request: String) async throws -> AttestEvent {
        try can()
        do { return .signed(try await service.generateAssertion(key, clientDataHash: hash(request)).base64EncodedString()) } catch { throw why(error) }
    }
    func check(request: String) async throws -> AttestEvent { throw Failure(.unavailable, "Play Integrity is Android's. Here: new_key, prove and sign.") }

    private func can() throws {
        if !service.isSupported { throw Failure(.unavailable, "This device cannot attest. A simulator never can.") }
    }
    private func hash(_ words: String) -> Data { Data(SHA256.hash(data: Data(words.utf8))) }
    private func why(_ error: Error) -> Failure {
        let code = (error as? DCError)?.code
        // A key that is gone, after the app was put on the phone again: make a new one.
        if code == .invalidKey { return Failure(.missing, "There is no such key any more. Make a new one.") }
        return Failure(code == .serverUnavailable ? .unavailable : .failed, error.localizedDescription)
    }
}
