// The editing keys in a one-line field of the Gallery, in a browser without a window (VEIN_BROWSER says which). On the
// web the browser edits the field itself, with its own system's keys, and Vein hears of it a moment later: what the
// keys did has to stand. The fast tests play Vein's keys (`pkg/testing/editing_keys_tests.blood`), never a browser's.
//   ./vein build web gallery && node scripts/test/web-keys.mjs build/web/gallery
import http from 'node:http'
import { existsSync, readFileSync, statSync } from 'node:fs'
import { extname, join, resolve } from 'node:path'
import { browser, stands } from '../../pkg/testing/browser.mjs'

const root = resolve(process.argv[2] ?? 'build/web/gallery')
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    let file = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    if (!existsSync(file) || statSync(file).isDirectory()) file = join(root, 'index.html')
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)

const engine = await browser()
const page = await (await engine.newContext({ viewport: { width: 402, height: 874 }, serviceWorkers: 'block' })).newPage()
const broken = [], checks = []
page.on('pageerror', (e) => broken.push(e.message))
const check = (what, ok, but) => { checks.push(ok); console.log(ok ? `✓ ${what}` : `✗ ${what}: ${but}`) }
// The app hears of the caret and draws again a moment after the key.
const rest = async () => { await stands(page); await page.waitForTimeout(400) }

await page.goto(`http://localhost:${server.address().port}/lists/Sign%20in`)
await page.locator('[role=button]').first().waitFor({ state: 'attached', timeout: 60000 })
await rest()
await page.locator('div[role=textbox][aria-label=Email]').click({ force: true })
await rest()
await page.keyboard.type('alpha beta gamma')
await rest()

const apple = await page.evaluate(() => /Mac|iP(hone|ad|od)/.test(navigator.platform))
const holds = () => page.evaluate(() => document.activeElement.value)
// `press` lets the keys go at once, sooner than the browser says that its caret moved.
const word = apple ? 'Alt+ArrowLeft' : 'Control+ArrowLeft'
await page.keyboard.press(word)
await rest()
await page.keyboard.type('x')
await rest()
check(`${word} goes back a word`, await holds() === 'alpha beta xgamma', JSON.stringify(await holds()))

const all = apple ? 'Meta+a' : 'Control+a'
await page.keyboard.press(all)
await rest()
await page.keyboard.type('y')
await rest()
check(`${all} selects all`, await holds() === 'y', JSON.stringify(await holds()))

check('the page works without an error', broken.length === 0, broken[0])

await engine.close()
server.close()
process.exit(checks.every(Boolean) ? 0 : 1)
