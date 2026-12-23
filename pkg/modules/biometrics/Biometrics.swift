import LocalAuthentication

final class BiometricsModule: Module {
    override func setup() {
        on("ask", waiting: { call in
            do {
                guard try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: call.args.text()) else { throw Failure(.denied, "Not recognized.") }
                call.reply("passed")
            } catch let error as LAError {
                switch error.code {
                case .userCancel, .appCancel, .systemCancel: throw Failure(.cancelled, "Cancelled.")
                case .passcodeNotSet, .biometryNotAvailable, .biometryNotEnrolled: throw Failure(.unavailable, error.localizedDescription)
                default: throw Failure(.denied, error.localizedDescription)
                }
            }
        })
        on("kind") { call in
            let context = LAContext()
            let works = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
            let kind = switch context.biometryType { case .faceID: "Face ID"; case .touchID: "Touch ID"; case .opticID: "Optic ID"; default: "" }
            call.reply("kind") { $0.text(works ? kind : "") }
        }
    }
}
