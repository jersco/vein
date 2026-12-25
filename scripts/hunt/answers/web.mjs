// What an answer costs on the web, on the real app and the real host.js, seen from outside: every call into Blood is
// timed, and the screen is on screen when a refresh's call returns.
//   node scripts/hunt/answers/web.mjs build/web/answers [sqlite stream single tap]     (run.sh builds first)
// SLOW=6 (CPU throttle)  RUNS=5  OUT=folder  CASES=insert:1000:100,chain:1000:100
import http from 'node:http'
import { existsSync, readFileSync, mkdirSync, writeFileSync } from 'node:fs'
import { extname, join, resolve } from 'node:path'
import { browser } from '../../../pkg/testing/browser.mjs'

const root = resolve(process.argv[2] ?? 'build/web/answers')
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    const path = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    const file = path.endsWith('/') ? path + 'index.html' : path
    if (!existsSync(file)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)

const slow = Number(process.env.SLOW ?? 1), runs = Number(process.env.RUNS ?? 5), out = process.env.OUT ?? '.run/out'
mkdirSync(out, { recursive: true })
const parts = process.argv.slice(3).length ? process.argv.slice(3) : ['sqlite', 'stream', 'single', 'tap']
const KEY = 'blood:com.example.answers'
const TICK = 1, ANSWER = 258, TOUCH = 264, UP = 2

/** Runs in the page before Vein: seeds the saved state, and notes each call into Blood and what the app reports. */
const watch = ({ key, state }) => {
    const S = window.S = { events: [], report: [], ups: [] }
    const real = Storage.prototype.setItem
    const bytes = new TextEncoder().encode(state)
    let text = ''
    for (let i = 0; i < bytes.length; i += 8192) text += String.fromCharCode(...bytes.subarray(i, i + 8192))
    real.call(localStorage, key, btoa(text))
    Storage.prototype.setItem = function (k, v) {
        real.call(this, k, v)
        const s = atob(v), i = s.lastIndexOf('"report":[')
        if (i >= 0) { try { S.report = JSON.parse(s.slice(i + 9, s.indexOf(']', i) + 1)) } catch {} }
    }
    addEventListener('pointerup', (e) => S.ups.push(e.timeStamp), true)
    for (const name of ['instantiate', 'instantiateStreaming']) {
        const make = WebAssembly[name]
        WebAssembly[name] = async (source, imports) => {
            const r = await make.call(WebAssembly, source, imports)
            const inst = r.instance ?? r, inside = inst.exports
            const exports = new Proxy({}, {
                get: (_, k) => k === 'blood_ios_event' ? (...a) => { const t = performance.now(); const n = inside[k](...a); S.events.push({ k: a[1], m: a[2], t, ms: performance.now() - t }); return n } : inside[k],
            })
            const made = Object.create(inst, { exports: { value: exports } })
            return r.instance ? { module: r.module, instance: made } : made
        }
    }
}

const chromium = await browser()
const sorted = (x) => [...x].sort((a, b) => a - b)
const at = (x, q) => { const s = sorted(x); return s.length ? s[Math.min(s.length - 1, Math.floor(s.length * q))] : 0 }
const f = (x) => +x.toFixed(1)
const spread = (x) => ({ median: f(at(x, 0.5)), min: f(Math.min(...x)), max: f(Math.max(...x)) })
const tasks = (n) => Array.from({ length: n }, (_, i) => ({ id: i + 1, text: `a note about something, number ${i}`, done: i % 3 === 0 }))

async function open(o) {
    const context = await chromium.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true })
    const page = await context.newPage()
    const errors = []
    page.on('pageerror', (e) => errors.push(e.message))
    page.on('console', (m) => { if (m.type() === 'error' || m.type() === 'warning') errors.push(m.text()) })
    await page.addInitScript(watch, { key: KEY, state: JSON.stringify({ mode: '', n: 0, shown: 0, report: [], pokes: 0, ...o, tasks: tasks(o.shown ?? 0) }) })
    if (slow > 1) { const cdp = await context.newCDPSession(page); await cdp.send('Emulation.setCPUThrottlingRate', { rate: slow }) }
    await page.goto(`http://localhost:${server.address().port}/`)
    await page.waitForFunction(() => window.blood && performance.getEntriesByName('blood:frame').length, null, { timeout: 180000 })
    return { context, page, errors }
}

const results = []
const say = (r) => { results.push(r); console.log(JSON.stringify(r)) }

/** Many answers of the database: how long until the last is handled and on screen, and how the screen went on meanwhile. */
async function sqlite() {
    const cases = (process.env.CASES ?? 'insert:1000,insert:1000:100,insert:1000:1000,insert:10000:100,chain:1000:100').split(',').map((c) => c.split(':').map((x, i) => i ? Number(x) : x))
    for (const [mode, n, shown = 0] of cases) {
        const ms = [], screen = [], frames = [], gap = []
        let errors = []
        for (let i = 0; i < (n >= 10000 ? Math.min(runs, 3) : runs); i++) {
            const got = await open({ mode, n, shown })
            await got.page.waitForFunction(() => window.S.report.length >= 1, null, { timeout: 600000, polling: 100 })
            await got.page.waitForTimeout(1500)
            const S = await got.page.evaluate(() => window.S)
            await got.context.close()
            errors = got.errors
            ms.push(Number(/ms=(\d+)/.exec(S.report[0])?.[1] ?? NaN))
            // The first answer is the table's: the inserts' own answers follow it.
            const answers = S.events.filter((e) => e.k === ANSWER).slice(-n - 1), first = answers[0], last = answers.at(-1)
            const ticks = S.events.filter((e) => e.k === TICK && e.t >= first.t)
            const after = ticks.find((e) => e.t >= last.t)
            screen.push(after.t + after.ms - first.t)
            const during = [first.t, ...ticks.filter((e) => e.t <= last.t).map((e) => e.t + e.ms), after.t + after.ms]
            frames.push(during.length - 2)
            gap.push(Math.max(...during.slice(1).map((t, i) => t - during[i])))
        }
        say({ part: 'sqlite', mode, rows: n, shownOnScreen: shown, msHandled: spread(ms), msOnScreen: spread(screen), framesMeanwhile: spread(frames), longestMsWithoutAFrame: spread(gap), errors: errors.slice(0, 2) })
    }
}

/** A sensor at 100 answers a second, from a worker, so that each comes as a task of its own, however busy the page
 *  is. `window.feed(secs)` starts it; `window.sent` has when each was sent, `window.total` how many once it stopped. */
const feed = () => {
    window.feed = (secs) => {
        const code = `let n = 0; const t0 = performance.now(); const run = setInterval(() => { const due = Math.floor(Math.min(performance.now() - t0, ${secs} * 1000) / 10); while (n < due) postMessage([++n, performance.timeOrigin + performance.now()]); if (due >= ${secs} * 100) { clearInterval(run); postMessage([0, n]) } }, 4)`
        const worker = new Worker(URL.createObjectURL(new Blob([code], { type: 'text/javascript' })))
        window.sent = []
        window.total = null
        worker.onmessage = ({ data: [n, at] }) => {
            if (!n) { window.total = at; return }
            window.sent.push(at - performance.timeOrigin)
            window.blood.native.deliver(0n, 'sensor', 'read', (w) => w.int(n))
        }
        return worker
    }
}

async function stream() {
    for (const shown of [100, 1000]) {
        const all = []
        let errors = []
        for (let i = 0; i < Math.min(runs, 3); i++) {
            const got = await open({ shown })
            await got.page.waitForTimeout(1500)
            await got.page.evaluate(feed)
            await got.page.evaluate(() => { window.S.events.length = 0; window.t0 = performance.now(); window.worker = window.feed(5) })
            await got.page.waitForFunction((answer) => window.total !== null && window.S.events.filter((e) => e.k === answer).length >= window.total, ANSWER, { timeout: 300000, polling: 500 })
            await got.page.waitForTimeout(1000)
            const r = await got.page.evaluate(() => { window.worker.terminate(); return { t0: window.t0, sent: window.sent, events: window.S.events } })
            await got.context.close()
            errors = got.errors
            const stop = r.t0 + 5000
            const answers = r.events.filter((e) => e.k === ANSWER), ticks = r.events.filter((e) => e.k === TICK)
            let t = 0
            const lag = answers.map((a, i) => { while (t < ticks.length && ticks[t].t < a.t + a.ms) t++; return t < ticks.length ? ticks[t].t + ticks[t].ms - r.sent[i] : NaN }).filter((x) => !Number.isNaN(x))
            const inside = r.events.filter((e) => e.t >= r.t0 && e.t < stop)
            all.push({
                sent: r.sent.length, handledIn5s: inside.filter((e) => e.k === ANSWER).length,
                framesPerSecond: f(inside.filter((e) => e.k === TICK).length / 5),
                mainThreadBusyPercent: f(100 * inside.reduce((a, e) => a + e.ms, 0) / 5000),
                msFromSentToScreenMedian: f(at(lag, 0.5)), msFromSentToScreen95: f(at(lag, 0.95)),
            })
        }
        const of = (k) => spread(all.map((a) => a[k]))
        say({ part: 'stream', shownOnScreen: shown, sent: of('sent'), handledIn5s: of('handledIn5s'), framesPerSecond: of('framesPerSecond'), mainThreadBusyPercent: of('mainThreadBusyPercent'), msFromSentToScreenMedian: of('msFromSentToScreenMedian'), msFromSentToScreen95: of('msFromSentToScreen95'), errors: errors.slice(0, 2) })
    }
}

/** One answer alone: from when it comes to when the screen shows it, and the work the main thread does for it. */
async function single() {
    for (const shown of [100, 1000]) {
        const { context, page, errors } = await open({ shown })
        await page.waitForTimeout(1500)
        const got = []
        for (let i = 0; i < runs * 8; i++) {
            got.push(await page.evaluate(({ tick, answer, n }) => new Promise((ok) => {
                const S = window.S
                S.events.length = 0
                const t = performance.now()
                window.blood.native.deliver(0n, 'sensor', 'read', (w) => w.int(n))
                const look = () => {
                    const a = S.events.find((e) => e.k === answer), drawn = a && S.events.find((e) => e.k === tick && e.t >= a.t + a.ms)
                    if (drawn) ok({ ms: drawn.t + drawn.ms - t, work: a.ms + drawn.ms })
                    else requestAnimationFrame(look)
                }
                requestAnimationFrame(look)
            }), { tick: TICK, answer: ANSWER, n: i + 1 }))
            await page.waitForTimeout(40)
        }
        await context.close()
        say({ part: 'single', shownOnScreen: shown, msToScreen: spread(got.map((g) => g.ms)), msOfWork: spread(got.map((g) => g.work)), errors: errors.slice(0, 2) })
    }
}

/** A tap, alone and while the sensor runs: from the finger leaving to the screen that shows what it did. The sensor is
 *  started anew 300 ms before each tap: on a page that cannot keep up, what waits in line would grow without end. */
async function tap() {
    for (const shown of [100, 1000]) {
        for (const streaming of [false, true]) {
            const { context, page, errors } = await open({ shown })
            await page.waitForTimeout(1500)
            const where = await page.evaluate(() => { const n = window.blood.nodes.find((n) => n.label === 'Poke'); return [n.x + n.w / 2, n.y + n.h / 2] })
            await page.evaluate(feed)
            const got = []
            for (let i = 0; i < runs * 4; i++) {
                if (streaming) { await page.evaluate(() => { window.feeding = window.feed(600) }); await page.waitForTimeout(300) }
                await page.evaluate(() => { window.S.events.length = 0; window.S.ups.length = 0 })
                await page.mouse.click(...where)
                const ms = await page.waitForFunction(({ touch, up }) => { const S = window.S, t = S.ups[0], e = t && S.events.find((e) => e.k === touch && (e.m & 7) === up && e.t >= t); return e ? e.t + e.ms - t : 0 }, { touch: TOUCH, up: UP }, { timeout: 120000 })
                got.push(await ms.jsonValue())
                if (streaming) await page.evaluate(() => window.feeding.terminate())
                await page.waitForTimeout(400)
            }
            await context.close()
            say({ part: 'tap', shownOnScreen: shown, sensor: streaming, msToScreen: { ...spread(got), p95: f(at(got, 0.95)) }, errors: errors.slice(0, 2) })
        }
    }
}

const all = { sqlite, stream, single, tap }
for (const p of parts) { try { await all[p]() } catch (e) { say({ part: p, failed: String(e.message).split('\n')[0] }) } }
writeFileSync(join(out, `web-x${slow}.json`), JSON.stringify(results, null, 1))
await chromium.close()
server.close()
