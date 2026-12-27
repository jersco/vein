// The very first frame of a door with depth whose picture is cut into layers, on the web: all of it painted and nothing
// amiss in WebGL's eyes. A picture of the app, which `look.mjs` reads, is taken many frames later. Run by door-test.sh.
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
        f32(0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 200, 100, 0, 0, 200, 100, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 200, 100)
        u32(samples, 1, 8, 0, 0, 0, 0, 0, 0, 0, 1, 6, 0, 1, 0, 1, 2, 2, 0)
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
await one.close()
process.exit(bad ? 1 : 0)
