// Files of a page that fail to load or to run must be said as any stop is, not leave an empty box or a page that never
// starts: the file a door is painted with, loaded for the first page that has one, and a plugin's script, which runs
// before any of ours can catch it.
//   ./vein build web gallery && node scripts/test/web-lazy.mjs build/web/gallery
import http from 'node:http'
import { existsSync, readFileSync, statSync } from 'node:fs'
import { extname, join, resolve } from 'node:path'
import { browser } from '../../pkg/testing/browser.mjs'

const root = resolve(process.argv[2] ?? 'build/web/gallery')
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    let file = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    if (!existsSync(file) || statSync(file).isDirectory()) file = join(root, 'index.html')
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)

const engine = await browser()
let bad = 0
const check = (what, ok, but) => { if (!ok) bad++; console.log(ok ? `✓ ${what}` : `✗ ${what}: ${but}`) }
for (const [name, door, kind] of [
    ['is not there', { status: 404, body: 'no' }, 'TypeError'],
    ['does not parse', { contentType: 'text/javascript', body: 'export class Doors {' }, 'SyntaxError'],
    ['is as built', null, null],
]) {
    const context = await engine.newContext({ viewport: { width: 500, height: 800 }, serviceWorkers: 'block' })
    await context.addInitScript(() => { window.stops = []; addEventListener('blood-stopped', (e) => window.stops.push(e.detail.words)) })
    const page = await context.newPage(), said = []
    page.on('console', (m) => said.push(m.text()))
    let asked = false
    await page.route('**/ui/door.js', (route) => { asked = true; return door ? route.fulfill(door) : route.continue() })
    await page.goto(`http://localhost:${server.address().port}/lists/A%20shader`)
    await page.locator('[role=button]').first().waitFor({ state: 'attached', timeout: 60000 })
    const dialog = page.getByRole('alertdialog')
    if (door) await dialog.waitFor({ timeout: 20000 }).catch(() => {})
    else await page.waitForTimeout(2000)
    const stops = await page.evaluate(() => window.stops), shown = await dialog.count()
    check(`the page asks for door.js when it ${name}`, asked, 'it was never asked for')
    if (door) {
        check(`door.js ${name}: the page says it stopped`, shown === 1, `${shown} dialogs`)
        check(`door.js ${name}: the console names it`, said.some((words) => words.startsWith('door.js: ')), said.join(' | ') || 'nothing')
        check(`door.js ${name}: a plugin that keeps a record is told`, stops.length === 1 && stops[0] === `door.js: ${kind}`, JSON.stringify(stops))
    } else {
        check(`door.js ${name}: nothing is said`, shown === 0 && !stops.length, `${shown} dialogs, ${JSON.stringify(stops)}`)
        // What index.html listens with is gone once the app runs: a later error must not take the page over.
        await page.evaluate(() => dispatchEvent(new ErrorEvent('error', { message: 'later', filename: '' })))
        check('an error after the start leaves the app where it is', await page.locator('[role=button]').count() > 0, 'the page was taken over')
    }
    await context.close()
}
// A slip in a plugin's script, as built and under `vein dev`, where the page also loads anew once the file is saved.
const slip = 'export default {\n    go() {\n        const = 1\n    },\n}\n'
for (const dev of [false, true]) {
    const context = await engine.newContext({ viewport: { width: 500, height: 800 }, serviceWorkers: 'block' })
    const page = await context.newPage(), told = []
    let slipped, saved = false, broken = 0
    await page.route('**/plugins/*/*.js', (route) => {
        const url = route.request().url()
        slipped ??= url
        if (url !== slipped || saved) return route.continue()
        broken++
        return route.fulfill({ contentType: 'text/javascript', body: slip })
    })
    if (dev) {
        await page.route((url) => url.pathname === '/', async (route) => {
            const response = await route.fetch()
            await route.fulfill({ response, body: (await response.text()).replace('id="config">{', 'id="config">{"dev":true,') })
        })
        await page.route('**/blood/**', (route) => { if (route.request().url().includes('/blood/said')) told.push(route.request().postData()); return route.fulfill({ status: 204 }) })
    }
    await page.goto(`http://localhost:${server.address().port}/`)
    const alert = page.getByRole('alert')
    await alert.waitFor({ timeout: 20000 }).catch(() => {})
    const stopped = await page.evaluate(() => JSON.parse(document.getElementById('config').textContent).stopped)
    const words = await alert.count() === 1 ? await alert.textContent() : ''
    const file = slipped?.split('/').slice(-3).join('/'), how = dev ? 'under vein dev' : 'as built'
    check(`a plugin with a slip ${how}: the page says it stopped`, words.startsWith(stopped), words || `no words, ${slipped ?? 'no plugin was asked for'}`)
    if (dev) {
        check(`a plugin with a slip ${how}: the page and the terminal name the file and the line`, words.includes(`${file}:3: `) && told.some((t) => t.startsWith(`stopped: ${file}:3: `)), `${words} / ${told.join(' | ')}`)
        // Saved only once the page has seen the file as it was, which it reads right after it stops.
        for (let i = 0; i < 100 && broken < 2; i++) await page.waitForTimeout(100)
        const again = page.waitForEvent('load', { timeout: 30000 }).then(() => true, () => false)
        saved = true
        // Loaded anew, with nothing left to stop it. A built app cannot go on under a faked `vein dev`, so no more is seen.
        check(`a plugin with a slip ${how}: saved, the page loads anew`, await again && await alert.count() === 0, 'it did not')
    } else {
        check(`a plugin with a slip ${how}: no file is named to whoever uses the app`, !words.includes('.js'), words)
    }
    await context.close()
}
await engine.close()
server.close()
process.exit(bad ? 1 : 0)
