// Drives the real pkg/native/ios/Pictures.swift, built for Mac Catalyst, as the engine does during a fling: a load for
// every row that is drawn, and none taken back when it has left. What it needs of the host is stood in for here.
//   pictures BASE ROWS [cancel]
import UIKit

@MainActor final class Stub {
    func live() -> LivePicture? { nil }
    func picture(_ name: String, covering: CGSize) async -> Data? { nil }
}
@MainActor final class BloodNative {
    static let shared = BloodNative()
    func plugin(_ name: String) -> Stub? { nil }
}
enum BloodFiles { static func url(_ path: String) -> URL { URL(fileURLWithPath: path) } }

@MainActor var arrived: [UInt32: Double] = [:]
func now() -> Double { Date().timeIntervalSince1970 * 1000 }
func blood_native_frame(_ host: UInt64, _ slot: UInt32, _ frame: CVPixelBuffer) -> Bool { false }
func blood_native_picture(_ host: UInt64, _ slot: UInt32, _ w: UInt32, _ h: UInt32, _ pixels: UnsafePointer<UInt8>?) -> Bool { true }
func blood_native_pictured(_ host: UInt64, _ slot: UInt32, _ w: Int32, _ h: Int32) -> Bool {
    MainActor.assumeIsolated { arrived[slot] = w > 0 ? now() : -1 }
    return true
}

@MainActor func load(_ slot: Int, _ source: String) {
    var w = PacketWriter()
    w.int(slot); w.text(source); w.num(64); w.num(64)
    Pictures.load(host: 1, args: PacketReader(w.bytes))
}

let base = CommandLine.arguments[1], rows = Int(CommandLine.arguments[2])!, cancel = CommandLine.arguments.count > 3
let visible = 10
// The loader keeps pictures on disk between runs, as it should: each run asks for addresses of its own.
let run = UUID().uuidString
Task { @MainActor in
    // Five rows come into view in each refresh.
    for row in 0..<rows {
        load(row + 1, "\(base)/p/\(row)?run=\(run)")
        if row % 5 == 4 { try? await Task.sleep(for: .milliseconds(16)) }
    }
    let stopped = now()
    // What the engine would do for a slot it gives to another picture: the host is told to drop the one before.
    if cancel { for row in 0..<rows - visible { load(row + 1, "") } }
    let last = (rows - visible..<rows).map { UInt32($0 + 1) }
    while !last.allSatisfy({ arrived[$0] != nil }) { try? await Task.sleep(for: .milliseconds(20)) }
    let done = last.map { arrived[$0]! }.max()!
    let failed = last.filter { arrived[$0]! < 0 }.count
    print("\(Int(done - stopped)) \(failed)")
    // Long enough for whatever still runs to reach the server.
    try? await Task.sleep(for: .seconds(cancel ? Double(rows) * 0.075 + 3 : 0))
    exit(0)
}
RunLoop.main.run()
