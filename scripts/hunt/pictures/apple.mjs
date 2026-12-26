import { execFile } from 'node:child_process'
import { server } from './server.mjs'

const [program, runs = '5'] = process.argv.slice(2)
const srv = server({ port: 8111 })
const median = (xs) => { const s = [...xs].sort((a, b) => a - b); return s[s.length >> 1] }
const spread = (xs) => `${median(xs)} (${Math.min(...xs)}..${Math.max(...xs)})`
const run = (...a) => new Promise((ok, no) => execFile(program, a, { timeout: 600_000 }, (e, out) => e ? no(e) : ok(out.trim().split(' ').map(Number))))

const good = { rate: 1_000_000, delay: 100 }
for (const [rows, how] of [[10, ''], [100, ''], [256, ''], [100, 'cancel'], [256, 'cancel']]) {
    const times = [], sent = [], whole = [], failed = []
    for (let i = 0; i < +runs; i++) {
        srv.set('apple', good)
        const [ms, bad] = await run('http://127.0.0.1:8111', String(rows), ...(how ? [how] : []))
        const p = srv.state.log.filter((l) => l.path.startsWith('/p/'))
        times.push(ms); failed.push(bad)
        sent.push(Math.round(p.reduce((a, l) => a + (l.sent || 0), 0) / 1000))
        whole.push(p.filter((l) => l.done && !l.cut).length)
    }
    console.log(`apple, ${rows} rows${how ? ', all but the last 10 cancelled at once' : ''}: the last 10 pictures ${spread(times)} ms after the last load | server sent ${median(sent)} KB, ${median(whole)} pictures whole | failed ${median(failed)}`)
}
srv.close()
process.exit(0)
