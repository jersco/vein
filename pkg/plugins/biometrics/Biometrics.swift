import LocalAuthentication

final class BiometricsPlugin: Plugin, BiometricsCalls {
    func confirm(reason: String) async throws -> BiometricsEvent {
        do {
            guard try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) else { throw Failure(.denied, "Not recognized.") }
            return .passed
        } catch let error as LAError {
            switch error.code {
            case .userCancel, .appCancel, .systemCancel: throw Failure(.cancelled, "Cancelled.")
            case .passcodeNotSet, .biometryNotAvailable, .biometryNotEnrolled: throw Failure(.unavailable, error.localizedDescription)
            default: throw Failure(.denied, error.localizedDescription)
            }
        }
    }
    func here() async throws -> BiometricsEvent { .here(LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) ? .yes : .turnedOff) }
    func kind() async throws -> BiometricsEvent {
        let context = LAContext()
        let works = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        let kind = switch context.biometryType { case .faceID: "Face ID"; case .touchID: "Touch ID"; case .opticID: "Optic ID"; default: "" }
        return .kind(works ? kind : "")
    }
}
