// `report.js` on its own: tabs that share a storage, locks and a clock of ours. Run by scripts/test/report-test.sh.
import { fileURLToPath, pathToFileURL } from 'node:url'

let wall = 1_000_000, steady = 5_000, next = 0, loaded = 0, current = null, broken = false, failed = false
const timers = new Map(), kept = new Map(), waiting = [], stopped = []
const global = (name, value) => Object.defineProperty(globalThis, name, { value, configurable: true, writable: true })
const as = (tab, run) => { const before = current; current = tab; try { return run() } finally { current = before } }
const says = (what, ok) => { console.log(ok ? 'ok  ' : 'NOT ', what); failed ||= !ok }

Date.now = () => wall
global('performance', { now: () => steady })
global('setTimeout', (run, ms = 0) => { timers.set(++next, { run, at: steady + ms, tab: current }); return next })
global('clearTimeout', (id) => timers.delete(id))
const pass = async (ms) => {
    const end = steady + ms
    for (;;) {
        await new Promise((done) => setImmediate(done))
        const due = [...timers].filter(([, t]) => t.at <= end && !t.tab.closed).sort((a, b) => a[1].at - b[1].at)[0]
        if (!due) break
        timers.delete(due[0]); wall += due[1].at - steady; steady = due[1].at; as(due[1].tab, due[1].run)
    }
    wall += end - steady; steady = end
}
const tabs = []
// A change in one tab is heard by the others.
const changed = (key, newValue) => { for (const tab of tabs) if (tab !== current && !tab.closed) for (const f of tab.on.storage ?? []) as(tab, () => f({ key, newValue })) }
const guard = () => { if (broken) throw new Error('storage is refused') }
// The keys in order, kept for `key(i)`, and how often something walked them.
let listed = null, walks = 0
global('localStorage', {
    get length() { guard(); return kept.size },
    key: (i) => { if (i === 0) walks += 1; return (listed ??= [...kept.keys()])[i] ?? null },
    getItem: (k) => { guard(); return kept.get(k) ?? null },
    setItem: (k, v) => { guard(); listed = null; kept.set(k, String(v)); changed(k, String(v)) },
    removeItem: (k) => { guard(); listed = null; kept.delete(k); changed(k, null) },
})
let holder = null
const grant = () => {
    if (holder || !waiting.length) return
    const { tab, run, done } = waiting.shift()
    if (tab.closed) return grant()
    holder = tab
    as(tab, run).then(() => { holder = null; done(); grant() })
}
global('navigator', { userAgent: 'test', locks: { request: (_, run) => new Promise((done) => { waiting.push({ tab: current, run, done }); queueMicrotask(grant) }) } })
global('document', { hidden: false, addEventListener() {} })
global('addEventListener', (name, f) => { if (name === 'blood-stopped') stopped.push({ tab: current, f }); else (current.on[name] ??= []).push(f) })

const file = pathToFileURL(fileURLToPath(new URL('../../pkg/plugins/report/report.js', import.meta.url))).href
/** A tab of one app: its own plugin, the shared storage. */
const open = async () => {
    const tab = { on: {}, heard: [], closed: false }
    tabs.push(tab)
    current = tab
    const plugin = (await import(`${file}?tab=${++loaded}`)).default
    current = null
    const self = Object.assign(Object.create(plugin), { config: { bundle: 'b', version: '1' }, emit: (e) => tab.heard.push({ at: steady, batch: e.batch }) })
    for (const name of ['start', 'add', 'sent', 'allow', 'flush']) tab[name] = (args) => as(tab, () => self[name](args))
    tab.event = (name, fields = [], kind = 'event') => tab.add({ kind, name, fields: fields.map(([n, value]) => ({ name: n, value })) })
    tab.got = () => tab.heard.at(-1)?.batch ?? []
    tab.ack = () => tab.sent({ numbers: tab.got().map((e) => e.number) })
    tab.stop = () => { for (const s of stopped) if (s.tab === tab) as(tab, () => s.f({ detail: { bundle: 'b', version: '1', words: 'trap: 4' } })) }
    tab.close = () => { tab.closed = true; if (holder === tab) { holder = null; grant() } }
    tab.start()
    await pass(0)
    return tab
}
const entries = () => [...kept].filter(([k]) => k.startsWith('blood.report:b|') && !k.endsWith('|no')).map(([, v]) => JSON.parse(v))
const names = () => entries().map((e) => e.name).sort().join(' ')
const fresh = () => { for (const tab of tabs) tab.close(); tabs.length = 0; stopped.length = 0; kept.clear(); listed = null; timers.clear(); waiting.length = 0; holder = null }

let a = await open(), b = await open()
a.event('from a'); b.event('from b')
says('two tabs keep both their entries', names() === 'from a from b')
await pass(11_000)
says('one tab has the batch out, and it holds both', a.got().length === 2 && b.heard.length === 0)
a.ack(); await pass(1000)
says('sent in one tab is gone for all', entries().length === 0)

a.event('waiting'); a.event('flood'); a.event('flood')
b.allow({ yes: false }); await pass(2000)
says("a no in one tab forgets what another had, and its write on the way", entries().length === 0)
a.event('no'); a.stop(); b.event('no'); await pass(60_000)
says('after a no no tab keeps anything, crashes neither', entries().length === 0 && a.got().length === 2)
fresh(); kept.set('blood.report:b|no', '1'); kept.set('blood.report:b|0|1|100|7', '{}')
a = await open()
says('what slipped in during a no goes at the next start', entries().length === 0)
a.allow({ yes: true }); a.event('again'); await pass(1100)
says('a yes starts again', names() === 'again')

fresh()
for (const [i, raw] of ['{}', '[]', 'nonsense', '{"name":1}'].entries()) kept.set(`blood.report:b|0|${i}|100|${i + 1}`, raw)
kept.set('blood.report:b', '{}')
a = await open(); a.event('fine'); await pass(11_000)
says('broken entries are dropped and never stop a start', a.got().map((e) => e.name).join() === 'fine' && names() === 'fine')
fresh(); broken = true
const warn = console.warn
console.warn = () => {}
let threw = false
try { a = await open(); a.event('x'); a.ack(); a.allow({ yes: false }) } catch { threw = true }
says('a browser that refuses storage never stops the app', !threw)
broken = false
console.warn = warn

fresh(); a = await open()
a.event('jump'); wall -= 3_600_000; await pass(2000); a.event('jump')
says('a clock set back does not merge what is seconds apart', entries().length === 2)

fresh(); a = await open(); b = await open()
a.stop(); await pass(1000)
says('a stop is kept at once, and another tab hands it over', entries().length === 1 && entries()[0].kind === 'crash')
await pass(11_000)
says('the other tab took over', b.got()[0]?.kind === 'crash' && a.heard.length === 0)

fresh(); a = await open()
a.event('old error', [], 'error')
walks = 0
for (let i = 0; i < 1100; i++) a.event('many', [['i', String(i)]])
says('at most 1,000, the error stays while old events go', entries().length === 1000 && entries().some((e) => e.kind === 'error'))
says(`noting them walks the storage a few times, not once each (${walks})`, walks <= 3)
fresh(); a = await open()
for (let i = 0; i < 100; i++) a.event('big', Array.from({ length: 32 }, (_, j) => ['f' + j, `${i}`.padEnd(500, 'x')]), 'error')
says(`about 1,000,000 characters at most (${entries().length} entries)`, entries().length >= 55 && entries().length <= 62)

fresh(); a = await open()
a.event('now'); a.flush()
says('flush hands over at once', a.got().map((e) => e.name).join() === 'now')
await pass(5000); a.flush()
says('and again what was not said to be sent', a.heard.length === 2 && a.got().map((e) => e.name).join() === 'now')

fresh(); a = await open()
for (let i = 0; i < 1000; i++) { a.event('flood', [], 'error'); await pass(5) }
await pass(11_000)
const counted = a.heard.flatMap((h) => h.batch).reduce((n, e) => n + e.count, 0)
says('a flood costs a few entries, not a thousand', entries().length <= 3 && counted > 900)

fresh(); a = await open(); b = await open(); let c = await open()
b.stop(); await pass(100); a.close(); await pass(11_000)
// The third tab is next, and gets the stopped one's crash.
says('a tab that stopped while waiting for the lock never takes it', c.got().some((e) => e.kind === 'crash'))

fresh(); a = await open(); b = await open()
a.event('first'); await pass(9_500)
for (let i = 0; i < 100; i++) { b.event('flood', [], 'error'); await pass(10) }
await pass(1100); a.ack(); await pass(11_000); a.ack(); await pass(11_000)
const flooded = new Map(a.heard.flatMap((h) => h.batch).filter((e) => e.name === 'flood').map((e) => [e.number, e.count]))
const sum = [...flooded.values()].reduce((n, x) => n + x, 0)
says(`what another tab counts while its entry is taken is not lost (${sum} of 100)`, sum === 100)

fresh(); a = await open()
a.event('later'); await pass(10_000_000)
const gaps = a.heard.slice(1).map((h, i) => Math.round((h.at - a.heard[i].at) / 1000))
says(`unanswered it comes again, pauses double up to an hour: ${gaps.slice(0, 9).join(' ')}`, gaps.slice(0, 8).join(' ') === '30 60 120 240 480 960 1920 3600')
a.ack()
says('sent forgets', entries().length === 0)
process.exit(failed ? 1 : 0)
