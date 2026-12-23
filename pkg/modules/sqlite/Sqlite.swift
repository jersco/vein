import Foundation
import SQLite3

final class SqliteModule: Module {
    private let queue = DispatchQueue(label: "blood.sqlite", qos: .userInitiated)
    private let database = Database()

    override func setup() {
        on("run") { [queue, database] call in
            let args = call.args
            queue.async {
                let result = Result { try database.run(args) }
                DispatchQueue.main.async {
                    switch result {
                    case .success(let bytes): call.reply("rows") { $0.raw(bytes) }
                    case .failure(let error): call.fail(error)
                    }
                }
            }
        }
    }
}

/// Used on the module's queue only.
private final class Database: @unchecked Sendable {
    private var db: OpaquePointer?
    private var statements: [String: OpaquePointer] = [:]

    private func check(_ code: Int32) throws {
        if code != SQLITE_OK { throw Failure(.failed, db.map { String(cString: sqlite3_errmsg($0)) } ?? "SQLite error \(code)") }
    }
    private func open() throws {
        if db != nil { return }
        let dir = BloodFiles.support
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try check(sqlite3_open(dir.appending(path: "app.sqlite").path, &db))
        // Writes do not hold up reads, and are safe if the app is killed.
        sqlite3_exec(db, "PRAGMA journal_mode = WAL; PRAGMA synchronous = NORMAL; PRAGMA foreign_keys = ON", nil, nil, nil)
    }
    private func prepare(_ sql: String) throws -> OpaquePointer? {
        if let made = statements[sql] { sqlite3_reset(made); sqlite3_clear_bindings(made); return made }
        var made: OpaquePointer?
        try check(sqlite3_prepare_v2(db, sql, -1, &made, nil))
        if statements.count > 64 { statements.values.forEach { sqlite3_finalize($0) }; statements = [:] }
        statements[sql] = made
        return made
    }

    func run(_ a: PacketReader) throws -> Data {
        try open()
        let s = try prepare(a.text())
        defer { sqlite3_reset(s) }
        let copy = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for i in 0..<Int32(clamping: a.int()) {
            switch a.int() {
            case 1: try check(sqlite3_bind_int64(s, i + 1, Int64(a.int())))
            case 2: try check(sqlite3_bind_double(s, i + 1, a.num()))
            case 3: try check(sqlite3_bind_text(s, i + 1, a.text(), -1, copy))
            case 4:
                let bytes = a.data()
                try check(bytes.withUnsafeBytes { sqlite3_bind_blob(s, i + 1, $0.baseAddress, Int32(bytes.count), copy) })
            default: try check(sqlite3_bind_null(s, i + 1))
            }
        }
        let columns = sqlite3_column_count(s)
        var rows = PacketWriter(), count = 0
        while true {
            let step = sqlite3_step(s)
            if step == SQLITE_DONE { break }
            guard step == SQLITE_ROW else { try check(step == SQLITE_OK ? SQLITE_ERROR : step); break }
            count += 1
            for i in 0..<columns {
                switch sqlite3_column_type(s, i) {
                case SQLITE_INTEGER: rows.int(1); rows.int(Int(sqlite3_column_int64(s, i)))
                case SQLITE_FLOAT: rows.int(2); rows.num(sqlite3_column_double(s, i))
                case SQLITE_TEXT: rows.int(3); rows.data(Data(bytes: sqlite3_column_text(s, i), count: Int(sqlite3_column_bytes(s, i))))
                case SQLITE_BLOB: rows.int(4); rows.data(sqlite3_column_blob(s, i).map { Data(bytes: $0, count: Int(sqlite3_column_bytes(s, i))) } ?? Data())
                default: rows.int(0)
                }
            }
        }
        var w = PacketWriter()
        w.int(Int(sqlite3_changes(db)))
        w.int(Int(sqlite3_last_insert_rowid(db)))
        w.list((0..<columns).map { String(cString: sqlite3_column_name(s, $0)) }) { $0.text($1) }
        w.int(count)
        w.raw(rows.bytes)
        return w.bytes
    }
}
