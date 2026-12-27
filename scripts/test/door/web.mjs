// What a picture of the proof app cannot show, on the web. The very first frame of a door with depth whose picture is cut
// into layers: all of it painted and nothing amiss in WebGL's eyes, where `look.mjs` reads a picture taken many frames
// later. A door drawn coarser, which a page of one pixel a point, as the tests' is, never is. And what is kept from one
// frame to the next. Run by door-test.sh.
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
        f32(0)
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
for (const [dots, scale, samples, coarse, name] of [[1.5, 3, 0, true, 'a coarser door is drawn coarser, to the edges of its box and no further'],
    [1.5, 3, 4, true, 'the same with depth and smooth edges'], [1.5, 1, 0, false, 'none is coarser on a screen of one pixel a point'],
    [1, 3, 0, true, 'a door with dots of one is painted with one pixel a point from the first frame on'],
    [4, 3, 0, false, 'one that asks for more dots than the screen has gets the screen']]) {
    const [inside, outside, between, error] = await page.evaluate(async ([code, dots, scale, samples]) => {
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
        f32(dots)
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
    }, [stripes, dots, scale, samples])
    const ok = inside === 10000 && outside === 10000 && (coarse ? between > 1000 : between === 0) && error === 0
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} ${name}${ok ? '' : `: ${inside} of 10000 painted, ${outside} of 10000 left alone, ${between} between black and white, getError ${error}`}`)
}
// What the painter keeps while buffers and shaders come and go, and names that are alike in their lower 53 bits, as
// those of the same bytes kept as records and as indices are.
const [alike, gone, anew] = await page.evaluate(async () => {
    const { Doors } = await import('http://door/door.js')
    const canvas = Object.assign(document.createElement('canvas'), { width: 8, height: 8 })
    const gl = canvas.getContext('webgl2', { antialias: false, depth: false })
    let arrays = 0
    const [create, drop] = [gl.createVertexArray.bind(gl), gl.deleteVertexArray.bind(gl)]
    gl.createVertexArray = () => { arrays++; return create() }
    gl.deleteVertexArray = (vao) => { if (vao) arrays--; drop(vao) }
    const doors = new Doors({ gl, canvas, scale: 1, width: 8, height: 8, pictures: new Map(), empty: null, asset: async () => null })
    const shader = 'record 16\nshape 8\nfield 0 float32x4 0\nshape_field 1 float32x2 0\n--- vertex\n#version 300 es\nlayout(location = 0) in vec4 moved;\nlayout(location = 1) in vec2 corner;\nvoid main() { gl_Position = vec4(corner + moved.xy, 0.0, 1.0); }\n--- fragment\n#version 300 es\nprecision highp float;\nout vec4 color;\nvoid main() { color = vec4(1.0); }\n'
    const compile = () => doors.call(0, 7n, new TextEncoder().encode(shader))
    const keep = (name, data, op = 1) => doors.call(op, name, new Uint8Array(data.buffer))
    const forget = (name) => doors.call(1, name, new Uint8Array(0))
    // One draw of three corners over the whole canvas, as `door_calls` sends it, and what it paints.
    const draw = (records, vertices, indices) => {
        const bytes = new DataView(new ArrayBuffer(256))
        let at = 0
        const u32 = (...all) => { for (const x of all) { bytes.setUint32(at, x, true); at += 4 } }
        const f32 = (...all) => { for (const x of all) { bytes.setFloat32(at, x, true); at += 4 } }
        u32(1)
        f32(0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 8, 8, 0, 0, 8, 8, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0, 8, 8)
        u32(0)
        f32(0)
        u32(1)
        for (const name of [7n, records, vertices, indices]) { bytes.setBigUint64(at, name, true); at += 8 }
        u32(1, 3, 0, 0, 0)
        doors.call(2, 0n, new Uint8Array(bytes.buffer, 0, at))
        doors.prepare()
        gl.clearColor(0, 0, 0, 0)
        gl.clear(gl.COLOR_BUFFER_BIT)
        doors.draw(0, [0, 0, 8, 8])
        const all = new Uint8Array(8 * 8 * 4)
        gl.readPixels(0, 0, 8, 8, gl.RGBA, gl.UNSIGNED_BYTE, all)
        return all.filter((x, i) => i % 4 === 3 && x === 255).length
    }
    const held = () => [...doors.kept.values()].reduce((n, kept) => n + (kept.bound?.size ?? kept.bound?.length ?? 0), 0)
    const record = new Float32Array(4), shape = new Float32Array([-1, -1, 3, -1, -1, 3]), order = new Uint16Array([0, 1, 2, 0])
    compile()
    const name = 0x0123456789abcdf1n, indices = name ^ (1n << 62n)
    keep(name, record)
    keep(3n, shape)
    keep(indices, order, 3)
    const first = draw(name, 3n, indices)
    forget(indices)
    const alike = [first, draw(name, 3n, 0n), doors.kept.size, gl.getError()]
    forget(name)
    // One shape, and records that come and go: nothing of those that went stays behind.
    for (let i = 0n; i < 50n; i++) {
        keep(101n + i, record)
        draw(101n + i, 3n, 0n)
        forget(101n + i)
    }
    const gone = [arrays, held()]
    // A shader that is compiled anew, as after a hot reload that starts the view over.
    keep(5n, record)
    draw(5n, 3n, 0n)
    compile()
    const anew = [arrays, held(), draw(5n, 3n, 0n), arrays, gl.getError()]
    return [alike, gone, anew]
})
for (const [ok, name, got] of [
    [alike.join() === '64,64,2,0', 'the same bytes as records and as indices are two buffers', alike],
    [gone.join() === '0,0', 'records that went leave nothing behind, their shape still there', gone],
    [anew.join() === '0,0,64,1,0', 'a shader compiled anew leaves nothing of the one before', anew]]) {
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} ${name}${ok ? '' : `: ${got.join(', ')}`}`)
}
// What cannot be compiled or read is told to the painter's `amiss`, which puts it on the page under `vein dev`.
const said = await page.evaluate(async () => {
    const { Doors } = await import('http://door/door.js')
    const canvas = Object.assign(document.createElement('canvas'), { width: 200, height: 100 })
    const gl = canvas.getContext('webgl2'), said = []
    const doors = new Doors({ gl, canvas, scale: 1, width: 200, height: 100, pictures: new Map(), empty: gl.createVertexArray(), amiss: (words) => said.push(words), asset: async () => null, again() {} })
    doors.call(0, 1n, new TextEncoder().encode('record 0\n--- vertex\n#version 300 es\nnot a shader\n--- fragment\n#version 300 es\nvoid main() {}\n'))
    doors.call(4, 2n, new TextEncoder().encode('gone.bin'))
    await new Promise((later) => setTimeout(later, 100))
    // A shader is asked at its first draw.
    for (const [id, layout] of doors.programs) doors.linked(id, layout)
    return said
})
for (const [what, words] of [['a shader that does not compile', "A door's shader: "], ['a file of assets/ that cannot be read', 'A door cannot read assets/gone.bin: ']]) {
    const ok = said.some((x) => x.startsWith(words) && x.length > words.length)
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} ${what} is said${ok ? '' : `: ${JSON.stringify(said)}`}`)
}
// Where the browser says whether a link is done, no door is waited for: its draw is left out until it is, and a frame is
// asked for. Here the browser's answer is the test's.
const linking = await page.evaluate(async () => {
    const { Doors } = await import('http://door/door.js')
    const canvas = Object.assign(document.createElement('canvas'), { width: 200, height: 100 })
    const gl = canvas.getContext('webgl2'), ask = gl.getProgramParameter.bind(gl), paint = gl.drawArraysInstanced.bind(gl)
    let done = false, asked = 0, drawn = 0, frames = 0
    gl.getProgramParameter = (program, what) => {
        if (what === 0x91B1) return done
        if (what === gl.LINK_STATUS) asked++
        return ask(program, what)
    }
    gl.drawArraysInstanced = (...all) => { drawn++; paint(...all) }
    const doors = new Doors({ gl, canvas, scale: 1, width: 200, height: 100, pictures: new Map(), empty: gl.createVertexArray(), parallel: { COMPLETION_STATUS_KHR: 0x91B1 }, again: () => frames++ })
    doors.call(0, 1n, new TextEncoder().encode('record 0\n--- vertex\n#version 300 es\nvoid main() { gl_Position = vec4(0); }\n--- fragment\n#version 300 es\nprecision mediump float; out vec4 c; void main() { c = vec4(1); }\n'))
    const draw = () => doors.one({ shader: [...doors.programs.keys()][0], instances: 1, corners: 3, textures: [], numbers: [] }, { blend: true, cull: false, sheer: false }, false)
    draw()
    draw()
    await new Promise(requestAnimationFrame)
    const before = [asked, drawn, frames]
    done = true
    draw()
    return [...before, asked, drawn]
})
{
    const ok = linking.join() === '0,0,1,1,1'
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} a shader still linking is not waited for: its draw is left out, one frame asked for, and painted when it is done${ok ? '' : `: ${linking.join(', ')}`}`)
}
// A layer keeps its picture while the frame says the same of its doors, and nothing they are painted from has come. One
// painted while its shader was still linking is painted again, or the door would stay empty.
const kept = await page.evaluate(async () => {
    const { Doors } = await import('http://door/door.js')
    const canvas = Object.assign(document.createElement('canvas'), { width: 8, height: 8 })
    const gl = canvas.getContext('webgl2', { antialias: false, depth: false }), ask = gl.getProgramParameter.bind(gl), paint = gl.drawArraysInstanced.bind(gl)
    let done = false, painted = 0
    gl.getProgramParameter = (program, what) => (what === 0x91B1 ? done : ask(program, what))
    gl.drawArraysInstanced = (...all) => { painted++; paint(...all) }
    const doors = new Doors({ gl, canvas, scale: 1, width: 8, height: 8, pictures: new Map(), empty: gl.createVertexArray(), parallel: { COMPLETION_STATUS_KHR: 0x91B1 }, again() {} })
    doors.call(0, 7n, new TextEncoder().encode('record 0\n--- vertex\n#version 300 es\nvoid main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); }\n--- fragment\n#version 300 es\nprecision highp float;\nout vec4 color;\nvoid main() { color = vec4(1.0); }\n'))
    // One door with depth over the canvas; `clock` is one of its numbers. Then what of it is on screen.
    const frame = (clock) => {
        const bytes = new DataView(new ArrayBuffer(256))
        let at = 0
        const u32 = (...all) => { for (const x of all) { bytes.setUint32(at, x, true); at += 4 } }
        const f32 = (...all) => { for (const x of all) { bytes.setFloat32(at, x, true); at += 4 } }
        u32(1)
        f32(0, 0, 0, clock, 0, 0, 1, 1, 0, 0, 8, 8, 0, 0, 8, 8, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0, 8, 8)
        u32(1)
        f32(0)
        u32(1, 7, 0, 0, 0, 0, 0, 0, 0, 1, 3, 0, 0, 0)
        const before = painted
        doors.call(2, 0n, new Uint8Array(bytes.buffer, 0, at))
        doors.prepare()
        gl.viewport(0, 0, 8, 8)
        gl.clearColor(0, 0, 0, 0)
        gl.clear(gl.COLOR_BUFFER_BIT)
        doors.draw(0, [0, 0, 8, 8])
        const all = new Uint8Array(8 * 8 * 4)
        gl.readPixels(0, 0, 8, 8, gl.RGBA, gl.UNSIGNED_BYTE, all)
        return `${painted - before}:${all.filter((x, i) => i % 4 === 3 && x === 255).length}`
    }
    const written = (first) => doors.call(1, -9223372036854775807n, new Uint8Array([first, 0, 0, 0]))
    const all = [frame(1)]
    done = true
    all.push(frame(1), frame(1), frame(2), frame(2))
    written(1)
    all.push(frame(2))
    written(1)
    all.push(frame(2))
    written(5)
    all.push(frame(2), `error ${gl.getError()}`)
    return all
})
{
    const ok = kept.join() === '0:0,1:64,0:64,1:64,0:64,1:64,0:64,1:64,error 0'
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} a layer of doors keeps its picture while nothing of it changes, and not one that lacks a draw${ok ? '' : `: ${kept.join(', ')}`}`)
}
// A draw whose numbers came with an earlier draw of the frame names that block, after another block was on.
const named = await page.evaluate(async () => {
    const { Doors } = await import('http://door/door.js')
    const canvas = Object.assign(document.createElement('canvas'), { width: 8, height: 8 })
    const gl = canvas.getContext('webgl2', { antialias: false, depth: false })
    const doors = new Doors({ gl, canvas, scale: 1, width: 8, height: 8, pictures: new Map(), empty: gl.createVertexArray(), again() {} })
    doors.call(0, 7n, new TextEncoder().encode('record 0\n--- vertex\n#version 300 es\nvoid main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); }\n--- fragment\n#version 300 es\nprecision highp float;\nlayout(std140) uniform numbers_fs { vec4 n; };\nout vec4 color;\nvoid main() { color = n; }\n'))
    // Red, green, and then one of the two again: the screen has the colour of the last.
    const frame = (again) => {
        const bytes = new DataView(new ArrayBuffer(512))
        let at = 0
        const u32 = (...all) => { for (const x of all) { bytes.setUint32(at, x, true); at += 4 } }
        const f32 = (...all) => { for (const x of all) { bytes.setFloat32(at, x, true); at += 4 } }
        const draw = (count, how) => u32(7, 0, 0, 0, 0, 0, 0, 0, 1, 3, count, 0, how)
        u32(1)
        f32(0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 8, 8, 0, 0, 8, 8, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0, 8, 8)
        u32(0)
        f32(0)
        u32(3)
        draw(4, 0)
        f32(1, 0, 0, 1)
        draw(4, 0)
        f32(0, 1, 0, 1)
        draw(again, 8)
        doors.call(2, 0n, new Uint8Array(bytes.buffer, 0, at))
        doors.prepare()
        gl.viewport(0, 0, 8, 8)
        doors.draw(0, [0, 0, 8, 8])
        const pixel = new Uint8Array(4)
        gl.readPixels(4, 4, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel)
        return pixel.slice(0, 2).join('/')
    }
    return [frame(0), frame(1), `error ${gl.getError()}`]
})
{
    const ok = named.join() === '255/0,0/255,error 0'
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} a block of numbers that came with an earlier draw is named, not sent again${ok ? '' : `: ${named.join(', ')}`}`)
}
await one.close()
process.exit(bad ? 1 : 0)
