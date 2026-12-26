// What saving costs on the web. It judges any host.js by what it does: how long the page's thread is held by a save,
// how long a start takes, and what a busy app writes. From BloodApp, after `sh scripts/test/saving/run.sh web`:
//   node scripts/test/saving/measure.mjs build/web/savingapp [held start busy]      SLOW=6 RUNS=5 MB=0.1,1.2,5,20
import http from 'node:http'
import { execSync } from 'node:child_process'
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { extname, join, resolve } from 'node:path'

const require = createRequire(join(process.cwd(), 'x.js'))
let playwright
try { playwright = require(process.env.PLAYWRIGHT ?? 'playwright') } catch { playwright = require(join(execSync('npm root -g', { encoding: 'utf8' }).trim(), 'playwright')) }

const root = resolve(process.argv[2] ?? 'build/web/savingapp')
const parts = process.argv.length > 3 ? process.argv.slice(3) : ['held', 'start', 'busy']
const slow = Number(process.env.SLOW ?? 1), runs = Number(process.env.RUNS ?? 5)
const sizes = (process.env.MB ?? '0.1,1.2,5,20').split(',').map(Number)
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    if (q.url.startsWith('/blank')) { r.writeHead(200, { 'content-type': 'text/html' }); return r.end('<!doctype html>blank') }
    let file = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    if (!existsSync(file) || statSync(file).isDirectory()) file = join(root, 'index.html')
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)
const site = `http://localhost:${server.address().port}`
const OLD = 'blood:com.example.saving'
const browser = await playwright.chromium.launch()
const median = (x) => [...x].sort((a, b) => a - b)[x.length >> 1]
const round = (x) => +x.toFixed(1)
const spread = (x) => x.length ? { median: round(median(x)), min: round(Math.min(...x)), max: round(Math.max(...x)) } : null
const results = []
const say = (r) => { results.push({ slow, ...r }); console.log(JSON.stringify({ slow, ...r })) }

/** A state of about that many megabytes, as tasks. */
const state = (mb) => {
    const tasks = Array.from({ length: Math.round(mb * 1048576 / 70) }, (_, i) => ({ id: i + 1, text: `a note about something, number ${i}`, done: i % 3 === 0 }))
    return JSON.stringify({ n: 0, until: 0, left: 0, filler: '', tasks })
}
/** Notes each write: when its call returned on the page's thread, and how much. */
const watch = () => {
    const W = window.W = { writes: [], refused: 0, long: [] }
    new PerformanceObserver((l) => { for (const e of l.getEntries()) W.long.push(e.duration) }).observe({ entryTypes: ['longtask'] })
    const put = IDBObjectStore.prototype.put
    IDBObjectStore.prototype.put = function (value, key) {
        const r = put.call(this, value, key)
        if (key === 'data') W.writes.push({ end: performance.now(), bytes: value.byteLength })
        return r
    }
    const set = Storage.prototype.setItem
    Storage.prototype.setItem = function (key, value) {
        try { set.call(this, key, value) } catch (e) { if (key === 'blood:com.example.saving') W.refused++; throw e }
        if (key === 'blood:com.example.saving') W.writes.push({ end: performance.now(), bytes: value.length })
    }
}

async function context() {
    const c = await browser.newContext({ viewport: { width: 390, height: 844 } })
    await c.addInitScript(watch)
    return c
}
async function open(c) {
    const page = await c.newPage()
    if (slow > 1) await (await c.newCDPSession(page)).send('Emulation.setCPUThrottlingRate', { rate: slow })
    await page.goto(`${site}/`)
    await page.waitForFunction(() => window.blood && performance.getEntriesByName('blood:frame').length, null, { timeout: 600000 })
    return page
}
/** Gives the running app a state of its own, whatever the browser can keep. */
const load = (page, text) => page.evaluate((text) => {
    const v = window.blood
    v.code.blood_ios_close(v.handle)
    v.open(new TextEncoder().encode(text))
    v.redraw()
}, text)

/** A tap that changes the state: how long the page's thread is held until the write has been handed over. */
async function held() {
    for (const mb of sizes) {
        const c = await context(), page = await open(c)
        await load(page, state(mb))
        await page.waitForTimeout(1500)
        await page.evaluate(() => { const v = window.blood, saved = v.saved.bind(v); v.saved = () => { window.W.began = performance.now(); return saved() } })
        const ms = [], tasks = []
        let refused = 0, bytes = 0
        for (let i = 0; i < runs; i++) {
            await page.evaluate(() => { const W = window.W; W.writes.length = 0; W.long.length = 0; W.refused = 0 })
            await page.keyboard.press('Enter')
            await page.waitForFunction(() => window.W.writes.length || window.W.refused, null, { timeout: 120000 })
            await page.waitForTimeout(1300)
            const got = await page.evaluate(() => { const W = window.W; return { ms: (W.writes[0]?.end ?? NaN) - W.began, bytes: W.writes[0]?.bytes ?? 0, refused: W.refused, long: Math.max(0, ...W.long) } })
            if (got.refused) refused++
            else { ms.push(got.ms); bytes = got.bytes }
            tasks.push(got.long)
        }
        say({ part: 'held', mb, msHeld: spread(ms), msLongestTask: spread(tasks), writtenChars: bytes, refused: `${refused}/${runs}` })
        await c.close()
    }
}

/** From the address to the first frame, with that much kept. */
async function start() {
    for (const mb of [0, ...sizes]) {
        const all = []
        let kept = true, where
        const c = await context()
        // What the app itself keeps is what the next start reads: it is made to keep it.
        let page = await open(c)
        await load(page, state(mb))
        await page.waitForTimeout(1200)
        await page.evaluate(() => { window.W.writes.length = 0; window.W.refused = 0 })
        await page.keyboard.press('Enter')
        await page.waitForFunction(() => window.W.writes.length || window.W.refused, null, { timeout: 120000 })
        await page.waitForTimeout(1500)
        kept = await page.evaluate(() => !window.W.refused)
        await page.close()
        if (kept) for (let i = 0; i < runs; i++) {
            page = await open(c)
            const got = await page.evaluate(() => ({ first: performance.getEntriesByName('blood:frame')[0].startTime, n: JSON.parse(new TextDecoder().decode(window.blood.saved())).tasks.length }))
            all.push(got.first)
            where = got.n
            await page.close()
        }
        say({ part: 'start', mb, tasksBack: where, msToFirstFrame: spread(all), kept })
        await c.close()
    }
}

/** A tap every 30 ms for five seconds: what is written for it. */
async function busy() {
    for (const mb of sizes) {
        const c = await context(), page = await open(c)
        await load(page, state(mb))
        await page.waitForTimeout(1500)
        await page.evaluate(() => { const W = window.W; W.writes.length = 0; W.long.length = 0; W.refused = 0 })
        const began = Date.now()
        let taps = 0
        while (Date.now() - began < 5000) { await page.keyboard.press('Enter'); taps++; await page.waitForTimeout(30) }
        const seconds = (Date.now() - began) / 1000
        const got = await page.evaluate(() => { const W = window.W; return { writes: W.writes.length, chars: W.writes.reduce((a, w) => a + w.bytes, 0), refused: W.refused, held: W.long.reduce((a, b) => a + b, 0) } })
        say({ part: 'busy', mb, seconds: round(seconds), taps, writes: got.writes, refused: got.refused, mbWrittenPerHour: Math.round(got.chars / 1048576 / seconds * 3600), msInLongTasksPerSecond: round(got.held / seconds) })
        await c.close()
    }
}

const all = { held, start, busy }
for (const p of parts) { try { await all[p]() } catch (e) { say({ part: p, failed: String(e.message).split('\n')[0] }) } }
mkdirSync('.run/out', { recursive: true })
writeFileSync(`.run/out/${process.env.NAME ?? 'measure'}-x${slow}.json`, JSON.stringify(results, null, 1))
await browser.close()
server.close()
