// The Gallery's addresses in a browser without a window: the address bar, Back and Forward, reload, a pasted link, a layer
// open, a redirect. The fast tests run Blood's rules (`pkg/ui/ext/address_bar.blood`), not the browser's history.
//   ./vein build web gallery && node scripts/test/web-address.mjs build/web/gallery
import http from 'node:http'
import { existsSync, readFileSync, statSync } from 'node:fs'
import { extname, join, resolve } from 'node:path'
import { browser, kind } from '../../pkg/testing/browser.mjs'

const root = resolve(process.argv[2] ?? 'build/web/gallery')
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
// As a static host answers: the file, or else 404.html with its status where there is one (GitHub Pages), and
// index.html where there is none (Cloudflare Pages; Netlify by _redirects).
const server = http.createServer((q, r) => {
    const path = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    let file = path.endsWith('/') ? path + 'index.html' : path, status = 200
    if (!existsSync(file) || statSync(file).isDirectory()) {
        file = join(root, '404.html')
        if (existsSync(file)) status = 404
        else file = join(root, 'index.html')
    }
    r.writeHead(status, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)
const site = `http://localhost:${server.address().port}`
const engine = await browser()
// Playwright's Firefox sends a page with touch no pointer events for its mouse, and a phone's page of Safari's engine
// takes no wheel.
const context = await engine.newContext({ viewport: { width: 402, height: 874 }, ...(kind !== 'firefox' && { hasTouch: true, isMobile: kind === 'chromium' }) })
const broken = [], checks = []
// Every entry made, and whether a tap stood behind it: a browser's Back passes over those without.
await context.addInitScript(() => {
    const push = history.pushState.bind(history)
    window.pushed = []
    history.pushState = (state, title, url) => { window.pushed.push({ url: String(url), tapped: navigator.userActivation.isActive }); push(state, title, url) }
})
// The faces that turn up after the app's first frame: each has every line of words drawn again.
await context.addInitScript(() => {
    window.late = []
    document.fonts.addEventListener('loadingdone', (e) => { if (performance.getEntriesByName('blood:frame').length) window.late.push(...e.fontfaces.map((f) => f.family)) })
})
// Once, when a check asks for it: the app's code waits for `window.up()`, and what it is first told of its address
// is kept in `window.told`.
await context.addInitScript(() => {
    if (!sessionStorage.getItem('held')) return
    sessionStorage.removeItem('held')
    const wait = new Promise((go) => { window.up = go })
    for (const name of ['instantiate', 'instantiateStreaming']) {
        const real = WebAssembly[name]
        WebAssembly[name] = async (source, imports) => {
            await wait
            const made = await real.call(WebAssembly, source, imports), instance = made.instance ?? made
            // `blood_ios_event`'s second argument is the kind of event, its fifth the `b` of EV_ADDRESS (267).
            const exports = new Proxy({}, { get: (_, key) => key === 'blood_ios_event'
                ? (...a) => { if (a[1] === 267) window.told ??= a[4]; return instance.exports[key](...a) }
                : instance.exports[key] })
            const heard = Object.create(instance, { exports: { value: exports } })
            return made.instance ? { module: made.module, instance: heard } : heard
        }
    }
})
const page = await context.newPage()
page.on('pageerror', (e) => broken.push(e.message))

const rest = () => page.waitForTimeout(900)
const open = async (path) => { await page.goto(site + path); await page.locator('[role=button]').first().waitFor({ state: 'attached', timeout: 60000 }); await rest() }
const path = () => page.evaluate(() => location.pathname + location.search)
const entries = () => page.evaluate(() => history.length)
const sees = async (words) => (await page.getByText(words, { exact: true }).count()) + (await page.getByRole('button', { name: words, exact: true }).count()) + (await page.getByRole('heading', { name: words }).count()) > 0
const tap = async (name) => { await page.getByRole('button', { name, exact: true }).first().click({ force: true }); await rest() }
const back = async () => { await page.evaluate(() => history.back()); await rest() }
const forward = async () => { await page.evaluate(() => history.forward()); await rest() }
const check = (what, ok, but) => { checks.push([what, ok]); console.log(ok ? `✓ ${what}` : `✗ ${what}: ${but}`) }

await open('/')
check('the first page is "/"', await path() === '/', await path())
const late = await page.evaluate(() => window.late)
check('no font turns up after the first frame', late.length === 0, late.join(', '))
await tap('Lists')
check('a tab has its address', await path() === '/lists', await path())
// The page is scrolled, to see that it is found as it was left.
await page.mouse.move(200, 500)
await page.mouse.wheel(0, 120)
const row = page.getByRole('button', { name: 'Privacy, 3' }).first()
// The page glides to rest, however long that takes this computer.
let before = 0
for (let was = -1; was !== before;) { was = before; await rest(); before = (await row.boundingBox()).y }
await tap('Privacy, 3')
check('a pushed screen has its address', await path() === '/lists/Privacy', await path())
check('the tab is titled by the page', await page.title() === 'Privacy', await page.title())
await back()
check('Back shows the page before', await path() === '/lists' && await sees('Privacy, 3'), await path())
const after = (await row.boundingBox()).y
check('scrolled as it was left', Math.abs(after - before) < 1, `${before} then ${after}`)
await forward()
check('Forward shows it again', await path() === '/lists/Privacy' && await sees('This is the Privacy screen.'), await path())
await page.reload()
await rest()
await page.getByText('This is the Privacy screen.').waitFor({ state: 'attached', timeout: 60000 }).catch(() => {})
check('a reload shows the same page', await path() === '/lists/Privacy' && await sees('This is the Privacy screen.'), await path())
if (kind === 'firefox') {
    console.log("skipped: Back after a reload, which Playwright's Firefox takes on no page")
} else {
    await back()
    // A browser without a graphics chip can take seconds to let go of the page from before the reload, and draws no
    // frame meanwhile: what is checked is where Back goes, not how soon.
    await row.waitFor({ state: 'attached', timeout: 60000 }).catch(() => {})
    check('Back still works after a reload', await path() === '/lists' && await sees('Privacy, 3'), await path())
    // Back before the app is up again: its code is held until the person has pressed it.
    await open('/')
    await tap('Lists')
    await page.evaluate(() => sessionStorage.setItem('held', '1'))
    await page.reload()
    await page.waitForFunction(() => window.up)
    await page.evaluate(() => { history.back(); setTimeout(window.up, 100) })
    await page.locator('[role=button]').first().waitFor({ state: 'attached', timeout: 60000 })
    await rest()
    const told = await page.evaluate(() => window.told)
    check('Back while the app loads goes to the page before', await path() === '/', await path())
    check('and the app is told that the person went there', (told & 16) === 16, `flags ${told}`)
}
await open('/lists')

await open('/overlays')
check('a pasted link opens its page', await sees('Show cover'), await path())
const count = await entries()
await tap('Show cover')
check('a layer without an address keeps the address', await path() === '/overlays' && await sees('The whole window'), await path())
await back()
check('Back closes the layer and the address stays', await path() === '/overlays' && !(await sees('The whole window')), await path())
await tap('Show cover')
await tap('Close')
check('closing it in the app takes its entry back', await path() === '/overlays' && await page.evaluate(() => history.state.step) === false, JSON.stringify(await page.evaluate(() => history.state)))
await back()
check('and Back then goes to the page before', await path() === '/lists', await path())

// A step inside a layer (`View.on_back`): each Back takes one, and the entry it stood on is put back.
await open('/lists')
await tap('Overlays')
await tap('Commands')
await page.getByRole('button', { name: /^Move to/ }).first().click({ force: true })
await rest()
const project = () => page.getByRole('button', { name: /^Lisbon in May/ }).count()
check('a page within a layer is shown', await project() === 1, `${await project()}`)
const held = await entries()
await back()
check('Back leaves the page within the layer first', await project() === 0 && await page.getByRole('button', { name: /^Move to/ }).count() > 0, `${await project()}`)
check('with the entry put back and none added', await entries() === held && await page.evaluate(() => history.state.step) === true && await path() === '/overlays', JSON.stringify(await page.evaluate(() => history.state)))
await back()
check('the next Back closes the layer', await page.getByRole('button', { name: /^Move to/ }).count() === 0 && await path() === '/overlays', await path())
await back()
check('and the one after goes to the page before', await path() === '/lists', await path())

await open('/overlays/new-task')
check('a link opens a sheet that has an address', await sees('New Task'), await path())
await back()
check('Back closes it, on the first page of a visit too', await path() === '/overlays' && !(await sees('New Task')), await path())

await open('/lists')
await open('/nothing/here')
check('an address that leads nowhere is redirected', await path() === '/', await path())
await page.goBack()
await rest()
check('and Back does not bounce: it goes where the person was', await path() === '/lists', await path())

await open('/')
await tap('Lists')
await tap('Privacy, 3')
await tap('Controls')
check('several pages, several entries', await path() === '/', await path())
await back()
await back()
check('walked back through them', await path() === '/lists', await path())
const made = await page.evaluate(() => window.pushed)
check('every entry was made by a tap', made.length > 0 && made.every((m) => m.tapped), JSON.stringify(made))

// With no network, the app kept by its service worker answers any address.
await page.evaluate(() => navigator.serviceWorker.ready)
// The server is gone: Playwright's switch for no network does not reach a service worker in Safari's engine.
server.close()
server.closeAllConnections()
await open('/lists/Privacy').catch(() => {})
check('a deep address opens without a network', await sees('This is the Privacy screen.'), await path())

check("the pages load without an error", broken.length === 0, broken[0])

await engine.close()
process.exit(checks.every(([, ok]) => ok) ? 0 : 1)
