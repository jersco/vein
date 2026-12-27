// What Vein's web host keeps when a page is closed, reloaded or killed, in real browsers. `sh scripts/test/saving/run.sh web`
// builds the app and runs this; name engines after it for more than Chromium.
import http from 'node:http'
import { execFileSync } from 'node:child_process'
import { existsSync, mkdtempSync, readFileSync, rmSync, statSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { extname, join, resolve } from 'node:path'
import { kind, options, playwright } from '../../../pkg/testing/browser.mjs'

const root = resolve(process.argv[2] ?? 'build/web/savingapp')
const engines = process.argv.length > 3 ? process.argv.slice(3) : [kind]
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    if (q.url.startsWith('/blank')) { r.writeHead(200, { 'content-type': 'text/html' }); return r.end('<!doctype html>blank') }
    let file = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    if (!existsSync(file) || statSync(file).isDirectory()) file = join(root, 'index.html')
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)
const site = `http://localhost:${server.address().port}`
const OLD = 'blood:com.example.saving', DB = `${OLD}:state`
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))
const failed = []
let engine
const check = (what, ok, but) => { if (!ok) failed.push(`${engine}: ${what}`); console.log(ok ? `✓ ${engine}: ${what}` : `✗ ${engine}: ${what}: ${but}`) }

/** Notes every write of the app's state. */
const watch = (OLD) => {
    // What the page's own small store holds as the page opens: the app takes its last word out of it.
    try { window.found = Object.entries(localStorage).map(([key, value]) => `${key} ${value.slice(0, 13)}`) } catch { window.found = ['refused'] }
    window.writes = []
    const put = IDBObjectStore.prototype.put
    IDBObjectStore.prototype.put = function (value, key) { if (key === 'data') window.writes.push(performance.now()); return put.call(this, value, key) }
    const set = Storage.prototype.setItem
    Storage.prototype.setItem = function (key, value) { if (key === OLD) window.writes.push(performance.now()); return set.call(this, key, value) }
}

for (engine of engines) {
    const dir = mkdtempSync(join(tmpdir(), 'saving-'))
    let context
    const launch = async () => {
        context = await playwright()[engine].launchPersistentContext(dir, { ...(engine !== 'chromium' && options(engine)), viewport: { width: 390, height: 844 } })
        await context.addInitScript(watch, OLD)
    }
    await launch()
    /** A page of the same address with nothing of the app on it, to read and write what is kept. */
    const beside = async (body, arg) => {
        const page = await context.newPage()
        await page.goto(`${site}/blank`)
        const got = await page.evaluate(body, arg)
        await page.close()
        return got
    }
    const clear = () => beside(async ([OLD, DB]) => {
        localStorage.clear()
        await new Promise((ok) => { const r = indexedDB.deleteDatabase(DB); r.onsuccess = r.onerror = ok })
    }, [OLD, DB])
    const seedOld = (kept) => beside(([OLD, text]) => localStorage.setItem(OLD, btoa(text)), [OLD, JSON.stringify(kept)])
    const seed = (kept) => beside(async ([DB, text]) => {
        const db = await new Promise((ok) => { const r = indexedDB.open(DB, 1); r.onupgradeneeded = () => r.result.createObjectStore('state'); r.onsuccess = () => ok(r.result) })
        await new Promise((ok) => { const t = db.transaction('state', 'readwrite'), s = t.objectStore('state'); s.put(new TextEncoder().encode(text), 'data'); s.put(Date.now(), 'at'); t.oncomplete = ok })
        db.close()
    }, [DB, JSON.stringify(kept)])
    /** What is on disk now: the count, and whether the old place still holds something. */
    const stored = () => beside(async ([OLD, DB]) => {
        const names = (await indexedDB.databases?.())?.map((d) => d.name)
        let data
        if (!names || names.includes(DB)) {
            const db = await new Promise((ok) => { const r = indexedDB.open(DB, 1); r.onupgradeneeded = () => r.result.createObjectStore('state'); r.onsuccess = () => ok(r.result) })
            data = await new Promise((ok) => { const r = db.transaction('state').objectStore('state').get('data'); r.onsuccess = () => ok(r.result) })
            db.close()
        }
        const old = localStorage.getItem(OLD)
        const text = old !== null ? atob(old) : data ? new TextDecoder().decode(data) : '{}'
        const kept = JSON.parse(text || '{}')
        return { n: kept.n ?? 0, left: kept.left ?? 0, old: old !== null }
    }, [OLD, DB])
    const open = async ({ before, wait = 60000 } = {}) => {
        const page = await context.newPage()
        page.errors = []
        page.on('pageerror', (e) => page.errors.push(e.message))
        for (const script of [before].flat()) if (script) await page.addInitScript(script, OLD)
        await page.goto(`${site}/`)
        await page.waitForFunction(() => window.blood && performance.getEntriesByName('blood:frame').length, null, { timeout: wait })
        // The app has heard that it started.
        await page.waitForTimeout(200)
        return page
    }
    const has = (page) => page.evaluate(() => { const s = JSON.parse(new TextDecoder().decode(window.blood.saved())); return { n: s.n, filler: s.filler.length } })
    const reopened = async () => { const page = await open(); const got = await has(page); await page.close(); return got }
    const tap = (page, times = 1) => (async () => { for (let i = 0; i < times; i++) await page.keyboard.press('Enter') })()
    // How a page goes. A plain close may run no handlers in Chromium and Firefox: on a busy machine it has not. WebKit's ran them, and it never says that
    // a page closed the other way is gone. Newer builds of Playwright's WebKit tell a closing page nothing, so it is asked.
    const silent = engine !== 'webkit'
    const closeTells = async () => {
        const page = await context.newPage()
        await page.goto(`${site}/blank`)
        await page.evaluate(() => { localStorage.removeItem('told'); addEventListener('pagehide', () => localStorage.setItem('told', 'yes')) })
        await page.close()
        await sleep(500)
        return beside(() => { const told = localStorage.getItem('told'); localStorage.removeItem('told'); return told === 'yes' })
    }
    const told = silent || await closeTells()
    if (!told) console.log(`- ${engine}: skipped: a page that is closed, as Playwright's WebKit tells it nothing; a write left unfinished is tried by leaving for another page`)
    const left = async (page) => { await page.goto(`${site}/blank`); await page.close() }
    const goes = {
        ...(told && { 'closed': silent ? async (page) => { const gone = page.waitForEvent('close'); await page.close({ runBeforeUnload: true }); await gone } : (page) => page.close() }),
        ...(silent && { 'closed without a word': (page) => page.close() }),
        'reloaded': async (page) => { await page.reload(); await page.close() },
        'left for another page': left,
    }
    /** How the app hears it is over, for the writes that are not finished. */
    const over = goes.closed ?? left

    try {
        await clear()
        await seedOld({ n: 7 })
        let page = await open()
        check('what was kept before is taken over', (await has(page)).n === 7, JSON.stringify(await has(page)))
        await page.waitForTimeout(500)
        await page.close()
        let at = await stored()
        check('and removed from where it was', !at.old && at.n === 7, JSON.stringify(at))
        check('and is there the next time', (await reopened()).n === 7)

        await clear()
        await seedOld({ n: 7 })
        page = await open({ before: () => { IDBObjectStore.prototype.put = () => { throw new Error('cut off') } } })
        await page.close()
        at = await stored()
        check('cut off while taking over, the old place keeps it', at.old && at.n === 7, JSON.stringify(at))
        check('and it is taken over the next time', (await reopened()).n === 7)

        await clear()
        await seed({ n: 3 })
        await seedOld({ n: 9 })
        const newest = (await reopened()).n
        check('a tab of an older build wrote after: that is the newest', newest === 9, `n=${newest}`)

        // On GitHub's machines a run once lost a change here that 531 tries there to catch it did not lose: most likely the
        // browser ended the page before it had stored what the page told it. So one loss is said and tried again; two are
        // a fault.
        const gone = async (what, go, taps) => {
            const lost = []
            while (lost.length < 2) {
                await clear()
                page = await open()
                await tap(page, taps)
                await go(page)
                page = await open()
                const { n } = await has(page), found = await page.evaluate(() => window.found)
                await page.close()
                if (n === taps) { if (lost.length) console.log(`  lost at the first try: ${lost[0]}`); break }
                lost.push(`n=${n}, the small store held ${JSON.stringify(found)}, now ${JSON.stringify(await stored())}`)
            }
            check(what, lost.length < 2, lost.join('; '))
        }
        for (const [how, go] of Object.entries(goes)) {
            await gone(`a tap, and the page ${how} at once`, go, 1)
            await gone(`two taps, and the page ${how} before the second write was due`, go, 2)
        }

        // A page can go and run nothing, as one that crashed. No timer runs here either, so that only what was done in
        // the same turn as the change can have kept it.
        const unheard = () => { for (const name of ['pagehide', 'visibilitychange', 'blur']) addEventListener(name, (e) => e.stopImmediatePropagation(), true) }
        const without = () => { indexedDB.open = () => { throw new DOMException('refused', 'InvalidStateError') } }
        const poke = async (page) => {
            const at = await page.getByRole('button', { name: 'Poke' }).boundingBox()
            await page.mouse.click(at.x + at.width / 2, at.y + at.height / 2)
        }
        for (const [how, before, first, then] of [['a key and then a click', unheard, tap, poke], ['without IndexedDB, a click and then a key', [without, unheard], poke, tap]]) {
            await clear()
            page = await open({ before })
            await page.evaluate(() => { window.setTimeout = () => 0 })
            await first(page)
            await then(page)
            await page.close()
            const n = (await has(page = await open({ before }))).n
            await page.close()
            check(`${how}, and the page goes with no word at all`, n === 2, `n=${n}, ${JSON.stringify(await stored())}`)
        }

        // A large state takes too long to copy in the turn of a tap: it is copied right after the frame that shows the
        // change, so only a page gone before that copy is made may lose it. Here again it goes with no word. Firefox stops
        // a page that is going in the middle of storing that much, about once in a hundred, so only what was copied to the
        // end counts.
        for (const wait of [true, false]) {
            await clear()
            await seed({ n: 0, filler: 'x'.repeat(1_800_000) })
            page = await open({ before: unheard })
            await page.evaluate(() => {
                const soon = window.setTimeout, store = window.blood.store, changed = store.changed.bind(store), hold = store.hold.bind(store)
                window.setTimeout = (f, ms) => ms ? 0 : soon(f)
                let made = 0
                store.changed = (acted) => {
                    changed(acted)
                    if (!acted) return
                    made++
                    window.inTurn = localStorage.getItem(store.word) !== null
                }
                store.hold = () => { const mine = made; hold(); localStorage.setItem('copied', mine) }
            })
            await tap(page, 2)
            if (wait) await page.evaluate(() => new Promise((ok) => requestAnimationFrame(() => setTimeout(ok))))
            const inTurn = wait && await page.evaluate(() => window.inTurn)
            await page.close()
            const copied = +await beside(() => localStorage.getItem('copied'))
            const n = (await has(page = await open())).n
            await page.close()
            if (wait) check('1.8 MB of state is copied after the frame, not in the turn of the tap, and kept', n === 2 && copied === 2 && inTurn === false, `n=${n}, copied ${copied}, in the turn ${inTurn}`)
            else check('and closed at once it has every change that was copied', n >= copied, `n=${n}, copied ${copied}`)
        }

        // Left, but not gone.
        const leaves = {
            'the page is hidden': () => { Object.defineProperty(document, 'hidden', { value: true, configurable: true }); document.dispatchEvent(new Event('visibilitychange')) },
            'another window comes to the front': () => window.dispatchEvent(new Event('blur')),
        }
        for (const [how, leave] of Object.entries(leaves)) {
            await clear()
            page = await open()
            await page.waitForTimeout(1200)
            await tap(page, 2)
            await page.evaluate(leave)
            await page.waitForTimeout(200)
            at = await stored()
            check(`when ${how}, what waits is written at once`, at.n === 2, JSON.stringify(at))
            if (how === 'the page is hidden') check('and what the app changes as it is left', at.left === 1, JSON.stringify(at))
            await page.close()
        }

        await clear()
        page = await open()
        await page.waitForTimeout(1200)
        await page.evaluate(() => { window.writes.length = 0 })
        const began = Date.now()
        for (let i = 0; Date.now() - began < 4000; i++) { await tap(page); await page.waitForTimeout(30) }
        const times = await page.evaluate(() => window.writes), seconds = (Date.now() - began) / 1000
        const gaps = times.slice(1).map((t, i) => t - times[i])
        const during = await stored(), count = (await has(page)).n
        check('a busy app writes once a second', times.length >= 3 && times.length <= seconds + 1.5 && Math.min(...gaps) > 950, `${times.length} writes in ${seconds.toFixed(1)} s, ${Math.min(...gaps).toFixed(0)} ms apart at least`)
        check('and is never more than about that behind', during.n > 0 && count - during.n <= count / seconds * 1.6, `${during.n} of ${count} on disk`)
        await page.waitForTimeout(1500)
        at = await stored()
        check('and writes the last change when it stops', at.n === (await has(page)).n, `${at.n} of ${(await has(page)).n}`)
        // Left while it is busy: what it changes on and on is not written on and on. At once, three more, then as before.
        // Behind another window it still hears taps, which a hidden page does not.
        const had = (await has(page)).n
        await page.evaluate(() => { window.writes.length = 0 })
        await page.evaluate(leaves['another window comes to the front'])
        for (let i = 0; i < 12; i++) { await tap(page); await page.waitForTimeout(60) }
        const since = await page.evaluate(() => window.writes.length), made = (await has(page)).n - had
        check('left while busy, it does not write at every change', made === 12 && since <= 7, `${since} writes for ${made} changes`)
        await page.close()

        await clear()
        page = await open()
        await page.waitForTimeout(1200)
        // Neither timers nor the browser's "written" reach it, as on a page that draws and is typed at without a pause.
        await page.evaluate(() => {
            window.writes.length = 0
            window.setTimeout = () => 0
            const db = window.blood.store.db, begin = db.transaction.bind(db)
            db.transaction = (...a) => Object.defineProperty(begin(...a), 'oncomplete', { set() {} })
        })
        for (let i = 0; i < 40; i++) { await tap(page); await page.waitForTimeout(100) }
        const unhelped = await page.evaluate(() => window.writes.length)
        check('also when the page keeps its timers and answers waiting', unhelped >= 3, `${unhelped} writes in 4 s`)
        await page.close()

        // The browser itself is killed, as by a crash or a phone short of memory. Chromium may keep what went out of its
        // small store from the disk for a minute, and the tests above put things there: a browser that closes writes it.
        await clear()
        await context.close()
        await launch()
        page = await open()
        await tap(page)
        await page.waitForTimeout(700)
        execFileSync('pkill', ['-9', '-f', dir])
        await sleep(1000)
        await context.close().catch(() => {})
        await launch()
        const after = (await reopened()).n
        check('a browser killed a moment after a tap has it', after === 1, `n=${after}`)

        // Two tabs: the one left writes what it holds before the other can change anything.
        await clear()
        const first = await open()
        await first.waitForTimeout(1200)
        await tap(first, 2)
        await first.evaluate(() => window.dispatchEvent(new Event('blur')))
        const second = await open()
        check('a second tab reads what the first holds', (await has(second)).n === 2, JSON.stringify(await has(second)))
        await tap(second)
        await second.waitForTimeout(1500)
        at = await stored()
        check('and the newest change stays', at.n === 3, JSON.stringify(at))
        await first.close()
        await second.close()
        const both = (await reopened()).n
        check('also after both are closed', both === 3, `n=${both}`)

        await clear()
        await seed({ n: 0, filler: 'x'.repeat(5_000_000) })
        page = await open()
        await tap(page)
        await page.waitForTimeout(1500)
        await page.close()
        const big = await reopened()
        check('5 MB of state is kept', big.n === 1 && big.filler === 5_000_000, JSON.stringify(big))

        // The browser does not finish the write of a page that goes: the last word is what is left.
        await clear()
        page = await open()
        await tap(page)
        await page.waitForTimeout(300)
        await page.evaluate(() => { IDBTransaction.prototype.commit = function () { this.abort() } })
        await tap(page)
        await over(page)
        check('a write the browser did not finish is made up for', (await reopened()).n === 2, JSON.stringify(await stored()))

        // The same, with both changes in one millisecond, and with a clock that was set back an hour after the last visit.
        const clocks = {
            'in the same millisecond as the one before': () => { const now = Date.now(); Date.now = () => now },
            'after the clock was set back': () => { const now = Date.now; Date.now = () => now() - 3600_000 },
        }
        for (const [how, set] of Object.entries(clocks)) {
            await clear()
            await seed({ n: 0 })
            page = await open()
            await page.evaluate(set)
            await tap(page)
            await page.waitForTimeout(300)
            await page.evaluate(() => { IDBTransaction.prototype.commit = function () { this.abort() } })
            await tap(page)
            await over(page)
            check(`also when the change came ${how}`, (await reopened()).n === 2, JSON.stringify(await stored()))
        }

        await clear()
        page = await open()
        await page.evaluate(() => window.blood.store.db?.close())
        await tap(page)
        await page.waitForTimeout(500)
        at = await stored()
        check('a connection the browser lost is made again', at.n === 1, JSON.stringify(at))
        await page.close()

        // Storage that is refused never stops the app.
        await clear()
        page = await open({ wait: 15000, before: () => {
            indexedDB.open = () => { throw new DOMException('refused', 'SecurityError') }
            Object.defineProperty(window, 'localStorage', { get() { throw new DOMException('refused', 'SecurityError') } })
        } }).catch(() => null)
        if (page) { await tap(page, 2); await page.waitForTimeout(1500) }
        check('with all storage refused the app runs', page && (await has(page)).n === 2 && !page.errors.length, page ? page.errors.join('; ') : 'it did not start')
        await page?.close()

        await clear()
        page = await open({ before: without })
        await tap(page)
        await over(page)
        page = await open({ before: without })
        check('without IndexedDB it is kept as before', (await has(page)).n === 1, JSON.stringify(await has(page)))
        await page.close()

        await clear()
        await seed({ n: 5 })
        page = await open({ before: () => { indexedDB.open = () => ({}) }, wait: 20000 })
        await tap(page)
        await page.waitForTimeout(1500)
        await page.close()
        check('a store that does not answer does not stop the app', true)
        check('and what it holds is not written over', (await reopened()).n === 5, JSON.stringify(await stored()))

        // A slow phone, or a computer that is short of time: the page stands still for longer than the browser may take.
        await clear()
        await seed({ n: 5 })
        page = await open({ before: () => {
            const open = indexedDB.open.bind(indexedDB)
            indexedDB.open = (...a) => {
                const r = open(...a)
                if (a[0].endsWith(':state')) setTimeout(() => { const from = performance.now(); while (performance.now() - from < 5000); })
                return r
            }
        } })
        check('a page that stood still for five seconds has what was kept', (await has(page)).n === 5, JSON.stringify(await has(page)))
        await page.close()

        // The browser itself takes six seconds, and the app starts without it.
        const slow = () => {
            const open = indexedDB.open.bind(indexedDB)
            indexedDB.open = (...a) => {
                const asked = {}
                setTimeout(() => {
                    const r = open(...a)
                    r.onupgradeneeded = () => { asked.result = r.result; asked.onupgradeneeded() }
                    r.onsuccess = () => { asked.result = r.result; asked.onsuccess() }
                }, 6000)
                return asked
            }
        }
        const late = async (what, taps, right) => {
            page = await open({ before: slow })
            await tap(page, taps)
            // Nothing is tapped after the answer: what was changed before it is kept too.
            await page.waitForTimeout(3500)
            await page.close()
            const got = await reopened()
            check(what, got.n === right, JSON.stringify({ got, stored: await stored() }))
        }
        await clear()
        await late('a store that answers late and holds nothing keeps what was changed meanwhile', 2, 2)
        await clear()
        await seed({ n: 5 })
        await late('one that answers late and holds something is not written over', 1, 5)
        await clear()
        await seedOld({ n: 7 })
        await late('one that answers late gets what an older build kept, and what was changed since', 1, 8)
    } catch (e) { check('ran to the end', false, e.message.split('\n')[0]) }
    await context.close().catch(() => {})
    rmSync(dir, { recursive: true, force: true })
}
server.close()
if (failed.length) { console.log(`${failed.length} failed`); process.exit(1) }
console.log('all passed')
