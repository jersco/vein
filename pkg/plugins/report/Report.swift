import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// The queue behind `report`. `report.blood` says what it promises; `ReportQueue.kt` and `report.js` keep the same rules.
///
/// One batch is out at a time. It stays in the file until the app says it was sent; unanswered, it goes out again after
/// a pause that doubles, from half a minute to an hour.
///
/// The file is a log, one record a line: an entry is written after the ones before it, and so is the news that some are
/// gone. It is written anew only once more than half of it is out of date, so a full queue costs no more per entry than
/// an empty one.
///
/// The person's no is a file of its own, so that a queue that is broken or cannot be read never loses it.
final class ReportPlugin: Plugin, ReportCalls {
    private struct Entry: Codable {
        var number: Int, kind: String, name: String
        var fields: [[String]]
        var at: Int, count: Int
        var version: String, system: String
        /// About what it takes in the file, in characters.
        var size: Int {
            fields.reduce(100 + name.unicodeScalars.count + version.unicodeScalars.count + system.unicodeScalars.count) {
                $0 + 8 + $1.reduce(0) { $0 + $1.unicodeScalars.count }
            }
        }
    }

    /// One line of the log: an entry as it is now, or the numbers that are gone.
    private struct Record: Codable { var put: Entry?, drop: [Int]? }

    /// On a Mac every app shares the folder, hence the app's name in the files'.
    private func file(_ kind: String) -> URL {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: "blood-report-\(Bundle.main.bundleIdentifier ?? "app").\(kind)")
    }
    private var keeps: Bool { !FileManager.default.fileExists(atPath: file("no").path) }
    /// What waits, once the file could be read.
    private var entries: [Entry] = []
    private var loaded = false
    /// The numbers of the batch that is out.
    private var out: Set<Int> = []
    private var pause = 30.0
    private var timer: DispatchWorkItem?
    private var writing: DispatchWorkItem?
    /// The log's records that are still to be written.
    private var pending = Data()
    private var appending = false
    /// The entries whose count went up and is still to be written.
    private var counted: Set<Int> = []
    /// The log's length, the bytes of it that still count and which those are, and the characters the entries take.
    private var long = 0, live = 0, total = 0
    private var stored: [Int: Int] = [:]
    /// The file has to be written anew: it is in the old form, or ends in half a record.
    private var stale = false
    /// When each entry last happened, for counting a flood up in place, on a clock that nobody sets.
    private var seen: [Int: TimeInterval] = [:]
    private var front = false
    /// A batch that nobody answered while the app was off the screen.
    private var overdue = false
    /// Blood stopped: nothing is handed to it until the app has started again.
    private var over = false

    /// False while the file cannot be read, as before the phone is first unlocked. Unreadable is not empty: then nothing
    /// is kept and nothing written. A file that is read and makes no sense is empty.
    private func load() -> Bool {
        if loaded { return true }
        // Each read on its own line: a `try?` around the decoding would take a file that cannot be read for an empty one.
        do {
            do { read(try Data(contentsOf: file("log"))) }
            catch let error as CocoaError where error.code == .fileReadNoSuchFile {
                // How the queue was kept before it was a log.
                let old = try Data(contentsOf: file("json"))
                entries = (try? JSONDecoder().decode([Entry].self, from: old)) ?? []
                stale = true
            }
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            entries = []
        } catch { return false }
        total = entries.reduce(0) { $0 + $1.size }
        loaded = true
        return true
    }

    /// What the log says waits. What makes no sense ends it: a process that died while writing left half a record.
    private func read(_ data: Data) {
        var kept: [Int: Entry] = [:], order: [Int] = [], at = data.startIndex
        let decoder = JSONDecoder()
        while let end = data[at...].firstIndex(of: 10), let record = try? decoder.decode(Record.self, from: data[at..<end]) {
            if let e = record.put {
                if kept.updateValue(e, forKey: e.number) == nil { order.append(e.number) }
                live += end + 1 - at - (stored.updateValue(end + 1 - at, forKey: e.number) ?? 0)
            }
            for n in record.drop ?? [] {
                kept[n] = nil
                live -= stored.removeValue(forKey: n) ?? 0
            }
            at = end + 1
        }
        entries = order.compactMap { kept.removeValue(forKey: $0) }
        long = data.count
        stale = at < data.endIndex
    }

    /// The app's own, or in Vein Go the project's, so that no project is handed another's reports. Set once, as the plugin
    /// is made: Go's own stays where it is while a project is on screen.
    private var folder = URL.applicationSupportDirectory

    override func end() {
        NotificationCenter.default.removeObserver(self)
        write()
        stopTimer()
    }

    override func setup() {
        #if BLOOD_GUEST
        if let project = BloodFiles.guest { folder = project }
        #endif
        // The host says it once, on the main thread, when Blood stops. Not in a `vein dev` build.
        let heard = [(Notification.Name("BloodStopped"), #selector(stopped)),
                     (Notification.Name("BloodStarted"), #selector(started)),
                     (Notification.Name("BloodBack"), #selector(arrived)),
                     (Notification.Name("BloodLeft"), #selector(leaving)),
                     (UIApplication.protectedDataDidBecomeAvailableNotification, #selector(unlocked))]
        for (name, selector) in heard { NotificationCenter.default.addObserver(self, selector: selector, name: name, object: nil) }
        // What an earlier run left goes out at once. Looked at now: the call that made this plugin has not added yet.
        if load(), !entries.isEmpty { DispatchQueue.main.async { [weak self] in MainActor.assumeIsolated { self?.give() } } }
    }

    func add(kind: ReportKind, name: String, fields: [ReportField]) async throws {
        note(Self.word(kind), name, fields.map { [$0.name, $0.value] })
    }

    func sent(numbers: [Int]) async throws {
        guard load() else { return }
        let numbers = Set(numbers)
        let gone = entries.filter { numbers.contains($0.number) }
        entries.removeAll { numbers.contains($0.number) }
        total -= gone.reduce(0) { $0 + $1.size }
        out.subtract(numbers)
        drop(gone.map(\.number))
        write()
        guard out.isEmpty else { return }
        pause = 30
        stopTimer()
        if entries.count >= 20 { give() } else if !entries.isEmpty { ring(after: 10) }
    }

    func allowed() async throws -> ReportEvent { .allowed(keeps) }

    /// Hands over now what waits, also a batch that was handed over and not said to be sent.
    func flush() async throws {
        out = []
        pause = 30
        give()
    }

    func allow(yes: Bool) async throws {
        if yes == keeps { return }
        // Forgotten either way, so that nothing from the time of a no is ever handed over.
        stopWriting()
        (pending, counted, stored, long, live, total, stale) = (Data(), [], [:], 0, 0, 0, false)
        try? FileManager.default.removeItem(at: file("log"))
        try? FileManager.default.removeItem(at: file("json"))
        // What a process that died while writing left beside it.
        try? FileManager.default.removeItem(at: file("new"))
        if yes {
            try FileManager.default.removeItem(at: file("no"))
        } else if !FileManager.default.createFile(atPath: file("no").path, contents: Data(), attributes: [.protectionKey: FileProtectionType.none]) {
            throw Failure(.failed, "The answer could not be kept.")
        }
        entries = []
        loaded = true
        out = []
        seen = [:]
        stopTimer()
    }

    private static func word(_ kind: ReportKind) -> String {
        switch kind {
        case .event: "event"
        case .error: "error"
        case .crash: "crash"
        }
    }

    private func note(_ kind: String, _ name: String, _ fields: [[String]]) {
        guard keeps, load() else { return }
        let steady = ProcessInfo.processInfo.systemUptime
        if kind != "crash", let i = entries.lastIndex(where: { $0.kind == kind && $0.name == name && $0.fields == fields && !out.contains($0.number) }),
           let last = seen[entries[i].number], steady - last < 1 {
            entries[i].count += 1
            seen[entries[i].number] = steady
            counted.insert(entries[i].number)
            return writeSoon()
        }
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        #if targetEnvironment(macCatalyst)
        // UIKit calls every Mac an iPad.
        let v = ProcessInfo.processInfo.operatingSystemVersion
        let system = "macOS \(v.majorVersion).\(v.minorVersion)" + (v.patchVersion > 0 ? ".\(v.patchVersion)" : "")
        #else
        let system = "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        #endif
        let number = Int.random(in: 1..<(1 << 52))
        let entry = Entry(number: number, kind: kind, name: name, fields: fields, at: Int(Date().timeIntervalSince1970 * 1000), count: 1, version: version, system: system)
        entries.append(entry)
        seen[number] = steady
        total += entry.size
        put(entry)
        trim()
    }

    /// At most 1,000 entries and 1,000,000 characters: the oldest events go first, then errors, crashes last.
    private func trim() {
        var gone: [Int] = []
        while entries.count > 1000 || total > 1_000_000 {
            let i = entries.firstIndex { $0.kind == "event" } ?? entries.firstIndex { $0.kind == "error" } ?? 0
            let old = entries.remove(at: i)
            total -= old.size
            out.remove(old.number)
            seen[old.number] = nil
            gone.append(old.number)
        }
        drop(gone)
        if !out.isEmpty { return }
        if entries.count >= 20 { give() } else if timer == nil { ring(after: 10) }
    }

    /// Hands the app one batch, crashes first, unless one is already out.
    private func give() {
        stopTimer()
        guard !over, keeps, load(), out.isEmpty, !entries.isEmpty else { return }
        let batch = (entries.filter { $0.kind == "crash" } + entries.filter { $0.kind != "crash" }).prefix(20)
        out = Set(batch.map(\.number))
        emit(ReportEvent.batch(batch.map { e in
            ReportEntry(name: e.name, kind: e.kind == "event" ? .event : e.kind == "error" ? .error : .crash,
                        fields: e.fields.compactMap { $0.count == 2 ? ReportField(name: $0[0], value: $0[1]) : nil },
                        number: e.number, at: e.at, count: e.count, version: e.version, system: e.system)
        }))
        ring(after: pause)
    }

    /// The ten seconds are up, or nobody answered the batch that is out.
    private func ring(after seconds: Double) {
        stopTimer()
        let item = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.rang() } }
        timer = item
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
    }
    private func rang() {
        timer = nil
        if !out.isEmpty {
            // Off the screen there may be nobody to take it, and each try would lie waiting for the next screen.
            if !front { overdue = true; return }
            out = []
            pause = min(pause * 2, 3600)
        }
        give()
    }
    private func stopTimer() {
        timer?.cancel()
        timer = nil
        overdue = false
    }

    @objc private func arrived() {
        front = true
        if overdue { overdue = false; rang() }
    }
    @objc private func leaving() {
        front = false
        write()
        if out.isEmpty { give() }
    }
    @objc private func unlocked() {
        if out.isEmpty { give() }
    }

    /// The process lives on after Blood stops, but nobody hears the batch that is out, so it is written at once.
    @objc private func stopped(_ note: Notification) {
        guard let words = note.object as? String else { return }
        over = true
        out = []
        pause = 30
        stopTimer()
        self.note("crash", "", [["words", words]])
        write()
    }

    /// The app runs again, as after "Start again": what waits, the crash among it, goes to it.
    @objc private func started() {
        over = false
        if out.isEmpty { give() }
    }

    /// A line of the log, which goes to the file once what is running now is done, so that many at once are one write.
    /// Returns its bytes.
    @discardableResult private func line(_ record: Record) -> Int {
        guard var line = try? JSONEncoder().encode(record) else { return 0 }
        line.append(10)
        pending.append(line)
        if !appending {
            appending = true
            DispatchQueue.main.async { [weak self] in MainActor.assumeIsolated { self?.append() } }
        }
        return line.count
    }
    private func put(_ e: Entry) {
        let bytes = line(Record(put: e))
        live += bytes - (stored.updateValue(bytes, forKey: e.number) ?? 0)
    }
    private func drop(_ numbers: [Int]) {
        if numbers.isEmpty { return }
        counted.subtract(numbers)
        for n in numbers { live -= stored.removeValue(forKey: n) ?? 0 }
        line(Record(drop: numbers))
    }

    /// Writes the lines that wait at the end of the log, or the whole log anew when most of it is out of date.
    private func append() {
        appending = false
        guard loaded, keeps else { return }
        if stale || long + pending.count > 2 * live + 65_536 || long == 0 && !pending.isEmpty { return rewrite() }
        if pending.isEmpty { return }
        do {
            let handle = try FileHandle(forWritingTo: file("log"))
            defer { try? handle.close() }
            try handle.seekToEnd()
            try handle.write(contentsOf: pending)
            long += pending.count
            pending = Data()
        } catch {
            NSLog("Blood: the reports could not be written: %@", "\(error)")
            stale = true
        }
    }

    private func rewrite() {
        do {
            var all = Data()
            let encoder = JSONEncoder()
            stored = [:]
            for e in entries {
                var line = try encoder.encode(Record(put: e))
                line.append(10)
                stored[e.number] = line.count
                all.append(line)
            }
            // In one step, so a crash leaves the old one. The file on the way has a name of ours, for a no to delete.
            try all.write(to: file("new"))
            guard rename(file("new").path, file("log").path) == 0 else { throw CocoaError(.fileWriteUnknown) }
            try? FileManager.default.removeItem(at: file("json"))
            (long, live, stale, pending, counted) = (all.count, all.count, false, Data(), [])
        } catch {
            NSLog("Blood: the reports could not be written: %@", "\(error)")
            stale = true
        }
    }

    /// Everything that waits to be written, counts too, at once.
    private func write() {
        stopWriting()
        guard loaded, keeps else { return }
        for e in entries where counted.contains(e.number) { put(e) }
        counted = []
        append()
    }
    /// A flood of the same entry costs one write a second.
    private func writeSoon() {
        if writing != nil { return }
        let item = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.write() } }
        writing = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: item)
    }
    private func stopWriting() {
        writing?.cancel()
        writing = nil
    }
}
