// What a screen reader gets of the Gallery in a browser, which the fast tests never meet: the names, the values and
// the levels that `pkg/ui/ext/web` puts on the tree and the inputs beside it.
//   ./vein build web gallery && node scripts/test/web-reader.mjs build/web/gallery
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

const chromium = await browser()
const context = await chromium.newContext({ viewport: { width: 402, height: 874 }, serviceWorkers: 'block' })
const page = await context.newPage()
const broken = [], checks = []
page.on('pageerror', (e) => broken.push(e.message))
const check = (what, ok, but) => { checks.push(ok); console.log(ok ? `✓ ${what}` : `✗ ${what}: ${but}`) }
// The words a screen reader gets follow the picture a moment later.
const rest = async () => { await stands(page); await page.waitForTimeout(400) }
const open = async (path) => {
    await page.goto(`http://localhost:${server.address().port}${path}`)
    await page.locator('[role=button]').first().waitFor({ state: 'attached', timeout: 60000 })
    await rest()
}
/** What is wrong on the page as it stands, one line each. */
const wrong = () => page.evaluate(() => [
    ...[...document.querySelectorAll('[role=heading]:not([aria-level])')].map((e) => `heading with no level: ${e.ariaLabel}`),
    ...[...document.querySelectorAll('input:not([aria-hidden=true]):not([aria-label])')].map(() => 'input with no name'),
    ...[...document.querySelectorAll('[aria-valuetext]:not([role=slider])')].map((e) => `value where none is read: ${e.ariaLabel}`),
    ...[...document.querySelectorAll('iframe')].filter((e) => !e.title).map((e) => `frame with no name: ${e.src}`),
])

for (const path of ['/', '/lists/Rows', '/lists/Web%20page', '/lists/Sign%20in']) {
    await open(path)
    const found = await wrong()
    check(`${path} says everything by name`, !found.length, found.join('; '))
}
// The last page is Sign in: what was typed is in the field for whoever comes back to it.
// The one in the tree, not the input beside it that takes the keys.
const email = page.locator('div[role=textbox][aria-label=Email]')
await email.click({ force: true })
await rest()
await page.keyboard.type('ann@example.com')
await rest()
check('a field holds what was typed', (await email.textContent()) === 'ann@example.com', JSON.stringify(await email.textContent()))

// The first tab has a spinner near its end, which never rests, and still what changes is told.
await open('/')
await page.mouse.move(200, 400)
await page.mouse.wheel(0, 4000)
await page.waitForTimeout(600)
const under = page.locator('div[role=switch][aria-label="Something under way"]'), was = await under.getAttribute('aria-checked')
await under.dispatchEvent('click')
await page.waitForTimeout(400)
check('a change is told while something else keeps moving', (await under.getAttribute('aria-checked')) !== was, `still ${was}`)

// A screen reader presses an element itself, where a finger would land on the layer over it.
await open('/overlays')
const on = () => page.evaluate(() => `${document.activeElement.getAttribute('role')} ${document.activeElement.getAttribute('aria-label')}`)
await page.locator('div[role=button][aria-label="Show sheet"]').dispatchEvent('click')
await rest()
check('a sheet takes the screen reader to its title', (await on()).startsWith('heading '), await on())
// The keys are still the app's with the focus there.
await page.keyboard.press('Escape')
await rest()
check('and gives it back to what opened it', (await on()) === 'button Show sheet', await on())

check('nothing was thrown', !broken.length, broken.join('; '))
await chromium.close()
server.close()
process.exit(checks.every(Boolean) ? 0 : 1)
