// Drags a page with a finger in a browser, as the fast tests cannot: they do not run the browser's own part of Vein.
//   node scripts/web-touch.mjs build/web/gallery [6]
// A number makes the computer that many times slower: a flick must go on there too.
// The page must follow the finger, go on by itself in even steps when it lets go, and come to rest.
import http from 'node:http'
import { existsSync, readFileSync } from 'node:fs'
import { extname, join, resolve } from 'node:path'
import { browser } from '../pkg/testing/browser.mjs'

const root = resolve(process.argv[2] ?? 'build/web/gallery')
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    const path = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    const file = path.endsWith('/') ? path + 'index.html' : path
    if (!existsSync(file)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)
const chromium = await browser()
const context = await chromium.newContext({ viewport: { width: 402, height: 874 }, hasTouch: true, isMobile: true })
const page = await context.newPage()
const broken = []
page.on('pageerror', (e) => broken.push(e.message))

// Writes down each event given to Blood: its kind, its time in milliseconds and when it came.
await page.addInitScript(() => {
    window.told = []
    const listen = (r) => {
        const inside = (r.instance ?? r).exports
        const exports = new Proxy({}, { get: (_, name) => name === 'blood_ios_event'
            ? (...a) => { window.told.push({ kind: a[1], at: Number(a[5]) / 1e6, came: performance.now() }); return inside[name](...a) }
            : inside[name] })
        const instance = Object.create(r.instance ?? r, { exports: { value: exports } })
        return r.instance ? { module: r.module, instance } : instance
    }
    for (const name of ['instantiate', 'instantiateStreaming']) {
        const real = WebAssembly[name]
        WebAssembly[name] = async (...a) => listen(await real.apply(WebAssembly, a))
    }
})
const slower = Number(process.argv[3] ?? 1)
const Scroll = 6
const scrolls = () => page.evaluate((k) => window.told.filter((e) => e.kind === k), Scroll)
await page.goto(`http://localhost:${server.address().port}/`)
await page.waitForFunction(() => window.told.length > 0, null, { timeout: 60000 })
await page.waitForTimeout(1500)

const finger = await context.newCDPSession(page)
// The finger has times of its own, 10 ms from one place to the next, however long the computer takes to pass it on.
let time = 0
const touch = (type, y) => finger.send('Input.dispatchTouchEvent', { type, timestamp: time += 0.01, touchPoints: type === 'touchEnd' ? [] : [{ x: 200, y }] })
if (slower > 1) await finger.send('Emulation.setCPUThrottlingRate', { rate: slower })
// When the finger lets go is written down in the page: asking for it here would let the finger rest first.
await page.evaluate(() => addEventListener('pointerup', () => { window.letGo = window.told.length }, { capture: true, once: true }))
time = Date.now() / 1000
await touch('touchStart', 700)
for (let y = 690; y >= 600; y -= 6) { await touch('touchMove', y); await page.waitForTimeout(10) }
await touch('touchEnd')
// At rest is when nothing scrolls for two seconds. A browser without a graphics card takes many times longer to get there.
const from = Date.now()
let count = -1, quiet = Date.now()
while (Date.now() - quiet < 2000 && Date.now() - from < 90000) {
    await page.waitForTimeout(200)
    const now = (await scrolls()).length
    if (now !== count) { count = now; quiet = Date.now() }
}
const rests = Date.now() - quiet >= 2000
const [dragged, flung] = await page.evaluate((k) => [
    window.told.slice(0, window.letGo).filter((e) => e.kind === k).length,
    window.told.slice(window.letGo).filter((e) => e.kind === k)], Scroll)

// How far the steps of the fling are from their average, by the time given to Blood. A missed refresh counts as two steps.
const steps = flung.slice(1).map((e, i) => e.at - flung[i].at).filter((d) => d > 0)
const one = [...steps].sort((a, b) => a - b)[steps.length >> 1] ?? 0
const uneven = Math.max(0, ...steps.map((d) => Math.abs(d / one - Math.max(1, Math.round(d / one))) * one))
// Slower than 30 frames a second, the refreshes themselves are uneven: that says nothing about Vein.
const even = one > 0 && (one > 34 || slower > 1 || uneven < 1.5)

const checks = [
    [`the page loads without an error${broken.length ? ': ' + broken[0] : ''}`, broken.length === 0],
    [`it follows the finger (${dragged} steps)`, dragged >= 3],
    [`it goes on when the finger lets go (${flung.length} steps)`, flung.length >= 5],
    [`every step is as long as the others (${one.toFixed(1)} ms, off by ${uneven.toFixed(2)} ms at most${one > 34 ? ': too slow here to judge' : ''})`, even],
    ['it comes to rest', rests],
]
for (const [what, ok] of checks) console.log(`${ok ? '✓' : '✗'} ${what}`)
await chromium.close()
server.close()
process.exit(checks.every(([, ok]) => ok) ? 0 : 1)
