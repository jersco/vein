import UIKit

/// A native module. Subclass it, name it after its package (`health` -> `HealthModule`) and list what it does
/// in `setup`. Everything runs on the main thread.
///
///     final class HapticsModule: Module {
///         override func setup() {
///             on("impact") { call in UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
///         }
///     }
@MainActor class Module: NSObject {
    let name: String
    fileprivate var functions: [String: (Call) throws -> Void] = [:]

    required init(name: String) {
        self.name = name
        super.init()
        setup()
    }
    func setup() {}

    /// Makes the UIKit view `module.kind` that `native.view` asks for.
    func view(_ kind: String) -> NativeView? { nil }

    /// Makes the moving picture that `View.picture` shows for `live:module`.
    func live() -> LivePicture? { nil }

    /// Answers `module.name`. Answer with `call.reply` or `call.fail`, or throw.
    final func on(_ name: String, _ body: @escaping (Call) throws -> Void) { functions[name] = body }

    /// The same for code that waits.
    final func on(_ name: String, waiting body: @escaping (Call) async throws -> Void) {
        functions[name] = { call in
            Task { @MainActor in
                do { try await body(call) } catch { call.fail(error) }
            }
        }
    }

    /// Tells the app about something it did not ask for.
    final func emit(_ event: String, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        BloodNative.shared.deliver(id: 0, module: name, event: event, fill)
    }

    /// Tells the app about something that may come while it is not on screen, or that starts it in the background:
    /// `update` runs without drawing. `fill` writes the job's number where the app's `heard` reads it. `done` runs once,
    /// when the app says `native.done`, or at once if it asks the phone for nothing, or after `within` seconds.
    final func wake(_ event: String, within: Double = 25, _ fill: (inout PacketWriter, Int) -> Void, done: @escaping (Bool) -> Void = { _ in }) {
        BloodNative.shared.wake(module: name, event: event, within: within, fill, done: done)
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

/// Why something could not be done. The codes are the ones `native.Error` promises.
struct Failure: Error {
    enum Code: String { case denied, missing, cancelled, unavailable, failed }
    let code: Code, words: String
    init(_ code: Code, _ words: String) { self.code = code; self.words = words }
}

/// One call from Blood.
@MainActor final class Call {
    let id: UInt64, module: String, args: PacketReader
    /// Runs when the app calls `native.stop`, or closes. Setting it keeps the call open for more replies.
    var onStop: (() -> Void)? {
        didSet { BloodNative.shared.running[id] = onStop == nil ? nil : self }
    }
    fileprivate init(id: UInt64, module: String, args: Data) { self.id = id; self.module = module; self.args = PacketReader(args) }

    func reply(_ event: String, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        BloodNative.shared.deliver(id: id, module: module, event: event, fill)
    }
    func fail(_ code: Failure.Code, _ words: String) {
        BloodNative.shared.deliver(id: id, module: module, event: "failed", failure: Failure(code, words))
    }
    func fail(_ error: Error) {
        let f = error as? Failure ?? Failure(.failed, error.localizedDescription)
        fail(f.code, f.words)
    }
}

/// Modules every app has.
private let coreModules: [String: Module.Type] = ["text": TextModule.self]

/// Finds modules, runs calls and brings the answers back.
@MainActor final class BloodNative {
    static let shared = BloodNative()
    fileprivate var running: [UInt64: Call] = [:]
    private var modules: [String: Module] = [:]
    private var host: UInt64 = 0
    /// Answers that wait for the app to be on screen again. `job` is not 0 for what may not wait.
    private var waiting: [(id: UInt64, packet: Data, job: Int)] = []
    /// What the app has not finished: what each one runs when it has.
    private var jobs: [Int: (Bool) -> Void] = [:]
    private var job = 0

    private init() {
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            // After the view's own observer, which wakes it.
            DispatchQueue.main.async { BloodNative.shared.flush() }
        }
    }

    func module(_ name: String) -> Module? {
        if let made = modules[name] { return made }
        let made = (bloodModules[name] ?? coreModules[name])?.init(name: name)
        modules[name] = made
        return made
    }

    func launched() {
        for name in bloodLaunchModules { _ = module(name) }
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
        for name in bloodEarlyModules { _ = module(name) }
        deliver(id: 0, module: "phone", event: "started")
    }

    fileprivate func wake(module: String, event: String, within: Double, _ fill: (inout PacketWriter, Int) -> Void, done: @escaping (Bool) -> Void) {
        job += 1
        let n = job
        jobs[n] = done
        if host == 0 { host = blood_native_unseen() }
        DispatchQueue.main.asyncAfter(deadline: .now() + within) { [weak self] in self?.finish(n, false) }
        deliver(id: 0, module: module, event: event, job: n) { fill(&$0, n) }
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
        let parts = name.split(separator: ".", maxSplits: 1).map(String.init)
        let call = Call(id: id, module: parts[0], args: args)
        if name == "native.done" { return finish(call.args.int(), call.args.flag()) }
        if name == "native.stop" {
            let stopped = running.removeValue(forKey: UInt64(call.args.int()))
            stopped?.onStop?()
            return
        }
        guard parts.count == 2, let module = module(parts[0]) else {
            return call.fail(.missing, "This app has no module \"\(parts[0])\". Add it to deps in package.blood and build again.")
        }
        guard let function = module.functions[parts[1]] else { return call.fail(.missing, "\(name) does not exist.") }
        do { try function(call) } catch { call.fail(error) }
    }

    func deliver(id: UInt64, module: String, event: String, failure: Failure? = nil, job: Int = 0, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        var w = PacketWriter()
        w.text(module)
        w.text(event)
        w.flag(failure == nil)
        if let failure { w.text(failure.code.rawValue); w.text(failure.words) } else { fill(&w) }
        waiting.append((id, w.bytes, job))
        flush()
    }

    private var flushing = false
    fileprivate func flush() {
        // An answer given inside a call waits for its turn, so events arrive in order.
        if flushing { return }
        flushing = true
        defer { flushing = false }
        while let next = waiting.first {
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
            if !waiting.isEmpty { waiting.removeFirst() }
            if finished != 0 { finish(finished, true) }
        }
    }
}

/// Blood asks for something. It is still in the middle of a frame, so the call runs right after.
@_cdecl("blood_native_call")
public func blood_native_call(_ host: UInt64, _ id: UInt64, _ name: UnsafePointer<UInt8>?, _ nameSize: Int, _ args: UnsafePointer<UInt8>?, _ size: Int) {
    let name = String(decoding: UnsafeBufferPointer(start: name, count: nameSize), as: UTF8.self)
    let args = args.map { Data(bytes: $0, count: size) } ?? Data()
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
