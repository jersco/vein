// A real drag from outside onto the Gallery's drop area, in a browser without a window: Chromium makes its own
// `dragover` and `drop`, with real files (`Input.dispatchDragEvent`). The fast tests play `p.drop`, which never
// meets the browser.
//   ./vein build web gallery && node scripts/web-drop.mjs build/web/gallery
import http from 'node:http'
import { existsSync, mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { extname, join, resolve } from 'node:path'
import { browser } from '../pkg/testing/browser-soft.mjs'

const root = resolve(process.argv[2] ?? 'build/web/gallery')
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    let file = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    if (!existsSync(file) || statSync(file).isDirectory()) file = join(root, 'index.html')
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)

// A picture, one whose name carries the marks that part dragged things, and a paper.
const given = mkdtempSync(join(tmpdir(), 'web-drop-'))
const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==', 'base64')
const file = (name, bytes) => { const at = join(given, name); writeFileSync(at, bytes); return at }
const picture = file('leaf.png', png), marked = file('le\u001Ea\u001Ff.png', png), paper = file('paper.pdf', '%PDF-1.4\n%%EOF\n')

const chromium = await browser()
const context = await chromium.newContext({ viewport: { width: 1200, height: 900 } })
const page = await context.newPage()
const broken = [], checks = []
page.on('pageerror', (e) => broken.push(e.message))
// A step that never comes ends here, with what the page showed.
process.on('uncaughtException', async (e) => {
    console.error(`✗ ${e.message}`)
    console.error(`on the page: ${(await page.locator('[role=button], [role=textbox]').evaluateAll((all) => all.map((x) => x.getAttribute('aria-label') ?? x.textContent)).catch(() => [])).join(' | ')}`)
    await page.screenshot({ path: join(root, '..', 'web-drop.png') }).catch(() => {})
    process.exit(1)
})
const check = (what, ok, but) => { checks.push(ok); console.log(ok ? `✓ ${what}` : `✗ ${what}: ${but}`) }
const rest = () => page.waitForTimeout(700)
// A click goes to a place, and a page that still glides has something else there by then: wait until it stands still.
const press = async (locator) => {
    for (let was = '', i = 0; i < 50; i += 1) {
        const at = JSON.stringify(await locator.boundingBox())
        if (at === was) break
        was = at
        await page.waitForTimeout(300)
    }
    await page.evaluate((x) => log.push(x), 'press ' + locator + ' ' + JSON.stringify(await locator.boundingBox()))
    await locator.click({ force: true })
    await rest()
}

await page.goto(`http://localhost:${server.address().port}/`)
await page.locator('[role=button]').first().waitFor({ state: 'attached', timeout: 60000 })
await page.evaluate(() => {
    window.log = []; const send = blood.send.bind(blood); let last = 0
    blood.send = (kind, ...m) => { const t = performance.now(), r = send(kind, ...m); const d = performance.now() - t; log.push([Math.round(t), kind, m[0], m[1], m[2], r, Math.round(d)]); return r }
})
await rest()
// The Components window hangs off the Lists tab, and finds its part by search.
await press(page.getByRole('button', { name: 'Lists' }).first())
const link = page.getByRole('button', { name: /^Components/ }).first()
for (let i = 0; i < 20 && !(await link.count()); i += 1) { await page.mouse.move(600, 450); await page.mouse.wheel(0, 500); await rest() }
await press(link)
{ const n = await page.getByRole('textbox', { name: 'Search parts' }).count(); if (!n || process.env.TELL) { const l = await page.evaluate(() => log); let k = 0; for (const e of l) { if (typeof e === 'string') { console.log(e); k = 0 } else console.log(e.join(' ')) } } console.log('OPENED', n); process.exit(n ? 0 : 1) }
await page.keyboard.type('Drop area')
await rest()
await page.getByRole('button', { name: /Pictures only/ }).first().waitFor({ state: 'attached' })

// What the app is told, as the host words it.
await page.evaluate(() => {
    const send = blood.send.bind(blood)
    window.told = []
    blood.send = (kind, ...more) => { if (kind === 271 && more[0] === 2) window.told.push(new TextDecoder().decode(more[3])); return send(kind, ...more) }
})

const cdp = await context.newCDPSession(page)
const event = async (type, at, data) => { await cdp.send('Input.dispatchDragEvent', { type, x: at.x, y: at.y, data }); await page.waitForTimeout(120) }
const hold = async (at, data) => { await event('dragEnter', at, data); await event('dragOver', at, data); await rest() }
const drag = async (at, data) => { await hold(at, data); await event('drop', at, data); await rest() }
const files = (...paths) => ({ items: [], files: paths, dragOperationsMask: 1 })
const words = (type, value) => ({ items: [{ mimeType: type, data: value }], dragOperationsMask: 1 })
const middle = async (locator) => { const b = await locator.boundingBox(); return { x: b.x + b.width / 2, y: b.y + b.height / 2 } }
const area = await middle(page.getByRole('button', { name: /Pictures only/ }).first())
const paths = async () => (await page.getByText(/tmp:dropped\//).allTextContents()).join(' ').match(/tmp:dropped\/[^\s,]+/g) ?? []
const bytes = async (path) => Buffer.from(await page.evaluate(async (p) => [...await blood.native.files.read(p)], path))

// What it says is drawn, not spoken: its pixels say which face is up, and the host what it was answered.
const box = await page.getByRole('button', { name: /Pictures only/ }).first().boundingBox()
const look = () => page.screenshot({ clip: box })
const takes = () => page.evaluate(() => blood.takes)
const atRest = await look()
await hold(area, files(picture))
const held = await look()
check('a picture held over is welcomed, and the area lights with nothing else moving', await takes() && !held.equals(atRest), 'not taken, or not drawn')
await event('drop', area, files(picture))
await rest()
let got = await paths()
check('it is taken under its own name', got.length === 1 && got[0].endsWith('/leaf.png'), got)
check('and reads back as it was', got.length === 1 && (await bytes(got[0])).equals(png), 'other bytes')

const before_paper = await look()
await hold(area, files(paper))
const refused = await look()
check('a PDF on a pictures-only area is refused, and it says so', !(await takes()) && !refused.equals(held) && !refused.equals(before_paper), 'taken, or not drawn')
await event('drop', area, files(paper))
await rest()
check('and not taken', (await paths()).join() === got.join(), await paths())

await drag(area, files(marked))
got = await paths()
check('the marks are out of a name, also of the file written', got[0]?.endsWith('/leaf.png') && (await bytes(got[0])).equals(png), got)

await page.evaluate(() => { window.told = [] })
await drag(area, words('text/uri-list', 'https://example.com/a\u001Ef public.png public.image\u001Ftmp:other'))
const lies = await page.evaluate(() => window.told)
check('a link cannot add a thing of its own', lies.every((t) => !t.includes('\u001E')), JSON.stringify(lies))

const before = page.url()
await drag({ x: 8, y: 450 }, files(picture))
check('a file dropped beside the area is not opened', page.url() === before && (await paths()).join() === got.join(), page.url())

// A field of the page's own, not the app's: words go into it as into any field.
await page.evaluate(() => {
    const field = Object.assign(document.createElement('input'), { id: 'own' })
    field.style.cssText = 'position:fixed;left:20px;bottom:20px;width:240px;height:40px;z-index:9'
    document.body.append(field)
})
await drag(await middle(page.locator('#own')), words('text/plain', 'carried in'))
check("words go into a page's own field", await page.locator('#own').inputValue() === 'carried in', await page.locator('#own').inputValue())

check('the pages load without an error', broken.length === 0, broken[0])

await chromium.close()
server.close()
rmSync(given, { recursive: true, force: true })
process.exit(checks.every(Boolean) ? 0 : 1)
