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

    /// Whose plugin this is: the app's, or in Vein Go that of the project on screen.
    fileprivate let native = BloodNative.making ?? BloodNative.shared
    /// Goes in front of every name a plugin keeps something under, where the phone has one place for all of an app's:
    /// the Keychain. "" but for a project in Vein Go, which then does not meet the app's names or another project's.
    final var scope: String { native.scope }

    required init(name: String) {
        self.name = name
        super.init()
        setup()
    }
    func setup() {}
    /// Called once when the app this plugin belongs to goes: in Vein Go, when a project is closed. Let go here of what
    /// is held without a running call, such as the screen kept awake or a connection. Nothing sent after it arrives.
    func end() {}

    /// What app.json says under the keys that this plugin's plugin.json lists in "config".
    final var config: [String: Any] { native.config }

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
        native.deliver(id: 0, plugin: type(of: event).plugin, event: event.name, failure: event.failure) { event.write(into: &$0) }
    }
    /// The same for what may come while the app is not on screen, or that starts it in the background: it updates without
    /// drawing. `event` gets the job's number, which it carries so that the app can say `native.done`. `done` runs then,
    /// or after `within` seconds with false.
    final func wake(within: Double = 25, done: @escaping (Bool) -> Void = { _ in }, _ event: (Int) -> some PluginEvent) {
        native.wake(within: within, done: done) { event($0) }
    }

    final func emit(_ event: String, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        native.deliver(id: 0, plugin: name, event: event, fill)
    }

    /// Tells the app about something that may come while it is not on screen, or that starts it in the background:
    /// `update` runs without drawing. `fill` writes the job's number where the app's `heard` reads it. `done` runs once,
    /// when the app says `native.done`, or at once if it asks the phone for nothing, or after `within` seconds.
    final func wake(_ event: String, within: Double = 25, _ fill: (inout PacketWriter, Int) -> Void, done: @escaping (Bool) -> Void = { _ in }) {
        native.wake(plugin: name, event: event, within: within, fill, done: done)
    }

    /// Answers go on reaching the app while it is not on screen, until `finish` with the number this gives.
    final func hold() -> Int { native.hold() }
    final func finish(_ job: Int) { native.finish(job, true) }

    /// Whether this is the plugin of a seat of `vein dev`: what is one for the whole app, such as staying awake, is the window's.
    final var isSeat: Bool { native.apart }

    /// For a call that shows something outside the app or changes what the person has at hand, where `screen` is not asked:
    /// a seat of `vein dev` (docs/agents.md) is refused, for it would be done to the person beside it.
    final func needsWindow() throws {
        if isSeat { throw Failure(.unavailable, "This is a seat, which has no window of its own: only the app's window can do that.") }
    }

    /// The screen on top, to present system sheets from. A seat has none: its sheet would lie over the person's window.
    final var screen: UIViewController? {
        if native.apart { return nil }
        #if BLOOD_SHARE
        var top: UIViewController? = BloodShareScreen.current
        #else
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController ?? scenes.first?.windows.first?.rootViewController
        #endif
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
    /// Runs once when the call is over, however it ends: by `end`, stopped by the app, or never begun. For giving up
    /// what was taken for it.
    func whenOver(_ run: @escaping () -> Void) { call.whenOver(run) }
    /// No more answers will come.
    func end() { call.over() }
}

/// One call from Blood.
@MainActor final class Call {
    let id: UInt64, plugin: String, args: PacketReader
    /// Runs when the app calls `native.stop`, or closes. Setting it keeps the call open for more replies.
    var onStop: (() -> Void)? {
        didSet { native.running[id] = onStop == nil ? nil : self }
    }
    private var stopped = false, cleanup: (() -> Void)?, isOver = false, last: [() -> Void] = []
    /// A call that goes on is open from the start, so that a stop which comes before the plugin has begun is not lost.
    fileprivate func stays() {
        onStop = { [unowned self] in
            stopped = true
            cleanup?()
            cleanup = nil
            done()
        }
    }
    /// Ended by itself: what would have stopped it is let go, or it may keep the call and all it holds alive.
    fileprivate func over() { cleanup = nil; onStop = nil; done() }
    fileprivate func whenOver(_ run: @escaping () -> Void) { if isOver { run() } else { last.append(run) } }
    private func done() {
        isOver = true
        let all = last
        last = []
        for run in all { run() }
    }
    fileprivate func whenStopped(_ run: @escaping () -> Void) { if stopped { run() } else { cleanup = run } }
    /// Runs code that waits. What it throws is the answer.
    func run(_ body: @escaping @MainActor () async throws -> Void) {
        Task { @MainActor in
            do {
                try await body()
                if onStop == nil { native.open[id] = nil }
            } catch {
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
    fileprivate unowned let native: BloodNative
    fileprivate init(_ native: BloodNative, id: UInt64, plugin: String, args: Data) { self.native = native; self.id = id; self.plugin = plugin; self.args = PacketReader(args) }

    func reply(_ event: String, newest: Bool = false, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        native.deliver(id: id, plugin: plugin, event: event, newest: newest, fill)
    }
    func fail(_ code: Failure.Code, _ words: String) {
        native.deliver(id: id, plugin: plugin, event: "failed", failure: Failure(code, words))
    }
    func fail(_ error: Error) {
        native.deliver(id: id, plugin: plugin, event: "failed", failure: error as? Failure ?? Failure(.failed, bloodFull(error) ? bloodNoRoom : error.localizedDescription))
    }
}

/// Plugins every app has.
private let corePlugins: [String: Plugin.Type] = ["text": TextPlugin.self]

/// Finds plugins, runs calls and brings the answers back.
@MainActor final class BloodNative {
    /// The side on screen.
    static var shared = BloodNative()
    fileprivate static var making: BloodNative?
    /// Those of the seats of a `vein dev` build (BloodSeats.inc), by their handles. The screen's own views, its menu bar
    /// and what only an app in front is told are not a seat's.
    fileprivate static var seats: [UInt64: BloodNative] = [:]
    /// The side of the app that `host` is.
    static func of(_ host: UInt64) -> BloodNative { seats[host] ?? shared }
    static func isSeat(_ host: UInt64) -> Bool { seats[host] != nil }
    fileprivate var apart = false
    /// A seat's calls that nothing has come back for yet, and since when: its clock keeps to real time for them.
    fileprivate var open: [UInt64: CFTimeInterval] = [:]
    /// How many things from outside the app that `host` is waits for. A call that says nothing for ten seconds may never.
    static func waits(_ host: UInt64) -> Int {
        Pictures.loading(host) + of(host).open.values.filter { CACurrentMediaTime() - $0 < 10 }.count
    }

    /// A seat's handle was `was`, or 0, and is `host` now. 0: the seat goes.
    fileprivate static func seat(was: UInt64, host: UInt64) {
        let one = seats.removeValue(forKey: was) ?? BloodNative()
        one.apart = true
        for call in Array(one.running.values) { call.onStop?() }
        one.running = [:]
        one.open = [:]
        one.waiting = []
        Pictures.stop(of: was)
        one.host = host
        if host != 0 { seats[host] = one; return one.deliver(id: 0, plugin: "@app", event: "started") }
        for plugin in one.plugins.values { plugin.end() }
        one.clock?.cancel()
    }
    #if BLOOD_GUEST
    /// Vein Go's own side while a project is on screen: it goes on hearing its answers, and draws nothing.
    fileprivate static var parked: BloodNative?
    /// A project that was closed: what it left behind is not run or told.
    private var closed = false

    /// The project gets plugins of its own.
    static func openGuest(scope: String, config: [String: Any]) {
        parked = shared
        shared = BloodNative()
        shared.scope = scope
        shared.config = config
    }
    /// Ends what the project had running and puts Go's side back.
    static func closeGuest() {
        guard let home = parked else { return }
        let guest = shared
        guest.closed = true
        for call in Array(guest.running.values) { call.onStop?() }
        guest.running = [:]
        for plugin in guest.plugins.values { plugin.end() }
        guest.plugins = [:]
        guest.clock?.cancel()
        Pictures.stop()
        NativeViews.shared.place(PacketReader(Data()))
        shared = home
        parked = nil
        home.flush()
    }
    #endif
    fileprivate var running: [UInt64: Call] = [:]
    /// What the names a plugin keeps things under begin with: "" for the app, a project's own in Vein Go.
    fileprivate var scope = ""
    /// The app's own, written into the build from app.json; a project's own app.json in Vein Go.
    fileprivate lazy var config = Bundle.main.object(forInfoDictionaryKey: "BloodConfig") as? [String: Any] ?? [:]
    private var plugins: [String: Plugin] = [:]
    private var host: UInt64 = 0
    /// Answers that wait for the app to be on screen again. `job` is not 0 for what may not wait.
    private var waiting: [(id: UInt64, packet: Data, job: Int, newest: String?)] = []
    /// What the app has not finished: what each one runs when it has.
    private var jobs: [Int: (Bool) -> Void] = [:]
    private var job = 0
    /// The one wake the app asked for: a new one takes its place.
    private var clock: DispatchWorkItem?

    private init() { Self.watch() }

    /// Once in a process: Vein Go makes one of these for every project.
    private static var watching = false
    private static func watch() {
        if watching { return }
        watching = true
        // A clock set by hand or a new time zone: what counts on screen is written again.
        #if BLOOD_SHARE
        let changed = [Notification.Name.NSSystemClockDidChange]
        #else
        let changed = [Notification.Name.NSSystemClockDidChange, UIApplication.significantTimeChangeNotification]
        #endif
        for name in changed {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in DispatchQueue.main.async { BloodNative.shared.woke() } }
        }
        // A link that opens the running app. A plugin may listen for the same notification.
        NotificationCenter.default.addObserver(forName: Notification.Name("BloodOpenURL"), object: nil, queue: .main) { note in
            guard let link = (note.object as? URL)?.absoluteString else { return }
            MainActor.assumeIsolated {
                #if BLOOD_GUEST
                // A computer's link carries its key. It is Go's, whatever is on screen.
                if link.hasPrefix("veingo:") { return (BloodNative.parked ?? BloodNative.shared).opened(link) }
                #endif
                BloodNative.shared.opened(link)
            }
        }
        NotificationCenter.default.addObserver(forName: Notification.Name("BloodBack"), object: nil, queue: .main) { _ in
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
        #if BLOOD_GUEST
        // Go's own way to the computer is not a project's to use.
        if name == "gohost", BloodNative.parked != nil, self !== BloodNative.parked { return nil }
        #endif
        BloodNative.making = self
        defer { BloodNative.making = nil }
        let made = (bloodPlugins[name] ?? corePlugins[name])?.init(name: name)
        plugins[name] = made
        if let made { bloodBind(made) }
        return made
    }

    func launched() {
        for name in bloodLaunchPlugins { _ = plugin(name) }
        #if BLOOD_GUEST
        // What the system goes on doing for a project that Go was killed with.
        for name in bloodLingeringPlugins { plugin(name)?.end() }
        #endif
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
        #if BLOOD_GUEST
        if closed { return }
        #endif
        guard host == self.host else { return }
        if apart, name == "view.place" || name == "@menu.set" { return }
        if name == "picture.load" { return Pictures.load(host: host, args: PacketReader(args)) }
        if name == "view.place" { return NativeViews.shared.place(PacketReader(args)) }
        if name == "@clock.wake" { return remind(after: PacketReader(args).num()) }
        if name == "@menu.set" { return menu(PacketReader(args)) }
        let parts = name.split(separator: ".", maxSplits: 1).map(String.init)
        let call = Call(self, id: id, plugin: parts[0], args: args)
        if name == "native.done" { return finish(call.args.int(), call.args.flag()) }
        if name == "native.refuse" {
            let who = call.args.text(), words = call.args.text()
            // A mistake in the app, said to whoever builds it.
            if call.args.flag() { NSLog("Blood: %@", words) }
            return deliver(id: id, plugin: who, event: "failed", failure: Failure(.failed, words))
        }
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
        if apart { open[id] = CACurrentMediaTime() }
        do { try function(call) } catch { call.fail(error) }
    }

    func deliver(id: UInt64, plugin: String, event: String, failure: Failure? = nil, job: Int = 0, newest: Bool = false, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        open[id] = nil
        var w = PacketWriter()
        w.text(plugin)
        w.text(event)
        w.flag(failure == nil)
        if let failure { failure.write(into: &w) } else { fill(&w) }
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
        #if BLOOD_GUEST
        if closed { waiting = []; return }
        if self === BloodNative.parked {
            flushing = true
            defer { flushing = false }
            while let next = waiting.first {
                let took = next.packet.withUnsafeBytes { bytes -> Bool in
                    blood_guest_home_deliver(host, next.id, bytes.bindMemory(to: UInt8.self).baseAddress!, next.packet.count)
                }
                if !took { return }
                waiting.removeFirst()
            }
            return
        }
        #endif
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
    // What the player does to one of the system's own views.
    if name == "@drive.field" {
        DispatchQueue.main.async {
            if !BloodNative.isSeat(host) { return NativeViews.shared.drive(PacketReader(args)) }
            // Whether the screen turns the player asks the screen.
            var r = PacketReader(args)
            _ = r.int()
            if r.text() == "turn" { return }
            // The views there are the window's. The same page has the same keys, so the person's own field would be typed into.
            let why = "no|A seat has none of the system's own views, such as a field of several lines, a map or a web page. Only the window has them."
            NotificationCenter.default.post(name: Notification.Name("BloodDrive"), object: nil, userInfo: ["id": NSNumber(value: id), "name": "@drive", "args": Data(why.utf8)])
        }
        return
    }
    // `vein do`'s answers, which only the app of a `vein dev` build gives: BloodReload.m takes them.
    if name.hasPrefix("@drive") {
        DispatchQueue.main.async { NotificationCenter.default.post(name: Notification.Name("BloodDrive"), object: nil, userInfo: ["id": NSNumber(value: id), "name": name, "args": args]) }
        return
    }
    #if BLOOD_GUEST
    // Which side asked is known now, while its code is still running.
    let home = blood_guest_home_running()
    MainActor.assumeIsolated {
        let side = home ? (BloodNative.parked ?? BloodNative.shared) : BloodNative.shared
        DispatchQueue.main.async { side.run(host: host, id: id, name: name, args: args) }
    }
    #else
    DispatchQueue.main.async { BloodNative.of(host).run(host: host, id: id, name: name, args: args) }
    #endif
}

/// The first view took over an app that was opened without one.
@_cdecl("blood_asset_url")
public func bloodAssetURL(_ name: NSString) -> Unmanaged<NSURL> {
    Unmanaged.passRetained(MainActor.assumeIsolated { BloodFiles.url("asset:\(name)") as NSURL }).autorelease()
}

/// The file `name` of assets/ is from now on read at `path`.
@_cdecl("blood_asset_fresh")
public func bloodAssetFresh(_ name: NSString, _ path: NSString) {
    #if DEBUG && targetEnvironment(macCatalyst)
    MainActor.assumeIsolated { BloodFiles.fresh[name as String] = URL(fileURLWithPath: path as String) }
    #endif
}

@_cdecl("blood_native_adopt")
public func blood_native_adopt(_ host: UInt64) {
    DispatchQueue.main.async { BloodNative.shared.adopt(host: host) }
}

@_cdecl("blood_native_launched")
public func blood_native_launched() {
    MainActor.assumeIsolated { BloodNative.shared.launched() }
}

/// A seat opened, started over or goes: see BloodSeats.inc.
@_cdecl("blood_native_seat")
public func blood_native_seat(_ was: UInt64, _ host: UInt64) {
    DispatchQueue.main.async { BloodNative.seat(was: was, host: host) }
}
/// How many pictures the app that `host` is still waits for.
@_cdecl("blood_native_loading")
public func blood_native_loading(_ host: UInt64) -> Int32 { MainActor.assumeIsolated { Int32(Pictures.loading(host)) } }
/// The same with what it asked a server or the system for.
@_cdecl("blood_native_waits")
public func blood_native_waits(_ host: UInt64) -> Int32 { MainActor.assumeIsolated { Int32(BloodNative.waits(host)) } }

/// A view opened, or started over after a reload.
@_cdecl("blood_native_start")
public func blood_native_start(_ host: UInt64) {
    DispatchQueue.main.async { BloodNative.shared.start(host: host) }
}

#if BLOOD_GUEST
/// Vein Go: shows a project's library with plugins and files of its own, in its folder. Returns what went wrong, or "".
@MainActor func bloodGuestShow(library: URL, folder: URL, chose: @escaping (String) -> Void) -> String {
    bloodGuestClose()
    BloodFiles.guest = folder
    let written = try? Data(contentsOf: folder.appending(path: "app/app.json"))
    let config = written.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
    BloodNative.openGuest(scope: "project.\(folder.lastPathComponent)/", config: config ?? [:])
    try? FileManager.default.createDirectory(at: folder.appending(path: "data"), withIntermediateDirectories: true)
    let problem = blood_guest_show(library.path, folder.appending(path: "state").path) { chose($0) }
    if !problem.isEmpty { bloodGuestClose() }
    return problem
}

/// For the drop handling in `ui`, which writes files of its own.
@_cdecl("blood_guest_temporary")
public func bloodGuestTemporary() -> Unmanaged<NSURL> {
    Unmanaged.passRetained(MainActor.assumeIsolated { BloodFiles.url("tmp:") as NSURL }).autorelease()
}

@MainActor func bloodGuestNote(_ words: String) { blood_guest_note(words) }
@MainActor func bloodGuestAside(_ words: String) { blood_guest_tell(words) }
@MainActor func bloodGuestMenu() { blood_guest_menu() }

@MainActor func bloodGuestClose() {
    guard BloodFiles.guest != nil else { return }
    blood_guest_close()
    BloodNative.closeGuest()
    BloodFiles.guest = nil
}
#endif
