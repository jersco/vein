// What a visit to a deployed web app costs, the first and the later ones. For bench/cloud/visit.sh, which builds the two
// deploys, makes the certificate and may use `tc`.   node visit.mjs FIRST_DEPLOY SECOND_DEPLOY KEY CERT
// The network (10 Mbit/s, 50 ms round trip) is shaped by the kernel, so the service worker's own requests are slow too.
import { createRequire } from 'node:module'
import { createSecureServer } from 'node:http2'
import { readFileSync, existsSync, statSync, mkdtempSync } from 'node:fs'
import { execSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { gzipSync } from 'node:zlib'
import { tmpdir } from 'node:os'
import { join, extname } from 'node:path'
const { chromium } = createRequire(process.env.NODE_PATH + '/')('playwright')
const [first, second, key, cert] = process.argv.slice(2)

// What a host says about how long a file may be used without asking.
const HOSTS = {
    // Reads the _headers file of the build; anything else is asked about each time (Netlify, Cloudflare Pages).
    netlify: (path) => ({ 'cache-control': /^\/code-\w+\//.test(path) ? 'public, max-age=31536000, immutable' : 'public, max-age=0, must-revalidate' }),
    // Every file is fresh for ten minutes (GitHub Pages).
    pages: () => ({ 'cache-control': 'max-age=600' }),
    // Nothing but a date, a day old: the browser then guesses, a tenth of the file's age.
    bare: () => ({ 'last-modified': new Date(Date.now() - 86400e3).toUTCString() }),
}
const kinds = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png', '.svg': 'image/svg+xml', '.ttf': 'font/ttf', '.webmanifest': 'application/manifest+json', '.txt': 'text/plain' }

let dir = first, host = 'netlify', log = [], server
const sessions = new Set(), made = new Map()
function answer(stream, headers) {
    const path = decodeURIComponent(headers[':path'].split('?')[0])
    let file = join(dir, path)
    if (existsSync(file) && statSync(file).isDirectory()) file = join(file, 'index.html')
    // A host of an app with addresses has its page at every one.
    if (!existsSync(file) && !extname(path)) file = join(dir, 'index.html')
    const note = (status, sent) => log.push({ at: Date.now(), path, status, sent })
    if (!existsSync(file)) { note(404, 0); stream.respond({ ':status': 404 }); return stream.end() }
    let one = made.get(file)
    if (!one) {
        const raw = readFileSync(file)
        made.set(file, one = { body: gzipSync(raw, { level: 9 }), tag: `"${createHash('sha256').update(raw).digest('hex').slice(0, 20)}"` })
    }
    const out = { 'content-type': kinds[extname(file)] ?? 'application/octet-stream', etag: one.tag, ...HOSTS[host](path) }
    if (headers['if-none-match'] === one.tag) { note(304, 0); stream.respond({ ...out, ':status': 304 }); return stream.end() }
    note(200, one.body.length)
    stream.respond({ ...out, ':status': 200, 'content-encoding': 'gzip', 'content-length': one.body.length })
    stream.end(one.body)
}
function up() {
    server = createSecureServer({ key: readFileSync(key), cert: readFileSync(cert) })
    server.on('session', (s) => { sessions.add(s); s.on('close', () => sessions.delete(s)) })
    server.on('stream', (stream, headers) => { stream.on('error', () => {}); answer(stream, headers) })
    return new Promise((ok) => server.listen(8443, ok))
}
const down = () => new Promise((ok) => { server.close(ok); for (const s of sessions) s.destroy() })
const shape = (what) => execSync(`sudo tc qdisc replace dev lo root netem ${what}`)
const slow = () => shape('delay 25ms rate 10mbit limit 10000')
const pause = (ms) => new Promise((ok) => setTimeout(ok, ms))

/** One visit: the browser is started on `profile`, opens the app and is closed, as on another day. */
async function visit(profile, name, { settle = true } = {}) {
    await pause(1000)
    // The certificate is one the browser trusts: with one it only overlooks, Chrome keeps no HTTP cache.
    const context = await chromium.launchPersistentContext(profile, {
        channel: 'chromium', viewport: { width: 400, height: 800 },
        args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'],
    })
    // The first frame is the first thing the app has the graphics chip draw.
    await context.addInitScript(() => {
        const p = WebGL2RenderingContext.prototype
        for (const name of ['drawArrays', 'drawArraysInstanced', 'drawElements', 'drawElementsInstanced']) {
            const real = p[name]
            p[name] = function (...a) { window.__frame ??= { ms: performance.now(), wall: Date.now() }; return real.apply(this, a) }
        }
    })
    const page = await context.newPage(), errors = [], from = log.length
    page.on('pageerror', (e) => errors.push(e.message))
    await page.goto(`https://localhost:8443${process.env.AT ?? '/'}`, { waitUntil: 'commit', timeout: 60000 }).catch((e) => errors.push(e.message.split('\n')[0]))
    const frame = await page.waitForFunction(() => window.__frame, null, { timeout: 60000, polling: 50 }).then((h) => h.jsonValue(), () => null)
    if (settle) {
        // Until the service worker has all it wants, and the line has been quiet long enough for the browser to have
        // looked for a new one: it does that a few seconds after a page is quiet.
        const worker = await page.evaluate(() => Promise.race([navigator.serviceWorker.ready.then(() => 'ready'), new Promise((ok) => setTimeout(ok, 20000, 'none'))]))
        if (worker !== 'ready') errors.push('no service worker')
        for (let seen = -1; seen !== log.length;) { seen = log.length; await pause(5000) }
    }
    const build = await page.evaluate(() => document.querySelector('meta[name=blood-build]')?.content).catch(() => '?')
    await context.close()
    const all = log.slice(from), before = frame ? all.filter((r) => r.at <= frame.wall) : all
    const sum = (rows) => ({ asked: rows.length, unchanged: rows.filter((r) => r.status === 304).length, kb: Math.round(rows.reduce((n, r) => n + r.sent, 0) / 1000) })
    const paths = all.map((r) => `${r.status} ${r.path.replace(/code-\w+/, 'code')}${r.at <= (frame?.wall ?? Infinity) ? '' : ' (after)'}`)
    return { host, name, ms: frame ? Math.round(frame.ms) : null, build, before: sum(before), all: sum(all), paths, errors: errors.slice(0, 2) }
}

const rounds = +(process.env.ROUNDS ?? 5), visits = []
await up(); slow()
process.on('exit', () => { try { execSync('sudo tc qdisc del dev lo root 2>/dev/null') } catch { /* gone already */ } })
for (let round = 0; round < rounds; round++) {
    // In turns, so that a machine that gets slower is slower for each.
    for (host of Object.keys(HOSTS)) {
        const profile = mkdtempSync(join(tmpdir(), 'visit-')), seen = []
        const go = async (name, more) => seen.push(await visit(profile, name, more))
        dir = first; made.clear()
        await go('first')
        await go('again')
        dir = second; made.clear()
        await go('after a deploy')
        await go('the next one')
        if (host === 'netlify') {
            await down()
            await go('offline: no server', { settle: false })
            await up()
            shape('loss 100%')
            await go('offline: nothing answers', { settle: false })
            slow()
        }
        visits.push(...seen)
        console.log(`done ${host} ${round}: ${seen.map((r) => r.ms).join(' ')}`)
    }
}
await down()

const median = (a) => a.sort((x, y) => x - y)[a.length >> 1]
const of = Map.groupBy(visits, (r) => `${r.host}|${r.name}`)
// Which of the two deploys a visit showed: the first one's build is what the first visit saw.
const old = visits[0].build
for (const [k, rows] of of) {
    const [h, name] = k.split('|'), ms = rows.map((r) => r.ms).filter((x) => x !== null)
    const m = (f) => median(rows.map(f))
    console.log(`V ${h.padEnd(8)} ${name.padEnd(25)} n=${ms.length}/${rows.length} frame_ms=${median([...ms])} (${Math.min(...ms)}-${Math.max(...ms)}) before: asked=${m((r) => r.before.asked)} unchanged=${m((r) => r.before.unchanged)} kb=${m((r) => r.before.kb)} | all: asked=${m((r) => r.all.asked)} kb=${m((r) => r.all.kb)} | build=${rows[0].build === old ? 'first' : 'second'}`)
}
for (const r of visits) if (r.errors.length) console.log('ERR', r.host, r.name, r.errors.join(' / '))
// What one round asked for, file by file.
for (const [k, rows] of of) console.log(`F ${k.replace('|', ' ')}: ${rows[0].paths.join(', ')}`)
