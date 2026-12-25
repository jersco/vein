// A browser as a door to a built app, for `vein test --on web`. The test is played from Blood (cli/on.blood) and each
// step is done by the player inside the app (pkg/drive): this only carries the lines there and back, the way
// `vein dev` does for `vein do`.
//   node replay.mjs job.json      job: { site, token, door }
// It listens on this computer alone and writes its port to `door`. It answers only who knows `token`, and ends on
// `browser|quit` or when nothing has been asked for two minutes. It ends with 3 when there is no browser.
import { existsSync, readFileSync, renameSync, writeFileSync } from 'node:fs'
import { createServer } from 'node:http'
import { join, normalize } from 'node:path'
import { browser, stands } from './browser.mjs'

const job = JSON.parse(readFileSync(process.argv[2], 'utf8'))
const chromium = await browser()

const escape = (s) => String(s).replace(/\\/g, '\\\\').replace(/\|/g, '\\p').replace(/\n/g, '\\n').replace(/\r/g, '\\r')
const unescape = (s) => s.replace(/\\(.)/g, (_, c) => (c === 'n' ? '\n' : c === 'p' ? '|' : c === 'r' ? '\r' : c))
const yes = (said) => `ok|${escape(said)}`
const no = (why) => `no|${escape(why)}`

let context, page, asked = 0, logged = [], failed = []

async function open(wide, high, dark) {
    await context?.close()
    logged = []
    failed = []
    context = await chromium.newContext({ viewport: { width: wide, height: high }, hasTouch: true, serviceWorkers: 'block', colorScheme: dark ? 'dark' : 'light' })
    page = await context.newPage()
    const kinds = { js: 'text/javascript', json: 'application/json', wasm: 'application/wasm', html: 'text/html', css: 'text/css', svg: 'image/svg+xml', png: 'image/png', webmanifest: 'application/manifest+json' }
    // The app as built, and nothing from the network: a test must not reach a real server.
    await context.route('**/*', (route) => {
        const url = new URL(route.request().url())
        if (url.host !== 'vein.test') return route.abort()
        let file = join(job.site, normalize(decodeURIComponent(url.pathname)).slice(1) || 'index.html')
        // A path without an ending is an address of the app's, which its page answers.
        if (!existsSync(file) && !/\.[^/]*$/.test(url.pathname)) file = join(job.site, 'index.html')
        if (!existsSync(file)) return route.fulfill({ status: 404 })
        return route.fulfill({ contentType: kinds[file.split('.').pop()] ?? 'application/octet-stream', body: readFileSync(file) })
    })
    page.on('console', (m) => { logged.push(`${new Date().toISOString().slice(11, 23)} ${m.type()} ${m.text()}`.replace(/\n/g, ' ')); if (logged.length > 500) logged.shift() })
    page.on('pageerror', (e) => failed.push(e.message))
    // https, so that the page has what a served app has.
    await go('/index.html')
}

/** Loads an address of the app's, and waits until it is drawn. */
async function go(path) {
    await page.goto(`https://vein.test${path}`)
    await page.waitForFunction(() => globalThis.blood?.nodes?.length > 0, null, { timeout: 20000 }).catch(() => { throw Error(`The app did not start. ${failed[0] ?? ''}`) })
    await stands(page)
}

/** Gives the app one line, as `vein dev`'s page does, and waits for what it says. */
function request(line) {
    const id = ++asked
    return page.evaluate(([id, line]) => new Promise((done) => {
        const view = globalThis.blood
        view.drive = (of, name, args) => { if (of === id && name === '@drive') done(new TextDecoder().decode(args)) }
        if (!view.send(280, 0, id, 0, view.encoder.encode(line))) done('no|The app cannot take a request now.')
        setTimeout(() => done('no|The app did not answer.'), 40000)
    }), [id, line])
}

/**
 * A field the browser edits itself (`vein.growing_field`, a password) is an element over the app: a finger reaches it, a
 * tap made inside the app does not. The app has scrolled it into view by now, so the browser taps it as a person does.
 */
async function tapOwn(words) {
    const at = await page.evaluate((words) => {
        for (const e of document.querySelectorAll('.blood-text')) {
            const r = e.getBoundingClientRect(), x = r.x + r.width / 2, y = r.y + r.height / 2
            if ((e.value || e.placeholder) === words && document.elementFromPoint(x, y) === e) return { x, y }
        }
        return null
    }, words)
    if (!at) return
    await page.touchscreen.tap(at.x, at.y)
    await stands(page)
}
/** Writes into such a field when it has the keyboard. Says whether it did. */
async function writeOwn(words) {
    if (!await page.evaluate(() => !!document.activeElement?.classList.contains('blood-text'))) return false
    await page.keyboard.press('ControlOrMeta+a')
    await page.keyboard.insertText(words)
    await stands(page)
    return true
}

async function answer(line) {
    const [first, ...rest] = line.split('|').map(unescape)
    if (first === 'logs') return `log|${escape(logged.slice(-Number(rest[0])).join('\n'))}`
    if (first !== 'browser') {
        const said = await request(line)
        return failed.length ? no(`The app's page failed: ${failed[0]}`) : said
    }
    const [what, ...args] = rest
    if (what === 'open') await open(+args[0], +args[1], args[2] === '1')
    else if (what === 'goto') await go(args[0])
    else if (what === 'back') { await page.evaluate(() => history.back()); await page.waitForTimeout(300); await stands(page) }
    else if (what === 'tap') await tapOwn(args[0])
    else if (what === 'write') { if (!await writeOwn(args[0])) return no('') }
    else if (what === 'picture') return `png|${(await page.screenshot()).toString('base64')}`
    else if (what !== 'quit') return no(`A browser cannot "${what}".`)
    return failed.length ? no(`The app's page failed: ${failed[0]}`) : yes('')
}

const end = async () => { await chromium.close().catch(() => {}); process.exit(0) }
let idle = setTimeout(end, 120000)

const server = createServer((req, res) => {
    const reply = (status, words) => { res.writeHead(status, { 'content-type': 'text/plain', 'content-length': Buffer.byteLength(words), connection: 'close' }); res.end(words) }
    if (req.method !== 'POST' || req.url !== '/blood/do' || req.headers['x-vein-token'] !== job.token) return reply(403, 'no')
    const parts = []
    req.on('data', (d) => parts.push(d))
    req.on('end', async () => {
        clearTimeout(idle)
        const line = Buffer.concat(parts).toString()
        let words
        try { words = await answer(line) } catch (e) { words = no(e.message.split('\n')[0]) }
        reply(200, words)
        if (line === 'browser|quit') return void setTimeout(end, 50)
        idle = setTimeout(end, 120000)
    })
})
// Whole or not at all, so that nobody reads half a number.
server.listen(0, '127.0.0.1', () => { writeFileSync(`${job.door}.part`, String(server.address().port)); renameSync(`${job.door}.part`, job.door) })
