// Two servers on this computer that redirect to each other and say what reached them.
//   node scripts/test/redirect-test.mjs                    tries the browser's half (pkg/plugins/http/http.js)
//   node scripts/test/redirect-test.mjs COMMAND [ARGS…]    runs a phone's half, with the two servers as its arguments
import http from 'node:http'
import { spawn } from 'node:child_process'
import { readFileSync } from 'node:fs'

const page = (body, type) => (r) => { r.writeHead(200, { 'content-type': type }); r.end(body) }
const files = {
    '/': page('<!doctype html><script type="importmap">{"imports":{"blood":"/blood.js"}}</script>', 'text/html'),
    '/blood.js': page('export class Failure extends Error { constructor(code, words) { super(words); this.code = code } }', 'text/javascript'),
    '/http.js': page(readFileSync(new URL('../../pkg/plugins/http/http.js', import.meta.url)), 'text/javascript'),
}
const serve = () => new Promise((done) => {
    const server = http.createServer((q, r) => {
        const url = new URL(q.url, 'http://x'), origin = q.headers.origin
        if (origin) for (const [name, value] of [['Access-Control-Allow-Origin', origin], ['Access-Control-Allow-Credentials', 'true'], ['Access-Control-Allow-Headers', 'authorization, content-type']]) r.setHeader(name, value)
        if (q.method === 'OPTIONS') return r.writeHead(204).end()
        if (files[url.pathname]) return files[url.pathname](r)
        if (url.pathname === '/to') return r.writeHead(Number(url.searchParams.get('code') ?? 302), { location: url.searchParams.get('at') }).end()
        let body = ''
        q.on('data', (d) => { body += d })
        q.on('end', () => {
            if (url.pathname === '/keep') r.setHeader('set-cookie', 'kept=yes; Path=/; HttpOnly')
            r.writeHead(200, { 'content-type': 'application/json' })
            r.end(JSON.stringify({ method: q.method, authorization: q.headers.authorization ?? '', cookie: q.headers.cookie ?? '', x_api_key: q.headers['x-api-key'] ?? '', accept: q.headers.accept ?? '', body }))
        })
    }).listen(0, () => done(server))
})

const [a, b] = [await serve(), await serve()]
const [near, far] = [`http://localhost:${a.address().port}`, `http://127.0.0.1:${b.address().port}`]
const otherPort = `http://localhost:${b.address().port}`

const [command, ...args] = process.argv.slice(2)
if (command) {
    const child = spawn(command, [...args, near, far, otherPort], { stdio: 'inherit' })
    child.on('exit', (code) => process.exit(code ?? 1))
} else {
    const { browser } = await import('../../pkg/testing/browser.mjs')
    const chromium = await browser()
    const tab = await chromium.newPage()
    await tab.goto(near)
    const failed = await tab.evaluate(async ({ near, far, otherPort }) => {
        const { default: plugin } = await import('/http.js')
        const ask = (address, { headers = [], cookies = false } = {}) => new Promise((done, fail) => {
            const request = { url: address, method: 'GET', headers, body: new Uint8Array(0), timeout: 10, saveTo: '', cookies }
            plugin.send({ request }, { onStop() {}, end() {}, send: (e) => e.got && done(JSON.parse(new TextDecoder().decode(e.got.body))) }).catch(fail)
        })
        const to = (server, at) => `${server}/to?at=${encodeURIComponent(at)}`
        const headers = [{ name: 'Authorization', value: 'Bearer abc' }]
        const failed = []
        const check = (ok, what) => ok || failed.push(what)
        check((await ask(to(near, `${near}/echo`), { headers })).authorization === 'Bearer abc', 'a redirect on the same server keeps Authorization')
        check((await ask(to(near, `${far}/echo`), { headers })).authorization === '', 'a redirect to another host drops Authorization')
        check((await ask(to(near, `${otherPort}/echo`), { headers })).authorization === '', 'a redirect to another port drops Authorization')
        await ask(`${otherPort}/keep`, { cookies: true })
        check((await ask(`${otherPort}/echo`, { cookies: true })).cookie === 'kept=yes', 'with cookies, another address gets its cookie back')
        check((await ask(`${otherPort}/echo`)).cookie === '', 'without cookies, it gets none')
        return failed
    }, { near, far, otherPort })
    await chromium.close()
    a.close(); b.close()
    for (const what of failed) console.log(`✗ ${what}`)
    if (!failed.length) console.log('✓ the browser: redirects and cookies')
    process.exit(failed.length ? 1 : 0)
}
