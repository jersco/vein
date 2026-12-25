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
    static func kept() -> [[String: Any]] {
        guard let data = try? Data(contentsOf: file("json")) else { return [] }
        return (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] ?? []
    }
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
        for i in 0..<600 { try await p.add(kind: .event, name: "many", fields: [ReportField(name: "i", value: "\(i)")]) }
        await pause(1.3)
        says("at most 500, events go first", kept().count == 500 && kept().prefix(2).map(words) == ["crash  x1", "error old error x1"])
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
        says("a no keeps nothing, crashes neither", kept().isEmpty && !FileManager.default.fileExists(atPath: file("json").path))
        try Data("{}".utf8).write(to: file("json"))
        p = open()
        try await p.add(kind: .event, name: "no", fields: [])
        await pause(1.3)
        says("a no outlasts a broken queue", heard.count == 1)
        try await p.allow(yes: true)
        for broken in ["{}", "[]", "nonsense", "[1]"] {
            try Data(broken.utf8).write(to: file("json"))
            p = open()
            try await p.add(kind: .event, name: "after", fields: [])
            await pause(1.3)
            says("\(broken) is empty and never stops a start", kept().map(words) == ["event after x1"])
        }

        // As before the first unlock: the file is there and cannot be read.
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file("json").path)
        p = open()
        try await p.add(kind: .event, name: "locked", fields: [])
        await pause(1.3)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file("json").path)
        says("what cannot be read is not written over", kept().map(words) == ["event after x1"])
        try await p.add(kind: .event, name: "unlocked", fields: [])
        await pause(1.3)
        says("and is used once it can be read", kept().map(words) == ["event after x1", "event unlocked x1"])
        exit(failed ? 1 : 0)
    }
}
