import Darwin
import UIKit
import UniformTypeIdentifiers

/// Vein Desktop's own plugin: it runs `vein`, and nothing else, takes what is dropped on the window and keeps the item
/// in the menu bar.
final class DeskPlugin: Plugin, DeskCalls {
    private var vein = ""
    private var dropper: Dropper?
    private var watching: [NSObjectProtocol] = []
    private var item: MenuBarItem?
    private var held: Int?
    /// What `Start` began, by its tag: the pid, which is also its group, so `End` can stop it. An entry goes when
    /// its `Ended` is sent.
    private var started: [String: pid_t] = [:]

    /// The pictures of running apps that `vein do picture` wrote: the key is which taking it was, then the file. Nothing
    /// else is read.
    override func picture(_ key: String, covering size: CGSize) async -> Data? {
        guard let mark = key.firstIndex(of: ":") else { return nil }
        let file = URL(fileURLWithPath: String(key[key.index(after: mark)...])).standardizedFileURL
        guard file.lastPathComponent.hasPrefix("desktop-"), file.pathExtension == "png",
              file.deletingLastPathComponent().path.hasSuffix("/.vein/drive") else { return nil }
        return try? Data(contentsOf: file)
    }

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

    func run(tag: String, args: [String], folder: String, secs: Int) async throws -> DeskEvent {
        do {
            // Polling (`ps`, `do`, `devices`) runs the compiled `vein` the wrapper built, without the wrapper's
            // stale check on every call; the wrapper stays for the first call and for `dev` and `session`. A
            // compiled one that ends with 2 is asked again through the wrapper.
            let compiled = Self.polls(args) ? compiledVein() : nil
            var result = try await runOnce(compiled?.path ?? vein, tag: tag, args: args, folder: folder, secs: Self.limit(secs, args), home: compiled?.home ?? "")
            if compiled != nil && result.code == 2 {
                result = try await runOnce(vein, tag: tag, args: args, folder: folder, secs: Self.limit(secs, args))
            }
            return .ran(tag: tag, code: result.code, out: result.out)
        } catch let failure as Failure {
            // The failure says which call it was, by its tag, in `theirCode`.
            throw Failure(failure.code, failure.words, theirCode: tag)
        }
    }

    private func runOnce(_ program: String, tag: String, args: [String], folder: String, secs: Int, home: String = "") async throws -> (code: Int, out: String) {
        let file = try output("run-\(UUID().uuidString)")
        defer { unlink(file) }
        let pid = try spawn(args, in: folder, to: file, program: program, veinHome: home)
        let code = try await Self.wait(pid, tag: tag, secs: secs)
        let said = (try? Data(contentsOf: URL(fileURLWithPath: file))) ?? Data()
        return (code, String(decoding: said.suffix(200_000), as: UTF8.self))
    }

    /// The calls that ask again and again, and so ask the compiled binary (`vein` itself would do if it is one).
    private static func polls(_ args: [String]) -> Bool {
        ["ps", "do", "devices"].contains(args.first ?? "")
    }

    /// How long one `Run` may take. What the app asks for stands, except its 60, the default it leaves when it
    /// does not say: a `session` that opens or builds again may take ten minutes, and a `do` and a device start
    /// three, so the default never cuts a build that is still going.
    private static func limit(_ secs: Int, _ args: [String]) -> Int {
        if secs > 0 && secs != 60 { return secs }
        if args.first == "session" { return 600 }
        if args.first == "do" || (args.first == "devices" && args.count > 1 && args[1] == "start") { return 180 }
        return 60
    }

    /// The compiled `vein` beside the wrapper that was found, where the wrapper keeps it (`.toolchain/bin/vein`
    /// in a checkout, `bin/vein` in an install), with the folder the wrapper would call `VEIN_HOME`: the compiled
    /// tool refuses to run without it, which the wrapper exports before it execs. Nothing when there is none:
    /// the wrapper is asked instead.
    private func compiledVein() -> (path: String, home: String)? {
        guard !vein.isEmpty else { return nil }
        let dir = (vein as NSString).deletingLastPathComponent
        for path in ["\(dir)/.toolchain/bin/vein", "\(dir)/bin/vein"] where path != vein && FileManager.default.isExecutableFile(atPath: path) {
            let bin = (path as NSString).deletingLastPathComponent
            let home = path.hasSuffix("/.toolchain/bin/vein")
                ? ((bin as NSString).deletingLastPathComponent as NSString).deletingLastPathComponent
                : (bin as NSString).deletingLastPathComponent
            return (path, home)
        }
        return nil
    }

    /// Waits for a program that was run, but not forever: `vein` asks slow things of Xcode and the simulator,
    /// so the wait is the call's own `secs` — and a program still running then is killed and its call fails with
    /// its tag, rather than leaving every later ask queued behind it. An exit is heard from a process source,
    /// with a short poll beside it for an exit that beat the source, and no thread is blocked waiting.
    private static func wait(_ pid: pid_t, tag: String, secs: Int) async throws -> Int {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Int, Error>) in
            Waiter(pid: pid, tag: tag, secs: secs > 0 ? secs : 60, cont: cont).begin()
        }
    }

    func start(tag: String, args: [String], folder: String, unseen: Bool, answers: Answers<DeskEvent>) async throws {
        // To a file and no pipe: it goes on writing when the app has quit.
        let file: String
        let pid: pid_t
        do {
            file = try output("start-\(UUID().uuidString)")
            pid = try spawn(args, in: folder, to: file, unseen: unseen)
        } catch let failure as Failure {
            throw Failure(failure.code, failure.words, theirCode: tag)
        }
        guard let read = FileHandle(forReadingAtPath: file) else { throw Failure(.failed, "What vein says cannot be read.", theirCode: tag) }
        started[tag] = pid
        Task { @MainActor [weak self] in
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
            self?.started.removeValue(forKey: tag)
            answers.send(.ended(tag: tag, code: ended ?? 1))
            answers.end()
            unlink(file)
        }
    }

    /// Stops what `Start` began under `tag`: SIGTERM to the program and its whole group, which is its own, so
    /// what it started building is asked to stop with it. An unknown tag, or one that has ended, is `Done` all
    /// the same.
    func end(tag: String) async throws -> DeskEvent {
        if let pid = started.removeValue(forKey: tag) {
            kill(-pid, SIGTERM)
        }
        return .done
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

    func bar(answers: Answers<DeskEvent>) async throws {
        let item = try self.item ?? MenuBarItem()
        self.item = item
        item.opened = { [weak self] in
            // The window may be closed or put away: what the app is told and answers must reach it all the same.
            guard let self else { return }
            if let old = held { finish(old) }
            held = hold()
            answers.send(.menuOpened)
        }
        item.chose = { answers.send(.chose($0)) }
    }

    func menu(rows: [String]) async throws -> DeskEvent {
        item?.list(rows)
        return .done
    }

    func show() async throws -> DeskEvent {
        MenuBarItem.show()
        return .done
    }

    /// Reads one small JSON file that `vein` wrote in a project's .vein/drive, and nothing else. The size is
    /// asked of the file itself before it is read, and the suffix is checked on the path with symlinks
    /// resolved, so a link out of .vein/drive is not read through.
    func read(tag: String, path: String) async throws -> DeskEvent {
        let file = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
        guard file.pathExtension == "json",
              file.deletingLastPathComponent().path.hasSuffix("/.vein/drive"),
              let values = try? file.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
              values.isRegularFile == true, let size = values.fileSize, size <= 65_536,
              let data = try? Data(contentsOf: file), data.count == size else { return .read(tag: tag, text: "") }
        return .read(tag: tag, text: String(decoding: data, as: UTF8.self))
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
    private func spawn(_ args: [String], in folder: String, to file: String, unseen: Bool = false, program: String = "", veinHome: String = "") throws -> pid_t {
        let program = program.isEmpty ? vein : program
        guard !program.isEmpty, FileManager.default.isExecutableFile(atPath: program) else { throw Failure(.missing, "vein has not been found.") }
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
        let words: [UnsafeMutablePointer<CChar>?] = ([program] + args).map { strdup($0) } + [nil]
        defer { words.forEach { free($0) } }
        // The program takes this app's own environment, and the app is on the main thread meanwhile.
        if unseen { setenv("VEIN_UNSEEN", "1", 1) }
        defer { if unseen { unsetenv("VEIN_UNSEEN") } }
        let oldHome = getenv("VEIN_HOME").map { String(cString: $0) }
        if !veinHome.isEmpty { setenv("VEIN_HOME", veinHome, 1) }
        defer {
            if !veinHome.isEmpty {
                if let oldHome { setenv("VEIN_HOME", oldHome, 1) } else { unsetenv("VEIN_HOME") }
            }
        }
        var pid: pid_t = 0
        let code = posix_spawn(&pid, program, &actions, &attributes, words, environ)
        guard code == 0 else { throw Failure(.failed, "vein did not start: \(String(cString: strerror(code)))") }
        return pid
    }

    /// The number a program ended with, or 128 and the signal that ended it.
    nonisolated static func code(_ status: Int32) -> Int { Int(status & 0x7f == 0 ? status >> 8 : 128 + (status & 0x7f)) }

}

/// Waits for one program, on the main queue: an exit from a process source, a short poll beside it for an exit
/// that beat the source, and `secs` to give it before it is killed and the wait fails. It keeps itself alive
/// through its sources until it has answered once, then lets them go.
private final class Waiter {
    private let pid: pid_t
    private let tag: String
    private let deadline: DispatchTime
    private let cont: CheckedContinuation<Int, any Error>
    private var source: DispatchSourceProcess?
    private var timer: DispatchSourceTimer?
    private var finished = false

    init(pid: pid_t, tag: String, secs: Int, cont: CheckedContinuation<Int, any Error>) {
        self.pid = pid
        self.tag = tag
        deadline = .now() + .seconds(secs)
        self.cont = cont
    }

    func begin() {
        let source = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .main)
        source.setEventHandler { self.reap() }
        self.source = source
        source.resume()
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + .milliseconds(100), repeating: .milliseconds(100))
        timer.setEventHandler { self.tick() }
        self.timer = timer
        timer.resume()
        reap()
    }

    private func reap() {
        guard !finished else { return }
        var status: Int32 = 0
        if waitpid(pid, &status, WNOHANG) == pid { finish(.success(DeskPlugin.code(status))) }
    }

    private func tick() {
        reap()
        guard !finished, DispatchTime.now() >= deadline else { return }
        kill(pid, SIGKILL)
        var status: Int32 = 0
        while waitpid(pid, &status, 0) == -1 && errno == EINTR {}
        finish(.failure(Failure(.failed, "vein did not answer in time.", theirCode: tag)))
    }

    private func finish(_ result: Result<Int, any Error>) {
        guard !finished else { return }
        finished = true
        source?.cancel()
        timer?.cancel()
        source = nil
        timer = nil
        cont.resume(with: result)
    }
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

/// The item in the Mac's menu bar. UIKit has no word for it, so AppKit is asked by name.
@MainActor
private final class MenuBarItem: NSObject {
    var opened: () -> Void = {}
    var chose: (String) -> Void = { _ in }
    /// Kept: an item nothing holds leaves the bar.
    private let status: NSObject
    private let list: NSObject
    private var rows: [String] = []
    private var keyed: NSObjectProtocol?

    override init() {
        let bar = (NSClassFromString("NSStatusBar") as AnyObject?)?.value(forKey: "systemStatusBar") as! NSObject
        // As wide as what it shows.
        let make = Selector(("statusItemWithLength:"))
        typealias Make = @convention(c) (NSObject, Selector, CGFloat) -> Unmanaged<NSObject>
        status = unsafeBitCast(bar.method(for: make), to: Make.self)(bar, make, -1).takeUnretainedValue()
        list = (NSClassFromString("NSMenu") as! NSObject.Type).init()
        super.init()
        let button = status.value(forKey: "button") as? NSObject
        let drawn = (NSClassFromString("NSImage") as AnyObject?)?
            .perform(Selector(("imageWithSystemSymbolName:accessibilityDescription:")), with: "waveform.path.ecg", with: "Vein Desktop")?
            .takeUnretainedValue() as? NSObject
        if let drawn { button?.setValue(drawn, forKey: "image") } else { button?.setValue("Vein", forKey: "title") }
        list.setValue(false, forKey: "autoenablesItems")
        list.setValue(self, forKey: "delegate")
        status.setValue(list, forKey: "menu")
        fill()
        keep()
        // A window made or brought back later is given the same.
        keyed = NotificationCenter.default.addObserver(forName: Notification.Name("NSWindowDidBecomeKeyNotification"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.keep() }
        }
    }

    /// The window's close button puts the app away instead. Closing the one window of an app like this ends it, and the
    /// item in the menu bar with it.
    private func keep() {
        let get = Selector(("standardWindowButton:"))
        typealias Get = @convention(c) (NSObject, Selector, Int) -> Unmanaged<NSObject>?
        typealias Act = @convention(c) (NSObject, Selector, Selector) -> Void
        let act = Selector(("setAction:"))
        for window in Self.app?.value(forKey: "windows") as? [NSObject] ?? [] where window.responds(to: get) {
            // 0 is the close button. The bar's own windows have none.
            guard let button = unsafeBitCast(window.method(for: get), to: Get.self)(window, get, 0)?.takeUnretainedValue() else { continue }
            button.setValue(self, forKey: "target")
            unsafeBitCast(button.method(for: act), to: Act.self)(button, act, #selector(putAway(_:)))
        }
    }

    @objc private func putAway(_ button: NSObject) { Self.app?.perform(Selector(("hide:")), with: nil) }

    func list(_ rows: [String]) {
        self.rows = rows
        fill()
    }

    @objc(menuWillOpen:) private func willOpen(_ menu: NSObject) { opened() }

    private func fill() {
        list.perform(Selector(("removeAllItems")))
        for row in rows {
            let parts = row.split(separator: "\t", maxSplits: 2, omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 3 else { continue }
            let line = add(parts[0], #selector(picked(_:)))
            if !parts[1].isEmpty && line.responds(to: Selector(("setSubtitle:"))) { line.setValue(parts[1], forKey: "subtitle") }
            if parts[2].isEmpty {
                line.setValue(false, forKey: "enabled")
            } else {
                line.setValue(parts[2], forKey: "representedObject")
                line.setValue(1, forKey: "indentationLevel")
            }
        }
        if let line = (NSClassFromString("NSMenuItem") as AnyObject?)?.value(forKey: "separatorItem") {
            list.perform(Selector(("addItem:")), with: line)
        }
        _ = add("Open Vein Desktop", #selector(open(_:)))
        _ = add("Quit Vein Desktop", #selector(quit(_:)))
    }

    private func add(_ title: String, _ action: Selector) -> NSObject {
        let selector = Selector(("addItemWithTitle:action:keyEquivalent:"))
        typealias Add = @convention(c) (NSObject, Selector, NSString, Selector, NSString) -> Unmanaged<NSObject>
        let line = unsafeBitCast(list.method(for: selector), to: Add.self)(list, selector, title as NSString, action, "").takeUnretainedValue()
        line.setValue(self, forKey: "target")
        return line
    }

    @objc private func picked(_ line: NSObject) {
        if let tag = line.value(forKey: "representedObject") as? String { chose(tag) }
    }

    @objc private func open(_ line: NSObject) { Self.show() }

    /// `vein dev` is in a group of its own and goes on.
    @objc private func quit(_ line: NSObject) { Self.app?.perform(Selector(("terminate:")), with: nil) }

    private static var app: NSObject? {
        (NSClassFromString("NSApplication") as AnyObject?)?.value(forKey: "sharedApplication") as? NSObject
    }

    static func show() {
        guard let app else { return }
        app.perform(Selector(("unhide:")), with: nil)
        let activate = Selector(("activateIgnoringOtherApps:"))
        typealias Activate = @convention(c) (NSObject, Selector, Bool) -> Void
        unsafeBitCast(app.method(for: activate), to: Activate.self)(app, activate, true)
        for window in app.value(forKey: "windows") as? [NSObject] ?? [] where window.value(forKey: "isMiniaturized") as? Bool == true {
            window.perform(Selector(("deminiaturize:")), with: nil)
        }
    }
}
