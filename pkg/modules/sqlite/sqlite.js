// SQLite's own build for browsers. The database is in memory and the whole of it is kept in the browser's store right after
// each change, so this is for the megabytes an app has, not for gigabytes. One tab at a time has it open.
import { Failure } from 'blood'
export default (m) => {
    const kept = (mode, body) => m.files.store(mode, body, 'kept')
    let opening
    const open = () => opening ??= (async () => {
        await new Promise((done, fail) => {
            if (!navigator.locks) return done()
            navigator.locks.request(`blood:${m.config.bundle}:sqlite`, { ifAvailable: true }, (lock) => lock ? (done(), new Promise(() => {})) : fail(new Failure('unavailable', 'This app is open in another tab, which has the database.')))
        })
        const { t: start } = await import('./web/sqlite3.mjs'), sql = await start({ print() {}, printErr: console.warn }), data = await kept('readonly', (s) => s.get('sqlite')), db = new sql.oo1.DB(':memory:', 'c')
        if (data) {
            const p = sql.wasm.allocFromTypedArray(data), c = sql.capi
            db.checkRc(c.sqlite3_deserialize(db.pointer, 'main', p, data.length, data.length, c.SQLITE_DESERIALIZE_FREEONCLOSE | c.SQLITE_DESERIALIZE_RESIZEABLE))
        }
        db.exec('PRAGMA foreign_keys = ON')
        return { sql, db, seen: sql.capi.sqlite3_total_changes(db.pointer) }
    })().catch((e) => { opening = null; throw e })

    let saving = false, again = false
    const save = async ({ sql, db }) => {
        if (saving) { again = true; return }
        saving = true
        do {
            again = false
            // Inside a transaction there is nothing whole to keep yet.
            if (sql.capi.sqlite3_get_autocommit(db.pointer)) { const data = sql.capi.sqlite3_js_db_export(db.pointer); try { await kept('readwrite', (s) => s.put(data, 'sqlite')) } catch (e) { console.error('Blood: the database was not kept.', e) } }
        } while (again)
        saving = false
    }
    m.on('run', async (call) => {
        const all = await open(), { sql: { capi: c }, db } = all, a = call.args, statement = db.prepare(a.text())
        try {
            const n = a.int()
            for (let i = 1; i <= n; i++) switch (a.int()) {
                case 1: statement.bind(i, a.big()); break
                case 2: db.checkRc(c.sqlite3_bind_double(statement.pointer, i, a.num())); break
                case 3: statement.bind(i, a.text()); break
                case 4: statement.bindAsBlob(i, a.data()); break
                default: statement.bind(i, null)
            }
            const rows = [], names = statement.columnCount ? statement.getColumnNames([]) : [], reads = c.sqlite3_stmt_readonly(statement.pointer)
            while (statement.step()) rows.push(names.map((_, i) => {
                const kind = c.sqlite3_column_type(statement.pointer, i)
                return [kind, kind === c.SQLITE_INTEGER ? c.sqlite3_column_int64(statement.pointer, i) : kind === c.SQLITE_NULL ? null : statement.get(i)]
            }))
            call.reply('rows', (w) => {
                w.int(c.sqlite3_changes(db.pointer)).int(c.sqlite3_last_insert_rowid(db.pointer)).list(names, (w, x) => w.text(x))
                w.list(rows, (w, row) => row.forEach(([kind, v]) => {
                    if (kind === c.SQLITE_INTEGER) w.int(1).int(v)
                    else if (kind === c.SQLITE_FLOAT) w.int(2).num(Number(v))
                    else if (kind === c.SQLITE_TEXT) w.int(3).text(String(v))
                    else if (kind === c.SQLITE_BLOB) w.int(4).data(v)
                    else w.int(0)
                }))
            })
            if (!reads) save(all)
        } finally { statement.finalize() }
    })
}
