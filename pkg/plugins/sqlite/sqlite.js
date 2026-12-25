// SQLite's own build for browsers. The database is in memory and the whole of it is kept in the browser's store right after
// each change, so this is for the megabytes an app has, not for gigabytes. One tab at a time has it open.
import { Failure } from 'blood'
// The database, opened by the first statement.
let opening
function open(plugin) {
    return opening ??= (async () => {
        await new Promise((done, fail) => {
            if (!navigator.locks) return done()
            navigator.locks.request(`blood:${plugin.config.bundle}:sqlite`, { ifAvailable: true }, (lock) => lock ? (done(), new Promise(() => {})) : fail(new Failure('unavailable', 'This app is open in another tab, which has the database.')))
        })
        const { t: start } = await import('./web/sqlite3.mjs'), sql = await start({ print() {}, printErr: console.warn }), data = await kept(plugin, 'readonly', (s) => s.get('sqlite')), db = new sql.oo1.DB(':memory:', 'c')
        if (data) {
            const p = sql.wasm.allocFromTypedArray(data), c = sql.capi
            db.checkRc(c.sqlite3_deserialize(db.pointer, 'main', p, data.length, data.length, c.SQLITE_DESERIALIZE_FREEONCLOSE | c.SQLITE_DESERIALIZE_RESIZEABLE))
        }
        db.exec('PRAGMA foreign_keys = ON')
        return { sql, db, seen: sql.capi.sqlite3_total_changes(db.pointer) }
    })().catch((e) => { opening = null; throw e })
}
const kept = (plugin, mode, body) => plugin.files.store(mode, body, 'kept')

let saving = false, again = false
async function save(plugin, { sql, db }) {
    if (saving) { again = true; return }
    saving = true
    do {
        again = false
        // Inside a transaction there is nothing whole to keep yet.
        if (sql.capi.sqlite3_get_autocommit(db.pointer)) { const data = sql.capi.sqlite3_js_db_export(db.pointer); try { await kept(plugin, 'readwrite', (s) => s.put(data, 'sqlite')) } catch (e) { console.error('Blood: the database was not kept.', e) } }
    } while (again)
    saving = false
}

export default {
    async refuse({ why }) { throw new Failure('failed', why) },
    async run({ sql: words, values }) {
        const all = await open(this), { sql: { capi: c }, db } = all, statement = db.prepare(words)
        try {
            values.forEach((value, at) => {
                const i = at + 1
                if (value === 'null') statement.bind(i, null)
                else if ('int' in value) statement.bind(i, BigInt(value.int))
                else if ('num' in value) db.checkRc(c.sqlite3_bind_double(statement.pointer, i, value.num))
                else if ('text' in value) statement.bind(i, value.text)
                else statement.bindAsBlob(i, value.bytes)
            })
            const rows = [], columns = statement.columnCount ? statement.getColumnNames([]) : [], reads = c.sqlite3_stmt_readonly(statement.pointer)
            while (statement.step()) rows.push(columns.map((_, i) => {
                const kind = c.sqlite3_column_type(statement.pointer, i)
                if (kind === c.SQLITE_INTEGER) return { int: c.sqlite3_column_int64(statement.pointer, i) }
                if (kind === c.SQLITE_FLOAT) return { num: Number(statement.get(i)) }
                if (kind === c.SQLITE_TEXT) return { text: String(statement.get(i)) }
                if (kind === c.SQLITE_BLOB) return { bytes: statement.get(i) }
                return 'null'
            }))
            const answer = { rows: { columns, rows, changed: c.sqlite3_changes(db.pointer), lastId: c.sqlite3_last_insert_rowid(db.pointer) } }
            if (!reads) save(this, all)
            return answer
        } finally { statement.finalize() }
    },
}
