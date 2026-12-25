import Network
import Security
import UIKit

/// The iPhone's side of Vein Go. It moves bytes and shows libraries; what the bytes mean is Blood's to decide.
final class GohostPlugin: Plugin, GohostCalls {
    private var connection: NWConnection?, listening: Answers<GohostEvent>?
    private var shown: Answers<GohostEvent>?

    func about() async throws -> GohostEvent {
        #if targetEnvironment(simulator)
        let target = "ios-sim-arm64"
        #else
        let target = "ios-arm64"
        #endif
        let info = Bundle.main.infoDictionary ?? [:]
        return .about(name: UIDevice.current.name, system: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)",
                      version: info["VeinVersion"] as? String ?? "", target: target, team: info["VeinTeam"] as? String ?? "",
                      modules: bloodModules.keys.filter { $0 != "gohost" }.sorted(), nonce: try Self.nonce())
    }

    /// Sixteen bytes of the system's own randomness, in hex: each talk's frames are signed with keys made from it.
    private static func nonce() throws -> String {
        var bytes = [UInt8](repeating: 0, count: 16)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else { throw Failure(.failed, "This phone gave no random numbers.") }
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    func connect(hosts: [String], port: Int, answers: Answers<GohostEvent>) async throws {
        drop()
        guard let port = NWEndpoint.Port(rawValue: UInt16(clamping: port)), !hosts.isEmpty else { throw Failure(.failed, "That is no address.") }
        listening = answers
        answers.onStop { [unowned self] in drop() }
        dial(hosts[...], port, answers)
    }

    /// One host after the other, each given eight seconds: the first time, a person is asked about the local network.
    private func dial(_ hosts: ArraySlice<String>, _ port: NWEndpoint.Port, _ answers: Answers<GohostEvent>) {
        guard let host = hosts.first else { return over(answers, "The computer does not answer. Is it on the same network, with vein dev running?") }
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        let next = NWConnection(host: NWEndpoint.Host(host), port: port, using: NWParameters(tls: nil, tcp: tcp))
        connection = next
        var open = false
        let give_up = { [weak self] in
            guard let self, self.connection === next, !open else { return }
            next.cancel()
            self.dial(hosts.dropFirst(), port, answers)
        }
        next.stateUpdateHandler = { [weak self] state in
            MainActor.assumeIsolated {
                guard let self, self.connection === next else { return }
                switch state {
                case .ready:
                    open = true
                    answers.send(.opened)
                    self.read(next, answers)
                case .failed(let error):
                    if open { self.over(answers, error.localizedDescription) } else { give_up() }
                // Nothing listens there. Anything else that waits may still come about, such as the question to the person.
                case .waiting(.posix(.ECONNREFUSED)): give_up()
                default: break
                }
            }
        }
        next.start(queue: .main)
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { MainActor.assumeIsolated { give_up() } }
    }

    private func read(_ from: NWConnection, _ answers: Answers<GohostEvent>) {
        from.receive(minimumIncompleteLength: 1, maximumLength: 1 << 18) { [weak self] data, _, done, error in
            MainActor.assumeIsolated {
                guard let self, self.connection === from else { return }
                if let data, !data.isEmpty { answers.send(.received(data)) }
                if done || error != nil { return self.over(answers, error?.localizedDescription ?? "") }
                self.read(from, answers)
            }
        }
    }

    private func over(_ answers: Answers<GohostEvent>, _ why: String) {
        connection?.cancel()
        connection = nil
        listening = nil
        answers.send(.closed(why))
        answers.end()
    }

    func send(bytes: Data) async throws {
        connection?.send(content: bytes, completion: .contentProcessed { _ in })
    }

    private func drop() {
        let old = connection
        connection = nil
        old?.cancel()
        listening?.end()
        listening = nil
    }
    func hang() async throws { drop() }

    /// Where projects are kept: out of reach of the Files app, and no project's `files` reads here.
    private static let root = URL.applicationSupportDirectory.appending(path: "go", directoryHint: .isDirectory)
    private static func at(_ path: String) throws -> URL {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        guard !path.isEmpty, parts.allSatisfy({ !$0.isEmpty && $0 != "." && $0 != ".." }) else { throw Failure(.failed, "\(path) is not a place in a project.") }
        return root.appending(path: path)
    }

    func keep(path: String, bytes: Data) async throws -> GohostEvent {
        let url = try Self.at(path)
        try await Task.detached {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try bytes.write(to: url, options: .atomic)
        }.value
        return .kept(path)
    }

    func remove(folder: String) async throws {
        let url = try Self.at(folder)
        for project in (try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? [] { Self.unkeep("project.\(project)/") }
        try? FileManager.default.removeItem(at: url)
    }

    /// What a project kept with `secure`, by the scope that stands in front of its names.
    private static func unkeep(_ scope: String) {
        let service = Bundle.main.bundleIdentifier ?? "blood"
        let every = [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecMatchLimit: kSecMatchLimitAll, kSecReturnAttributes: true] as CFDictionary
        var found: CFTypeRef?
        guard SecItemCopyMatching(every, &found) == errSecSuccess, let items = found as? [[String: Any]] else { return }
        for account in items.compactMap({ $0[kSecAttrAccount as String] as? String }) where account.hasPrefix(scope) {
            SecItemDelete([kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: account] as CFDictionary)
        }
    }

    func show(library: String, folder: String, answers: Answers<GohostEvent>) async throws {
        shown = answers
        let problem = bloodGuestShow(library: try Self.at(library), folder: try Self.at(folder)) { choice in
            answers.send(.chose(choice))
        }
        answers.send(.shown(problem))
    }

    func close() async throws {
        bloodGuestClose()
        shown?.end()
        shown = nil
    }

    func note(words: String) async throws { bloodGuestNote(words) }
    func menu() async throws { bloodGuestMenu() }
}
