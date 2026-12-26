// `Report.swift` on its own, with what it needs from the app's side made up. Run by scripts/test/report-test.sh.
import Foundation
import UIKit

enum ReportKind { case event, error, crash }
struct ReportField { var name, value: String }
struct ReportEntry { var name: String, kind: ReportKind, fields: [ReportField], number: Int, at: Int, count: Int, version: String, system: String }
enum ReportEvent { case batch([ReportEntry]), allowed(Bool) }
protocol ReportCalls {
    func add(kind: ReportKind, name: String, fields: [ReportField]) async throws
    func sent(numbers: [Int]) async throws
    func allow(yes: Bool) async throws
}
struct Failure: Error { enum Code { case failed }; init(_: Code, _: String) {} }
@MainActor var heard: [[ReportEntry]] = []
@MainActor class Plugin: NSObject {
    override required init() { super.init(); setup() }
    func setup() {}
    func end() {}
    func emit(_ event: ReportEvent) { if case .batch(let all) = event { heard.append(all) } }
}

@main @MainActor struct Test {
    static var failed = false
    static func says(_ what: String, _ ok: Bool) { print(ok ? "ok  " : "NOT ", what); if !ok { failed = true } }
    static func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
    static func post(_ name: Notification.Name, _ object: Any? = nil) { NotificationCenter.default.post(name: name, object: object) }
    static func file(_ kind: String) -> URL { URL.applicationSupportDirectory.appending(path: "blood-report-\(Bundle.main.bundleIdentifier ?? "app").\(kind)") }
    /// What the log says waits.
    static func kept() -> [[String: Any]] {
        guard let data = try? Data(contentsOf: file("log")) else { return [] }
        var all: [[String: Any]] = []
        for line in data.split(separator: 10) {
            guard let record = (try? JSONSerialization.jsonObject(with: Data(line))) as? [String: Any] else { break }
            if let put = record["put"] as? [String: Any] {
                if let i = all.firstIndex(where: { $0["number"] as? Int == put["number"] as? Int }) { all[i] = put } else { all.append(put) }
            }
            for n in record["drop"] as? [Int] ?? [] { all.removeAll { $0["number"] as? Int == n } }
        }
        return all
    }
    static func inode() -> Int { (try? FileManager.default.attributesOfItem(atPath: file("log").path))?[.systemFileNumber] as? Int ?? 0 }
    static func size() -> Int { (try? FileManager.default.attributesOfItem(atPath: file("log").path))?[.size] as? Int ?? 0 }
    static func words(_ e: [String: Any]) -> String { "\(e["kind"] ?? "") \(e["name"] ?? "") x\(e["count"] ?? 0)" }
    static func open() -> ReportPlugin {
        let plugin = ReportPlugin()
        post(Notification.Name("BloodBack"))
        return plugin
    }

    static func main() async throws {
        var p = open()
        post(Notification.Name("BloodStopped"), "trap: bounds_check in a:b.c at app.blood:1")
        says("a stop is written at once", kept().map(words) == ["crash  x1"])
        try await p.add(kind: .error, name: "old error", fields: [])
        for i in 0..<1100 { try await p.add(kind: .event, name: "many", fields: [ReportField(name: "i", value: "\(i)")]) }
        await pause(1.3)
        says("at most 1,000, events go first", kept().count == 1000 && kept().prefix(2).map(words) == ["crash  x1", "error old error x1"])
        try await p.sent(numbers: kept().map { $0["number"] as! Int })
        for _ in 0..<1000 { try await p.add(kind: .error, name: "flood", fields: []) }
        await pause(1.3)
        says("a flood is one entry that counts", kept().map(words) == ["error flood x1000"])
        heard = []
        p = open()
        await pause(0.2)
        post(Notification.Name("BloodStopped"), "trap: 4")
        try await p.sent(numbers: heard.flatMap { $0 }.map(\.number))
        heard = []
        post(Notification.Name("BloodLeft"), "")
        await pause(0.2)
        says("after a stop nothing is handed to the app", heard.isEmpty)
        try await p.sent(numbers: kept().map { $0["number"] as! Int })
        try await p.add(kind: .error, name: "flood", fields: [])
        await pause(1.3)
        heard = []
        p = open()
        await pause(0.2)
        says("the next run gets what was left, at once", heard.count == 1 && heard[0].map(\.name) == ["flood"])
        try await p.sent(numbers: heard[0].map(\.number))

        // As a process that died between writing and renaming leaves it.
        try Data("what was on its way".utf8).write(to: file("new"))
        try await p.allow(yes: false)
        says("a no leaves nothing half written behind", !FileManager.default.fileExists(atPath: file("new").path))
        try await p.add(kind: .event, name: "no", fields: [])
        post(Notification.Name("BloodStopped"), "trap: 4")
        await pause(1.3)
        says("a no keeps nothing, crashes neither", kept().isEmpty && !FileManager.default.fileExists(atPath: file("log").path))
        try Data("{}".utf8).write(to: file("log"))
        p = open()
        try await p.add(kind: .event, name: "no", fields: [])
        await pause(1.3)
        says("a no outlasts a broken queue", heard.count == 1)
        try await p.allow(yes: true)
        for broken in ["{}", "[]", "nonsense", "[1]"] {
            try Data(broken.utf8).write(to: file("log"))
            p = open()
            try await p.add(kind: .event, name: "after", fields: [])
            await pause(1.3)
            says("\(broken) is empty and never stops a start", kept().map(words) == ["event after x1"])
        }

        // As before the first unlock: the file is there and cannot be read.
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file("log").path)
        p = open()
        try await p.add(kind: .event, name: "locked", fields: [])
        await pause(1.3)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file("log").path)
        says("what cannot be read is not written over", kept().map(words) == ["event after x1"])
        try await p.add(kind: .event, name: "unlocked", fields: [])
        await pause(1.3)
        says("and is used once it can be read", kept().map(words) == ["event after x1", "event unlocked x1"])

        // A full queue: what one entry more costs, and what sending it all costs.
        try await p.allow(yes: false)
        try await p.allow(yes: true)
        heard = []
        p = open()
        let pad = String(repeating: "x", count: 400)
        for i in 0..<1000 { try await p.add(kind: .event, name: "full", fields: [ReportField(name: "i", value: "\(i)"), ReportField(name: "pad", value: pad)]) }
        await pause(0.2)
        let full = size(); var at = inode()
        try await p.add(kind: .event, name: "one more", fields: [])
        await pause(0.2)
        says("one entry more is written after the others, not all of them again (\(size() - full) bytes)", inode() == at && (50..<300).contains(size() - full))
        var anew = 0, sent = 0
        while !heard.isEmpty {
            let batch = heard.removeFirst()
            sent += batch.count
            try await p.sent(numbers: batch.map(\.number))
            if inode() != at { anew += 1; at = inode() }
            if heard.isEmpty { try await p.flush() }
        }
        // The oldest was already handed over when one more pushed it out, so its number comes through too.
        says("sending \(sent) of them writes the file anew \(anew) times", (1000...1001).contains(sent) && (1...6).contains(anew) && size() < 70_000)

        // A process that died while it wrote leaves half a record at the end.
        try await p.add(kind: .event, name: "whole", fields: [])
        await pause(0.2)
        let handle = try FileHandle(forWritingTo: file("log"))
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(#"{"put":{"number":9,"ki"#.utf8))
        try handle.close()
        p = open()
        try await p.add(kind: .event, name: "after the half", fields: [])
        await pause(0.2)
        says("half a record loses nothing, neither before nor after it", kept().map(words) == ["event one more x1", "event whole x1", "event after the half x1"].suffix(kept().count) && kept().map(words).suffix(2) == ["event whole x1", "event after the half x1"])

        // As the queue was kept before it was a log.
        try await p.allow(yes: false)
        try await p.allow(yes: true)
        try Data(#"[{"number":7,"kind":"event","name":"from before","fields":[],"at":1,"count":1,"version":"1","system":"s"}]"#.utf8).write(to: file("json"))
        p = open()
        try await p.add(kind: .event, name: "and now", fields: [])
        await pause(0.2)
        says("what an earlier version of the app left is kept", kept().map(words) == ["event from before x1", "event and now x1"] && !FileManager.default.fileExists(atPath: file("json").path))
        exit(failed ? 1 : 0)
    }
}
