// Plays what tests did on a real target, and checks what they checked. `vein test --on web` runs it:
//   node replay.mjs job.json      job: { site, out, tests: [{ name, lines }] }
// `lines` are the VEINDO lines of one test: the first says the size of the screen, each other one an action or a check.
// It prints `pass`, or `fail` with why, a tab, the test's name, a tab, a note. It ends with 3 when it cannot run.
//
// Only `Web` below knows the browser. Another target, such as an Android phone or an iPhone, is another such class:
// `nodes`, `down`, `move`, `up`, `type`, `key`, `wheel`, `picture` and `close`, in points.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join, normalize } from 'node:path'
import { browser, cannot } from './browser.mjs'

const sleep = (ms) => new Promise((done) => setTimeout(done, ms))

class Web {
    static async open(chromium, site, wide, high, dark) {
        const t = new Web()
        t.context = await chromium.newContext({ viewport: { width: wide, height: high }, hasTouch: true, serviceWorkers: 'block', colorScheme: dark ? 'dark' : 'light' })
        t.page = await t.context.newPage()
        t.errors = []
        const kinds = { js: 'text/javascript', json: 'application/json', wasm: 'application/wasm', html: 'text/html', css: 'text/css', svg: 'image/svg+xml', png: 'image/png', webmanifest: 'application/manifest+json' }
        // The app as built, and nothing from the network: a test must not reach a real server.
        await t.context.route('**/*', (route) => {
            const url = new URL(route.request().url())
            if (url.host !== 'vein.test') return route.abort()
            let file = join(site, normalize(decodeURIComponent(url.pathname)).slice(1) || 'index.html')
            // A path without an ending is an address of the app's, which its page answers.
            if (!existsSync(file) && !/\.[^/]*$/.test(url.pathname)) file = join(site, 'index.html')
            if (!existsSync(file)) return route.fulfill({ status: 404 })
            return route.fulfill({ contentType: kinds[file.split('.').pop()] ?? 'application/octet-stream', body: readFileSync(file) })
        })
        t.page.on('pageerror', (e) => t.errors.push(e.message))
        // https, so that the page has what a served app has.
        await t.page.goto('https://vein.test/index.html')
        await t.page.waitForFunction(() => globalThis.blood?.nodes?.length > 0, null, { timeout: 20000 }).catch(() => { throw Error(`The app did not start. ${t.errors[0] ?? ''}`) })
        t.touch = await t.context.newCDPSession(t.page)
        t.clock = Date.now() / 1000
        t.wide = wide
        t.high = high
        return t
    }
    /** What VoiceOver would find: { label, x, y, w, h }. */
    nodes() {
        return this.page.evaluate(() => [
            ...globalThis.blood.nodes.map(({ label, x, y, w, h }) => ({ label, x, y, w, h })),
            // A native field is the browser's own element: a screen reader, like the test phone, finds an empty one by its hint.
            ...[...document.querySelectorAll('textarea[placeholder], input[placeholder]')].filter((f) => f.value === '').map((f) => {
                const r = f.getBoundingClientRect()
                return { label: f.placeholder, x: r.x, y: r.y, w: r.width, h: r.height }
            }),
        ])
    }
    async finger(type, x, y, ms = 0) {
        this.clock += ms / 1000
        await this.touch.send('Input.dispatchTouchEvent', { type, timestamp: this.clock, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] })
        if (ms) await sleep(ms)
    }
    down(x, y) { this.clock = Math.max(this.clock, Date.now() / 1000); return this.finger('touchStart', x, y) }
    move(x, y, ms) { return this.finger('touchMove', x, y, ms) }
    up() { return this.finger('touchEnd', 0, 0, 8) }
    type(words) { return this.page.keyboard.insertText(words) }
    key(name) { return this.page.keyboard.press(name) }
    async wheel(dy) { await this.page.mouse.move(this.wide / 2, this.high / 2); await this.page.mouse.wheel(0, dy) }
    picture() { return this.page.screenshot() }
    close() { return this.context.close() }
}

const said = (s) => s.replace(/\\(.)/g, (_, c) => (c === 'n' ? '\n' : c === 'p' ? '|' : c))
const onScreen = (t, n) => n.w > 1.5 && n.h > 1.5 && n.x + n.w / 2 >= 0 && n.x + n.w / 2 <= t.wide && n.y + n.h / 2 >= 0 && n.y + n.h / 2 <= t.high
const matching = (nodes, how, words) => nodes.filter((n) => (how === 'part' ? n.label.toLowerCase().includes(words.toLowerCase()) : n.label === words))

/** Waits until `look` answers, as a person waits for a screen. */
async function until(look, ms = 5000) {
    for (const end = Date.now() + ms; ; await sleep(50)) {
        const found = await look()
        if (found || Date.now() > end) return found
    }
}

/** Waits until everything stands still. On a slow computer a refresh can take longer than the time between two looks, so
 *  a page counts as still once it asks for no more refreshes, or three went by without moving it: something else may be
 *  turning for as long as it is there. */
async function rest(t) {
    let before = '', drawn = 0, same = 0
    for (const end = Date.now() + 40000; Date.now() < end; await sleep(120)) {
        const { now, moving, at } = await t.page.evaluate(() => {
            const v = globalThis.blood
            return { now: v.nodes.map((n) => `${n.x.toFixed(1)} ${n.y.toFixed(1)}`).join(), moving: !!v.waiting, at: v.refreshed }
        })
        if (now !== before) same = 0; else if (!moving || (at !== drawn && ++same >= 3)) return
        before = now
        drawn = at
    }
}

/** The middle of the thing with these words, `fromEnd` before the last one, scrolled into view when it is not. */
async function reach(t, words, fromEnd = 0) {
    const pick = async () => {
        const all = matching(await t.nodes(), 'exact', words).filter((n) => n.w > 1.5 && n.h > 1.5)
        return all[all.length - 1 - fromEnd]
    }
    let n = await until(pick, 3000)
    for (let i = 0; n && !onScreen(t, n) && i < 20; i++) { await t.wheel(n.y + n.h / 2 > t.high / 2 ? t.high / 3 : -t.high / 3); await sleep(120); n = await pick() }
    // Not there at all: further down, then back up, as a person looks. A long list only has what is near the screen.
    for (const [way, times] of [[1, 20], [-1, 40]]) for (let i = 0; !n && i < times; i++) { await t.wheel((way * t.high) / 2); await sleep(120); n = await pick() }
    if (!n) throw Error(`There is no "${words}" on the screen.`)
    // A bar floats over the bottom of a page, and a finger there would press the bar. What scrolls is brought up from
    // under it; what is part of the bar stays where it is.
    if (n.y + n.h / 2 > t.high - 110) { await t.wheel(n.y - t.high / 2); await sleep(150); n = (await pick()) ?? n }
    // A finger on a page that still moves stops it, and presses nothing. So the whole screen has to rest first.
    await rest(t)
    n = (await pick()) ?? n
    return { x: n.x + n.w / 2, y: n.y + n.h / 2, node: n }
}

async function tap(t, x, y) { await t.down(x, y); await sleep(40); await t.up() }
async function glide(t, x0, y0, x1, y1, ms) {
    await t.down(x0, y0)
    for (let i = 1, steps = Math.ceil(ms / 16); i <= steps; i++) await t.move(x0 + ((x1 - x0) * i) / steps, y0 + ((y1 - y0) * i) / steps, ms / steps)
    await t.up()
}
const ways = { left: [-1, 0], right: [1, 0], up: [0, -1], down: [0, 1] }

/** Moves a slider or a wheel by one, as a screen reader does. */
async function adjust(t, words, fromEnd, key) {
    await reach(t, words, +fromEnd)
    const last = t.page.locator(`[role=slider][aria-label=${JSON.stringify(words)}]`)
    await last.nth((await last.count()) - 1 - fromEnd).dispatchEvent('keydown', { key })
}

const actions = {
    async tap(t, [words, fromEnd]) { const at = await reach(t, words, +fromEnd); await tap(t, at.x, at.y) },
    async tap2(t, [words, fromEnd]) { const at = await reach(t, words, +fromEnd); await tap(t, at.x, at.y); await sleep(100); await tap(t, at.x, at.y) },
    async activate(t, [words, fromEnd]) { const at = await reach(t, words, +fromEnd); await tap(t, at.x, at.y) },
    async more(t, [words, fromEnd]) { await adjust(t, words, fromEnd, 'ArrowRight') },
    async less(t, [words, fromEnd]) { await adjust(t, words, fromEnd, 'ArrowLeft') },
    async at(t, [x, y]) { await tap(t, +x, +y) },
    async hold(t, [words, fromEnd, secs]) { const at = await reach(t, words, +fromEnd); await t.down(at.x, at.y); await sleep(+secs * 1000); await t.up() },
    async swipe(t, [words, fromEnd, way, points]) {
        const at = await reach(t, words, +fromEnd), [dx, dy] = ways[way]
        await glide(t, at.x, at.y, at.x + dx * +points, at.y + dy * +points, 200)
    },
    async across(t, [words, fromEnd, way]) {
        const at = await reach(t, words, +fromEnd), [dx, dy] = ways[way]
        const x = dx < 0 ? t.wide * 0.9 : dx > 0 ? t.wide * 0.1 : at.x
        await glide(t, x, at.y, x + dx * t.wide * 0.8, at.y + dy * t.high * 0.6, 300)
    },
    async fling(t, [way, points]) {
        const [dx, dy] = ways[way], x = t.wide / 2 - (dx * +points) / 2, y = t.high / 2 - (dy * +points) / 2
        await glide(t, x, y, x + dx * +points, y + dy * +points, 80)
    },
    async drag(t, [from, a, to, b, held]) {
        const one = await reach(t, from, +a), two = await reach(t, to, +b)
        await t.down(one.x, one.y)
        if (held === '1') await sleep(500)
        for (let i = 1; i <= 25; i++) await t.move(one.x + ((two.x - one.x) * i) / 25, one.y + ((two.y - one.y) * i) / 25, 16)
        await sleep(100)
        await t.up()
    },
    async dragby(t, [words, fromEnd, dx, dy]) { const at = await reach(t, words, +fromEnd); await glide(t, at.x, at.y, at.x + +dx, at.y + +dy, 250) },
    async write(t, [words]) { await t.key('ControlOrMeta+a'); await t.type(words) },
    async key(t, [keys]) {
        const names = { cmd: 'Meta', shift: 'Shift', opt: 'Alt', alt: 'Alt', ctrl: 'Control', enter: 'Enter', return: 'Enter', escape: 'Escape', esc: 'Escape', tab: 'Tab', space: 'Space', backspace: 'Backspace', delete: 'Delete', up: 'ArrowUp', down: 'ArrowDown', left: 'ArrowLeft', right: 'ArrowRight', home: 'Home', end: 'End', pageup: 'PageUp', pagedown: 'PageDown' }
        await t.key(keys.split('+').map((k) => names[k] ?? k).join('+'))
    },
    // A link or a typed address, and the browser's own Back: see `sui.addresses`.
    async open(t, [path]) { await t.page.goto(`https://vein.test${path}`); await t.page.waitForFunction(() => globalThis.blood?.nodes?.length > 0, null, { timeout: 20000 }); await rest(t) },
    async browser_back(t) { await t.page.evaluate(() => history.back()); await sleep(300); await rest(t) },
    async back(t) {
        const nodes = await t.nodes(), way = matching(nodes, 'exact', 'Dismiss')[0] ?? matching(nodes, 'exact', 'Back')[0]
        if (!way) throw Error('There is nowhere to go back from.')
        if (way.label === 'Dismiss') await t.key('Escape'); else await tap(t, way.x + way.w / 2, way.y + way.h / 2)
    },
    async scroll(t, [dy]) { await t.wheel(+dy) },
    async reach(t, [words]) { await reach(t, words) },
    async wait(t, [secs]) { await sleep(Math.min(+secs, 10) * 1000) },
    async sees(t, [how, words]) {
        if (!(await until(async () => matching(await t.nodes(), how, words).length))) throw Error(`The test saw "${words}", and it is not there.`)
    },
    async gone(t, [how, words]) {
        if (!(await until(async () => !matching(await t.nodes(), how, words).filter((n) => onScreen(t, n)).length))) throw Error(`"${words}" is still there.`)
    },
}

const job = JSON.parse(readFileSync(process.argv[2], 'utf8'))
const chromium = await browser()
try {
    for (const test of job.tests) {
        const parts = test.lines.map((l) => l.slice(l.indexOf('VEINDO ') + 7).split('|').slice(0, -1).map(said))
        const [, wide, high, dark] = parts[0]
        const did = []
        let t
        try {
            t = await Web.open(chromium, job.site, +wide, +high, dark === '1')
            let checks = 0
            for (const [name, ...args] of parts.slice(1)) {
                did.push([name, ...args].join(' '))
                if (!actions[name]) throw Error(`This target cannot do "${name}".`)
                await actions[name](t, args)
                if (name === 'sees' || name === 'gone') checks++
                else await sleep(120)
                if (t.errors.length) throw Error(t.errors[0])
            }
            console.log(`pass\t${test.name}\t${parts.length - 1 - checks} actions, ${checks} checks`)
        } catch (e) {
            process.exitCode = 1
            let where = ''
            if (t) {
                mkdirSync(job.out, { recursive: true })
                where = join(job.out, `${test.name.replace(/[\/\\:|"*?<>]/g, '-')}.png`)
                writeFileSync(where, await t.picture())
            }
            console.log(`fail\t${test.name}\t${e.message.split('\n')[0]}`)
            for (const d of did) console.log(`      ${d}`)
            if (t) console.log(`      On the screen: ${(await t.nodes().catch(() => [])).map((n) => n.label).filter(Boolean).join(' · ')}\n      Picture: ${where}`)
        }
        await t?.close()
    }
} finally {
    await chromium.close()
}
