// Opening a built web app again, on a network that lets it down, and after a new build was put on the server. The app's
// service worker (`pkg/ui/web/sw.js`) keeps a copy: a page and everything it names must come from one build.
//   node scripts/test/web-open.mjs [chromium|webkit|firefox] [folder to keep the two builds in]
// Makes a blank app with vein, builds it, changes it and builds it again, and serves the two from a server of its own.
import http from 'node:http'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { extname, join, resolve } from 'node:path'
import { browser, playwright } from '../../pkg/testing/browser.mjs'

const [kind = 'chromium', keep] = process.argv.slice(2)

// The two builds: B differs from A in a word of the code, in a file of the assets and in the app's title.
const made = resolve(keep ?? mkdtempSync(join(tmpdir(), 'web-open-')))
const A = join(made, 'a'), B = join(made, 'b'), C = join(made, 'c')
if (!existsSync(B)) {
    const vein = resolve('vein'), app = join(made, 'starter')
    rmSync(app, { recursive: true, force: true })
    mkdirSync(made, { recursive: true })
    const run = (cwd, ...args) => execFileSync(vein, args, { cwd, stdio: ['ignore', 'ignore', 'inherit'] })
    const change = (file, from, to) => writeFileSync(join(app, file), readFileSync(join(app, file), 'utf8').replace(from, to))
    const build = (out, note) => {
        writeFileSync(join(app, 'assets/note.txt'), note)
        run(app, 'build', 'web')
        cpSync(join(app, 'build/web/starter'), out, { recursive: true })
    }
    run(made, 'new', 'starter', '--template', 'blank')
    build(A, 'one')
    change('app.blood', '"Tap me"', '"Tap here"')
    change('app.json', '"Starter"', '"Trial"')
    build(B, 'two')
}
const codeOf = (root) => readdirSync(root).find((f) => f.startsWith('code-'))
const nameOf = (root) => /const (?:build|kept) = '(?:blood )?(\w+)'/.exec(readFileSync(join(root, 'sw.js'), 'utf8'))[1]
const sumOf = (file) => createHash('sha256').update(readFileSync(file)).digest('hex')
// A third build: B under another name.
if (!existsSync(C)) {
    cpSync(B, C, { recursive: true })
    const change = (file, from, to) => writeFileSync(join(C, file), readFileSync(join(C, file), 'utf8').replace(from, to))
    change('index.html', nameOf(B), '0123456789ab')
    change('sw.js', nameOf(B), '0123456789ab')
    change('sw.js', /"\.\/":"\w+"/, `"./":"${sumOf(join(C, 'index.html')).slice(0, 16)}"`)
}

// A static host with ETags, which can be told to let a browser down.
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.webmanifest': 'application/manifest+json', '.svg': 'image/svg+xml', '.txt': 'text/plain', '.png': 'image/png', '.ttf': 'font/ttf' }
const host = {}
/** As a new test finds it. */
const reset = () => Object.assign(host, { root: A, hang: () => false, slow: () => 0, status: () => 0, forever: false, pretty: false, moved: false, hold: null, release: null, log: [] })
reset()
const server = http.createServer((q, r) => {
    const [path, query = ''] = q.url.split(/\?(.*)/s)
    const asked = { path, status: 0 }
    host.log.push(asked)
    if (host.hang(path)) return
    const answer = (status, headers = {}, body = '') => { asked.status = status; r.writeHead(status, headers); r.end(body) }
    // Holds the main thread of a tab that asked and waits, until the test lets it go.
    if (path === '/held') return void (host.release = () => answer(200))
    // "slow" delays what a person opens, not what the worker fetches behind it. A page is asked for as HTML, also when a
    // worker passes the request on.
    const opened = (q.headers.accept ?? '').includes('text/html')
    const go = () => setTimeout(() => {
        if (host.status(path)) return answer(host.status(path), { 'content-type': 'text/html' }, 'The server has a bad day.')
        // A page of the server's own, beside the app.
        if (path === '/report') return answer(200, { 'content-type': 'text/html' }, 'from the server')
        if (host.moved && path === '/') return answer(302, { location: '/report' })
        // As Cloudflare Pages does: "/back.html" lives at "/back".
        if (host.pretty && path === '/back.html') return answer(308, { location: `/back${query && `?${query}`}` })
        let file = join(host.root, path === '/' ? 'index.html' : path === '/back' ? 'back.html' : decodeURIComponent(path))
        if (!existsSync(file) || statSync(file).isDirectory()) return answer(404)
        const body = readFileSync(file), tag = `"${createHash('sha256').update(body).digest('hex').slice(0, 16)}"`
        const headers = { 'content-type': types[extname(file)] ?? 'application/octet-stream', etag: tag, 'cache-control': host.forever ? 'public, max-age=31536000' : 'public, max-age=0, must-revalidate' }
        if (q.headers['if-none-match'] === tag) return answer(304, headers)
        answer(200, headers, body)
    }, opened ? host.slow(path) : 0)
    // One file can be held back, until the test lets it go.
    if (path === host.hold && !host.release) return void (host.release = go)
    go()
}).listen(0)
const site = `http://localhost:${server.address().port}/`

// Firefox draws only when told to, and on Linux only in a window: give it one there with `xvfb-run -a`.
const window = kind === 'firefox' ? { headless: !process.env.DISPLAY, firefoxUserPrefs: { 'webgl.force-enabled': true } } : {}
const launch = () => kind === 'chromium' ? browser() : playwright()[kind].launch(window)
let engine = await launch()
const checks = [], check = (what, ok, but = '') => { checks.push(ok); console.log(ok ? `✓ ${what}` : `✗ ${what}${but && `: ${but}`}`) }

/** A page that has drawn nothing may never answer. */
const soon = (asked) => Promise.race([asked.catch((e) => e.message.split('\n')[0]), new Promise((ok) => setTimeout(ok, 8000, 'no answer'))])
const frame = (page, timeout) => page.waitForFunction(() => performance.getEntriesByName('blood:frame').length, null, { timeout, polling: 50 }).then(() => true, () => false)
/** Opens the app and says which build came, its page and every file of code it ran, or "nothing" when none was drawn in time. */
async function open(page, { within = 15000, path = '' } = {}) {
    const from = Date.now()
    try { await page.goto(site + path, { waitUntil: 'commit', timeout: within }) } catch { return 'nothing' }
    if (!await frame(page, Math.max(1, within - (Date.now() - from)))) return 'nothing'
    const codes = await page.evaluate(() => [...new Set([document.querySelector('script[type=module]').src, ...performance.getEntriesByType('resource').map((e) => e.name)].flatMap((u) => u.match(/code-\w+/) ?? []))])
    return codes.map((code) => code === codeOf(A) ? 'A' : code === codeOf(B) ? 'B' : code).join(' with files of ')
}
/** The file of the assets that differs between the builds, as the app itself reads it. */
const note = (page) => soon(page.evaluate(() => blood.native.files.read('asset:note.txt').then((b) => new TextDecoder().decode(b))))
/** The status of a file of a build's code, asked for by a page that is open. */
const late = (page, root) => soon(page.evaluate((path) => fetch(path).then((r) => r.status), `${codeOf(root)}/ui/turn.js`))
/** Waits until the worker has its copy and answers for the page. */
const kept = (page) => page.evaluate(async () => {
    await navigator.serviceWorker.ready
    if (!navigator.serviceWorker.controller) await new Promise((ok) => navigator.serviceWorker.addEventListener('controllerchange', ok, { once: true }))
})
/** Has the browser look for a new worker, and waits until the one of `root` has taken over. */
const replaced = (page, root, tries = 300) => page.evaluate(async ([name, tries]) => {
    const worker = await navigator.serviceWorker.getRegistration()
    for (let i = 0; i < tries; i += 1) {
        if (i % 20 === 0) await worker.update().catch(() => {})
        await new Promise((ok) => setTimeout(ok, 100))
        if (!worker.installing && !worker.waiting && worker.active?.state === 'activated' && (await caches.keys()).includes(`blood ${name}`)) return true
    }
    return false
}, [nameOf(root), tries]).catch(() => false)

/** `saved`: with a browser's cache on disk, which a throwaway session of Safari's engine lacks. */
async function test(what, body, { saved = false } = {}) {
    reset()
    // A worker gone wrong can take the whole browser with it, and the rest is still to be tried.
    if (!engine.isConnected()) engine = await launch()
    const size = { viewport: { width: 402, height: 874 } }
    const context = saved && kind === 'webkit' ? await playwright().webkit.launchPersistentContext(mkdtempSync(join(tmpdir(), 'web-open-profile-')), size) : await engine.newContext(size)
    console.log(`${what}:`)
    let late
    try { await Promise.race([body(context), new Promise((_, no) => { late = setTimeout(no, 120000, new Error('not done in two minutes')) })]) } catch (e) { check(what, false, e.message.split('\n')[0]) }
    clearTimeout(late)
    await soon(context.close())
    server.closeAllConnections()
}
/** A tab of an app that was visited before, build A kept. */
async function visited(context) {
    const page = await context.newPage()
    if (await open(page, { within: 60000 }) !== 'A') throw new Error('the first visit drew nothing')
    await kept(page)
    await page.close()
}
const never = () => true, thePage = (path) => path === '/' || path === '/index.html'

await test('a first visit', async (context) => {
    await visited(context)
    const twice = Object.entries(Object.groupBy(host.log.filter((x) => x.status === 200), (x) => x.path)).filter(([path, all]) => path !== '/' && all.length > 1).map(([path]) => path)
    check('downloads each file of the build once', twice.length === 0, `twice: ${twice.join(' ')}`)
}, { saved: true })

await test('the edges of the screen, which the browser colors', async (context) => {
    for (const colorScheme of ['dark', 'light']) {
        const page = await context.newPage()
        await page.emulateMedia({ colorScheme })
        await open(page, { within: 60000 })
        const shot = (await page.screenshot({ clip: { x: 4, y: 600, width: 1, height: 1 } })).toString('base64')
        const [drawn, ...around] = await page.evaluate(async (shot) => {
            const picture = Object.assign(new Image(), { src: `data:image/png;base64,${shot}` }), g = document.createElement('canvas').getContext('2d')
            await picture.decode()
            g.drawImage(picture, 0, 0)
            const parts = (color) => color.match(/\d+/g).slice(0, 3).map(Number)
            // Safari takes the body's color, others the document's or the one named for them.
            return [[...g.getImageData(0, 0, 1, 1).data].slice(0, 3), parts(getComputedStyle(document.documentElement).backgroundColor), parts(getComputedStyle(document.body).backgroundColor), parts(document.querySelector('meta[name=theme-color]').content)]
        }, shot)
        check(`are the app's own color, ${colorScheme}`, around.every((color) => color.every((v, i) => Math.abs(v - drawn[i]) <= 2)), `drawn ${drawn}, the document, the body and the name ${around.join(' | ')}`)
        await page.close()
    }
})

await test('a server that never answers', async (context) => {
    await visited(context)
    host.hang = never
    const page = await context.newPage()
    const drawn = await open(page)
    check('the kept build is drawn', drawn === 'A', drawn)
    check('with its own file', await note(page) === 'one', await note(page))
})

await test('a server that answers with an error', async (context) => {
    await visited(context)
    host.status = () => 500
    const drawn = await open(await context.newPage())
    check('the kept build is drawn', drawn === 'A', drawn)
})

await test('a new build on the server, a healthy network', async (context) => {
    // As if a build from long ago were still kept.
    const old = await context.newPage()
    await old.goto(`${site}licenses.txt`)
    await old.evaluate(() => caches.open('blood 000000000000'))
    await old.close()
    await visited(context)
    host.root = B
    const before = host.log.length
    const page = await context.newPage()
    const drawn = await open(page)
    check('the first visit after it draws the new build', drawn === 'B', drawn)
    const word = await note(page)
    check('and is given the new file, not the one kept', word === 'two', word)
    check('the new build is kept', await replaced(page, B))
    const again = host.log.slice(before).filter((x) => x.path === '/assets/fonts/Inter.ttf').length
    check('a file that did not change is not asked for again', again === 0, `asked for ${again} times`)
    // Longer than the worker takes to hear the pages and tidy.
    await page.waitForTimeout(3000)
    const left = await page.evaluate(() => caches.keys()).then((k) => k.join(' '))
    check('beside the one before it, and older ones are let go', left === `blood ${nameOf(A)} blood ${nameOf(B)}`, left)
})

await test('a new build on the server, a page that comes too late', async (context) => {
    await visited(context)
    host.root = B
    host.slow = (path) => thePage(path) ? 12000 : 0
    const before = host.log.length
    const page = await context.newPage()
    const drawn = await open(page, { within: 10000 })
    check('the kept build is drawn', drawn === 'A', drawn)
    check('its file is its own', await note(page) === 'one', await note(page))
    check('the new one is fetched behind it and takes over', await replaced(page, B))
    const word = await note(page), code = await late(page, A)
    check('the open page still gets its own files, gone from the server', word === 'one' && code === 200, `${word}, ${code}`)
    const shared = [...new Set(host.log.slice(before).map((x) => x.path))].filter((p) => p.startsWith(`/${codeOf(B)}/ui/`) || p === '/assets/fonts/Inter.ttf')
    check('what did not change was taken from the old copy', shared.length === 0, shared.join(' '))
    host.hang = never
    const next = await context.newPage()
    const after = await open(next)
    check('the next visit draws the new build, with no network', after === 'B' && await note(next) === 'two', after)
})

// Two builds on, the first one's copy is no longer "the one before": it stays only for the tab that is still of it.
for (const busy of [false, true]) await test(`a tab left open over two new builds${busy ? ', saying nothing' : ''}`, async (context) => {
    await visited(context)
    const first = await context.newPage()
    await open(first)
    if (busy) {
        // Busy here, or put to sleep by a browser. It asks with "range", which the worker leaves to the network.
        await first.evaluate(() => void setTimeout(() => {
            const held = new XMLHttpRequest()
            held.open('GET', 'held', false)
            held.setRequestHeader('range', 'bytes=0-')
            held.send()
        }))
        while (!host.release) await new Promise((ok) => setTimeout(ok, 50))
    }
    host.root = B
    const second = await context.newPage()
    check('the second tab draws the new build', await open(second) === 'B')
    check('and has its file before the new worker is there', await note(second) === 'two', await note(second))
    check('the new worker takes over', await replaced(second, B))
    host.root = C
    check('and the one after it', await replaced(second, C))
    // Longer than the worker waits for a page's word.
    await second.waitForTimeout(3000)
    if (busy) host.release()
    const word = await note(first), code = await late(first, A)
    check('the first tab still gets its own build', word === 'one' && code === 200, `${word}, ${code}`)
    check('the second its own', await note(second) === 'two', await note(second))
})

/** A page of build A from the kept copy, and the new worker taking over before it has loaded. */
async function midway(context) {
    await visited(context)
    // A page of the same folder that is none of the app's builds: the new worker is free to tidy.
    const watcher = await context.newPage()
    await watcher.goto(`${site}licenses.txt`)
    await watcher.evaluate(() => {
        navigator.serviceWorker.addEventListener('message', (e) => e.ports[0]?.postMessage('none'))
        navigator.serviceWorker.startMessages()
    })
    // The new worker comes as far as its last file, the app is opened, and only then does it take over.
    host.root = B
    host.hold = '/assets/note.txt'
    await watcher.evaluate(() => navigator.serviceWorker.getRegistration().then((r) => void r.update()))
    while (!host.release) await new Promise((ok) => setTimeout(ok, 50))
    host.slow = (path) => thePage(path) ? 30000 : 0
    const page = await context.newPage()
    const loading = open(page)
    await new Promise((ok) => setTimeout(ok, 500))
    host.release()
    const took = await replaced(watcher, B, 250)
    const drawn = await loading
    return { took, drawn, word: await note(page) }
}

await test('a worker replaced while a page is loading', async (context) => {
    let got = await midway(context)
    // Chrome now and then leaves a new worker waiting when a page is slow to load as it arrives, with or without a copy:
    // then nothing was replaced, and it is played again.
    for (let i = 0; !got.took && i < 2; i += 1) {
        reset()
        server.closeAllConnections()
        const again = await engine.newContext({ viewport: { width: 402, height: 874 } })
        got = await midway(again)
        await soon(again.close())
    }
    check('the new worker took over meanwhile, and the page draws its own build', got.took && got.drawn === 'A', `${got.took}, ${got.drawn}`)
    check('with its own file', got.word === 'one', got.word)
})

await test('a server that sends long max-age for everything', async (context) => {
    host.forever = true
    await visited(context)
    host.root = B
    const page = await context.newPage()
    await open(page)
    check('the new worker takes over', await replaced(page, B))
    const copy = await page.evaluate(async (name) => {
        const cache = await caches.open(`blood ${name}`), found = {}
        for (const q of await cache.keys()) {
            const bytes = await (await cache.match(q)).arrayBuffer()
            found[new URL(q.url).pathname] = Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', bytes)), (x) => x.toString(16).padStart(2, '0')).join('')
        }
        return found
    }, nameOf(B))
    const wrong = Object.entries(copy).filter(([path, sum]) => createHash('sha256').update(readFileSync(join(B, path === '/' ? 'index.html' : decodeURIComponent(path)))).digest('hex') !== sum).map(([path]) => path)
    check('its copy is the new build, file for file', Object.keys(copy).length > 10 && wrong.length === 0, `${Object.keys(copy).length} files, stale: ${wrong.join(' ')}`)
})

await test('the way back from a sign-in', async (context) => {
    host.pretty = true
    await visited(context)
    for (const [what, hang] of [['a server that sends "back.html" to "back"', () => false], ['a server that never answers', never]]) {
        host.hang = hang
        const app = await context.newPage()
        await open(app)
        const said = app.evaluate(() => new Promise((ok) => {
            new BroadcastChannel('blood:com.example.starter:back').onmessage = (m) => ok(m.data)
            setTimeout(() => ok('nothing'), 8000)
        }))
        const back = await context.newPage()
        await back.goto(`${site}back.html?code=1&state=two`, { waitUntil: 'commit', timeout: 8000 }).catch(() => {})
        const word = await said
        check(`with ${what}, the app hears the address`, word === `${site}back.html?code=1&state=two`, word)
        await back.close().catch(() => {})
        await app.close()
    }
})

await test('an app that has moved', async (context) => {
    await visited(context)
    host.moved = true
    const page = await context.newPage()
    await page.goto(site, { timeout: 15000 })
    const words = await page.evaluate(() => document.body.textContent)
    check('the browser goes where the server sends it, though a copy is kept', page.url() === `${site}report` && words === 'from the server', page.url())
})

await test('a page of the server itself that takes long', async (context) => {
    await visited(context)
    host.slow = (path) => path === '/report' ? 6000 : 0
    const page = await context.newPage()
    await page.goto(`${site}report`, { timeout: 15000 })
    const words = await page.evaluate(() => document.body.textContent)
    check('is waited for, not answered with the app', words === 'from the server', words.slice(0, 80))
})

await engine.close()
server.close()
server.closeAllConnections()
if (!keep) rmSync(made, { recursive: true, force: true })
process.exit(checks.every(Boolean) ? 0 : 1)
