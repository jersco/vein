// A drag from outside onto the Gallery's drop area, in a browser without a window (VEIN_BROWSER says which). The fast
// tests play `p.drop`, which never meets the browser. Chromium makes its own `dragover` and `drop`, with real files
// (`Input.dispatchDragEvent`). Playwright cannot drag from outside in Safari's engine or Firefox: there the page makes
// the events itself, which tries what Vein does with them and not the browser's own dragging.
//   ./vein build web gallery && node scripts/test/web-drop.mjs build/web/gallery
import http from 'node:http'
import { existsSync, mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { basename, extname, join, resolve } from 'node:path'
import { browser, kind, stands } from '../../pkg/testing/browser.mjs'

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

const engine = await browser()
const real = kind === 'chromium'
const context = await engine.newContext({ viewport: { width: 1200, height: 900 } })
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
// The words a screen reader gets, which this reads and aims by, follow the picture a moment later.
const rest = async () => { await stands(page); await page.waitForTimeout(400) }
const middle = async (locator) => { const b = await locator.boundingBox(); return { x: b.x + b.width / 2, y: b.y + b.height / 2 } }
const press = async (locator) => { await rest(); await locator.click({ force: true }); await rest() }

await page.goto(`http://localhost:${server.address().port}/`)
await page.locator('[role=button]').first().waitFor({ state: 'attached', timeout: 60000 })
await rest()
// The Components window hangs off the Lists tab, and finds its part by search.
await press(page.getByRole('button', { name: 'Lists' }).first())
const link = page.getByRole('button', { name: /^Components/ }).first()
// Until it is in sight, and not only there behind the tab bar.
const inSight = async () => await link.count() > 0 && (await middle(link)).y < 700
for (let i = 0; i < 20 && !(await inSight()); i += 1) { await page.mouse.move(600, 450); await page.mouse.wheel(0, 300); await rest() }
await press(link)
await press(page.getByRole('textbox', { name: 'Search parts' }).first())
await page.keyboard.type('Drop area')
await rest()
await page.getByRole('button', { name: /Pictures only/ }).first().waitFor({ state: 'attached' })

// What the app is told, as the host words it.
await page.evaluate(() => {
    const send = blood.send.bind(blood)
    window.told = []
    blood.send = (kind, ...more) => { if (kind === 271 && more[0] === 2) window.told.push(new TextDecoder().decode(more[3])); return send(kind, ...more) }
})

const cdp = real && await context.newCDPSession(page)
/** The same event made by the page. Says whether the page kept the browser from doing what it would do by itself. */
const made = (type, at, data) => page.evaluate(([type, x, y, files, items]) => {
    const carried = new DataTransfer()
    for (const f of files) carried.items.add(new File([Uint8Array.from(f.bytes)], f.name, { type: f.type }))
    for (const i of items) carried.setData(i.mimeType, i.data)
    const name = { dragEnter: 'dragenter', dragOver: 'dragover', drop: 'drop' }[type]
    return window.kept = !document.elementFromPoint(x, y).dispatchEvent(new DragEvent(name, { bubbles: true, cancelable: true, composed: true, clientX: x, clientY: y, dataTransfer: carried }))
}, [type, at.x, at.y, (data.files ?? []).map((path) => ({ name: basename(path), bytes: [...readFileSync(path)], type: path.endsWith('.pdf') ? 'application/pdf' : 'image/png' })), data.items])
let kept = false
const event = async (type, at, data) => {
    if (real) await cdp.send('Input.dispatchDragEvent', { type, x: at.x, y: at.y, data })
    else kept = await made(type, at, data)
    await page.waitForTimeout(120)
}
const hold = async (at, data) => { await event('dragEnter', at, data); await event('dragOver', at, data); await rest() }
const drag = async (at, data) => { await hold(at, data); await event('drop', at, data); await rest() }
const files = (...paths) => ({ items: [], files: paths, dragOperationsMask: 1 })
const words = (type, value) => ({ items: [{ mimeType: type, data: value }], dragOperationsMask: 1 })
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
check('a file dropped beside the area is not opened', (real || kept) && page.url() === before && (await paths()).join() === got.join(), real ? page.url() : 'left to the browser')

// A field of the page's own, not the app's: words go into it as into any field.
await page.evaluate(() => {
    const field = Object.assign(document.createElement('input'), { id: 'own' })
    field.style.cssText = 'position:fixed;left:20px;bottom:20px;width:240px;height:40px;z-index:9'
    document.body.append(field)
})
await drag(await middle(page.locator('#own')), words('text/plain', 'carried in'))
// The browser puts them there, which it does for no made-up drop: there the page must only leave it to the browser.
if (real) check("words go into a page's own field", await page.locator('#own').inputValue() === 'carried in', await page.locator('#own').inputValue())
else check(`words over a page's own field are left to the browser (${kind} moves none for a made-up drop)`, !kept, 'kept from the browser')

check('the pages load without an error', broken.length === 0, broken[0])

await engine.close()
server.close()
rmSync(given, { recursive: true, force: true })
process.exit(checks.every(Boolean) ? 0 : 1)
