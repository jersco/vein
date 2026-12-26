// How long an app's web build takes from nothing to its first frame, and what it loads for that.
// `vein measure APP web` runs it: node start.mjs <build folder> <how often>
import { existsSync, readFileSync, statSync } from 'node:fs'
import { createServer } from 'node:http'
import { extname, join, normalize } from 'node:path'
import { gzipSync } from 'node:zlib'
import { browser, cannot } from './browser.mjs'

const [folder, often] = process.argv.slice(2)
const kinds = { '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.html': 'text/html; charset=utf-8', '.css': 'text/css', '.svg': 'image/svg+xml', '.png': 'image/png', '.ttf': 'font/ttf', '.woff2': 'font/woff2', '.webmanifest': 'application/manifest+json' }
const packed = new Map()
let loaded = new Map()

// Served as a host would: gzipped. A path that is no file is the app's own address, so it gets the page.
const server = createServer((ask, answer) => {
    let file = join(folder, normalize(decodeURIComponent(new URL(ask.url, 'http://x').pathname)))
    if (!existsSync(file) || statSync(file).isDirectory()) file = join(folder, 'index.html')
    let body = packed.get(file)
    if (!body) packed.set(file, body = { raw: statSync(file).size, gzip: gzipSync(readFileSync(file)) })
    loaded.set(file, body)
    answer.writeHead(200, { 'content-type': kinds[extname(file)] ?? 'application/octet-stream', 'content-encoding': 'gzip', 'content-length': body.gzip.length, 'cache-control': 'no-store' })
    answer.end(body.gzip)
})
await new Promise((ready) => server.listen(0, '127.0.0.1', ready))
const chromium = await browser('chromium')
try {
    const ms = []
    let first
    for (let i = 0; i < +often; i++) {
        // A context of its own has no cache and no service worker: a first visit.
        const context = await chromium.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, serviceWorkers: 'block' })
        const page = await context.newPage()
        loaded = new Map()
        await page.goto(`http://127.0.0.1:${server.address().port}/`)
        const at = await page.waitForFunction(() => performance.getEntriesByName('blood:frame')[0]?.startTime, null, { timeout: 30000 }).catch(() => cannot('The app drew nothing within 30 seconds.'))
        ms.push(Math.round(await at.jsonValue()))
        first ??= [...loaded.values()]
        await context.close()
    }
    const sum = (k) => first.reduce((n, f) => n + k(f), 0)
    console.log(JSON.stringify({ ms, files: first.length, raw: sum((f) => f.raw), sent: sum((f) => f.gzip.length) }))
} finally {
    await chromium.close()
    server.close()
}
