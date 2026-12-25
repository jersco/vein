import UIKit

/// A plugin's native code. Subclass it, name it after its package (`torch` -> `TorchPlugin`) and conform to the
/// `TorchCalls` that `vein` writes from the plugin's `enum Call`: one function for each call. Everything runs on the
/// main thread.
///
///     final class TorchPlugin: Plugin, TorchCalls {
///         func set(on: Bool, level: Double) async throws -> TorchEvent {
///             guard let device else { throw Failure(.unavailable, "This phone has no torch.") }
///             ...
///             return .changed(on: on)
///         }
///     }
@MainActor class Plugin: NSObject {
    let name: String
    fileprivate var functions: [String: (Call) throws -> Void] = [:]
    private var viewMakers: [String: () -> (NativeView, (PacketReader) -> Void)] = [:]

    required init(name: String) {
        self.name = name
        super.init()
        setup()
    }
    func setup() {}

    /// What app.json says under the keys that this plugin's plugin.json lists in "config".
    final var config: [String: Any] { Bundle.main.object(forInfoDictionaryKey: "BloodConfig") as? [String: Any] ?? [:] }

    /// Makes the UIKit view `plugin.kind` that `native.view` asks for.
    func view(_ kind: String) -> NativeView? { nil }
    /// The same for a view a plugin declares, which `vein` connects: the view, and what reads its arguments.
    final func views(_ kind: String, _ make: @escaping () -> (NativeView, (PacketReader) -> Void)) { viewMakers[kind] = make }
    final func make(_ kind: String) -> (NativeView, (PacketReader) -> Void)? {
        if let made = viewMakers[kind] { return made() }
        guard let view = view(kind) else { return nil }
        return (view, { view.update($0) })
    }

    /// Makes the moving picture that `View.picture` shows for `live:plugin`.
    func live() -> LivePicture? { nil }

    /// A still picture for the source `plugin:plugin:key`, at least `size` pixels, as the bytes of a JPEG or a PNG.
    /// Nil shows nothing.
    func picture(_ key: String, covering size: CGSize) async -> Data? { nil }

    /// Connects a call the plugin declares. `vein` writes these.
    final func on(_ name: String, _ body: @escaping (Call) throws -> Void) { functions[name] = body }

    /// Tells the app about something it did not ask for.
    final func emit(_ event: some PluginEvent) {
        BloodNative.shared.deliver(id: 0, plugin: type(of: event).plugin, event: event.name, failure: event.failure) { event.write(into: &$0) }
    }
    /// The same for what may come while the app is not on screen, or that starts it in the background: it updates without
    /// drawing. `event` gets the job's number, which it carries so that the app can say `native.done`. `done` runs then,
    /// or after `within` seconds with false.
    final func wake(within: Double = 25, done: @escaping (Bool) -> Void = { _ in }, _ event: (Int) -> some PluginEvent) {
        BloodNative.shared.wake(within: within, done: done) { event($0) }
    }

    final func emit(_ event: String, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        BloodNative.shared.deliver(id: 0, plugin: name, event: event, fill)
    }

    /// Tells the app about something that may come while it is not on screen, or that starts it in the background:
    /// `update` runs without drawing. `fill` writes the job's number where the app's `heard` reads it. `done` runs once,
    /// when the app says `native.done`, or at once if it asks the phone for nothing, or after `within` seconds.
    final func wake(_ event: String, within: Double = 25, _ fill: (inout PacketWriter, Int) -> Void, done: @escaping (Bool) -> Void = { _ in }) {
        BloodNative.shared.wake(plugin: name, event: event, within: within, fill, done: done)
    }

    /// Answers go on reaching the app while it is not on screen, until `finish` with the number this gives.
    final func hold() -> Int { BloodNative.shared.hold() }
    final func finish(_ job: Int) { BloodNative.shared.finish(job, true) }

    /// The screen on top, to present system sheets from.
    final var screen: UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController ?? scenes.first?.windows.first?.rootViewController
        while let next = top?.presentedViewController, !next.isBeingDismissed { top = next }
        return top
    }
}

/// One thing a plugin can tell the app. `vein` writes the types from the plugin's `enum Event`.
protocol PluginEvent {
    static var plugin: String { get }
    var name: String { get }
    var failure: Failure? { get }
    /// Only the newest counts: one still waiting for the app is replaced by the next of the same call.
    var newest: Bool { get }
    func write(into w: inout PacketWriter)
}

extension PluginEvent { var newest: Bool { false } }

/// The answers of a call that goes on, until `native.stop` or `end`.
@MainActor final class Answers<Event: PluginEvent> {
    private let call: Call
    init(_ call: Call) {
        self.call = call
        call.stays()
    }
    /// The number the app knows this call by: what `native.send` returned.
    var id: Int { Int(call.id) }
    func send(_ event: Event) { call.reply(event) }
    func fail(_ error: Error) { call.fail(error) }
    /// Runs once, when the app calls `native.stop` or closes. At once, when it has already.
    func onStop(_ run: @escaping () -> Void) { call.whenStopped(run) }
    /// No more answers will come.
    func end() { call.over() }
}

/// Why something could not be done. The codes are the ones `native.Error` promises.
struct Failure: Error {
    enum Code: String { case denied, missing, cancelled, unavailable, failed }
    let code: Code, words: String
    init(_ code: Code, _ words: String) { self.code = code; self.words = words }
    init(_ r: PacketReader) { code = Code(rawValue: r.text()) ?? .failed; words = r.text() }
    func write(into w: inout PacketWriter) { w.text(code.rawValue); w.text(words) }
}

/// One call from Blood.
@MainActor final class Call {
    let id: UInt64, plugin: String, args: PacketReader
    /// Runs when the app calls `native.stop`, or closes. Setting it keeps the call open for more replies.
    var onStop: (() -> Void)? {
        didSet { BloodNative.shared.running[id] = onStop == nil ? nil : self }
    }
    private var stopped = false, cleanup: (() -> Void)?
    /// A call that goes on is open from the start, so that a stop which comes before the plugin has begun is not lost.
    fileprivate func stays() {
        onStop = { [unowned self] in
            stopped = true
            cleanup?()
            cleanup = nil
        }
    }
    /// Ended by itself: what would have stopped it is let go, or it may keep the call and all it holds alive.
    fileprivate func over() { cleanup = nil; onStop = nil }
    fileprivate func whenStopped(_ run: @escaping () -> Void) { if stopped { run() } else { cleanup = run } }
    /// Runs code that waits. What it throws is the answer.
    func run(_ body: @escaping @MainActor () async throws -> Void) {
        Task { @MainActor in
            do { try await body() } catch {
                // A call that stays open is over when it could not be begun.
                let stop = onStop
                onStop = nil
                stop?()
                fail(error)
            }
        }
    }
    func reply(_ event: some PluginEvent) {
        if let failure = event.failure { return fail(failure) }
        reply(event.name, newest: event.newest) { event.write(into: &$0) }
    }
    fileprivate init(id: UInt64, plugin: String, args: Data) { self.id = id; self.plugin = plugin; self.args = PacketReader(args) }

    func reply(_ event: String, newest: Bool = false, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        BloodNative.shared.deliver(id: id, plugin: plugin, event: event, newest: newest, fill)
    }
    func fail(_ code: Failure.Code, _ words: String) {
        BloodNative.shared.deliver(id: id, plugin: plugin, event: "failed", failure: Failure(code, words))
    }
    func fail(_ error: Error) {
        let f = error as? Failure ?? Failure(.failed, error.localizedDescription)
        fail(f.code, f.words)
    }
}

/// Plugins every app has.
private let corePlugins: [String: Plugin.Type] = ["text": TextPlugin.self]

/// Finds plugins, runs calls and brings the answers back.
@MainActor final class BloodNative {
    static let shared = BloodNative()
    fileprivate var running: [UInt64: Call] = [:]
    private var plugins: [String: Plugin] = [:]
    private var host: UInt64 = 0
    /// Answers that wait for the app to be on screen again. `job` is not 0 for what may not wait.
    private var waiting: [(id: UInt64, packet: Data, job: Int, newest: String?)] = []
    /// What the app has not finished: what each one runs when it has.
    private var jobs: [Int: (Bool) -> Void] = [:]
    private var job = 0
    /// The one wake the app asked for: a new one takes its place.
    private var clock: DispatchWorkItem?

    private init() {
        // A clock set by hand or a new time zone: what counts on screen is written again.
        for name in [Notification.Name.NSSystemClockDidChange, UIApplication.significantTimeChangeNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in DispatchQueue.main.async { BloodNative.shared.woke() } }
        }
        // A link that opens the running app. A plugin may listen for the same notification.
        NotificationCenter.default.addObserver(forName: Notification.Name("BloodOpenURL"), object: nil, queue: .main) { note in
            guard let link = (note.object as? URL)?.absoluteString else { return }
            MainActor.assumeIsolated { BloodNative.shared.opened(link) }
        }
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            // After the view's own observer, which wakes it.
            DispatchQueue.main.async { BloodNative.shared.flush() }
        }
    }

    private func woke() {
        if host != 0 { deliver(id: 0, plugin: "@clock", event: "woke") }
    }

    /// On the wall clock, which goes on while the phone sleeps.
    private func remind(after seconds: Double) {
        clock?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.woke() }
        clock = item
        DispatchQueue.main.asyncAfter(wallDeadline: .now() + seconds, execute: item)
    }

    func plugin(_ name: String) -> Plugin? {
        if let made = plugins[name] { return made }
        let made = (bloodPlugins[name] ?? corePlugins[name])?.init(name: name)
        plugins[name] = made
        if let made { bloodBind(made) }
        return made
    }

    func launched() {
        for name in bloodLaunchPlugins { _ = plugin(name) }
    }

    private func opened(_ link: String) {
        deliver(id: 0, plugin: "@app", event: "opened") { $0.text(link) }
    }

    fileprivate func start(host: UInt64) {
        let old = running.values
        running = [:]
        for call in old { call.onStop?() }
        // What came before the first screen, such as a tap on a notification, is still to be told.
        if self.host != 0 { waiting = [] }
        adopt(host: host)
    }

    /// The first screen of an app that was opened without one, or any new start.
    fileprivate func adopt(host: UInt64) {
        Pictures.stop()
        NativeViews.shared.place(PacketReader(Data()))
        self.host = host
        for name in bloodEarlyPlugins { _ = plugin(name) }
        deliver(id: 0, plugin: "@app", event: "started")
        // The link that started the app, which the launch leaves behind once the scene is connected.
        DispatchQueue.main.async { [self] in
            guard let link = BloodLaunchURL?.absoluteString else { return }
            BloodLaunchURL = nil
            opened(link)
        }
        // A Mac and an iPad have a menu bar, which the app fills with its commands.
        #if targetEnvironment(macCatalyst)
        deliver(id: 0, plugin: "@menu", event: "ready")
        #else
        if UIDevice.current.userInterfaceIdiom == .pad { deliver(id: 0, plugin: "@menu", event: "ready") }
        #endif
        // Said to plugins that observe "BloodStarted", such as one that was told of a stop.
        NotificationCenter.default.post(name: Notification.Name("BloodStarted"), object: nil)
    }

    /// The lines `View.menu_entry` wrote down.
    private func menu(_ packet: PacketReader) {
        var lines: [[Any]] = []
        while true {
            let id = packet.int()
            if id == 0 { break }
            let disabled = packet.flag()
            lines.append([id, disabled, packet.text(), packet.text(), packet.text()])
        }
        blood_menu_set(lines)
    }

    fileprivate func wake(plugin: String, event: String, within: Double, _ fill: (inout PacketWriter, Int) -> Void, done: @escaping (Bool) -> Void) {
        let n = begin(within: within, done: done)
        deliver(id: 0, plugin: plugin, event: event, job: n) { fill(&$0, n) }
    }
    fileprivate func wake(within: Double, done: @escaping (Bool) -> Void, _ make: (Int) -> any PluginEvent) {
        let n = begin(within: within, done: done)
        let event = make(n)
        deliver(id: 0, plugin: type(of: event).plugin, event: event.name, failure: event.failure, job: n) { event.write(into: &$0) }
    }
    /// A job the app has to finish, within so many seconds.
    private func begin(within: Double, done: @escaping (Bool) -> Void) -> Int {
        job += 1
        let n = job
        jobs[n] = done
        if host == 0 { host = blood_native_unseen() }
        DispatchQueue.main.asyncAfter(deadline: .now() + within) { [weak self] in self?.finish(n, false) }
        return n
    }

    fileprivate func hold() -> Int {
        job += 1
        jobs[job] = { _ in }
        return job
    }

    fileprivate func finish(_ job: Int, _ ok: Bool) {
        jobs.removeValue(forKey: job)?(ok)
    }

    fileprivate func run(host: UInt64, id: UInt64, name: String, args: Data) {
        guard host == self.host else { return }
        if name == "picture.load" { return Pictures.load(host: host, args: PacketReader(args)) }
        if name == "view.place" { return NativeViews.shared.place(PacketReader(args)) }
        if name == "@clock.wake" { return remind(after: PacketReader(args).num()) }
        if name == "@menu.set" { return menu(PacketReader(args)) }
        let parts = name.split(separator: ".", maxSplits: 1).map(String.init)
        let call = Call(id: id, plugin: parts[0], args: args)
        if name == "native.done" { return finish(call.args.int(), call.args.flag()) }
        if name == "native.stop" {
            let stopped = running.removeValue(forKey: UInt64(call.args.int()))
            stopped?.onStop?()
            return
        }
        if parts.count == 2, parts[1] == "here", plugin(parts[0]) == nil, let none = bloodAbsent(parts[0]) { return call.reply(none) }
        guard parts.count == 2, let plugin = plugin(parts[0]) else {
            return call.fail(.missing, "This app has no plugin \"\(parts[0])\". Add it to deps in package.blood and build again.")
        }
        guard let function = plugin.functions[parts[1]] else { return call.fail(.missing, "\(name) does not exist.") }
        do { try function(call) } catch { call.fail(error) }
    }

    func deliver(id: UInt64, plugin: String, event: String, failure: Failure? = nil, job: Int = 0, newest: Bool = false, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        var w = PacketWriter()
        w.text(plugin)
        w.text(event)
        w.flag(failure == nil)
        if let failure { w.text(failure.code.rawValue); w.text(failure.words) } else { fill(&w) }
        // While answers are being given, the list is being read: nothing in it is changed.
        let only = newest && job == 0 ? "\(plugin).\(event)" : nil
        if let only, !flushing, let old = waiting.lastIndex(where: { $0.id == id && $0.newest == only }) { waiting[old].packet = w.bytes }
        else { waiting.append((id, w.bytes, job, only)) }
        flush()
    }

    private var flushing = false
    fileprivate func flush() {
        // An answer given inside a call waits for its turn, so events arrive in order.
        if flushing { return }
        flushing = true
        // What was given is taken off in one go at the end: one at a time from the front moves all the rest each time.
        var given = 0
        defer { waiting.removeFirst(min(given, waiting.count)); flushing = false }
        while given < waiting.count {
            let next = waiting[given]
            var finished = 0
            let took = next.packet.withUnsafeBytes { bytes -> Bool in
                let start = bytes.bindMemory(to: UInt8.self).baseAddress!
                // An app on screen goes on running: nothing has to wait for it.
                if blood_native_deliver(host, next.id, start, next.packet.count) { finished = next.job; return true }
                // Not on screen. While the app has something to finish, it hears its answers all the same.
                guard !jobs.isEmpty else { return false }
                let woke = blood_native_wake(host, next.id, start, next.packet.count)
                if woke == 1 { finished = next.job }
                return woke != 0
            }
            if !took { return }
            given += 1
            if finished != 0 { finish(finished, true) }
        }
    }
}

/// Blood asks for something. It is still in the middle of a frame, so the call runs right after.
@_cdecl("blood_native_call")
public func blood_native_call(_ host: UInt64, _ id: UInt64, _ name: UnsafePointer<UInt8>?, _ nameSize: Int, _ args: UnsafePointer<UInt8>?, _ size: Int) {
    let name = String(decoding: UnsafeBufferPointer(start: name, count: nameSize), as: UTF8.self)
    let args = args.map { Data(bytes: $0, count: size) } ?? Data()
    // `vein do`'s answers, which only the app of a `vein dev` build gives: BloodReload.m takes them.
    if name.hasPrefix("@drive") {
        DispatchQueue.main.async { NotificationCenter.default.post(name: Notification.Name("BloodDrive"), object: nil, userInfo: ["id": NSNumber(value: id), "name": name, "args": args]) }
        return
    }
    DispatchQueue.main.async { BloodNative.shared.run(host: host, id: id, name: name, args: args) }
}

/// The first view took over an app that was opened without one.
@_cdecl("blood_native_adopt")
public func blood_native_adopt(_ host: UInt64) {
    DispatchQueue.main.async { BloodNative.shared.adopt(host: host) }
}

@_cdecl("blood_native_launched")
public func blood_native_launched() {
    MainActor.assumeIsolated { BloodNative.shared.launched() }
}

/// A view opened, or started over after a reload.
@_cdecl("blood_native_start")
public func blood_native_start(_ host: UInt64) {
    DispatchQueue.main.async { BloodNative.shared.start(host: host) }
}
