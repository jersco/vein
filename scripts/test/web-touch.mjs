// Touches the Gallery with a finger in a browser, as the fast tests cannot: they do not run the browser's own part of
// Vein.
//   node scripts/test/web-touch.mjs build/web/gallery [6]
// A number makes the computer that many times slower: a flick must go on there too.
// A flicked page must follow the finger, go on by itself in even steps and come to rest. A slider must go with a
// finger and leave the page alone. A held row must lift and be carried. Ctrl and the wheel must pinch what can be
// pinched, and leave the rest to the browser.
import http from 'node:http'
import { existsSync, readFileSync } from 'node:fs'
import { extname, join, resolve } from 'node:path'
import { browser } from '../../pkg/testing/browser.mjs'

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
const broken = []
const slower = Number(process.argv[3] ?? 1)

/** Runs in the page before anything of Vein's does: writes down how what is on screen moves from frame to frame. */
const watch = () => {
    let memory = null, at = 0, before = new Map()
    window.moved = []
    window.values = {}
    window.frames = window.knocks = 0
    const nodes = (first, count, bytes) => {
        const view = new DataView(memory.buffer), text = (p, n) => n ? new TextDecoder().decode(new Uint8Array(memory.buffer, bytes + p, n)) : ''
        return Array.from({ length: count }, (_, i) => {
            const p = first + i * 64, u = (o) => view.getUint32(p + o, true), f = (o) => view.getFloat32(p + o, true)
            return { id: view.getBigUint64(p, true), y: f(20), w: f(24), h: f(28), label: text(u(32), u(36)), value: text(u(40), u(44)) }
        })
    }
    // The frame's nodes, as a screen reader is told them: those that kept their size moved by how far they scrolled.
    const told = (first, count, bytes) => {
        if (count < 2) return
        window.frames++
        const now = new Map(), by = []
        for (const n of nodes(first, count, bytes)) {
            now.set(n.id, n)
            window.values[n.label] = n.value
            const old = before.get(n.id)
            if (old && old.h === n.h && old.w === n.w) by.push(n.y - old.y)
        }
        before = now
        window.now = now
        by.sort((a, b) => a - b)
        const middle = by[by.length >> 1] ?? 0
        if (Math.abs(middle) > 0.05) window.moved.push({ at, by: middle })
    }
    for (const name of ['instantiate', 'instantiateStreaming']) {
        const real = WebAssembly[name]
        WebAssembly[name] = async (source, imports) => {
            for (const space of Object.values(imports ?? {})) {
                const update = space.blood_ui_a11y_update
                if (update) space.blood_ui_a11y_update = (...a) => { told(a[1] >>> 0, a[2] >>> 0, a[5] >>> 0); return update(...a) }
            }
            const r = await real.call(WebAssembly, source, imports)
            const inside = (r.instance ?? r).exports
            memory = inside.memory
            const exports = new Proxy({}, { get: (_, key) => key === 'blood_ios_event'
                ? (...a) => {
                    at = Number(a[5]) / 1e6
                    const answer = inside[key](...a)
                    if (Number(answer & 128n)) window.knocks++
                    return answer
                }
                : inside[key] })
            const instance = Object.create(r.instance ?? r, { exports: { value: exports } })
            return r.instance ? { module: r.module, instance } : instance
        }
    }
}

async function open() {
    const context = await chromium.newContext({ viewport: { width: 402, height: 874 }, hasTouch: true, isMobile: true })
    const page = await context.newPage()
    page.on('pageerror', (e) => broken.push(e.message))
    await page.addInitScript(watch)
    await page.goto(`http://localhost:${server.address().port}/`)
    await page.waitForFunction(() => window.frames > 0, null, { timeout: 60000 })
    await page.waitForTimeout(1500)
    const cdp = await context.newCDPSession(page)
    // The finger has times of its own, 10 ms from one place to the next, however long the computer takes to pass it on.
    let time = 0
    const touch = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, timestamp: time, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] })
    const finger = {
        down: (x, y) => { time = Date.now() / 1000; return touch('touchStart', x, y) },
        async move(x, y) { time += 0.01; await touch('touchMove', x, y); await page.waitForTimeout(10) },
        up: () => { time += 0.01; return touch('touchEnd') },
    }
    if (slower > 1) await cdp.send('Emulation.setCPUThrottlingRate', { rate: slower })
    const forget = () => page.evaluate(() => { window.moved = []; window.knocks = 0; window.then = new Map(window.now) })
    return { context, page, finger, forget }
}
/** At rest is when nothing moves for two seconds. A browser without a graphics card takes many times longer to get there. */
async function rest(page) {
    const from = Date.now()
    let count = -1, quiet = Date.now()
    while (Date.now() - quiet < 2000 && Date.now() - from < 90000) {
        await page.waitForTimeout(200)
        const now = await page.evaluate(() => window.moved.length)
        if (now !== count) { count = now; quiet = Date.now() }
    }
    return Date.now() - quiet >= 2000
}

const checks = []
// A flick.
{
    const { context, page, finger, forget } = await open()
    await forget()
    // When the finger lets go is written down in the page: asking for it here would let the finger rest first.
    await page.evaluate(() => addEventListener('pointerup', () => { window.letGo = window.moved.length }, { capture: true, once: true }))
    await finger.down(200, 700)
    for (let y = 690; y >= 600; y -= 6) await finger.move(200, y)
    await finger.up()
    const rests = await rest(page)
    const [dragged, flung] = await page.evaluate(() => [window.letGo, window.moved.slice(window.letGo)])
    // How far the steps of the fling are from their average, by the time given to Blood. A missed refresh counts as two.
    const steps = flung.slice(1).map((e, i) => e.at - flung[i].at).filter((d) => d > 0)
    const one = [...steps].sort((a, b) => a - b)[steps.length >> 1] ?? 0
    const uneven = Math.max(0, ...steps.map((d) => Math.abs(d / one - Math.max(1, Math.round(d / one))) * one))
    // Slower than 30 frames a second, the refreshes themselves are uneven: that says nothing about Vein.
    const even = one > 0 && (one > 34 || slower > 1 || uneven < 1.5)
    checks.push(
        [`a flick follows the finger (${dragged} steps)`, dragged >= 3],
        [`it goes on when the finger lets go (${flung.length} steps)`, flung.length >= 5],
        [`every step is as long as the others (${one.toFixed(1)} ms, off by ${uneven.toFixed(2)} ms at most${one > 34 ? ': too slow here to judge' : ''})`, even],
        ['it comes to rest', rests])
    await context.close()
}
// A slider in a page that scrolls.
{
    const { context, page, finger, forget } = await open()
    const value = () => page.evaluate(() => window.values.Volume)
    const before = await value()
    await forget()
    await finger.down(170, 636)
    for (let x = 180; x <= 310; x += 10) await finger.move(x, 636 + (x - 170) / 20)
    await finger.up()
    await rest(page)
    const after = await value()
    checks.push(
        [`a slider goes with the finger (${before} to ${after})`, before !== undefined && before !== after],
        ['the page under it stays', await page.evaluate(() => window.moved.length === 0)])
    await context.close()
}
// Holding a row of a list that is put in order.
{
    const { context, page, finger, forget } = await open()
    // Pressed as a screen reader does, by name: where a row stands changes with every row above it.
    for (const name of ['Lists', 'Order']) { await page.getByRole('button', { name, exact: true }).dispatchEvent('click'); await page.waitForTimeout(1500) }
    const there = await page.getByRole('button', { name: 'Move down' }).count() > 0
    await forget()
    await finger.down(200, 160)
    await page.waitForTimeout(800)
    const knocked = await page.evaluate(() => window.knocks)
    for (let y = 168; y <= 272; y += 8) await finger.move(200, y)
    await page.waitForTimeout(300)
    // What went furthest from where it was: the row under the finger.
    const carried = await page.evaluate(() => Math.max(0, ...[...window.now].map(([id, n]) => Math.abs(n.y - (window.then.get(id)?.y ?? n.y)))))
    await finger.up()
    await rest(page)
    checks.push(
        ['the page of rows to put in order opens', there],
        ['a finger held still is a long press', knocked > 0],
        [`the row it holds is carried along (${carried.toFixed(0)} points)`, carried > 60])
    await context.close()
}
// A trackpad's pinch, which a browser tells as Ctrl and the wheel. No finger is down.
{
    const { context, page } = await open()
    await page.evaluate(() => addEventListener('wheel', (e) => { window.took = e.defaultPrevented }))
    const pinch = async (y) => {
        await page.mouse.move(200, y)
        await page.keyboard.down('Control')
        for (let i = 0; i < 6; i++) { await page.mouse.wheel(0, -20); await page.waitForTimeout(16) }
        await page.keyboard.up('Control')
        await page.waitForTimeout(1200)
        return page.evaluate(() => window.took)
    }
    const elsewhere = await pinch(300)
    for (const name of ['Lists', 'Pictures']) { await page.getByRole('button', { name }).click({ force: true }); await page.waitForTimeout(1500) }
    const place = await page.evaluate(() => [...window.now.values()].find((n) => n.label === 'Hills to look into'))
    const clip = { x: 24, y: place.y + 8, width: 340, height: 200 }
    const before = await page.screenshot({ clip })
    const taken = await pinch(place.y + 110)
    const after = await page.screenshot({ clip, path: process.env.PINCHED })
    checks.push(
        ['Ctrl and the wheel zoom a picture that can be pinched', taken === true && !before.equals(after)],
        ['elsewhere they are left to the browser', elsewhere === false])
    await context.close()
}
checks.unshift([`the page loads without an error${broken.length ? ': ' + broken[0] : ''}`, broken.length === 0])
for (const [what, ok] of checks) console.log(`${ok ? '✓' : '✗'} ${what}`)
await chromium.close()
server.close()
process.exit(checks.every(([, ok]) => ok) ? 0 : 1)
