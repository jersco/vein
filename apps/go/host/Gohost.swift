import Network
import Security
import UIKit
import UserNotifications
import WebKit

/// The iPhone's side of Vein Go. It moves bytes and shows libraries; what the bytes mean is Blood's to decide.
final class GohostPlugin: Plugin, GohostCalls {
    private var connection: NWConnection?, listening: Answers<GohostEvent>?
    private var shown: Answers<GohostEvent>?
    /// The file being written. Calls run side by side, and a library must be all there before it is shown.
    private var writing: Task<Void, Error>?

    func about() async throws -> GohostEvent {
        #if targetEnvironment(simulator)
        let target = "ios-sim-arm64"
        #else
        let target = "ios-arm64"
        #endif
        let info = Bundle.main.infoDictionary ?? [:]
        return .about(name: UIDevice.current.name, system: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)",
                      version: info["VeinVersion"] as? String ?? "", target: target, team: info["VeinTeam"] as? String ?? "",
                      plugins: bloodPlugins.keys.filter { $0 != "gohost" }.sorted(), nonce: try Self.nonce())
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
        let before = writing
        let next = Task.detached {
            try? await before?.value
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try bytes.write(to: url, options: .atomic)
        }
        writing = next
        try await next.value
        return .kept(path)
    }

    func remove(folder: String) async throws {
        let url = try Self.at(folder)
        try? await writing?.value
        if Self.lastShown.hasPrefix(folder + "/") { Self.forgetNotes() }
        let projects = (try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []
        // Noted before anything goes, so that a crash or a kill in between leaves no web storage nobody knows of.
        UserDefaults.standard.set(Array(Set(Self.owing + projects.compactMap { BloodFiles.webStore($0)?.uuidString })), forKey: Self.owed)
        for project in projects {
            Self.unkeep("project.\(project)/")
            try? FileManager.default.removeItem(at: BloodFiles.temporary(of: project))
        }
        try? FileManager.default.removeItem(at: url)
        Self.takeAwayWebStores()
    }

    override func setup() { Self.takeAwayWebStores() }

    /// The web data stores of forgotten projects that are not gone yet.
    private static let owed = "blood.go.webstores"
    private static var owing: [String] { UserDefaults.standard.stringArray(forKey: owed) ?? [] }
    private static func gone(_ id: String) { UserDefaults.standard.set(owing.filter { $0 != id }, forKey: owed) }
    private static var clearing: Task<Void, Never>?

    /// Takes away what web views kept for forgotten projects, which only WebKit can do. It refuses a store for some seconds
    /// after its view is gone, so it is asked a few times, and what is still there is tried again when Go next starts.
    private static func takeAwayWebStores() {
        guard #available(iOS 17.0, *), !owing.isEmpty else { return }
        let before = clearing
        clearing = Task { @MainActor in
            await before?.value
            // WebKit crashes when asked before anything in this run of the app has started it.
            _ = WKWebsiteDataStore.default()
            var why = ""
            for wait in [0, 2, 5, 15] where !owing.isEmpty {
                try? await Task.sleep(for: .seconds(wait))
                for id in owing {
                    guard let store = UUID(uuidString: id) else { gone(id); continue }
                    do {
                        try await WKWebsiteDataStore.remove(forIdentifier: store)
                        gone(id)
                    } catch {
                        why = error.localizedDescription
                        // A project that had no web view has nothing to remove.
                        if !(await WKWebsiteDataStore.allDataStoreIdentifiers).contains(store) { gone(id) }
                    }
                }
            }
            if !owing.isEmpty { NSLog("Vein Go: web storage of %d forgotten projects is still on this phone (%@). It is tried again when Vein Go next starts.", owing.count, why) }
        }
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
        try await writing?.value
        shown = answers
        // What a project scheduled stays while it is closed, since one arriving then is what somebody is trying. Another
        // project's opening ends it, so only the last one's can be waiting.
        if Self.lastShown != folder { Self.forgetNotes() }
        UserDefaults.standard.set(folder, forKey: "blood.go.project")
        let problem = bloodGuestShow(library: try Self.at(library), folder: try Self.at(folder)) { choice in
            answers.send(.chose(choice))
        }
        answers.send(.shown(problem))
    }

    private static var lastShown: String { UserDefaults.standard.string(forKey: "blood.go.project") ?? "" }
    private static func forgetNotes() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        UNUserNotificationCenter.current().setBadgeCount(0)
    }

    func close() async throws {
        bloodGuestClose()
        shown?.end()
        shown = nil
    }

    func note(words: String) async throws { bloodGuestNote(words) }
    func menu() async throws { bloodGuestMenu() }
}
