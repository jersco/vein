// A small server that is as slow as it is told to be: a delay before every answer, and one pipe of so many bytes a
// second that all answers share, as they share a phone's connection. It writes down every request.
//
//   node server.mjs            then drive it through the exports, or GET /_log
import http from 'node:http'
import zlib from 'node:zlib'
import crypto from 'node:crypto'
import { readFile } from 'node:fs/promises'
import { extname, join } from 'node:path'

const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png', '.ttf': 'font/ttf' }

/** A PNG `side` pixels square of noise, so that nothing can make it smaller: about 3 bytes a pixel. */
export function png(side, seed = 1) {
    const raw = Buffer.alloc(side * (side * 3 + 1))
    let x = seed * 2654435761 >>> 0 || 1
    for (let row = 0; row < side; row++) for (let i = 1; i <= side * 3; i++) {
        x ^= x << 13; x >>>= 0; x ^= x >>> 17; x ^= x << 5; x >>>= 0
        raw[row * (side * 3 + 1) + i] = x & 255
    }
    const chunk = (kind, data) => {
        const body = Buffer.concat([Buffer.from(kind), data]), out = Buffer.alloc(data.length + 12)
        out.writeUInt32BE(data.length, 0)
        body.copy(out, 4)
        out.writeUInt32BE(zlib.crc32(body) >>> 0, data.length + 8)
        return out
    }
    const head = Buffer.alloc(13)
    head.writeUInt32BE(side, 0); head.writeUInt32BE(side, 4); head[8] = 8; head[9] = 2
    return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', zlib.deflateSync(raw, { level: 1 })), chunk('IEND', Buffer.alloc(0))])
}

export function server({ port = 8111, root = null } = {}) {
    const state = { plan: 'idle', rate: Infinity, delay: 0, picture: png(150), cache: 'max-age=3600', log: [], sockets: 0, frames: null }
    const sending = new Set()
    // The shared pipe: every 5 ms, what may pass is dealt out in turns, 2 KB at a time.
    let last = performance.now(), saved = 0, turn = 0
    const pump = setInterval(() => {
        const now = performance.now()
        saved = Math.min(saved + state.rate * (now - last) / 1000, Math.max(state.rate / 20, 4096))
        last = now
        const all = [...sending]
        while (all.length && saved >= 1) {
            const at = turn++ % all.length, s = all[at]
            const n = Math.min(2048, s.body.length - s.at, Math.floor(saved))
            if (n > 0) { s.res.write(s.body.subarray(s.at, s.at + n)); s.at += n; saved -= n }
            if (s.at >= s.body.length) { sending.delete(s); all.splice(at, 1); s.res.end(); s.done() }
            if (n <= 0) break
        }
    }, 5)

    function answer(req, res, status, headers, body, note) {
        const h = { 'access-control-allow-origin': '*', 'access-control-allow-headers': '*', 'content-length': body.length, ...headers }
        setTimeout(() => {
            if (res.destroyed) { note.cut = Date.now(); return }
            res.writeHead(status, h)
            if (state.rate === Infinity || body.length === 0) { res.end(body); note.done = Date.now(); note.sent = body.length; return }
            const s = { res, body, at: 0, done: () => { note.done = Date.now() } }
            sending.add(s)
            res.on('close', () => { note.sent = s.at; if (s.at < body.length) note.cut = Date.now(); sending.delete(s) })
        }, state.delay)
    }

    const s = http.createServer(async (req, res) => {
        const url = new URL(req.url, 'http://x')
        const note = { path: url.pathname, came: Date.now(), done: 0, cut: 0, sent: 0, socket: req.socket.id, agent: req.headers['user-agent'], encoding: req.headers['accept-encoding'], etag: req.headers['if-none-match'], range: req.headers.range }
        if (!url.pathname.startsWith('/_')) state.log.push(note)
        if (req.method === 'OPTIONS') return answer(req, res, 204, {}, Buffer.alloc(0), note)
        const [, kind, rest] = url.pathname.split('/')
        const text = (body, headers = {}) => answer(req, res, 200, { 'content-type': 'text/plain', 'cache-control': 'no-store', ...headers }, Buffer.from(body), note)
        if (kind === 'plan') return text(state.plan)
        if (kind === 'p') return answer(req, res, 200, { 'content-type': 'image/png', 'cache-control': state.cache }, state.picture, note)
        if (kind === 'small') return text(JSON.stringify({ id: rest, name: 'a small answer', tags: ['one', 'two'] }))
        if (kind === 'body') return answer(req, res, 200, { 'content-type': 'application/octet-stream', 'cache-control': 'no-store' }, Buffer.alloc(Number(rest), 97), note)
        if (kind === 'etag') {
            const body = Buffer.alloc(200_000, 98)
            if (req.headers['if-none-match'] === '"v1"') return answer(req, res, 304, { etag: '"v1"', 'cache-control': 'no-cache' }, Buffer.alloc(0), note)
            return answer(req, res, 200, { 'content-type': 'text/plain', etag: '"v1"', 'cache-control': 'no-cache' }, body, note)
        }
        if (kind === 'mark' || kind === 'done') { note.words = url.search.slice(1); return text('ok') }
        if (root) {
            const file = url.pathname === '/' ? '/index.html' : decodeURIComponent(url.pathname)
            try { return answer(req, res, 200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' }, await readFile(join(root, file)), note) } catch {}
        }
        answer(req, res, 404, {}, Buffer.alloc(0), note)
    })
    s.keepAliveTimeout = 30_000
    s.on('connection', (socket) => { socket.id = ++state.sockets })
    // A web socket that says `count` messages of `size` bytes as fast as they go, once it is open.
    s.on('upgrade', (req, socket) => {
        const [, , count, size] = new URL(req.url, 'http://x').pathname.split('/')
        const key = crypto.createHash('sha1').update(req.headers['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64')
        socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${key}\r\n\r\n`)
        socket.on('error', () => {})
        socket.on('data', () => {})
        const words = Buffer.alloc(Number(size), 109)
        const head = words.length < 126 ? Buffer.from([129, words.length]) : Buffer.from([129, 126, words.length >> 8, words.length & 255])
        const frame = Buffer.concat([head, words])
        const all = Buffer.concat(Array.from({ length: Number(count) }, () => frame))
        setTimeout(() => { state.log.push({ path: '/_socket', came: Date.now() }); socket.write(all) }, 200)
    })
    s.listen(port, '0.0.0.0')
    return {
        state,
        /** A new run: what to do, and how the network is. */
        set(plan, { rate = Infinity, delay = 0, side = 150, cache = 'max-age=3600' } = {}) {
            Object.assign(state, { plan, rate, delay, cache, log: [], picture: side === 150 ? state.small ??= png(150) : png(side) })
            sending.clear()
        },
        /** Waits until the log satisfies `when`, and gives what it gave. */
        async until(when, ms = 120_000) {
            const end = Date.now() + ms
            for (;;) {
                const got = when(state.log)
                if (got) return got
                if (Date.now() > end) return null
                await new Promise((r) => setTimeout(r, 25))
            }
        },
        close() { clearInterval(pump); s.closeAllConnections?.(); s.close() },
    }
}

/** What a run of `pictures n` shows: how long after the list reached its end the pictures on screen were all there.
 *  Eight rows of 80 points are on every phone this runs on, so the last eight are on screen for certain. */
export function seen(log, n, visible = 8) {
    const pictures = log.filter((l) => l.path.startsWith('/p/'))
    const at = log.find((l) => l.path === '/mark/bottom')?.came
    const last = []
    for (let row = n - visible; row < n; row++) last.push(pictures.find((l) => l.path === `/p/${row}` && l.done && !l.cut))
    if (!at || last.some((l) => !l)) return null
    const done = Math.max(...last.map((l) => l.done))
    const before = pictures.filter((l) => l.came <= done)
    return {
        ms: done - at,
        asked: pictures.length,
        cut: pictures.filter((l) => l.cut).length,
        // Bytes the server had sent of pictures nobody saw any more, before the ones on screen were there.
        wasted: before.filter((l) => Number(l.path.slice(3)) < n - visible).reduce((a, l) => a + (l.sent || 0), 0),
        connections: new Set(pictures.map((l) => l.socket)).size,
    }
}
