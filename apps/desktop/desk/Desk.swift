import Darwin
import UIKit
import UniformTypeIdentifiers

/// Vein Desktop's own plugin: it runs `vein`, and nothing else, and takes what is dropped on the window.
final class DeskPlugin: Plugin, DeskCalls {
    private var vein = ""
    private var dropper: Dropper?
    private var watching: [NSObjectProtocol] = []

    func find() async throws -> DeskEvent {
        let home = NSHomeDirectory()
        var places = [String]()
        // `vein desktop` writes down the one that built this app.
        if let said = UserDefaults.standard.string(forKey: "vein") { places.append(said) }
        places += ["\(home)/.local/bin/vein", "\(home)/bin/vein"]
        guard let found = places.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            vein = ""
            return .missing(places.joined(separator: "\n"))
        }
        vein = found
        return .found(found)
    }

    func run(tag: String, args: [String], folder: String) async throws -> DeskEvent {
        let file = try output("run-\(UUID().uuidString)")
        defer { unlink(file) }
        let pid = try spawn(args, in: folder, to: file)
        let code = await Task.detached { Self.wait(pid) }.value
        let said = (try? Data(contentsOf: URL(fileURLWithPath: file))) ?? Data()
        return .ran(tag: tag, code: code, out: String(decoding: said.suffix(200_000), as: UTF8.self))
    }

    func start(tag: String, args: [String], folder: String, answers: Answers<DeskEvent>) async throws {
        // To a file and no pipe: it goes on writing when the app has quit.
        let file = try output("start-\(UUID().uuidString)")
        let pid = try spawn(args, in: folder, to: file)
        guard let read = FileHandle(forReadingAtPath: file) else { throw Failure(.failed, "What vein says cannot be read.") }
        Task { @MainActor in
            var rest = Data()
            var ended: Int?
            while ended == nil {
                try? await Task.sleep(for: .milliseconds(250))
                var status: Int32 = 0
                if waitpid(pid, &status, WNOHANG) == pid { ended = Self.code(status) }
                rest.append((try? read.readToEnd()) ?? Data())
                while let end = rest.firstIndex(of: 10) {
                    answers.send(.line(tag: tag, words: String(decoding: rest[rest.startIndex..<end], as: UTF8.self)))
                    rest.removeSubrange(rest.startIndex...end)
                }
            }
            answers.send(.ended(tag: tag, code: ended ?? 1))
            answers.end()
            unlink(file)
        }
    }

    func drops(answers: Answers<DeskEvent>) async throws {
        guard let view = screen?.view else { throw Failure(.unavailable, "The app is not on screen.") }
        if let old = dropper, let interaction = old.interaction { interaction.view?.removeInteraction(interaction) }
        let taker = Dropper { path in answers.send(.dropped(path)) }
        let interaction = UIDropInteraction(delegate: taker)
        taker.interaction = interaction
        view.addInteraction(interaction)
        dropper = taker
    }

    func front(answers: Answers<DeskEvent>) async throws {
        watching.forEach(NotificationCenter.default.removeObserver)
        // The host says these, once each time.
        watching = [("BloodBack", true), ("BloodLeft", false)].map { name, now in
            NotificationCenter.default.addObserver(forName: Notification.Name(name), object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { answers.send(.front(now)) }
            }
        }
        // Opened behind another app it hears neither. AppKit knows: to UIKit a Mac app is active all the same.
        let app = (NSClassFromString("NSApplication") as AnyObject?)?.value(forKey: "sharedApplication") as? NSObject
        answers.send(.front(app?.value(forKey: "isActive") as? Bool ?? true))
    }

    /// A file of this user's alone for what a program prints.
    private func output(_ name: String) throws -> String {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("vein-desktop")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let file = folder.appendingPathComponent(name).path
        guard FileManager.default.createFile(atPath: file, contents: nil, attributes: [.posixPermissions: 0o600]) else {
            throw Failure(.failed, "\(file) cannot be written.")
        }
        return file
    }

    /// Starts `vein` in `folder`. Catalyst cannot say which folder a program starts in, so the app goes there itself just
    /// before: everything here is on the main thread, one program at a time.
    private func spawn(_ args: [String], in folder: String, to file: String) throws -> pid_t {
        guard !vein.isEmpty else { throw Failure(.missing, "vein has not been found.") }
        let at = folder.isEmpty ? NSHomeDirectory() : folder
        guard chdir(at) == 0 else { throw Failure(.failed, "There is no folder \(at).") }
        var actions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&actions)
        defer { posix_spawn_file_actions_destroy(&actions) }
        posix_spawn_file_actions_addopen(&actions, 0, "/dev/null", O_RDONLY, 0)
        posix_spawn_file_actions_addopen(&actions, 1, file, O_WRONLY | O_APPEND, 0o600)
        posix_spawn_file_actions_adddup2(&actions, 1, 2)
        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        defer { posix_spawnattr_destroy(&attributes) }
        // Nothing else the app has open reaches it, and it is in a group of its own.
        posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETPGROUP))
        posix_spawnattr_setpgroup(&attributes, 0)
        let words: [UnsafeMutablePointer<CChar>?] = ([vein] + args).map { strdup($0) } + [nil]
        defer { words.forEach { free($0) } }
        var pid: pid_t = 0
        let code = posix_spawn(&pid, vein, &actions, &attributes, words, environ)
        guard code == 0 else { throw Failure(.failed, "vein did not start: \(String(cString: strerror(code)))") }
        return pid
    }

    nonisolated private static func wait(_ pid: pid_t) -> Int {
        var status: Int32 = 0
        while waitpid(pid, &status, 0) == -1 { if errno != EINTR { return 1 } }
        return code(status)
    }

    /// The number a program ended with, or 128 and the signal that ended it.
    nonisolated private static func code(_ status: Int32) -> Int { Int(status & 0x7f == 0 ? status >> 8 : 128 + (status & 0x7f)) }

}

private final class Dropper: NSObject, UIDropInteractionDelegate {
    weak var interaction: UIDropInteraction?
    private let dropped: @MainActor (String) -> Void

    init(dropped: @escaping @MainActor (String) -> Void) { self.dropped = dropped }

    func dropInteraction(_ interaction: UIDropInteraction, canHandle session: UIDropSession) -> Bool {
        session.hasItemsConforming(toTypeIdentifiers: [UTType.fileURL.identifier])
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: UIDropSession) -> UIDropProposal {
        UIDropProposal(operation: .copy)
    }

    /// Its place on the disk is all that is asked for: an app need not be copied to be installed.
    func dropInteraction(_ interaction: UIDropInteraction, performDrop session: UIDropSession) {
        for item in session.items {
            item.itemProvider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { [dropped] value, _ in
                guard let url = (value as? URL) ?? (value as? Data).flatMap({ URL(dataRepresentation: $0, relativeTo: nil) }), url.isFileURL else { return }
                let path = url.path
                Task { @MainActor in dropped(path) }
            }
        }
    }
}
