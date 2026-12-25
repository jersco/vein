// Times the three long screens of scripts/hunt/big in a browser, one line per screen and thing done:
//   node scripts/hunt/web.mjs ROOT SLOWER
// ms is what one call into Blood took when it put up a frame (draw, layout, paint and telling the page what is there).
// task_ms is the whole of the browser's main thread per step, and told is a checksum of everything a screen reader heard.
import http from 'node:http'
import { existsSync, readFileSync } from 'node:fs'
import { extname, join, resolve } from 'node:path'
import { browser } from '../../pkg/testing/browser.mjs'

const root = resolve(process.argv[2])
const slower = Number(process.argv[3] ?? 1)
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml' }
const server = http.createServer((q, r) => {
    const path = join(root, decodeURIComponent(q.url.split(/[?#]/)[0]))
    const file = path.endsWith('/') ? path + 'index.html' : path
    if (!existsSync(file)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' })
    r.end(readFileSync(file))
}).listen(0)

const watch = () => {
    let memory = null, told = 2166136261, shown = 0
    window.calls = []
    window.told = () => told >>> 0
    window.memory = () => memory?.buffer.byteLength ?? 0
    const hash = (at, n) => { const b = new Uint8Array(memory.buffer, at, n); for (let i = 0; i < n; i++) told = Math.imul(told ^ b[i], 16777619) }
    for (const name of ['instantiate', 'instantiateStreaming']) {
        const real = WebAssembly[name]
        WebAssembly[name] = async (source, imports) => {
            for (const space of Object.values(imports ?? {})) {
                const update = space.blood_ui_a11y_update
                if (update) space.blood_ui_a11y_update = (...a) => {
                    const view = new DataView(memory.buffer), first = a[1] >>> 0, count = a[2] >>> 0, text = a[5] >>> 0
                    for (let i = 0; i < count; i++) {
                        const p = first + i * 64
                        hash(p, 64)
                        hash(text + view.getUint32(p + 32, true), view.getUint32(p + 36, true))
                        hash(text + view.getUint32(p + 40, true), view.getUint32(p + 44, true))
                    }
                    return update(...a)
                }
                const present = space.blood_ui_present_frame
                if (present) space.blood_ui_present_frame = (...a) => { shown++; return present(...a) }
            }
            const r = await real.call(WebAssembly, source, imports)
            const inside = (r.instance ?? r).exports
            memory = inside.memory
            const exports = new Proxy({}, { get: (_, key) => key === 'blood_ios_event'
                ? (...a) => {
                    const before = shown, t = performance.now()
                    const answer = inside[key](...a)
                    if (shown > before) window.calls.push(performance.now() - t)
                    return answer
                }
                : inside[key] })
            const instance = Object.create(r.instance ?? r, { exports: { value: exports } })
            return r.instance ? { module: r.module, instance } : instance
        }
    }
}

const middle = (a) => { const s = [...a].sort((x, y) => x - y); return s.length ? s[s.length >> 1] : NaN }
const chromium = await browser()

async function scene(name, button) {
    const context = await chromium.newContext({ viewport: { width: 402, height: 874 } })
    const page = await context.newPage()
    page.on('pageerror', (e) => { console.log(`PAGE ERROR ${e.message}`) })
    await page.addInitScript(watch)
    await page.goto(`http://localhost:${server.address().port}/`)
    const pick = page.getByRole('button', { name: button, exact: true })
    await pick.waitFor({ state: 'attached', timeout: 120000 })
    await page.waitForTimeout(1500)
    const box = await pick.boundingBox()
    const cdp = await context.newCDPSession(page)
    await cdp.send('Performance.enable')
    if (slower > 1) await cdp.send('Emulation.setCPUThrottlingRate', { rate: slower })
    const task = async () => (await cdp.send('Performance.getMetrics')).metrics.find((m) => m.name === 'TaskDuration').value * 1000
    const count = () => page.evaluate(() => window.calls.length)
    /** Does `act` and waits for the frames it leads to, until none has come for a moment. */
    const step = async (act) => {
        const before = await count()
        await act()
        await page.waitForFunction((n) => window.calls.length > n, before, { timeout: 240000 })
        await page.evaluate(() => new Promise((r) => requestAnimationFrame(() => setTimeout(r, 0))))
    }
    const say = async (what, from, spent, steps) => {
        const calls = (await page.evaluate(() => window.calls)).slice(from)
        const told = await page.evaluate(() => window.told())
        const bytes = await page.evaluate(() => window.memory())
        console.log([name, what, middle(calls).toFixed(2), Math.max(...calls).toFixed(2), calls.length, (spent / steps).toFixed(2), bytes, told].join(','))
    }
    let from = await count(), t = await task()
    await step(() => page.mouse.click(box.x + box.width / 2, box.y + box.height / 2))
    await page.waitForTimeout(3000)
    {
        // The frame that built the screen is the longest.
        const calls = (await page.evaluate(() => window.calls)).slice(from)
        console.log([name, 'open', Math.max(...calls).toFixed(2), Math.max(...calls).toFixed(2), calls.length, ((await task()) - t).toFixed(2), await page.evaluate(() => window.memory()), await page.evaluate(() => window.told())].join(','))
    }
    await page.mouse.move(200, 500)
    await page.waitForTimeout(500)
    from = await count()
    t = await task()
    for (let i = 0; i < 24; i++) await step(() => page.mouse.wheel(0, i % 16 < 8 ? 120 : -120))
    await say('scroll', from, (await task()) - t, 24)
    if (name !== 'code') {
        const field = page.locator('[role=textbox]').first()
        await field.waitFor({ state: 'attached', timeout: 60000 })
        const at = await field.boundingBox()
        await step(() => page.mouse.click(at.x + at.width - 24, at.y + at.height / 2))
        await page.waitForTimeout(2000)
        from = await count()
        t = await task()
        for (let i = 0; i < 10; i++) { await step(() => page.keyboard.press('a')); await page.waitForTimeout(100) }
        await say('type', from, (await task()) - t, 10)
    }
    await context.close()
}

console.log('scene,what,ms_median,ms_max,frames,task_ms,wasm_bytes,told')
await scene('code', 'Code')
await scene('chat', 'Chat')
await scene('rows', 'Rows')
await chromium.close()
server.close()
