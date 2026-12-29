// Touches the Gallery with a finger in a browser (VEIN_BROWSER says which), as the fast tests cannot: they do not run the browser's own part of
// Vein.
//   node scripts/test/web-touch.mjs build/web/gallery [6]
// A number makes the computer that many times slower: a flick must go on there too.
// A flicked page must follow the finger, go on by itself in even steps and come to rest. A slider must go with a
// finger and leave the page alone. A held row must lift and be carried. Ctrl and the wheel must pinch what can be
// pinched, and leave the rest to the browser.
import http from 'node:http'
import { existsSync, readFileSync } from 'node:fs'
import { extname, join, resolve } from 'node:path'
import { browser, kind } from '../../pkg/testing/browser.mjs'

const root = resolve(process.argv[2] ?? 'build/web/gallery')
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    const path = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    const file = path.endsWith('/') ? path + 'index.html' : path
    if (!existsSync(file)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)
const engine = await browser()
// Only Chromium lets a test put a real finger on the screen, and slow the computer down.
const real = kind === 'chromium'
if (!real) console.log(`In ${kind} the finger is pointer events that the page makes itself, as Playwright cannot touch there: the browser's own touch handling is not tried.`)
const broken = []
const slower = Number(process.argv[3] ?? 1)
if (slower > 1 && !real) console.log(`${kind} cannot be slowed down: it runs at full speed.`)

/** Runs in the page before anything of Vein's does: writes down how what is on screen moves from frame to frame. */
const watch = () => {
    let memory = null, at = 0, refresh = false, before = new Map()
    window.moved = []
    window.values = {}
    window.frames = window.knocks = 0
    const nodes = (first, count, bytes) => {
        const view = new DataView(memory.buffer), text = (p, n) => n ? new TextDecoder().decode(new Uint8Array(memory.buffer, bytes + p, n)) : ''
        return Array.from({ length: count }, (_, i) => {
            const p = first + i * 64, u = (o) => view.getUint32(p + o, true), f = (o) => view.getFloat32(p + o, true)
            return { id: view.getBigUint64(p, true), y: f(20), w: f(24), h: f(28), label: text(u(32), u(36)), value: text(u(40), u(44)), flags: view.getUint8(p + 57) }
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
        if (Math.abs(middle) > 0.05) window.moved.push({ at, by: middle, refresh })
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
                    refresh = Number(a[1]) === 1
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

/** A finger the page makes itself. A made-up pointer cannot be captured, so asking for that is let pass. */
function made(page) {
    // Moves are made in the page, 10 ms apart: asking from here for each one would make a slow finger of it.
    const send = (all) => page.evaluate(async (all) => {
        for (const [type, x, y] of all) {
            if (type === 'pointerdown') window.under = document.elementFromPoint(x, y)
            const button = type === 'pointermove' ? -1 : 0, buttons = type === 'pointerup' ? 0 : 1
            window.under.dispatchEvent(new PointerEvent(type, { pointerId: 7, pointerType: 'touch', isPrimary: true, bubbles: true, cancelable: true, composed: true, clientX: x, clientY: y, button, buttons }))
            if (type === 'pointermove') await new Promise((done) => setTimeout(done, 10))
        }
    }, all)
    let at = [0, 0]
    return {
        down: (x, y) => send([['pointerdown', at[0] = x, at[1] = y]]),
        move: (x, y) => send([['pointermove', at[0] = x, at[1] = y]]),
        rest: (ms) => page.waitForTimeout(ms),
        up: () => send([['pointerup', ...at]]),
        /** Down at the first place, on to each of the others, and up. */
        swipe: (places) => send([['pointerdown', ...places[0]], ...places.slice(1).map((p) => ['pointermove', ...p]), ['pointerup', ...places.at(-1)]]),
    }
}

async function open(mouse = false) {
    // Playwright's Firefox has no phone to be, and sends a page with touch no pointer events for its mouse, so the page
    // that a mouse is used on has no touch there. A phone's page of Safari's engine takes no wheel.
    const context = await engine.newContext({ viewport: { width: 402, height: 874 }, hasTouch: !(mouse && kind === 'firefox'), ...(kind !== 'firefox' && { isMobile: !(mouse && kind === 'webkit') }) })
    const page = await context.newPage()
    page.on('pageerror', (e) => broken.push(e.message))
    await page.addInitScript(watch)
    if (!real) await page.addInitScript(() => {
        const capture = Element.prototype.setPointerCapture
        Element.prototype.setPointerCapture = function (id) { if (id !== 7) capture.call(this, id) }
    })
    await page.goto(`http://localhost:${server.address().port}/`)
    await page.waitForFunction(() => window.frames > 0, null, { timeout: 60000 })
    await page.waitForTimeout(1500)
    const forget = () => page.evaluate(() => { window.moved = []; window.knocks = 0; window.then = new Map(window.now) })
    if (!real) return { context, page, finger: made(page), forget }
    const cdp = await context.newCDPSession(page)
    // The finger has times of its own, 10 ms from one place to the next, however long the computer takes to pass it on.
    let time = 0
    const touch = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, timestamp: time, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] })
    const finger = {
        down: (x, y) => { time = Date.now() / 1000; return touch('touchStart', x, y) },
        async move(x, y) { time += 0.01; await touch('touchMove', x, y); await page.waitForTimeout(10) },
        /** Stays down where it is, and its own clock goes on too. */
        async rest(ms) { await page.waitForTimeout(ms); time += ms / 1000 },
        up: () => { time += 0.01; return touch('touchEnd') },
        async swipe(places) {
            await finger.down(...places[0])
            for (const p of places.slice(1)) await finger.move(...p)
            await finger.up()
        },
    }
    if (slower > 1) await cdp.send('Emulation.setCPUThrottlingRate', { rate: slower })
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
    await page.evaluate(() => { window.refreshes = []; const next = (t) => { window.refreshes.push(t); if (window.refreshes.length < 900) requestAnimationFrame(next) }; requestAnimationFrame(next) })
    await finger.swipe([[200, 700], ...Array.from({ length: 16 }, (_, i) => [200, 690 - i * 6])])
    const rests = await rest(page)
    const [dragged, flung] = await page.evaluate(() => [window.letGo, window.moved.slice(window.letGo)])
    // How far the steps of the fling are from their average, by the time given to Blood. A missed refresh counts as two.
    // From refresh to refresh: the finger that lets go has a time of its own, somewhere between two of them.
    const drawn = flung.filter((e) => e.refresh)
    const steps = drawn.slice(1).map((e, i) => e.at - drawn[i].at).filter((d) => d > 0)
    const one = [...steps].sort((a, b) => a - b)[steps.length >> 1] ?? 0
    const off = (all, one) => Math.max(0, ...all.map((d) => Math.abs(d / one - Math.max(1, Math.round(d / one))) * one))
    const uneven = off(steps, one)
    // Slower than 30 frames a second, the refreshes themselves are uneven: that says nothing about Vein.
    // Without a screen a browser can have them milliseconds off, which Vein passes on: then there is
    // nothing to judge there either. So the browser's own refreshes during the fling are looked at. Blood is given the
    // time at which the screen shows a frame, one refresh after it began: the first step began that much earlier.
    const own = off(await page.evaluate(([from, to]) => {
        const at = window.refreshes.filter((t) => t >= from && t <= to)
        return at.slice(1).map((t, i) => t - at[i])
    }, [(drawn[0]?.at ?? 0) - one * 1.5, (drawn.at(-1)?.at ?? 0) + 1]), one || 1)
    // What Vein adds to the browser's own unevenness is judged: Safari's clock counts whole milliseconds, which alone
    // makes a step one longer or shorter.
    const even = one > 0 && (one > 34 || slower > 1 || own >= 1.5 || uneven - own < 1.5)
    // The glide starts at the pace it keeps: that frames were drawn only as the finger moved, maybe every other refresh,
    // says nothing of how long a refresh is (`seenAt` in host.js). A missed refresh counts as two here too.
    const pace = (all) => all.reduce((sum, d) => sum + d, 0) / all.reduce((sum, d) => sum + Math.max(1, Math.round(d / one)), 0)
    const early = steps.length >= 10 ? pace(steps.slice(5)) - pace(steps.slice(0, 5)) : 0
    checks.push(
        [`a flick follows the finger (${dragged} steps)`, dragged >= 3],
        [`it goes on when the finger lets go (${flung.length} steps)`, flung.length >= 5],
        [`every step is as long as the others (${one.toFixed(1)} ms, off by ${uneven.toFixed(2)} ms at most${one > 34 ? ': too slow here to judge' : ''}${own >= 1.5 ? `: not judged, as ${kind} without a screen refreshed ${own.toFixed(1)} ms unevenly meanwhile` : `, the browser by ${own.toFixed(2)}`})`, even],
        [`its first steps are as long as the later ones (${early.toFixed(2)} ms shorter${one > 34 || own >= 1.5 ? ', not judged here' : ''})`, one > 34 || slower > 1 || own >= 1.5 || Math.abs(early) < 0.3],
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
// Holding a row of a list that is put in order. It has a menu too, which the finger that goes on leaves behind.
{
    const { context, page, finger, forget } = await open()
    // Pressed as a screen reader does, by name: where a row stands changes with every row above it.
    const press = async (name) => { await page.getByRole('button', { name, exact: true }).dispatchEvent('click'); await page.waitForTimeout(1500) }
    await press('Lists')
    // Only what is on the screen is told, and the row may stand below it.
    // It rests before it lifts, so that the page stays where it was taken.
    await finger.swipe([[200, 640], ...Array.from({ length: 30 }, (_, i) => [200, Math.max(620 - i * 20, 340)])])
    await rest(page)
    await press('Order')
    const there = await page.getByRole('button', { name: 'Move down' }).count() > 0
    await forget()
    // The menu's line: a row's own offer of "Copy" to a screen reader is only as high as its words.
    const lines = () => page.evaluate(() => [...window.now.values()].filter((n) => n.label === 'Copy' && n.h > 30).length)
    await finger.down(200, 160)
    await finger.rest(800)
    const menu = await lines()
    const knocked = await page.evaluate(() => window.knocks)
    for (let y = 168; y <= 272; y += 8) await finger.move(200, y)
    await page.waitForTimeout(600)
    const left = await lines()
    // What went furthest from where it was: the row under the finger.
    const carried = await page.evaluate(() => Math.max(0, ...[...window.now].map(([id, n]) => Math.abs(n.y - (window.then.get(id)?.y ?? n.y)))))
    await finger.up()
    await rest(page)
    checks.push(
        ['the page of rows to put in order opens', there],
        ['a finger held still is a long press', knocked > 0],
        ['the row\'s menu opens under it', menu === 1],
        ['and closes as the finger goes on', left === 0],
        [`the row it holds is carried along (${carried.toFixed(0)} points)`, carried > 60])
    await context.close()
}
// A trackpad's pinch, which a browser tells as Ctrl and the wheel. No finger is down.
{
    const wheeled = async () => {
        const { context, page } = await open(true)
        await page.evaluate(() => addEventListener('wheel', (e) => { window.took = e.defaultPrevented }))
        const pinch = async (y) => {
            await page.mouse.move(200, y)
            await page.keyboard.down('Control')
            for (let i = 0; i < 6; i++) { await page.mouse.wheel(0, -20); await page.waitForTimeout(16) }
            await page.keyboard.up('Control')
            await page.waitForTimeout(1200)
            return page.evaluate(() => window.took)
        }
        return { context, page, pinch }
    }
    const { context, page, pinch } = await wheeled()
    for (const name of ['Lists', 'Pictures']) { await page.getByRole('button', { name, exact: true }).dispatchEvent('click'); await page.waitForTimeout(1500) }
    const place = await page.evaluate(() => [...window.now.values()].find((n) => n.label === 'Hills to look into'))
    const clip = { x: 24, y: place.y + 8, width: 340, height: 200 }
    // A mouse's wheel, without Ctrl: the page's over a picture at rest, and the picture's once it is zoomed.
    const box = () => page.evaluate(() => [...window.now.values()].find((n) => n.label === 'Zoom' && n.flags & 64))
    const notches = async (dy) => { await page.mouse.move(200, place.y + 110); await page.mouse.wheel(0, dy); await page.waitForTimeout(1500) }
    const rest = await box()
    await notches(240)
    const scrolled = await box()
    await notches(-240)
    const before = await page.screenshot({ clip })
    const taken = await pinch(place.y + 110)
    const after = await page.screenshot({ clip, path: process.env.PINCHED })
    const zoomed = await box()
    const told = await page.evaluate(() => { const e = document.querySelector('[role=slider][aria-label=Zoom]'); return e && ['valuetext', 'valuemin', 'valuemax', 'valuenow'].map((a) => e.getAttribute(`aria-${a}`)) })
    await notches(120)
    const farther = await page.screenshot({ clip })
    const held = await box()
    await page.keyboard.press('=')
    await page.waitForTimeout(1200)
    const keyed = await page.screenshot({ clip })
    await context.close()
    // On a page of its own: where Vein leaves them to the browser, a Firefox with a screen zooms that page.
    const other = await wheeled()
    const elsewhere = await other.pinch(300)
    await other.context.close()
    checks.push(
        ['Ctrl and the wheel zoom a picture that can be pinched', taken === true && !before.equals(after)],
        ['elsewhere they are left to the browser', elsewhere === false],
        ['a screen reader is told the picture can be zoomed', !!rest],
        [`and how large it is, between its ends: ${told}`, !!told && told[0] === `${told[3]}%` && +told[1] === 100 && +told[3] > 100 && +told[2] > +told[3]],
        ['a wheel over a picture at rest scrolls the page', !!scrolled && scrolled.y < rest.y - 50],
        ['and over a zoomed one zooms it, not the page', !!held && held.y === zoomed.y && !after.equals(farther)],
        ['the = key zooms the one picture on the screen', !farther.equals(keyed)])
}
checks.unshift([`the page loads without an error${broken.length ? ': ' + broken[0] : ''}`, broken.length === 0])
for (const [what, ok] of checks) console.log(`${ok ? '✓' : '✗'} ${what}`)
await engine.close()
server.close()
process.exit(checks.every(([, ok]) => ok) ? 0 : 1)
