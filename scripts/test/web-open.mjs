// Opening a built web app again, on a network that lets it down, and after a new build was put on the server. The app's
// service worker (`pkg/ui/ext/web/sw.js`) keeps a copy: a page and everything it names must come from one build.
//   node scripts/test/web-open.mjs [chromium|webkit|firefox, or VEIN_BROWSER] [folder to keep the two builds in]
// Makes a blank app with vein, builds it, changes it and builds it again, and serves the two from a server of its own.
import http from 'node:http'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { extname, join, resolve } from 'node:path'
import { browser, kind as chosen, options, playwright } from '../../pkg/testing/browser.mjs'

const [kind = chosen, keep] = process.argv.slice(2)

// The two builds: B differs from A in a word of the code, in a file of the assets and in the app's title.
const made = resolve(keep ?? mkdtempSync(join(tmpdir(), 'web-open-')))
const A = join(made, 'a'), B = join(made, 'b'), C = join(made, 'c')
// D and E are two builds of the same app once it has addresses of its own.
const D = join(made, 'd'), E = join(made, 'e')
if (!existsSync(E)) {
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
    change('app.blood', '/// How every screen looks.', `@derive(Eq)
pub enum Place { Home }
impl vein.Address for Place {
    fn address(_p: Self) -> vein.Link { vein.link([]) }
    fn place(_a: vein.At) -> Self { .Home }
}

/// How every screen looks.`)
    change('app.blood', 'let e = s.system.env(look())', `let e = s.system.env(look())
    vein.addresses(mut v, Place.Home) { _a => .Tapped }`)
    build(D, 'one')
    change('app.blood', '"Tap here"', '"Tap now"')
    build(E, 'two')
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
const reset = () => Object.assign(host, { root: A, hang: () => false, slow: () => 0, status: () => 0, says: null, pretty: false, moved: '', unknown: null, once: null, down: false, visitors: false, hold: null, release: null, log: [] })
reset()
const server = http.createServer((q, r) => {
    const [path, query = ''] = q.url.split(/\?(.*)/s)
    const asked = { path, url: q.url, status: 0, from: q.headers.referer }
    host.log.push(asked)
    if (host.down) return void q.socket.destroy()
    if (host.hang(path)) return
    const answer = (status, headers = {}, body = '') => { asked.status = status; r.writeHead(status, headers); r.end(body) }
    // Holds the main thread of a tab that asked and waits, until the test lets it go.
    if (path === '/held') return void (host.release = () => answer(200))
    // "slow" delays what a person opens, not what the worker fetches behind it. A page is asked for as HTML, also when a
    // worker passes the request on.
    const opened = (q.headers.accept ?? '').includes('text/html')
    const go = () => setTimeout(() => {
        if (host.status(path)) return answer(host.status(path), { 'content-type': 'text/html' }, 'The server has a bad day.')
        // What the server answers once, and then no more.
        if (q.url === host.once?.url) return host.log.filter((x) => x.url === q.url).length > 1 ? answer(410, { 'content-type': 'text/plain' }, 'Taken.') : answer(...host.once.answer)
        // As some servers do: whoever comes without a cookie is given one, a moment later.
        if (host.visitors && path === '/' && !q.headers.cookie?.includes('who=')) return void setTimeout(answer, 500, 200, { 'content-type': 'text/html; charset=utf-8', 'set-cookie': 'who=anyone; Path=/' }, readFileSync(join(host.root, 'index.html')))
        // A page of the server's own, beside the app.
        if (path === '/report') return answer(200, { 'content-type': 'text/html' }, 'from the server')
        if (host.moved && path === '/') return answer(302, { location: host.moved })
        // As Cloudflare Pages does: "/back.html" lives at "/back".
        if (host.pretty && path === '/back.html') return answer(308, { location: `/back${query && `?${query}`}` })
        let file = join(host.root, path === '/' ? 'index.html' : path === '/back' ? 'back.html' : decodeURIComponent(path))
        if (!existsSync(file) || statSync(file).isDirectory()) {
            // A host of an app with addresses has its page at every path.
            if (![D, E].includes(host.root) || path.includes('.')) return answer(404)
            // As Cloudflare Workers does beside code of your own: the page is for a browser's own navigation.
            if (host.unknown && q.headers['sec-fetch-mode'] !== 'navigate') return answer(...host.unknown)
            file = join(host.root, 'index.html')
        }
        const body = readFileSync(file), tag = `"${createHash('sha256').update(body).digest('hex').slice(0, 16)}"`
        const headers = { 'content-type': types[extname(file)] ?? 'application/octet-stream', etag: tag, ...host.says ?? { 'cache-control': 'public, max-age=0, must-revalidate' } }
        if (q.headers['if-none-match'] === tag) return answer(304, headers)
        answer(200, headers, body)
    }, opened ? host.slow(path) : 0)
    // One file can be held back, until the test lets it go.
    if (path === host.hold && !host.release) return void (host.release = go)
    go()
}).listen(0)
const site = `http://localhost:${server.address().port}/`

const launch = () => browser(kind)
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
    return codes.map((code) => [A, B, D, E].find((root) => codeOf(root) === code)?.slice(-1).toUpperCase() ?? code).join(' with files of ')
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
/** Waits for the copy of `root`, without asking the browser to look for a new worker: it does that by itself. */
const arrives = (page, root) => page.waitForFunction((name) => caches.keys().then((k) => k.includes(`blood ${name}`)), nameOf(root), { timeout: 30000, polling: 200 }).then(() => true, () => false)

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
/** A tab of an app that was visited before, build A kept, or `build`. */
async function visited(context, { path = '', build = 'A' } = {}) {
    const page = await context.newPage()
    if (await open(page, { within: 60000, path }) !== build) throw new Error('the first visit drew nothing')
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

// Hosts that let a browser use the page without asking. A date a day old and no more, and a browser guesses a few hours.
const yesterday = new Date(Date.now() - 86400e3).toUTCString()
/** A visit to the app, and `then` in the same browser, closed in between or not. Closed, it starts the worker anew for
 *  what comes next, which Chrome treats another way. */
async function later(closed, visit, then) {
    const profile = mkdtempSync(join(tmpdir(), 'web-open-profile-')), start = () => playwright()[kind].launchPersistentContext(profile, { ...options(kind), viewport: { width: 402, height: 874 } })
    let context = await start()
    await visited(context, visit)
    if (closed) {
        await context.close()
        server.closeAllConnections()
        context = await start()
    }
    await then(context)
    await soon(context.close())
    rmSync(profile, { recursive: true, force: true })
}
/** A visit to `path`, a new build put on the server, and a visit again. */
async function deployed(closed, { path = '', from = A, to = B } = {}) {
    host.root = from
    await later(closed, { path, build: from.slice(-1).toUpperCase() }, async (context) => {
        host.root = to
        const page = await context.newPage()
        const drawn = await open(page, { path })
        check('the first visit after a new build draws it', drawn === to.slice(-1).toUpperCase(), drawn)
        const word = await note(page)
        check('with its own file', word === 'two', word)
        const at = await soon(page.evaluate(() => performance.getEntriesByType('navigation')[0].name))
        check('where the visitor was going', at === site + path, at)
        check('and the browser finds the new worker by itself', await arrives(page, to))
    })
}
const between = (closed) => closed ? 'the browser closed in between' : 'the browser still open'
for (const [what, says] of [['a server that says nothing about how long a page is good', { 'last-modified': yesterday }], ['a server that calls its pages good for ten minutes', { 'cache-control': 'max-age=600' }]]) for (const closed of [false, true]) await test(`${what}, ${between(closed)}`, async () => {
    host.says = says
    await deployed(closed)
})
for (const [what, says] of [['a server that says nothing about how long a page is good', { 'last-modified': yesterday }], ['a server that calls its pages good for ten minutes', { 'cache-control': 'max-age=600' }]]) for (const closed of [false, true]) await test(`an address, at ${what}, ${between(closed)}`, async () => {
    host.says = says
    await deployed(closed, { path: 'notes/5', from: D, to: E })
})
for (const [what, ...unknown] of [['404', 404, { 'content-type': 'text/plain' }, 'no such thing'], ['200 and JSON', 200, { 'content-type': 'application/json' }, '{}']]) for (const closed of [false, true]) {
    const name = `an address where all but a navigation is answered ${what}, ${between(closed)}`
    // There it cannot be told from a server's own answer.
    if (kind === 'firefox' && unknown[0] === 200) console.log(`skipped: ${name}, which no worker of Firefox's can ask as a navigation`)
    else await test(name, async () => {
        host.unknown = unknown
        await deployed(closed, { path: 'notes/5', from: D, to: E })
    })
}

// What a server of one's own answers once only, at a path that could be an address of the app's or after "?": a sign-in
// link, a file. It is asked for once, by the browser, whether the worker runs or is started for it.
const words = (type, more = {}) => [200, { 'content-type': type, ...more }, 'yours']
const answers = {
    'a redirect': [302, { location: '/report' }],
    'a picture': [200, { 'content-type': 'image/svg+xml' }, '<svg xmlns="http://www.w3.org/2000/svg"/>'],
    'words offered as a file': words('text/plain', { 'content-disposition': 'inline; filename="ticket.txt"' }),
    'data': words('application/json'),
    'a page of its own': words('text/html'),
}
for (const [what, answer] of Object.entries(answers)) for (const url of ['/tickets/abc', '/?token=abc']) for (const closed of [false, true]) await test(`${what} given once at ${url}, ${between(closed)}`, async () => {
    host.root = D
    await later(closed, { build: 'D' }, async (context) => {
        host.once = { url, answer }
        const page = await context.newPage()
        const got = await page.goto(site + url.slice(1), { timeout: 15000 })
        const [status, headers] = answer
        const came = status === 302 ? `${got.status()} at ${page.url().slice(site.length)}` : `${got.status()} ${got.headers()['content-type']}`
        check('arrives', came === (status === 302 ? '200 at report' : `200 ${headers['content-type']}`), came)
        const times = host.log.filter((x) => x.url === url).map((x) => x.status)
        check('and is asked for once', times.length === 1, `${times}`)
    })
})

await test('a cookie a sign-in link sets, at a server that gives every visitor one', async (context) => {
    host.root = D
    await visited(context, { build: 'D' })
    host.visitors = true
    host.once = { url: '/?token=abc', answer: [302, { location: '/licenses.txt', 'set-cookie': 'who=me; Path=/' }] }
    const page = await context.newPage()
    await page.goto(`${site}?token=abc`, { timeout: 15000 })
    // Longer than the server waits with its own.
    await page.waitForTimeout(1500)
    const who = (await context.cookies()).map((c) => `${c.name}=${c.value}`).join()
    check('stays', who === 'who=me', who)
})

for (const path of ['', 'notes/5', '?token=abc']) await test(`/${path}, with a server that cannot be reached or says nothing`, async (context) => {
    host.root = D
    await visited(context, { build: 'D' })
    for (const [what, lose] of [['cannot be reached', { down: true }], ['never answers', { down: false, hang: never }]]) {
        Object.assign(host, lose)
        let page = await context.newPage(), drawn = await open(page, { path })
        // Safari's engine, as Playwright drives it, loses about one such page in fifty, with any worker: once more.
        if (drawn === 'nothing' && kind === 'webkit') {
            console.log('  nothing was drawn, asked once more')
            await page.close()
            page = await context.newPage()
            drawn = await open(page, { path })
        }
        check(`draws the kept build where the server ${what}`, drawn === 'D', drawn)
        await page.close()
        server.closeAllConnections()
    }
})

await test('an address, where the front page sends elsewhere', async (context) => {
    host.root = D
    await visited(context, { build: 'D' })
    host.moved = `${site}report`
    host.root = E
    const page = await context.newPage()
    const drawn = await open(page, { path: 'notes/5' })
    check('shows the app the address answers with', drawn === 'E', drawn)
})

await test('where the server is told a visitor came from', async (context) => {
    await visited(context)
    const ways = [['a page of the app', `${site}licenses.txt`], ['another site', 'http://elsewhere.example/'], ['nowhere', undefined]]
    for (const [what, from] of ways) {
        const page = await context.newPage(), before = host.log.length
        await page.goto(site, { referer: from, waitUntil: 'commit', timeout: 15000 })
        await frame(page, 15000)
        const told = host.log.slice(before).find((x) => x.path === '/')?.from
        // Another site may be named or left out, but never as if the visitor came from the worker.
        check(`coming from ${what}`, from?.startsWith(site) ? told === from : told === undefined || told === from, `${told}`)
        await page.close()
    }
})

await test('a server that sends long max-age for everything', async (context) => {
    host.says = { 'cache-control': 'public, max-age=31536000' }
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

// Another address of the same server is another site to a browser, as a sign-in's page is.
for (const [what, to] of [['on the same site', `${site}report`], ['to another site', `${site.replace('localhost', '127.0.0.1')}report`]]) await test(`an app that has moved ${what}`, async (context) => {
    await visited(context)
    host.moved = to
    const page = await context.newPage()
    await page.goto(site, { timeout: 15000 })
    const words = await page.evaluate(() => document.body.textContent)
    check('the browser goes where the server sends it, though a copy is kept', page.url() === to && words === 'from the server', `${page.url()} ${words.slice(0, 60)}`)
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
