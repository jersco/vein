// Uses the picture probe in Chrome against a server of its own, and writes down how long the pictures on screen took.
//   node drive.mjs BUILD NAME COND PROTO [RUNS]
// PROTO: h1 (HTTP/1.1 over TLS) or h2. COND:
//   fast   the server answers at once
//   slow   every picture takes 400 ms to come
//   net    a link of 400 kbit/s and 400 ms round trip (Linux, needs sudo: `tc netem` on the loopback)
//   hang   the server never answers every tenth picture
//   drop   every connection is cut in the middle of the fling (400 ms per picture)
//   cpu    Chrome throttled six times (400 ms per picture; run it under `taskset -c 0` for one core)
//   back   fling there and back (400 ms per picture)
//   grid   twenty-four 12 megapixel photos at once
// CERT, KEY: a certificate for localhost. SPKI: its public key's hash, so that Chrome trusts it and caches.
import { execSync } from 'node:child_process'
import { existsSync, readdirSync, readFileSync } from 'node:fs'
import http2 from 'node:http2'
import https from 'node:https'
import { createRequire } from 'node:module'
import { extname, join, resolve } from 'node:path'

const require = createRequire(join(process.cwd(), 'x.js'))
const { chromium } = require(join(execSync('npm root -g').toString().trim(), 'playwright'))
const [build, name, cond, proto, runsSaid] = process.argv.slice(2)
const root = resolve(build), runs = Number(runsSaid ?? 5), PORT = 8931
const late = { slow: 400, drop: 400, cpu: 400, back: 400 }[cond] ?? 0
const hung = (n) => cond === 'hang' && n % 10 === 3
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const [pw, ph] = cond === 'grid' ? [4032, 3024] : cond === 'net' ? [240, 180] : [600, 400]

let photo = null, seen
const sockets = new Set()
const reset = () => { seen = { asked: 0, served: 0, bytes: 0, connections: 0, again: 0, got: new Set() } }
reset()
function answer(q, r) {
    const url = decodeURIComponent(q.url.split(/[?#]/)[0])
    if (url.startsWith('/p/')) {
        const n = Number(/\d+/.exec(url.slice(3))[0])
        seen.asked++
        if (seen.got.has(n)) seen.again++
        if (hung(n)) return
        return void setTimeout(() => {
            // One the app gave up while it waited is not sent.
            if (r.destroyed || r.writableEnded || q.aborted) return
            r.writeHead(200, { 'content-type': 'image/jpeg', 'cache-control': 'max-age=3600' })
            r.end(photo)
            seen.served++
            seen.bytes += photo.length
            seen.got.add(n)
        }, late)
    }
    const path = join(root, url), file = path.endsWith('/') ? path + 'index.html' : path
    if (!existsSync(file)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}
const tls = { key: readFileSync(process.env.KEY), cert: readFileSync(process.env.CERT) }
const server = proto === 'h2' ? http2.createSecureServer({ ...tls, settings: { maxConcurrentStreams: 128 } }, answer) : https.createServer(tls, answer)
server.on('secureConnection', (s) => { seen.connections++; sockets.add(s); s.on('close', () => sockets.delete(s)) })
await new Promise((done) => server.listen(PORT, done))

const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', `--ignore-certificate-errors-spki-list=${process.env.SPKI}`] })
const at = `https://localhost:${PORT}/`
{
    const page = await browser.newPage()
    await page.goto(at)
    photo = Buffer.from(await page.evaluate(async ([w, h]) => {
        const c = new OffscreenCanvas(w, h), pen = c.getContext('2d')
        for (let i = 0; i < 6000; i++) { pen.fillStyle = `hsl(${i * 47 % 360} 60% ${20 + i % 60}%)`; pen.fillRect((i * 7919) % w, (i * 6271) % h, w / 30, h / 30) }
        const b = new Uint8Array(await (await c.convertToBlob({ type: 'image/jpeg', quality: 0.85 })).arrayBuffer())
        let s = ''; for (let i = 0; i < b.length; i += 8192) s += String.fromCharCode(...b.subarray(i, i + 8192))
        return btoa(s)
    }, [pw, ph]), 'base64')
    await page.close()
}
console.log(`picture ${cond} ${pw}x${ph}, ${Math.round(photo.length / 1024)} KB`)

const tc = (words) => execSync(`sudo tc ${words}`, { stdio: 'ignore' })
const link = (on) => {
    if (cond !== 'net') return
    try { tc('qdisc del dev lo root') } catch {}
    if (!on) return
    // Down and up each have their own 400 kbit/s, 200 ms and queue of 60 packets, about two seconds of the link.
    // A deep queue would hold what was given up, and one shared by both would drop requests behind downloads.
    tc('qdisc add dev lo root handle 1: htb default 30')
    for (const [id, way] of [[10, 'sport'], [20, 'dport'], [30, null]]) {
        tc(`class add dev lo parent 1: classid 1:${id} htb rate 1000mbit`)
        if (!way) continue
        tc(`qdisc add dev lo parent 1:${id} handle ${id}: netem delay 200ms rate 400kbit limit 60`)
        tc(`filter add dev lo parent 1: protocol ip prio 1 u32 match ip ${way} ${PORT} 0xffff flowid 1:${id}`)
        tc(`filter add dev lo parent 1: protocol ipv6 prio 2 u32 match ip6 ${way} ${PORT} 0xffff flowid 1:${id}`)
    }
}

/** A page of the probe, fresh: nothing cached. */
async function open() {
    link(false)
    const context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, reducedMotion: 'reduce', serviceWorkers: 'block' })
    const page = await context.newPage()
    page.on('pageerror', (e) => console.log('PAGE ERROR', e.message))
    const cdp = await context.newCDPSession(page)
    await page.goto(at)
    await page.waitForFunction(() => globalThis.blood?.nodes?.length)
    // Which pictures the renderer holds: what is on screen is drawn from these.
    await page.evaluate(() => {
        const r = blood.renderer, real = r.picture.bind(r)
        window.up = new Map()
        window.first = 0
        const born = performance.now()
        r.picture = (slot, bitmap) => {
            const source = blood.native.pictures.get(slot)?.source
            if (bitmap && source) { up.set(slot, Number(/(\d+)\.jpg/.exec(source)[1])); first ||= performance.now() - born } else up.delete(slot)
            return real(slot, bitmap)
        }
    })
    if (cond === 'cpu') await cdp.send('Emulation.setCPUThrottlingRate', { rate: 6 })
    reset()
    link(true)
    return { page, cdp, close: async () => { link(false); await context.close() } }
}
const press = async (page, label) => {
    const n = await page.evaluate((label) => blood.nodes.find((n) => n.label === label), label)
    await page.mouse.click(n.x + n.w / 2, n.y + n.h / 2)
}
const twelve = (first) => Array.from({ length: 12 }, (_, i) => first + i).filter((n) => !hung(n))
const shown = (page, want) => page.evaluate((want) => { const have = new Set(up.values()); return want.filter((n) => have.has(n)).length }, want)
/** Milliseconds from `began` until the pictures `want` are all there, or -1 after `most`. */
async function until(page, want, began, most = cond === 'hang' ? 30000 : 120000) {
    while (await shown(page, want) < want.length) {
        if (Date.now() - began > most) return -1
        await page.waitForTimeout(10)
    }
    return Date.now() - began
}
/** Frames as a screen that is looked at has them, a step of the script each, until it is over. */
async function fling(page, halfway) {
    let cut = false, started = false
    for (;;) {
        const [done, left] = await page.evaluate(() => { blood.tock(); const [, d, l] = /done (\d+) left (\d+)/.exec(blood.nodes.map((n) => n.label).join(' ')) ?? [0, 0, 1]; return [+d, +l] })
        if (!cut && halfway && done >= halfway) { cut = true; for (const s of sockets) s.destroy() }
        started ||= left > 0
        if (left === 0 && started) return done
        await page.waitForTimeout(25)
    }
}

/** Memory of the browser's renderer and GPU processes, in MB. */
function processes() {
    let sum = 0
    for (const pid of readdirSync('/proc').filter((p) => /^\d+$/.test(p))) {
        try {
            const cmd = readFileSync(`/proc/${pid}/cmdline`, 'utf8')
            if (!cmd.includes('--type=renderer') && !cmd.includes('--type=gpu-process')) continue
            sum += Number(/^Pss:\s+(\d+)/m.exec(readFileSync(`/proc/${pid}/smaps_rollup`, 'utf8'))[1]) / 1024
        } catch {}
    }
    return sum
}

const results = {}
const note = (k, v) => (results[k] ??= []).push(Math.round(v))
for (let run = 0; run < runs; run++) {
    if (cond === 'grid') {
        const { page, close } = await open()
        await page.evaluate(() => {
            const real = createImageBitmap
            let now = 0
            window.most = 0
            window.createImageBitmap = async (...all) => { most = Math.max(most, ++now); try { return await real(...all) } finally { now-- } }
        })
        let peak = 0
        const timer = setInterval(() => { peak = Math.max(peak, processes()) }, 20)
        const began = Date.now()
        await press(page, 'Grid')
        note('all24_ms', await until(page, Array.from({ length: 24 }, (_, i) => 1000000 + i), began))
        await page.waitForTimeout(500)
        clearInterval(timer)
        note('peak_MB', peak)
        note('unpacked_at_once', await page.evaluate(() => most))
        await close()
        continue
    }
    if (cond !== 'back') {
        // A screen at rest, nothing before it in the queue.
        const { page, close } = await open()
        const began = Date.now()
        await press(page, 'Still')
        note('still12_ms', await until(page, twelve(0), began))
        note('still_first_ms', await page.evaluate(() => first))
        await close()
    }
    const { page, close } = await open()
    if (cond === 'back') {
        await press(page, 'Back')
        await until(page, twelve(0), Date.now())
        const before = seen.asked
        await fling(page)
        const began = Date.now()
        note('there_at_once', await shown(page, twelve(0)))
        note('back12_ms', await until(page, twelve(0), began))
        note('first12_again', seen.again)
        note('asked', seen.asked - before)
        note('served', seen.served)
    } else {
        const half = cond === 'net'
        await press(page, half ? 'Half' : 'Fling')
        const steps = await fling(page, cond === 'drop' ? 50 : 0)
        const atStop = seen.asked, last = steps * 4
        const took = await until(page, twelve(last), Date.now())
        note('fling12_ms', took)
        note('shown_of', await shown(page, twelve(last)))
        note('asked', seen.asked)
        note('asked_by_stop', atStop)
        note('served', seen.served)
        note('KB_sent', seen.bytes / 1024)
        note('connections', seen.connections)
    }
    await close()
}
const middle = (v) => [...v].sort((a, b) => a - b)[v.length >> 1]
for (const [k, v] of Object.entries(results)) console.log(`ROW ${cond.padEnd(5)} ${proto} ${name.padEnd(7)} ${k.padEnd(15)} median ${String(middle(v)).padStart(7)}  [${v.join(' ')}]`)
await browser.close()
server.closeAllConnections?.()
server.close()
process.exit(0)
