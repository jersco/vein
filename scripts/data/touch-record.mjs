// Writes down what a browser's host is told by a finger or a mouse, and what it tells Blood, as traces that
// `pkg/ui/ext/touch`'s tests replay. The Gallery's page of controls is what gets touched,
// with its list of mail and its list that is put in order.
//   node scripts/data/touch-record.mjs build/web/gallery new-traces.txt
// `pkg/ui/ext/touch/traces/web.txt` was taken from the web host as it was before the finger rules moved into Blood (commit
// cad82a9), so its `out` lines are what the old host made of each finger. A host of today tells Blood the raw touches
// and nothing else, so a new recording is good for its `in`, `wheel` and `frame` lines.
// One line each, in the order they happened. Times are in microseconds from the start of the trace.
//   trace <reply> <name>                        the reply before its first line
//   in <phase> <t> <x16> <y16> <mouse>          a raw touch: down, move, up, cancel or hover
//   wheel <t> <x16> <y16> <dx16> <dy16> <notched>
//   frame <t>                                   a refresh of the screen
//   out <kind> <mods> <a> <b> <t> <reply>       an event given to Blood, and what it answered
import http from 'node:http'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, extname, join, resolve } from 'node:path'
import { browser } from '../../pkg/testing/browser.mjs'

const root = resolve(process.argv[2] ?? 'build/web/gallery'), out = resolve(process.argv[3] ?? 'new-traces.txt')
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    const path = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    const file = path.endsWith('/') ? path + 'index.html' : path
    if (!existsSync(file)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)
const chromium = await browser()

/** Runs in the page before anything of Vein's does. */
const listen = () => {
    const lines = window.lines = []
    window.recording = false
    let zero = 0
    const at = (ms) => Math.round((ms - zero) * 1000)
    window.start = () => { zero = performance.now(); lines.length = 0; window.recording = true }
    const sixteenths = (v) => Math.floor(v * 16 + 0.5)
    const place = (e) => { const b = document.querySelector('canvas').getBoundingClientRect(); return [sixteenths(e.clientX - b.left), sixteenths(e.clientY - b.top)] }
    for (const [type, phase] of [['pointerdown', 'down'], ['pointermove', 'move'], ['pointerup', 'up'], ['pointercancel', 'cancel']]) {
        addEventListener(type, (e) => {
            if (!window.recording) return
            const mouse = e.pointerType === 'mouse' ? 1 : 0, p = phase === 'move' && e.buttons === 0 ? 'hover' : phase
            const all = phase === 'move' && e.getCoalescedEvents?.().length ? e.getCoalescedEvents() : [e]
            for (const one of all) lines.push(`in ${p} ${at(one.timeStamp)} ${place(one).join(' ')} ${mouse} ${e.isPrimary ? 0 : 1}`)
        }, { capture: true })
    }
    addEventListener('wheel', (e) => {
        if (!window.recording) return
        const line = e.deltaMode === 1 ? 20 : e.deltaMode === 2 ? innerHeight : 1
        const notched = e.deltaMode === 1 || (Math.abs(e.deltaY) >= 60 && Number.isInteger(e.wheelDeltaY / 120))
        lines.push(`wheel ${at(performance.now())} ${place(e).join(' ')} ${sixteenths(-e.deltaX * line)} ${sixteenths(-e.deltaY * line)} ${notched ? 1 : 0}`)
    }, { capture: true, passive: true })
    const refresh = window.requestAnimationFrame.bind(window)
    window.requestAnimationFrame = (f) => refresh((t) => { if (window.recording) lines.push(`frame ${at(t)}`); f(t) })
    const wrap = (r) => {
        const inside = (r.instance ?? r).exports
        const exports = new Proxy({}, { get: (_, name) => name === 'blood_ios_event'
            ? (...a) => {
                const answer = inside[name](...a), reply = Number(answer & 0xFFFFFFFFn)
                window.reply = reply
                if (window.recording) lines.push(`out ${a[1]} ${a[2] >>> 0} ${a[3]} ${a[4]} ${at(Number(a[5]) / 1e6)} ${reply}`)
                return answer
            }
            : inside[name] })
        const instance = Object.create(r.instance ?? r, { exports: { value: exports } })
        return r.instance ? { module: r.module, instance } : instance
    }
    for (const name of ['instantiate', 'instantiateStreaming']) {
        const real = WebAssembly[name]
        WebAssembly[name] = async (...a) => wrap(await real.apply(WebAssembly, a))
    }
}

const traces = []
async function record(name, act, { touch = true, before } = {}) {
    const context = await chromium.newContext({ viewport: { width: 402, height: 874 }, hasTouch: touch, isMobile: touch })
    const page = await context.newPage()
    await page.addInitScript(listen)
    await page.goto(`http://localhost:${server.address().port}/`)
    await page.getByRole('slider', { name: 'Volume' }).waitFor({ state: 'attached', timeout: 60000 })
    await page.waitForTimeout(1500)
    const cdp = await context.newCDPSession(page)
    // The finger has times of its own, however long the computer takes to pass it on.
    let clock = 0
    const finger = {
        async touch(type, points) { await cdp.send('Input.dispatchTouchEvent', { type, timestamp: clock, touchPoints: points.map(([x, y], id) => ({ x, y, id })) }) },
        async down(x, y) { clock = Date.now() / 1000; await this.touch('touchStart', [[x, y]]) },
        async move(x, y, ms = 10) { await page.waitForTimeout(ms); clock += ms / 1000; await this.touch('touchMove', [[x, y]]) },
        async both(type, points, ms = 10) { await page.waitForTimeout(ms); clock += ms / 1000; await this.touch(type, points) },
        /** Stays down where it is: the finger's own clock goes on too. */
        async rest(ms) { await page.waitForTimeout(ms); clock += ms / 1000 },
        async up(ms = 8) { await page.waitForTimeout(ms); clock += ms / 1000; await this.touch('touchEnd', []) },
        /** In a straight line from `from` to `to`, a place every `ms`. */
        async line(from, to, steps, ms = 10) {
            for (let k = 1; k <= steps; k++) await this.move(from[0] + (to[0] - from[0]) * k / steps, from[1] + (to[1] - from[1]) * k / steps, ms)
        },
    }
    if (before) await before(page, finger)
    await page.waitForTimeout(500)
    const first = await page.evaluate(() => { window.start(); return window.reply >>> 0 })
    await act(page, finger)
    // Until nothing but frames has happened for a while: a flung page has come to rest. A spinner draws for ever, so
    // the screen never goes quiet, and frames after the last thing that mattered are left out.
    const matters = () => window.lines.findLastIndex((l) => !l.startsWith('frame ') && !l.startsWith('out 1 '))
    let last = -1
    for (let k = 0; k < 40; k++) {
        await page.waitForTimeout(700)
        const now = await page.evaluate(matters)
        if (now === last) break
        last = now
    }
    // A frame's own event says nothing that its `frame` line does not.
    const lines = (await page.evaluate(() => window.lines)).slice(0, last + 4).filter((l) => !l.startsWith('out 1 '))
    traces.push([`trace ${first} ${name}`, ...lines])
    mkdirSync(dirname(out), { recursive: true })
    writeFileSync(out, traces.flat().join('\n') + '\n')
    console.log(`${name}: ${lines.length} lines`)
    await context.close()
}

const flick = async (f, from = 640, to = 440) => { await f.down(200, from); await f.line([200, from], [200, to], 10); await f.up() }

await record('slow drag', async (_, f) => { await f.down(200, 440); await f.line([200, 440], [200, 300], 35, 20); await f.up(200) })
await record('fast flick', async (_, f) => { await flick(f) })
await record('flick on a moving list', async (page, f) => {
    await flick(f)
    await page.waitForTimeout(250)
    await flick(f)
    await page.waitForTimeout(200)
    // Touched and let go: it only stops.
    await f.down(200, 500); await f.up(60)
})
await record('tap', async (_, f) => { await f.down(208, 525); await f.up(60) })
await record('tap with a tremble', async (_, f) => { await f.down(87, 173); await f.move(90, 176); await f.move(91, 177); await f.up(30) })
await record('hold', async (_, f) => { await f.down(87, 173); await f.rest(700); await f.up() })
await record('drag back and forth', async (_, f) => {
    await f.down(200, 500); await f.line([200, 500], [200, 400], 12); await f.line([200, 400], [200, 560], 18); await f.line([200, 560], [200, 470], 10); await f.up(100)
})
await record('slider', async (_, f) => { await f.down(170, 636); await f.line([170, 636], [300, 640], 20); await f.up(100) })
await record('slider, held first', async (_, f) => { await f.down(170, 636); await f.rest(600); await f.line([170, 636], [80, 636], 15); await f.up(100) })
/** The page of lists and one of its rows, by where they are. */
const lists = (row) => async (page, f) => {
    await page.getByRole('button', { name: 'Lists' }).click({ force: true }); await page.waitForTimeout(800)
    await page.getByRole('button', { name: row }).click({ force: true }); await page.waitForTimeout(1500)
}
await record('swipe a row', async (_, f) => { await f.down(330, 160); await f.line([330, 160], [150, 162], 14); await f.up(20) }, { before: lists('Mail') })
await record('hold and carry a row', async (_, f) => { await f.down(200, 160); await f.rest(650); await f.line([200, 160], [200, 270], 16, 16); await f.up(150) }, { before: lists('Order') })
await record('cancel', async (page, f) => { await f.down(200, 500); await f.line([200, 500], [200, 430], 7); await f.both('touchCancel', []) })
await record('two fingers', async (page, f) => {
    await f.down(150, 500)
    await f.move(150, 480)
    await f.both('touchStart', [[150, 480], [260, 600]])
    for (let k = 1; k <= 10; k++) await f.both('touchMove', [[150, 480 - k * 8], [260, 600 + k * 8]])
    await f.both('touchEnd', [])
})
const typing = async (page, f) => {
    // The field is below the fold: drags to the end of the page, where the field is always at the same place. What a
    // screen reader is told is not asked, as it follows a scroll late.
    for (let k = 0; k < 5; k++) { await f.down(200, 700); await f.line([200, 700], [200, 300], 12); await f.up(100); await page.waitForTimeout(700) }
    await page.waitForTimeout(1500)
    await f.down(100, 427); await f.up(60)
    if (!await page.evaluate(() => document.activeElement?.tagName === 'INPUT' || document.activeElement?.tagName === 'TEXTAREA')) throw new Error('the field did not take the keyboard')
    await page.waitForTimeout(800)
}
await record('tap while typing', async (_, f) => { await f.down(380, 120); await f.up(60) }, { before: typing })
await record('drag while typing', async (_, f) => { await f.down(200, 200); await f.line([200, 200], [200, 330], 13); await f.up(100) }, { before: typing })
await record('mouse click', async (page) => { await page.mouse.move(208, 525); await page.waitForTimeout(100); await page.mouse.down(); await page.waitForTimeout(60); await page.mouse.up() }, { touch: false })
await record('mouse drag', async (page) => {
    await page.mouse.move(200, 500); await page.mouse.down()
    for (let k = 1; k <= 12; k++) { await page.waitForTimeout(10); await page.mouse.move(200, 500 - k * 10) }
    await page.mouse.up()
}, { touch: false })
await record('mouse on the slider', async (page) => {
    await page.mouse.move(170, 636); await page.mouse.down()
    for (let k = 1; k <= 10; k++) { await page.waitForTimeout(10); await page.mouse.move(170 + k * 10, 636) }
    await page.mouse.up()
}, { touch: false })
await record('wheel', async (page) => {
    await page.mouse.move(200, 500)
    for (let k = 0; k < 6; k++) { await page.mouse.wheel(0, 100 + 20); await page.waitForTimeout(40) }
}, { touch: false })
await record('trackpad', async (page) => {
    await page.mouse.move(200, 500)
    for (let k = 0; k < 20; k++) { await page.mouse.wheel(0, 7.5); await page.waitForTimeout(16) }
}, { touch: false })
await record('trackpad sideways', async (page) => {
    await page.mouse.move(200, 500)
    for (let k = 0; k < 10; k++) { await page.mouse.wheel(-12.5, 1); await page.waitForTimeout(16) }
}, { touch: false })

await chromium.close()
server.close()
