// Draws the screens a test run sent, with the web renderer in headless Chromium, and compares each with the saved one.
// `vein test --pictures` runs it: node draw.mjs job.json
//   job: { ui, vein, frames, symbols, saved, fresh, assets, font, families, css, update }
// It prints one line for each picture: `same`, `saved`, `new`, `changed` or `error`, a tab, the name, a tab, a note.
// It ends with 3 when it cannot draw on this computer.
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { join, normalize } from 'node:path'
import { browser } from './browser.mjs'

const job = JSON.parse(readFileSync(process.argv[2], 'utf8'))

// `4=a.png;5=b.png;`, which a test phone says of its picture files and of the family at each place.
function said(line) {
    return line.split(';').filter(Boolean).map((x) => [+x.slice(0, x.indexOf('=')), x.slice(x.indexOf('=') + 1)])
}

// With `steps`, the frames are what a failed test did, and they become a piece of the report's page.
const frames = []
const named = new Set()
for (const line of readFileSync(job.frames, 'utf8').split('\n')) {
    const step = job.steps && line.match(/VEINSTEP (\d+) (\d+) ([01]) (-?\d+),(-?\d+)\|(.*)\|([A-Za-z0-9+/=]*)\|([^|]*)\|$/)
    if (step) {
        const [, wide, high, dark, x, y, words, data, families] = step
        frames.push({ words, wide: +wide, high: +high, dark: dark === '1', x: +x, y: +y, data, faces: said(families) })
        continue
    }
    const found = !job.steps && line.match(/VEINPIC (\d+) (\d+) ([01])\|(.*)\|([A-Za-z0-9+/=]*)\|([^|]*)\|([^|]*)\|$/)
    if (!found) continue
    const [, wide, high, dark, words, data, files, families] = found, name = words.replace(/[\/\\:|"*?<>]/g, '-')
    if (named.has(name)) { console.log(`error\t${name}\tTwo pictures have this name. Give each its own.`); process.exitCode = 1; continue }
    named.add(name)
    frames.push({ name, wide: +wide, high: +high, dark: dark === '1', data, files: said(files), faces: said(families) })
}
if (!frames.length) process.exit(process.exitCode ?? 0)

// Chromium knows neither `ui-serif` nor `ui-rounded`. A Mac's own files stand under the names the web host asks for
// next, so that a picture has the phone's letters; on another computer it has the browser's.
const apple = [['New York', 'NewYork'], ['SF Pro Rounded', 'SFNSRounded']].map(([family, file]) => `@font-face { font-family: "${family}"; src: url("mac/${file}.ttf"); font-weight: 100 900; }`).join('\n')
const symbols = JSON.parse(readFileSync(job.symbols, 'utf8'))
const chromium = await browser('chromium')
try {
    const page = await chromium.newPage({ viewport: { width: 64, height: 64 } })
    const kinds = { js: 'text/javascript', css: 'text/css', html: 'text/html' }
    await page.route('http://vein.test/**', (route) => {
        const path = normalize(decodeURIComponent(new URL(route.request().url()).pathname)).slice(1)
        if (!path) return route.fulfill({ contentType: 'text/html', body: `<!doctype html><meta charset=utf-8><style>${apple}\n${job.css}</style>` })
        const file = path.startsWith('mac/') ? join('/System/Library/Fonts', path.slice(4)) : path.startsWith('ui/') ? join(job.ui, path.slice(3)) : path.startsWith('vein/') ? join(job.vein, path.slice(5)) : join(job.assets, path)
        if (!existsSync(file)) return route.fulfill({ status: 404 })
        return route.fulfill({ contentType: kinds[path.split('.').pop()] ?? 'application/octet-stream', body: readFileSync(file) })
    })
    page.on('pageerror', (e) => console.error(e.message))
    await page.goto('http://vein.test/')
    await page.evaluate(async ({ symbols, font, families }) => {
        const [{ Renderer }, { Fonts }] = await Promise.all([import('http://vein.test/ui/render.js'), import('http://vein.test/ui/text.js')])
        // A canvas draws another font in place of one not loaded yet.
        await Promise.all([...document.fonts].map((f) => f.load().catch(() => {})))
        const made = new Map()
        const icons = {
            find(written, weight) {
                const parts = written.split('|'), name = parts[2] || parts[0]
                const shape = symbols.icons?.[name] ?? (name.endsWith('.fill') ? symbols.icons?.[name.slice(0, -5)] : undefined)
                if (!shape) return null
                const heavy = weight >= 2, key = `${name} ${heavy}`
                if (!made.has(key)) {
                    const cut = (heavy && shape.bold) || shape
                    made.set(key, { view: cut.view, rule: cut.evenodd ? 'evenodd' : 'nonzero', fill: cut.fill ? new Path2D(cut.fill) : null, line: cut.line ? new Path2D(cut.line) : null, width: cut.width * (heavy && !shape.bold ? 1.35 : 1) })
                }
                return made.get(key)
            },
        }
        const pixels = async (url) => {
            const image = await createImageBitmap(await (await fetch(url)).blob())
            const pen = new OffscreenCanvas(image.width, image.height).getContext('2d', { willReadFrequently: true })
            pen.drawImage(image, 0, 0)
            return pen.getImageData(0, 0, image.width, image.height)
        }

        // A test knows no file's size, so a picture comes with its whole box, and how it fits in the two bits over its
        // slot (pkg/ui/ext/pictures.blood). Fitted here as `PictureBook.show` does it for a phone.
        const load = async (renderer, frame, memory, a) => {
            const files = new Map(), view = new DataView(memory)
            for (const [slot, path] of frame.files ?? []) {
                const answer = await fetch(`http://vein.test/${path}`)
                if (answer.ok) files.set(slot, await createImageBitmap(await answer.blob(), { premultiplyAlpha: 'none' }))
            }
            // An image is its box, its clip, what part of the picture it shows, a tint and the slot (ui_types.h).
            for (let i = 0; i < a.imageCount; i++) {
                const at = a.images + i * 64, word = view.getUint32(at + 56, true), slot = word & 0x0fffffff, bitmap = files.get(slot)
                if (!bitmap || word >>> 30) continue
                const r = [0, 4, 8, 12].map((o) => view.getFloat32(at + o, true))
                const wide = bitmap.width / bitmap.height, box = r[2] / r[3]
                if ((word >>> 28) === 0) {
                    const x = wide > box ? (1 - box / wide) / 2 : 0, y = wide > box ? 0 : (1 - wide / box) / 2
                    ;[x, y, 1 - x, 1 - y].forEach((v, k) => view.setFloat32(at + 32 + k * 4, v, true))
                } else if ((word >>> 28) === 1) {
                    const [w, h] = wide > box ? [r[2], r[2] / wide] : [r[3] * wide, r[3]]
                    ;[r[0] + (r[2] - w) / 2, r[1] + (r[3] - h) / 2, w, h].forEach((v, k) => view.setFloat32(at + k * 4, v, true))
                }
                view.setUint32(at + 56, slot, true)
            }
            for (const [slot, bitmap] of files) { renderer.picture(slot, bitmap); bitmap.close() }
        }

        globalThis.draw = async (frame) => {
            // A zero is followed by how many zeroes it stands for.
            const packed = atob(frame.data), all = []
            for (let i = 0; i < packed.length; i++) {
                const b = packed.charCodeAt(i)
                if (b) all.push(b)
                else for (let n = packed.charCodeAt(++i); n; n--) all.push(0)
            }
            const bytes = Uint8Array.from(all), head = new Uint32Array(bytes.buffer, 0, 8)
            const [quadCount, triCount, iconCount, runCount, strokeCount, imageCount, clipCount, textSize] = head
            const a = { quadCount, triCount, iconCount, runCount, strokeCount, imageCount, clipCount, textSize }
            let at = 32
            for (const [name, count, size] of [['quads', quadCount, 80], ['tris', triCount, 64], ['icons', iconCount, 48], ['runs', runCount, 64], ['strokes', strokeCount, 64], ['images', imageCount, 64], ['clips', clipCount, 32], ['text', textSize, 1]]) { a[name] = at; at += count * size }
            const memory = new ArrayBuffer((bytes.length + 3) & ~3)
            new Uint8Array(memory).set(bytes)
            const canvas = document.createElement('canvas'), scale = 2
            // The families where the test phone has them, which the frame's faces count by.
            const faces = []
            for (const [place, name] of frame.faces) faces[place] = name
            const coming = []
            const asset = (name) => coming[coming.push(fetch(`http://vein.test/assets/${name.split('/').map(encodeURIComponent).join('/')}`).then((r) => (r.ok ? r.arrayBuffer() : undefined))) - 1]
            const renderer = new Renderer(canvas, new Fonts(font ?? families?.[0], faces), icons, { asset })
            // Words are not squeezed into their box: what does not fit is cut here as a phone cuts it.
            renderer.resize(frame.wide, frame.high, scale)
            await load(renderer, frame, memory, a)
            // What `View.door` draws with follows the text, when there is any: see pkg/ui/ext/ios/picture.blood.
            let after = (at + 3) & ~3
            if (after < bytes.length) {
                const view = new DataView(memory), calls = view.getUint32(after, true)
                after += 4
                for (let n = 0; n < calls; n++) {
                    const op = view.getUint32(after, true), id = view.getBigUint64(after + 4, true), length = view.getUint32(after + 12, true)
                    renderer.door(op, id, new Uint8Array(memory, after + 16, length).slice())
                    after += 16 + ((length + 3) & ~3)
                }
                await renderer.loading
                // The files a door names.
                await Promise.all(coming)
            }
            renderer.present(memory, a)
            const flat = document.createElement('canvas')
            flat.width = canvas.width; flat.height = canvas.height
            const pen = flat.getContext('2d')
            pen.fillStyle = frame.dark ? '#000' : '#fff'
            pen.fillRect(0, 0, flat.width, flat.height)
            pen.drawImage(canvas, 0, 0)
            renderer.gl.getExtension('WEBGL_lose_context')?.loseContext()
            return flat.toDataURL('image/png')
        }

        // How two pictures differ: how many pixels, and a picture with those marked on a faded copy of the new one.
        globalThis.compare = async (before, after) => {
            const [a, b] = await Promise.all([pixels(before), pixels(after)])
            if (a.width !== b.width || a.height !== b.height) return { count: -1, size: `${a.width / 2}×${a.height / 2} before, ${b.width / 2}×${b.height / 2} now` }
            const marked = new ImageData(b.width, b.height)
            let count = 0
            for (let i = 0; i < b.data.length; i += 4) {
                const off = Math.max(Math.abs(a.data[i] - b.data[i]), Math.abs(a.data[i + 1] - b.data[i + 1]), Math.abs(a.data[i + 2] - b.data[i + 2])) > 2
                if (off) count++
                for (let k = 0; k < 3; k++) marked.data[i + k] = off ? [255, 0, 220][k] : 170 + b.data[i + k] / 3
                marked.data[i + 3] = 255
            }
            // Before, now, and what differs, side by side.
            const out = document.createElement('canvas'), gap = 24
            out.width = a.width * 3 + gap * 2; out.height = a.height
            const pen = out.getContext('2d')
            pen.fillStyle = '#888'
            pen.fillRect(0, 0, out.width, out.height)
            pen.putImageData(a, 0, 0); pen.putImageData(b, a.width + gap, 0); pen.putImageData(marked, (a.width + gap) * 2, 0)
            return { count, picture: out.toDataURL('image/png') }
        }
    }, { symbols, font: job.font, families: job.families })

    const png = (url) => Buffer.from(url.slice(url.indexOf(',') + 1), 'base64')
    if (job.steps) {
        const escape = (s) => s.replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' })[c])
        let out = '<ol class=steps>\n'
        for (const frame of frames) {
            const drawn = await page.evaluate((f) => globalThis.draw(f), frame)
            const tap = frame.x < 0 || frame.y < 0 ? '' : `<span class=tap style="left:${(100 * frame.x) / frame.wide}%;top:${(100 * frame.y) / frame.high}%"></span>`
            out += `<li><div class=screen><img src="${drawn}" alt="">${tap}</div><p>${escape(frame.words)}</p></li>\n`
        }
        writeFileSync(job.steps, `${out}</ol>\n`)
    }
    for (const frame of job.steps ? [] : frames) {
        const saved = join(job.saved, `${frame.name}.png`), fresh = join(job.fresh, `${frame.name}.png`), marked = join(job.fresh, `${frame.name}.diff.png`)
        rmSync(fresh, { force: true })
        rmSync(marked, { force: true })
        let drawn
        try { drawn = await page.evaluate((f) => globalThis.draw(f), frame) } catch (e) { console.log(`error\t${frame.name}\t${e.message.split('\n')[0]}`); process.exitCode = 1; continue }
        const keep = (path) => { mkdirSync(path === saved ? job.saved : job.fresh, { recursive: true }); writeFileSync(path, png(drawn)) }
        if (!existsSync(saved)) {
            if (job.update) { keep(saved); console.log(`saved\t${frame.name}\t${saved}`) } else { keep(fresh); console.log(`new\t${frame.name}\t${fresh}`); process.exitCode = 1 }
            continue
        }
        const found = await page.evaluate(([a, b]) => globalThis.compare(a, b), [`data:image/png;base64,${readFileSync(saved).toString('base64')}`, drawn])
        if (found.count === 0) { console.log(`same\t${frame.name}\t`); continue }
        if (job.update) { keep(saved); console.log(`saved\t${frame.name}\t${saved}`); continue }
        keep(fresh)
        if (found.picture) writeFileSync(marked, png(found.picture))
        console.log(`changed\t${frame.name}\t${found.count < 0 ? `${found.size}: ${fresh}` : `${found.count} pixels: ${marked}`}`)
        process.exitCode = 1
    }
} finally {
    await chromium.close()
}
