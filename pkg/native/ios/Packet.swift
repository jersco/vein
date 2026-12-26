import Foundation

/// Reads what `native.Args` packed. A value that is not there reads as 0, false or "".
final class PacketReader {
    private let bytes: Data
    private var at: Int
    init(_ data: Data) { bytes = data; at = data.startIndex }

    private func word() -> UInt64 {
        guard at + 8 <= bytes.endIndex else { at = bytes.endIndex; return 0 }
        defer { at += 8 }
        return (0..<8).reduce(0) { $0 | UInt64(bytes[at + $1]) << (UInt64($1) * 8) }
    }
    func int() -> Int { Int(Int64(bitPattern: word())) }
    func num() -> Double { Double(bitPattern: word()) }
    func flag() -> Bool {
        guard at < bytes.endIndex else { return false }
        defer { at += 1 }
        return bytes[at] != 0
    }
    func byte() -> UInt8 {
        guard at < bytes.endIndex else { return 0 }
        defer { at += 1 }
        return bytes[at]
    }
    func data() -> Data {
        let n = word()
        guard n <= UInt64(bytes.endIndex - at) else { at = bytes.endIndex; return Data() }
        defer { at += Int(n) }
        return bytes.subdata(in: at..<at + Int(n))
    }
    func text() -> String { String(decoding: data(), as: UTF8.self) }
    func date() -> Date { Date(timeIntervalSince1970: num()) }
    func list<T>(_ item: () -> T) -> [T] { (0..<max(0, min(int(), bytes.count))).map { _ in item() } }
}

/// Packs values for `native.Reply`.
struct PacketWriter {
    private(set) var bytes = Data()
    private mutating func word(_ x: UInt64) { withUnsafeBytes(of: x.littleEndian) { bytes.append(contentsOf: $0) } }
    mutating func int(_ x: Int) { word(UInt64(bitPattern: Int64(x))) }
    mutating func num(_ x: Double) { word(x.bitPattern) }
    mutating func flag(_ on: Bool) { bytes.append(on ? 1 : 0) }
    mutating func data(_ d: Data) { word(UInt64(d.count)); bytes.append(d) }
    /// Bytes another writer packed.
    mutating func raw(_ d: Data) { bytes.append(d) }
    mutating func text(_ s: String) { data(Data(s.utf8)) }
    mutating func date(_ d: Date) { num(d.timeIntervalSince1970) }
    mutating func list<T>(_ items: [T], _ write: (inout PacketWriter, T) -> Void) {
        int(items.count)
        for item in items { write(&self, item) }
    }
}

/// Why something could not be done. The codes are the ones `native.Error` promises.
struct Failure: Error {
    enum Code: String { case denied, missing, cancelled, unavailable, failed }
    let code: Code, words: String
    /// What a company's kit or a server called it, as that one writes it, and "" where nothing did.
    let theirCode: String
    init(_ code: Code, _ words: String, theirCode: String = "") { self.code = code; self.words = words; self.theirCode = theirCode }
    init(_ r: PacketReader) { code = Code(rawValue: r.text()) ?? .failed; words = r.text(); theirCode = r.text() }
    func write(into w: inout PacketWriter) { w.text(code.rawValue); w.text(words); w.text(theirCode) }
}
