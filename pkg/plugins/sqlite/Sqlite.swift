import Foundation
import SQLite3

final class SqlitePlugin: Plugin, SqliteCalls {
    private let queue = DispatchQueue(label: "blood.sqlite", qos: .userInitiated)
    private let database = Database()

    func run(sql: String, values: [SqliteValue]) async throws -> SqliteEvent {
        try await withCheckedThrowingContinuation { [queue, database] done in
            queue.async { done.resume(with: Result { .rows(try database.run(sql, values)) }) }
        }
    }

    func batch(statements: [SqliteStatement]) async throws -> SqliteEvent {
        try await withCheckedThrowingContinuation { [queue, database] done in
            queue.async { done.resume(with: Result { .rows(try database.batch(statements)) }) }
        }
    }
}

/// Used on the plugin's queue only.
private final class Database: @unchecked Sendable {
    private var db: OpaquePointer?
    private var statements: [String: OpaquePointer] = [:]
    // Taken as the plugin is made: in Vein Go, work still queued must not reach the next project's database.
    private let dir = BloodFiles.support

    private func check(_ code: Int32) throws {
        if code != SQLITE_OK { throw Failure(.failed, db.map { String(cString: sqlite3_errmsg($0)) } ?? "SQLite error \(code)") }
    }
    private func open() throws {
        if db != nil { return }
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

    func batch(_ statements: [SqliteStatement]) throws -> SqliteRows {
        try open()
        try check(sqlite3_exec(db, "BEGIN IMMEDIATE", nil, nil, nil))
        // Some errors end the transaction themselves, and there is nothing left to take back.
        defer { if sqlite3_get_autocommit(db) == 0 { sqlite3_exec(db, "ROLLBACK", nil, nil, nil) } }
        var last = SqliteRows(columns: [], rows: [], changed: 0, lastId: 0)
        for (at, statement) in statements.enumerated() {
            do { last = try run(statement.sql, statement.values) } catch let error as Failure {
                throw Failure(.failed, "Statement \(at + 1): \(error.words)")
            }
        }
        try check(sqlite3_exec(db, "COMMIT", nil, nil, nil))
        return last
    }

    func run(_ sql: String, _ values: [SqliteValue]) throws -> SqliteRows {
        try open()
        let s = try prepare(sql)
        defer { sqlite3_reset(s) }
        let copy = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (at, value) in values.enumerated() {
            let i = Int32(at + 1)
            switch value {
            case .int(let n): try check(sqlite3_bind_int64(s, i, Int64(n)))
            case .num(let n): try check(sqlite3_bind_double(s, i, n))
            case .text(let words): try check(sqlite3_bind_text(s, i, words, -1, copy))
            case .bytes(let bytes): try check(bytes.withUnsafeBytes { sqlite3_bind_blob(s, i, $0.baseAddress, Int32(bytes.count), copy) })
            case .null: try check(sqlite3_bind_null(s, i))
            }
        }
        let columns = sqlite3_column_count(s), before = sqlite3_total_changes(db)
        var rows: [[SqliteValue]] = []
        while true {
            let step = sqlite3_step(s)
            if step == SQLITE_DONE { break }
            guard step == SQLITE_ROW else { try check(step == SQLITE_OK ? SQLITE_ERROR : step); break }
            rows.append((0..<columns).map { i in
                switch sqlite3_column_type(s, i) {
                case SQLITE_INTEGER: .int(Int(sqlite3_column_int64(s, i)))
                case SQLITE_FLOAT: .num(sqlite3_column_double(s, i))
                case SQLITE_TEXT: .text(String(decoding: UnsafeBufferPointer(start: sqlite3_column_text(s, i), count: Int(sqlite3_column_bytes(s, i))), as: UTF8.self))
                case SQLITE_BLOB: .bytes(sqlite3_column_blob(s, i).map { Data(bytes: $0, count: Int(sqlite3_column_bytes(s, i))) } ?? Data())
                default: .null
                }
            })
        }
        return SqliteRows(columns: (0..<columns).map { String(cString: sqlite3_column_name(s, $0)) }, rows: rows,
                          // `sqlite3_changes` keeps the last writing statement's count, after a `CREATE` too.
                          changed: sqlite3_total_changes(db) == before ? 0 : Int(sqlite3_changes(db)), lastId: Int(sqlite3_last_insert_rowid(db)))
    }
}
