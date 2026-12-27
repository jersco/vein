// What a picture of the proof app cannot show, on the web. The very first frame of a door with depth whose picture is cut
// into layers: all of it painted and nothing amiss in WebGL's eyes, where `look.mjs` reads a picture taken many frames
// later. And a door drawn coarser, which a page of one pixel a point, as the tests' is, never is. Run by door-test.sh.
import { readFileSync } from 'node:fs'
import { browser } from '../../../pkg/testing/browser.mjs'

const read = (file) => readFileSync(new URL(file, import.meta.url), 'utf8')
const code = JSON.parse(read('proof/shaders.gen.blood').match(/pub fn layer_shader\(\)[\s\S]*?code: ("(?:[^"\\]|\\.)*")/)[1])
const one = await browser()
const page = await one.newPage()
await page.route('http://door/**', (route) => route.request().url().endsWith('door.js')
    ? route.fulfill({ contentType: 'text/javascript', body: read('../../../pkg/ui/ext/web/door.js') })
    : route.fulfill({ contentType: 'text/html', body: '<!doctype html>' }))
await page.goto('http://door/')
let bad = 0
for (const [samples, name] of [[1, 'with depth'], [4, 'with depth and smooth edges']]) {
    const [painted, error] = await page.evaluate(async ([code, samples]) => {
        const { Doors } = await import('http://door/door.js')
        const canvas = Object.assign(document.createElement('canvas'), { width: 200, height: 100 })
        const gl = canvas.getContext('webgl2', { antialias: false, depth: false })
        const picture = Object.assign(gl.createTexture(), { wide: 64, high: 64 })
        gl.bindTexture(gl.TEXTURE_2D, picture)
        gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, 64, 64)
        gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 64, 64, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array(64 * 64 * 4).fill(255))
        // What door.js asks of the page's painter.
        const doors = new Doors({ gl, canvas, scale: 1, width: 200, height: 100, pictures: new Map([[1, picture]]), empty: gl.createVertexArray() })
        doors.call(0, 8n, new TextEncoder().encode(code))
        // One door over the canvas, one draw of six corners with the picture cut two by two, as `door_calls` sends it.
        const bytes = new DataView(new ArrayBuffer(256))
        let at = 0
        const u32 = (...all) => { for (const x of all) { bytes.setUint32(at, x, true); at += 4 } }
        const f32 = (...all) => { for (const x of all) { bytes.setFloat32(at, x, true); at += 4 } }
        u32(1)
        f32(0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 200, 100, 0, 0, 200, 100, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0, 200, 100)
        u32(samples)
        f32(1)
        u32(1, 8, 0, 0, 0, 0, 0, 0, 0, 1, 6, 0, 1, 0, 1, 2, 2, 0)
        doors.call(2, 0n, new Uint8Array(bytes.buffer, 0, at))
        doors.prepare()
        gl.viewport(0, 0, 200, 100)
        gl.clear(gl.COLOR_BUFFER_BIT)
        doors.draw(0, [0, 0, 200, 100])
        const all = new Uint8Array(200 * 100 * 4)
        gl.readPixels(0, 0, 200, 100, gl.RGBA, gl.UNSIGNED_BYTE, all)
        return [all.filter((x, i) => i % 4 === 0 && x > 250).length, gl.getError()]
    }, [code, samples])
    const ok = painted === 20000 && error === 0
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} the first frame of a door ${name}, its picture in layers${ok ? '' : `: ${painted} of 20000 pixels painted, getError ${error}`}`)
}
// Stripes four of the layer's pixels wide, in a door over the canvas's left half: coarser, their edges are blurred.
const stripes = `record 0\n--- vertex\n#version 300 es\nvoid main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); }\n--- fragment\n#version 300 es\nprecision highp float;\nout vec4 color;\nvoid main() { color = vec4(vec3(step(0.5, fract(gl_FragCoord.x / 4.0))), 1.0); }\n`
for (const [fine, scale, samples, coarse, name] of [[0.5, 3, 0, true, 'a coarser door is drawn coarser, to the edges of its box and no further'],
    [0.5, 3, 4, true, 'the same with depth and smooth edges'], [0.5, 1, 0, false, 'none is coarser on a screen of one pixel a point']]) {
    const [inside, outside, between, error] = await page.evaluate(async ([code, fine, scale, samples]) => {
        const { Doors } = await import('http://door/door.js')
        const canvas = Object.assign(document.createElement('canvas'), { width: 200, height: 100 })
        const gl = canvas.getContext('webgl2', { antialias: false, depth: false })
        const doors = new Doors({ gl, canvas, scale, width: 200 / scale, height: 100 / scale, pictures: new Map(), empty: gl.createVertexArray() })
        doors.call(0, 9n, new TextEncoder().encode(code))
        const bytes = new DataView(new ArrayBuffer(256))
        let at = 0
        const u32 = (...all) => { for (const x of all) { bytes.setUint32(at, x, true); at += 4 } }
        const f32 = (...all) => { for (const x of all) { bytes.setFloat32(at, x, true); at += 4 } }
        const half = [0, 0, 100 / scale, 100 / scale]
        u32(1)
        f32(0, 0, 0, 0, 0, 0, 1, 1, ...half, ...half, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, ...half)
        u32(samples)
        f32(fine)
        u32(1, 9, 0, 0, 0, 0, 0, 0, 0, 1, 3, 0, 0, 0)
        doors.call(2, 0n, new Uint8Array(bytes.buffer, 0, at))
        doors.prepare()
        gl.clearColor(0, 0, 0, 0)
        gl.clear(gl.COLOR_BUFFER_BIT)
        gl.enable(gl.BLEND)
        gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
        doors.draw(0, [0, 0, 200, 100])
        const all = new Uint8Array(200 * 100 * 4), found = [0, 0, 0]
        gl.readPixels(0, 0, 200, 100, gl.RGBA, gl.UNSIGNED_BYTE, all)
        for (let i = 0; i < all.length; i += 4) {
            const left = (i / 4) % 200 < 100
            if (all[i + 3] === (left ? 255 : 0)) found[left ? 0 : 1]++
            if (all[i] > 20 && all[i] < 235) found[2]++
        }
        return [...found, gl.getError()]
    }, [stripes, fine, scale, samples])
    const ok = inside === 10000 && outside === 10000 && (coarse ? between > 1000 : between === 0) && error === 0
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} ${name}${ok ? '' : `: ${inside} of 10000 painted, ${outside} of 10000 left alone, ${between} between black and white, getError ${error}`}`)
}
await one.close()
process.exit(bad ? 1 : 0)
