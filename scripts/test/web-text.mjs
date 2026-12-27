// A paragraph longer than the screen, given to the web painter as Blood gives it: what shows of it must be, pixel for
// pixel, what the same paragraph shows with all its other lines blank, on a taller screen, where no line of the window is near
// an edge; and only about those lines may be made into bitmaps. And a screen of lines with emoji must stay in the atlas from
// one frame to the next. And the painter must not wait for its shaders as it is made.
//   node scripts/test/web-text.mjs
import { readFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { browser } from '../../pkg/testing/browser.mjs'

const ui = resolve('pkg/ui/ext/web')
const engine = await browser()
const page = await engine.newPage({ viewport: { width: 390, height: 844 } })
const broken = []
page.on('pageerror', (e) => broken.push(e.message))
await page.route('http://vein.test/**', (route) => {
    const path = new URL(route.request().url()).pathname.slice(1)
    if (!path) return route.fulfill({ contentType: 'text/html', body: '<!doctype html><meta charset=utf-8>' })
    return route.fulfill({ contentType: 'text/javascript', body: readFileSync(join(ui, path)) })
})
await page.goto('http://vein.test/')

const checks = await page.evaluate(async () => {
    const [{ Renderer }, { Fonts }] = await Promise.all([import('http://vein.test/render.js'), import('http://vein.test/text.js')])
    const wide = 390, high = 844, scale = 3, size = 17, none = 0xFFFFFFFF, left = 16, column = 358
    // How often the painter asked whether a shader is linked, which waits until it is.
    let asked = 0
    const ask = WebGL2RenderingContext.prototype.getProgramParameter
    WebGL2RenderingContext.prototype.getProgramParameter = function (program, what) { if (what === this.LINK_STATUS) asked++; return ask.call(this, program, what) }
    const fonts = new Fonts(), canvas = document.createElement('canvas'), renderer = new Renderer(canvas, fonts, { find: () => null })
    const early = asked
    renderer.resize(wide, high, scale)
    let made = 0
    const line = renderer.bitmaps.line
    renderer.bitmaps.line = function (...a) { made++; return line.apply(this, a) }

    const words = 'harbour quiet morning boats ferry keeper lantern tide gull rope Ångström É̂ letter winter gy 港の朝は静かだった'.split(' ')
    // Cut to the column, so that none wraps, whatever fonts this computer has.
    const text = Array.from({ length: 800 }, (_, i) => fonts.cut(0, size, `${i} ${words[i * 7 % words.length]} ${words[i * 11 % words.length]} ${words[(i + 3) % words.length]} ${i % 5 ? '' : '⚓️'}`, column))
    const [up, down] = fonts.of(0), tall = (up + down) * size

    /** One frame with `lines` as one paragraph, its top at `y`. Its pixels. */
    const draw = (lines, how, pad = 0) => {
        let { y = 0, sx = 0, sy = 0, loose = 0, fade = 0, turn = null, clipped = true, cut = 0 } = how
        // A screen taller by `pad` at both ends, with everything moved down by it. A soft edge stays where it was.
        renderer.resize(wide, high + 2 * pad, scale)
        if (turn) turn = [turn[0], turn[1], turn[2], turn[3] + pad]
        else sy += pad
        const bytes = new TextEncoder().encode(lines.join('\n') + (cut ? '\nand more' : ''))
        const clips = turn ? 2 : 1, memory = new ArrayBuffer((64 + clips * 32 + bytes.length + 3) & ~3), view = new DataView(memory)
        const f = (at, ...all) => all.forEach((v, i) => view.setFloat32(at + i * 4, v, true))
        const u = (at, v) => view.setUint32(at, v, true)
        // Rounded up, as a layout's box holds all its lines.
        f(0, left, y, column, Math.ceil(lines.length * tall * 64) / 64)
        u(16, turn || clipped ? 0 : none)
        u(32, 0); u(36, bytes.length)
        view.setUint16(40, size * 16, true); view.setUint8(43, 0x40)
        u(44, 0xFF000000)
        f(48, sx, sy, loose)
        view.setUint16(60, fade, true); view.setUint16(62, cut ? 0x4000 : 0, true)
        if (!turn) f(64, 0, fade ? pad : 0, wide, fade ? high : high + 2 * pad)
        else {
            // A turned clip: no box of its own, and how it turns (pkg/ui/ext/gpu/turned.blood).
            f(64, 0, 0, 0, 0, -1, 0, 0, 0)
            f(96, ...turn, -1, 0, 0, 0)
        }
        new Uint8Array(memory, 64 + clips * 32).set(bytes)
        renderer.present(memory, { quads: 0, quadCount: 0, tris: 0, triCount: 0, icons: 0, iconCount: 0, strokes: 0, strokeCount: 0, images: 0, imageCount: 0, runs: 0, runCount: 1, clips: 64, clipCount: clips, text: 64 + clips * 32, textSize: bytes.length })
        const gl = renderer.gl, pixels = new Uint8Array(canvas.width * canvas.height * 4)
        gl.readPixels(0, 0, canvas.width, canvas.height, gl.RGBA, gl.UNSIGNED_BYTE, pixels)
        return pixels
    }

    const results = []
    /** `what`: the paragraph drawn as `how` says must show what its lines `[from, to)` alone show: those are all on screen. */
    const same = (what, how, from, to, most) => {
        const all = text.slice(0, how.lines ?? text.length), alone = all.map((l, i) => i >= from && i < to ? l : '')
        renderer.bitmaps.clear()
        made = 0
        const long = draw(all, how), bitmaps = made
        renderer.bitmaps.clear()
        // The taller screen's pixels from `skip` on are the window's: rows come from the bottom.
        const pad = 200, short = draw(alone, how, pad), skip = pad * scale * wide * scale * 4
        let off = 0, ink = 0, worst = 0, gone = 0, top = high * scale, bottom = 0
        // Both set their lines at the same places, moved by whole pixels: what differs is a line, not a shade of grey.
        for (let i = 3; i < long.length; i += 4) {
            const want = short[skip + i], d = Math.abs(long[i] - want)
            worst = Math.max(worst, d)
            if (want) ink++
            if (d <= 32) continue
            const row = Math.floor((i >> 2) / (wide * scale))
            off++; top = Math.min(top, row); bottom = Math.max(bottom, row)
            if (!long[i]) gone++
        }
        const where = off ? `, in rows ${top} to ${bottom} from below, ${gone} of them empty` : ''
        results.push([`${what}: the lines on screen show (${off} pixels differ${where}, by at most ${worst} of 255, ${ink} inked)`, off === 0 && ink > 1000], [`${what}: only they are made (${bitmaps} bitmaps)`, bitmaps <= most])
    }

    const n = text.length, at = (i) => -i * tall
    same('a long text scrolled to its end', { y: high - n * tall }, n - 60, n, 50)
    same('a long text scrolled to its middle', { y: at(400) + 3.3 }, 385, 460, 50)
    same('a long text with no clip', { y: at(400), clipped: false }, 385, 460, 50)
    same('a zoomed long text', { y: at(500), loose: 2 + 1.6, sy: 40, sx: -60 }, 485, 560, 35)
    same('a long text zoomed out', { y: at(600), loose: 2 + 0.5, sy: 0 }, 570, 700, 95)
    same('a long text on its way in', { y: at(300), loose: 0.5, sx: 120.3, sy: 500.7 }, 255, 330, 50)
    // Pressed about its own middle, which is brought to the middle of the screen.
    same('a long text pressed flat', { y: high / 2 - 170 * tall, loose: -0.5, lines: 340 }, 110, 230, 90)
    same('a long text with a soft edge', { y: at(400) + 9, fade: 24 }, 385, 460, 50)
    same('a long limited text', { y: high - 640 * tall, lines: 640, cut: 1 }, 580, 640, 50)
    // Turned by a quarter, a half and a little, with line 500 brought to the middle of the screen.
    for (const degrees of [90, 180, 8]) {
        const rad = degrees * Math.PI / 180, c = degrees === 180 ? -1 : degrees === 90 ? 0 : Math.cos(rad), s = degrees === 90 ? 1 : degrees === 180 ? 0 : Math.sin(rad)
        const py = at(500) + 500 * tall, px = left + column / 2
        const turn = [c, s, wide / 2 - (c * px - s * py), high / 2 - (s * px + c * py)]
        same(`a long text turned ${degrees} degrees`, { y: at(500), turn }, 440, 565, 100)
    }

    // Lines with an emoji are kept in color, in an atlas that starts too small for a screen full of them.
    // Each as wide as the column, so no two share a row of the atlas.
    const colored = Array.from({ length: 800 }, (_, i) => fonts.cut(0, size, `${i} 🎉 harbour quiet morning boats ferry keeper lantern tide gull`, column))
    renderer.bitmaps.clear()
    made = 0
    draw(colored, { y: at(400) })
    made = 0
    draw(colored, { y: at(400) })
    results.push([`a screen of lines with emoji is made once (${made} bitmaps again)`, made <= 50])
    results.push([`no shader is waited for before the first frame, so that the app starts while they link (${early} asked, ${asked} with the frames)`, early === 0 && asked > 0])
    return results
})

checks.unshift([`the painter runs without an error${broken.length ? ': ' + broken[0] : ''}`, broken.length === 0])
for (const [what, ok] of checks) console.log(`${ok ? '✓' : '✗'} ${what}`)
await engine.close()
process.exit(checks.every(([, ok]) => ok) ? 0 : 1)
