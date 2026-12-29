// Draws Blood's frames with WebGL2: what pkg/ui/mac/metal_mac.m does on Apple devices.
import { DOOR, noted, stillFrom } from './still.js'
import { Bitmaps } from './text.js'
import * as shaders from './shaders.js'
import { SOFTEN, Softener } from './soften.js'

const LAYER = 256  // A key is a layer (0 or 256) and a band in it.
const NONE = 0xFFFFFFFF
const lost = () => {}
/** Lays a picture as large as the screen over it, pixel for pixel. */
const LAY = ['#version 300 es\nvoid main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); }',
    '#version 300 es\nprecision highp float;\nuniform highp sampler2D picture;\nout vec4 color;\nvoid main() { color = texelFetch(picture, ivec2(gl_FragCoord.xy), 0); }']

/** A 16-bit float's value. */
function half(h) {
    const e = h >> 10 & 31, m = h & 1023, s = h & 0x8000 ? -1 : 1
    return e === 0 ? s * m * 2 ** -24 : e === 31 ? (m ? NaN : s * Infinity) : s * (1 + m / 1024) * 2 ** (e - 15)
}

const f = 'FLOAT', h = 'HALF_FLOAT', u = 'UNSIGNED_INT'
/** The lines of a paragraph that can be seen, `[first, end)`. Line `i` has its top at `y + i * pitch`, is drawn `zoom` times
 *  as large, moved by `sy` and pressed flat about `mid`, and `[from, to]` of the screen shows. Two lines more above and one
 *  below are taken too, for what reaches over its own line, such as accents and tall letters. */
function seenLines(count, y, pitch, [from, to], zoom, sy, flat, mid) {
    const rest = (at) => (mid + (at - mid) / flat - sy) / zoom
    return [Math.max(0, Math.floor((rest(from) - y) / pitch) - 2), Math.min(count, Math.ceil((rest(to) - y) / pitch) + 1)]
}

/** Bytes of an instance and its attributes: count, type, offset. The layouts are in pkg/ui/mac/ui_types.h. */
const layouts = {
    quad: [80, [4, f, 0], [4, f, 16], [2, u, 32], [4, h, 40], [4, h, 48], [4, h, 56], [4, h, 64], [4, h, 72]],
    triangle: [64, [4, f, 0], [2, f, 16], [4, h, 24], [4, h, 32], [4, h, 40], [4, u, 48]],
    stroke: [64, [4, f, 0], [4, f, 16], [4, h, 32], [4, h, 40], [4, u, 48]],
    image: [64, [4, f, 0], [4, f, 16], [4, f, 32], [4, h, 48], [2, u, 56]],
    glyph: [64, [4, f, 0], [4, f, 16], [4, f, 32], [4, u, 48]],
}

class Batch {
    constructor(gl, name) {
        this.gl = gl
        const [stride, ...parts] = layouts[name]
        Object.assign(this, { stride, parts, at: -1, ranges: new Map() })
        this.vao = gl.createVertexArray()
        this.buffer = gl.createBuffer()
        gl.bindVertexArray(this.vao)
        parts.forEach((_, i) => { gl.enableVertexAttribArray(i); gl.vertexAttribDivisor(i, 1) })
        this.staged = new Uint8Array(0)
        this.keys = new Uint32Array(0)
    }
    /** Uploads `n` instances at `ptr`, those with lower keys first. `keyOf` gives NONE for one to leave out. */
    load(bytes, ptr, n, keyOf) {
        const { gl, stride, ranges } = this
        ranges.clear()
        this.at = -1
        this.count = 0
        if (!n) return
        if (this.keys.length < n) this.keys = new Uint32Array(n * 2)
        const keys = this.keys
        let last = 0, sorted = true
        for (let i = 0; i < n; i++) {
            const k = keys[i] = keyOf(i)
            if (k < last || k === NONE) sorted = false
            last = k
            if (k !== NONE) { const r = ranges.get(k); if (r) r[1]++; else ranges.set(k, [0, 1]) }
        }
        let from = bytes.subarray(ptr, ptr + n * stride)
        if (!sorted) {
            let start = 0
            for (const k of [...ranges.keys()].sort((a, b) => a - b)) { const r = ranges.get(k); r[0] = start; start += r[1]; r[1] = 0 }
            if (this.staged.length < start * stride) this.staged = new Uint8Array(start * stride * 2)
            for (let i = 0; i < n; i++) {
                if (keys[i] === NONE) continue
                const r = ranges.get(keys[i])
                this.staged.set(bytes.subarray(ptr + i * stride, ptr + (i + 1) * stride), (r[0] + r[1]++) * stride)
            }
            from = this.staged.subarray(0, start * stride)
        } else { let start = 0; for (const r of ranges.values()) { r[0] = start; start += r[1] } }
        this.data = from
        this.count = from.length / stride
        gl.bindBuffer(gl.ARRAY_BUFFER, this.buffer)
        gl.bufferData(gl.ARRAY_BUFFER, from, gl.STREAM_DRAW)
    }
    draw(start, n) {
        if (n <= 0) return
        const { gl, stride } = this
        gl.bindVertexArray(this.vao)
        if (this.at !== start) {
            this.at = start
            gl.bindBuffer(gl.ARRAY_BUFFER, this.buffer)
            this.parts.forEach(([size, type, offset], i) => {
                if (type === u) gl.vertexAttribIPointer(i, size, gl[type], stride, start * stride + offset)
                else gl.vertexAttribPointer(i, size, gl[type], false, stride, start * stride + offset)
            })
        }
        gl.drawArraysInstanced(gl.TRIANGLES, 0, 6, n)
    }
}

export class Renderer {
    /** `again` asks for another frame, `asset` reads a file of the app's assets/ for a door, `failed` hears of a file
     *  that is loaded when first needed and then does not come or does not run, `arrives` how many of the files and
     *  shaders of doors are here, of how many, and `amiss` of what a door cannot do. */
    constructor(canvas, fonts, symbols, { again = lost, asset, failed = (file, error) => { throw error }, arrives = () => {}, amiss = (words) => console.error(words) } = {}) {
        this.canvas = canvas
        this.fonts = fonts
        this.symbols = symbols
        this.again = again
        this.asset = asset
        this.arrives = arrives
        this.failed = failed
        this.amiss = amiss
        this.pictures = new Map()
        // Doors: what came before door.js was there, and how often the context has lost what it was given.
        this.asked = []
        this.losses = 0
        // Whether a line a little too wide for its place is drawn smaller, not cut short. A test's layout is not this browser's to the point.
        this.fits = false
        this.decoder = new TextDecoder()
        this.wrapped = new Map()
        const gl = this.gl = canvas.getContext('webgl2', { alpha: true, premultipliedAlpha: true, antialias: false, depth: false, stencil: false })
        if (!gl) throw Error('This browser has no WebGL 2.')
        this.setup()
    }

    setup() {
        const gl = this.gl
        this.softener = this.kept = null
        this.before = null
        // The chip's time for a frame of late, in hundredths of a millisecond, where the browser tells it. 0: not known.
        this.chip = 0
        this.turn = 0
        this.asking = null
        this.timer = this.again === lost ? null : gl.getExtension('EXT_disjoint_timer_query_webgl2')
        this.whole = false
        // Started together, so that a browser that can compiles them side by side.
        const parts = Object.entries({ ...shaders }).filter(([, s]) => s.vertex && !s.android)
        const started = parts.map(([name, s]) => {
            const p = gl.createProgram()
            const stages = [[gl.VERTEX_SHADER, s.vertex], [gl.FRAGMENT_SHADER, s.fragment]].map(([kind, source]) => {
                const x = gl.createShader(kind)
                gl.shaderSource(x, source)
                gl.compileShader(x)
                gl.attachShader(p, x)
                return x
            })
            gl.linkProgram(p)
            return [name, p, stages]
        })
        // Read at the first frame: asking now would hold everything up until they are linked, where a browser can link them
        // while the app starts.
        this.started = started
        this.programs = null
        // Begun with them, though it is needed only once a door moves by itself: begun then, that frame would wait for it.
        this.laying = this.layer()
        // Says whether a door's shader is linked without waiting for it, to a painter that can ask for another frame.
        this.parallel = this.again === lost ? null : gl.getExtension('KHR_parallel_shader_compile')
        this.batches = {}
        for (const name in layouts) this.batches[name] = new Batch(gl, name)
        this.empty = gl.createVertexArray()
        this.bitmaps = new Bitmaps(gl, this.fonts, this.symbols)
        this.clips = gl.createTexture()
        this.clipRows = 0
        this.clipData = new Float32Array(256 * 8)
        this.glyphs = { bytes: new ArrayBuffer(64 * 256) }
        this.glyphs.f = new Float32Array(this.glyphs.bytes)
        this.glyphs.u = new Uint32Array(this.glyphs.bytes)
    }

    /** Takes the programs `setup` began, waiting for those that are not linked yet. */
    link() {
        const gl = this.gl
        this.programs = {}
        for (const [name, p, stages] of this.started) {
            if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw Error(`${name}: ${stages.map((x) => gl.getShaderInfoLog(x)).join('\n')}${gl.getProgramInfoLog(p)}`)
            const at = {}
            for (let i = 0; i < gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS); i++) { const { name } = gl.getActiveUniform(p, i); at[name.replace('[0]', '')] = gl.getUniformLocation(p, name) }
            this.programs[name] = { p, at }
        }
        const units = { clips: 0, picture: 1, masks: 1, colors: 2 }
        for (const { p, at } of Object.values(this.programs)) { gl.useProgram(p); for (const name in units) if (at[name]) gl.uniform1i(at[name], units[name]) }
    }

    resize(width, height, scale) {
        this.width = width
        this.height = height
        this.scale = scale
        const w = Math.max(1, Math.round(width * scale)), h = Math.max(1, Math.round(height * scale))
        if (this.canvas.width !== w || this.canvas.height !== h) { this.canvas.width = w; this.canvas.height = h; this.whole = false }
    }

    /** What `View.door` draws with: see door.js, which is loaded for the first page that has one. */
    door(op, id, bytes) {
        if (this.doors) return this.doors.call(op, id, bytes)
        this.asked.push([op, id, bytes])
        // Before door.js is here too it is known that something is waited for.
        if (!this.loading) queueMicrotask(() => { if (!this.doors) this.arrives(0, 1) })
        this.loading ??= import('./door.js').then(({ Doors }) => {
            this.doors = new Doors(this)
            for (const call of this.asked.splice(0)) this.doors.call(...call)
            this.again()
        }).catch((error) => this.failed('door.js', error))
    }

    /** Puts a decoded picture in a slot, or empties it. */
    picture(slot, bitmap) {
        const gl = this.gl
        if (!bitmap) { this.hang(slot, null); return }
        const t = gl.createTexture()
        gl.activeTexture(gl.TEXTURE6)
        gl.bindTexture(gl.TEXTURE_2D, t)
        gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false)
        gl.pixelStorei(gl.UNPACK_ALIGNMENT, 4)
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, bitmap)
        this.hang(slot, t, bitmap.width, bitmap.height)
    }

    /** Has a slot show the texture `t`, or nothing. */
    hang(slot, t, wide, high) {
        const gl = this.gl, old = this.pictures.get(slot)
        this.whole = false
        this.before = null
        // A door may show it: no layer of doors keeps a picture from before.
        if (this.doors) this.doors.fresh = true
        if (old) { gl.deleteTexture(old); this.pictures.delete(slot) }
        if (!t) return
        gl.activeTexture(gl.TEXTURE6)
        gl.bindTexture(gl.TEXTURE_2D, t)
        Object.assign(t, { wide, high })
        for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v)
        this.pictures.set(slot, t)
    }

    /** Puts a picture in a slot that comes in strips (unpack.js), one a frame, so that no frame waits for all of it: twenty
     *  megabytes at once are a stumble. The slot shows what it did until the last is there. False once `gone` says that
     *  nobody wants it any more. */
    async brought(slot, { width, height, parts }, gone) {
        const gl = this.gl, t = gl.createTexture(), on = () => { gl.activeTexture(gl.TEXTURE6); gl.bindTexture(gl.TEXTURE_2D, t) }
        on()
        gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, width, height)
        let y = 0
        for (const part of parts) {
            // A page in the background has no frames.
            if (y) await new Promise((done) => { const late = setTimeout(done, 100); requestAnimationFrame(() => { clearTimeout(late); done() }) })
            if (gone() || gl.isContextLost()) { for (const one of parts) one.close(); gl.deleteTexture(t); return false }
            on()
            gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false)
            gl.pixelStorei(gl.UNPACK_ALIGNMENT, 4)
            gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, y, gl.RGBA, gl.UNSIGNED_BYTE, part)
            y += part.height
            part.close()
        }
        this.hang(slot, t, width, height)
        return true
    }

    /** The next frame of a moving picture, in the texture of the one before. */
    frame(slot, source, w, h) {
        const gl = this.gl, t = this.pictures.get(slot)
        if (!t || t.w !== w || t.h !== h) { this.picture(slot, source); const made = this.pictures.get(slot); if (made) Object.assign(made, { w, h }); return }
        this.whole = false
        this.before = null
        gl.activeTexture(gl.TEXTURE6)
        gl.bindTexture(gl.TEXTURE_2D, t)
        gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false)
        gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, gl.RGBA, gl.UNSIGNED_BYTE, source)
        if (this.doors?.places.some((place) => place.draws.some((draw) => draw.textures.some((texture) => texture.slot === slot)))) this.doors.fresh = true
    }

    use(name) {
        const { p, at } = this.programs[name], gl = this.gl
        gl.useProgram(p)
        if (at.view) gl.uniform2f(at.view, this.width, this.height)
        if (at.scale) gl.uniform1f(at.scale, this.scale)
        if (at.flip) gl.uniform1f(at.flip, this.canvas.height)
        return at
    }

    /** Runs `draw`, a frame, and takes the chip's time for every eighth. */
    timed(draw) {
        const { gl, timer } = this
        if (!timer) { this.watched(draw); return }
        if (this.asking || this.turn++ % 8) { draw(); this.answer(); return }
        const query = gl.createQuery()
        gl.beginQuery(timer.TIME_ELAPSED_EXT, query)
        try { draw() } finally { gl.endQuery(timer.TIME_ELAPSED_EXT) }
        this.asking = query
    }
    /** The same where the browser does not tell, as on every iPhone: a frame now and then is watched until the chip is done
     *  with it, often at first and then twice a second. Nothing waits for that. */
    watched(draw) {
        const { gl } = this, every = this.turn < 60 ? 6 : 30
        draw()
        if (this.asking || this.again === lost || this.turn++ % every || !this.doors?.places.length || gl.isContextLost()) return
        const began = performance.now(), sync = this.asking = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0), { port1, port2 } = new MessageChannel()
        gl.flush()
        const over = () => { gl.deleteSync(sync); port1.close(); if (this.asking === sync) this.asking = null }
        port1.onmessage = () => {
            if (this.asking !== sync || gl.isContextLost()) { over(); return }
            const took = performance.now() - began
            if (gl.getSyncParameter(sync, gl.SYNC_STATUS) !== gl.SIGNALED) { if (took < 120) port2.postMessage(0); else over(); return }
            over()
            this.took(took * 100)
        }
        port2.postMessage(0)
    }
    /** Of late, not of one frame: `took` is in hundredths of a millisecond. */
    took(took) { if (took > 0 && took < 5e4) this.chip = Math.min(Math.max(Math.round(this.chip ? this.chip + (took - this.chip) * 0.4 : took), 1), 65535) }
    answer() {
        const { gl, timer, asking } = this
        if (!asking || gl.isContextLost() || !gl.getQueryParameter(asking, gl.QUERY_RESULT_AVAILABLE)) return
        const took = gl.getParameter(timer.GPU_DISJOINT_EXT) ? 0 : gl.getQueryParameter(asking, gl.QUERY_RESULT) / 1e4
        this.took(took)
        gl.deleteQuery(asking)
        this.asking = null
    }

    /** Draws a frame. `memory` is Blood's, the rest are pointers into it and how many of each there are. */
    present(memory, a) {
        const gl = this.gl
        if (gl.isContextLost() || !this.width) return false
        if (!this.programs) this.link()
        const bytes = new Uint8Array(memory), ints = new Uint32Array(memory), floats = new Float32Array(memory)
        Object.assign(this, { bytes, ints, floats })
        const { quad, triangle, stroke, image } = this.batches
        const layered = (at) => (ints[at] & 4 ? LAYER : 0) | ints[at] >> 8 & 255
        const clipped = (at) => ints[at] === NONE || ints[at] < a.clipCount
        const by_flags = (ptr, stride, flags) => (i) => { const v = ints[(ptr + i * stride + flags) >> 2]; return v & 32 && v >>> 16 >= a.clipCount ? NONE : layered((ptr + i * stride + flags) >> 2) }
        const by_meta = (ptr, lane) => (i) => clipped((ptr + i * 64 + 48) >> 2) ? layered((ptr + i * 64 + 48 + lane * 4) >> 2) : NONE
        gl.activeTexture(gl.TEXTURE0)
        quad.load(bytes, a.quads, a.quadCount, by_flags(a.quads, 80, 36))
        triangle.load(bytes, a.tris, a.triCount, by_meta(a.tris, 1))
        stroke.load(bytes, a.strokes, a.strokeCount, by_meta(a.strokes, 2))
        image.load(bytes, a.images, a.imageCount, by_flags(a.images, 64, 60))
        // Read again by `repeat`, when Blood's memory may be another.
        if (image.count) image.data = image.data.slice()

        // Frame clips first: strokes and triangles name them by number. Text adds its own.
        this.clipCount = a.clipCount
        while (this.clipData.length < (a.clipCount + a.runCount + a.iconCount) * 8) this.clipData = new Float32Array(this.clipData.length * 2)
        this.clipData.set(floats.subarray(a.clips >> 2, (a.clips >> 2) + a.clipCount * 8))
        // Full, the atlases start over with what this frame shows. What does not fit even so gets a bigger atlas.
        for (let again = false; ; again = true) {
            this.glyphs.n = 0
            this.glyphs.keys = []
            this.clipCount = a.clipCount
            for (let i = 0; i < a.iconCount; i++) this.icon(a.icons + i * 48, a)
            for (let i = 0; i < a.runCount; i++) this.run(a.runs + i * 64, a)
            if (!this.bitmaps.full) break
            const stuck = again && !this.bitmaps.grow()
            this.bitmaps.clear()
            this.before = null
            if (stuck) break
        }
        const keys = this.glyphs.keys
        this.batches.glyph.load(new Uint8Array(this.glyphs.bytes), 0, this.glyphs.n, (i) => keys[i])
        this.loadClips()

        this.findSpecial()
        const bands = new Set()
        for (const b of Object.values(this.batches)) for (const k of b.ranges.keys()) bands.add(k)
        this.bands = [...bands].sort((x, y) => x - y)
        this.parting = this.doors?.places.length ? this.part() : null
        this.whole = true
        this.wash = this.washed()
        this.calm = 0
        const cut = this.cutting()
        if (cut === null) {
            this.doors?.prepare()
            this.begin(this.wash)
            this.paint()
            gl.disable(gl.BLEND)
        } else this.laid(cut)
        this.bytes = this.ints = this.floats = null
        return true
    }

    /** Draws the last frame once more, with the doors as they are now: nothing is read or uploaded for it. What lies over
     *  the last door is painted once, into a picture laid over the doors of every such frame. False where it takes a whole frame. */
    repeat() {
        if (!this.whole || !this.doors || !this.parting || this.gl.isContextLost()) return false
        const { kept } = this
        // One that leaves something of the interface out is made anew once the interface rests.
        if (!kept || kept.cut === null || kept.cut !== DOOR && this.calm++ > 8) { this.keep(DOOR); this.calm = 0 }
        this.laid(this.kept.cut)
        return true
    }

    /** Paints what lies from `cut` on into the kept picture. */
    keep(cut) {
        const gl = this.gl, w = this.canvas.width, h = this.canvas.height
        if (!this.kept) {
            this.kept = { frame: gl.createFramebuffer(), lay: this.laying }
            gl.useProgram(this.laying)
            gl.uniform1i(gl.getUniformLocation(this.laying, 'picture'), 7)
        }
        const { kept } = this
        gl.activeTexture(gl.TEXTURE7)
        if (kept.w !== w || kept.h !== h) {
            if (kept.picture) gl.deleteTexture(kept.picture)
            Object.assign(kept, { w, h, picture: gl.createTexture() })
            gl.bindTexture(gl.TEXTURE_2D, kept.picture)
            gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, w, h)
            gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST)
            gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST)
            gl.bindFramebuffer(gl.FRAMEBUFFER, kept.frame)
            gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, kept.picture, 0)
        }
        gl.bindTexture(gl.TEXTURE_2D, null)
        gl.bindFramebuffer(gl.FRAMEBUFFER, kept.frame)
        this.begin()
        this.paint('over', cut)
        gl.disable(gl.BLEND)
        gl.bindFramebuffer(gl.FRAMEBUFFER, null)
        kept.cut = cut
        kept.waits = 0
    }

    /** Draws what lies under `cut`, and the kept picture over it. */
    laid(cut) {
        const gl = this.gl
        this.doors.prepare()
        this.begin(this.wash)
        this.paint('under', cut)
        gl.useProgram(this.kept.lay)
        gl.activeTexture(gl.TEXTURE7)
        gl.bindTexture(gl.TEXTURE_2D, this.kept.picture)
        gl.bindVertexArray(this.empty)
        gl.drawArrays(gl.TRIANGLES, 0, 3)
        // Not left bound where the next one is painted into it.
        gl.bindTexture(gl.TEXTURE_2D, null)
        gl.disable(gl.BLEND)
    }

    /** Where this frame is cut: what lies from there on is as it was in the last frame, and is in the kept picture. Null
     *  where nothing worth it is, and the frame is painted whole. A map under a finger moves the pins on it, not the bars. */
    cutting() {
        const { kept } = this, still = this.parting ? stillFrom(this) : null
        this.before = this.parting ? noted(this) : null
        // The kept picture holds what lies from its own cut on, so that must be still.
        const holds = kept && kept.cut !== null && kept.w === this.canvas.width && kept.h === this.canvas.height && still && (still.cut === DOOR || kept.cut !== DOOR && kept.cut >= still.cut)
        if (kept && !holds) kept.cut = null
        if (!still || !still.worth) return holds ? kept.cut : null
        kept && (kept.waits = holds && kept.cut !== still.cut ? kept.waits + 1 : 0)
        // More has come to rest than the picture holds: it is made anew when that has lasted.
        if (!holds || kept.waits > 8) this.keep(still.cut)
        return this.kept.cut
    }

    /** What lays the kept picture. */
    layer() {
        const gl = this.gl, p = gl.createProgram()
        LAY.forEach((source, i) => { const s = gl.createShader(i ? gl.FRAGMENT_SHADER : gl.VERTEX_SHADER); gl.shaderSource(s, source); gl.compileShader(s); gl.attachShader(p, s) })
        gl.linkProgram(p)
        return p
    }

    /** Where the last frame's last door stands: its band and its place among the pictures. Null without one, or where a
     *  hole or a softening box lies over it, which change what is under them. */
    part() {
        const { image, quad } = this.batches
        if (!image.count) return null
        const slots = new DataView(image.data.buffer, image.data.byteOffset)
        for (const [key, [start, n]] of [...image.ranges].sort((a, b) => b[0] - a[0])) for (let i = start + n - 1; i >= start; i--) {
            if (!(slots.getUint32(i * 64 + 60, true) & 64)) continue
            for (const [k, [first, count]] of quad.ranges) if (k > key) for (const at of [...this.holes, ...this.softs.keys()]) if (at >= first && at < first + count) return null
            return { key, at: i }
        }
        return null
    }

    /** The colour the frame begins with, where its first quad is one colour over the whole screen: cleared to it costs
     *  nothing, and painting it shades the screen once more. Null where it begins otherwise. */
    washed() {
        const { quad } = this.batches, first = quad.ranges.get(this.bands[0])
        if (!first || first[0]) return null
        const data = quad.data, floats = new Float32Array(data.buffer, data.byteOffset, 20), ints = new Uint32Array(data.buffer, data.byteOffset, 20), halves = new Uint16Array(data.buffer, data.byteOffset, 40)
        const covers = (at) => floats[at] <= 0 && floats[at + 1] <= 0 && floats[at] + floats[at + 2] >= this.width && floats[at + 1] + floats[at + 3] >= this.height
        if (ints[8] & 255 || ints[9] & 32 || !covers(0) || (floats[6] || floats[7]) && !covers(4) || half(halves[31]) < 0.9999) return null
        if ([20, 21, 22, 23].some((i) => half(halves[i]) > 0.01) || half(halves[24]) > 0.01 && half(halves[35]) > 0.001) return null
        return [half(halves[28]), half(halves[29]), half(halves[30])]
    }

    begin(wash) {
        const gl = this.gl
        gl.viewport(0, 0, this.canvas.width, this.canvas.height)
        gl.disable(gl.SCISSOR_TEST)
        if (wash) gl.clearColor(...wash, 1)
        else gl.clearColor(0, 0, 0, 0)
        gl.clear(gl.COLOR_BUFFER_BIT)
        gl.enable(gl.BLEND)
        gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
        gl.activeTexture(gl.TEXTURE0)
        gl.bindTexture(gl.TEXTURE_2D, this.clips)
    }

    /** Draws the bands of the frame: all of it, or of its `part` what lies 'under' the band `cut` or from it on, 'over'. At
     *  `DOOR` the cut is right behind the last door. */
    paint(part, cut) {
        const gl = this.gl, w = this.canvas.width, h = this.canvas.height, { hides, parting } = this, door = part && cut === DOOR
        for (const k of this.bands) {
            if (part === 'under' && (door ? k > parting.key : k >= cut) || part === 'over' && k < (door ? parting.key : cut)) continue
            const under = hides && k < hides.key
            if (under && hides.y <= 0) continue
            const rows = under ? Math.min(Math.ceil((hides.y + 1) * h / this.height), h) : h
            const within = [0, h - rows, w, rows]
            if (under) { gl.enable(gl.SCISSOR_TEST); gl.scissor(...within) }
            this.band(k, within, under, door && k === parting.key ? part : null)
            if (under) gl.disable(gl.SCISSOR_TEST)
        }
    }

    loadClips() {
        const gl = this.gl, n = this.clipCount, rows = Math.max(1, Math.ceil(n / 256))
        gl.activeTexture(gl.TEXTURE0)
        gl.pixelStorei(gl.UNPACK_ALIGNMENT, 4)
        if (rows > this.clipRows) {
            this.clipRows = Math.max(4, rows * 2)
            gl.deleteTexture(this.clips)
            this.clips = gl.createTexture()
            gl.bindTexture(gl.TEXTURE_2D, this.clips)
            gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA32F, 512, this.clipRows)
            gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST)
            gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST)
        } else gl.bindTexture(gl.TEXTURE_2D, this.clips)
        for (let y = 0; y < rows && n; y++) {
            const some = Math.min(256, n - y * 256)
            gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, y, some * 2, 1, gl.RGBA, gl.FLOAT, this.clipData, y * 2048)
        }
    }

    /** Finds the quads that are not simply painted: holes for views of the page. And `hides`: an opaque page or sheet over
     *  the screen's whole width. From `y` down nothing with a lower key shows. */
    findSpecial() {
        const { quad } = this.batches
        this.holes = new Set()
        this.softs = new Map()
        this.hides = null
        if (!quad.count) return
        // What was uploaded, in drawing order.
        const data = quad.data
        const ints = new Uint32Array(data.buffer, data.byteOffset, data.length >> 2), floats = new Float32Array(data.buffer, data.byteOffset, data.length >> 2), halves = new Uint16Array(data.buffer, data.byteOffset, data.length >> 1)
        const four = (i) => [half(halves[i]), half(halves[i + 1]), half(halves[i + 2]), half(halves[i + 3])]
        for (const [key, [start, n]] of quad.ranges) {
            for (let i = start; i < start + n; i++) {
                const at = i * 20, all = ints[at + 8], kind = all & 255, flags = ints[at + 9]
                if (kind === 1) { this.holes.add(i); continue }
                // Its rect, and how wide it blurs: the second of its shadow's numbers. The fourth is its opacity.
                if (kind === SOFTEN) { if (half(halves[i * 40 + 39]) > 0.004) this.softs.set(i, [[floats[at], floats[at + 1], floats[at + 2], floats[at + 3]], half(halves[i * 40 + 37])]); continue }
                if (kind === 0 && key && !(flags & 32) && floats[at] <= 0 && floats[at] + floats[at + 2] >= this.width && half(halves[i * 40 + 31]) >= 0.9999 && !(half(halves[i * 40 + 24]) > 0.01 && half(halves[i * 40 + 35]) > 0.001)) {
                    const [tl, tr, br, bl] = four(i * 40 + 20), y = Math.max(floats[at + 1] + Math.max(tl, tr), 0), foot = floats[at + 1] + floats[at + 3] - Math.max(br, bl)
                    const [cx, cy, cw, ch] = floats.subarray(at + 4, at + 8), whole = (!cw && !ch) || (cx <= 0 && cx + cw >= this.width && cy <= y && cy + ch >= this.height)
                    if (whole && foot >= this.height && y < this.height * 0.9 && (!this.hides || y < this.hides.y || (y === this.hides.y && key > this.hides.key))) this.hides = { key, y }
                }
            }
        }
    }

    /** The band with the last door is drawn in two parts, where `part` says which. */
    band(key, within, under, part) {
        const gl = this.gl, { quad, triangle, stroke, image, glyph } = this.batches, over = part === 'over'
        let r = over ? null : quad.ranges.get(key)
        if (r) {
            this.use('quad')
            let from = this.wash && !r[0] ? 1 : r[0]
            const end = r[0] + r[1]
            if (this.holes.size || this.softs.size) for (let i = from; i < end; i++) {
                const soft = this.softs.get(i)
                if (!soft && !this.holes.has(i)) continue
                quad.draw(from, i - from)
                from = i
                if (soft) {
                    // What is under it has been drawn: blurred, and laid back over itself. One that is not blurred stays
                    // with the quads after it, and is drawn as a gradient.
                    this.softener ??= new Softener(gl)
                    const laid = this.softener.lay(...soft, this.scale, this.canvas.width, this.canvas.height, () => quad.draw(i, 1))
                    this.use('quad')
                    if (!laid) continue
                } else {
                    gl.blendFuncSeparate(gl.ONE, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE_MINUS_SRC_ALPHA)
                    quad.draw(i, 1)
                    gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
                }
                from = i + 1
            }
            quad.draw(from, end - from)
        }
        r = over ? null : triangle.ranges.get(key)
        if (r) { this.use('triangle'); triangle.draw(...r) }
        r = image.ranges.get(key)
        if (r) {
            this.use('image')
            gl.activeTexture(gl.TEXTURE1)
            const slots = new DataView(image.data.buffer, image.data.byteOffset)
            const door = (i) => slots.getUint32(i * 64 + 60, true) & 192
            for (let i = over ? this.parting.at + 1 : r[0], end = part && !over ? this.parting.at + 1 : r[0] + r[1]; i < end;) {
                const marks = door(i)
                if (marks) {
                    // A door's marker stands among the pictures, and what follows it only has its textures loaded.
                    if (marks & 64 && this.doors) {
                        this.doors.draw(slots.getFloat32(i * 64 + 32, true), within)
                        if (under) { gl.enable(gl.SCISSOR_TEST); gl.scissor(...within) }
                        this.use('image')
                        gl.activeTexture(gl.TEXTURE1)
                    }
                    i++
                    continue
                }
                const slot = slots.getUint32(i * 64 + 56, true)
                let n = 1
                while (i + n < end && !door(i + n) && slots.getUint32((i + n) * 64 + 56, true) === slot) n++
                const t = this.pictures.get(slot)
                if (t) { gl.bindTexture(gl.TEXTURE_2D, t); image.draw(i, n) }
                i += n
            }
        }
        if (part && !over) return
        r = stroke.ranges.get(key)
        if (r) { this.use('stroke'); stroke.draw(...r) }
        r = glyph.ranges.get(key)
        if (r) {
            this.use('glyph')
            gl.activeTexture(gl.TEXTURE1)
            gl.bindTexture(gl.TEXTURE_2D, this.bitmaps.masks.texture)
            gl.activeTexture(gl.TEXTURE2)
            gl.bindTexture(gl.TEXTURE_2D, this.bitmaps.colors.texture)
            glyph.draw(...r)
        }
    }

    // MARK: Text and icons

    push(key, x, y, w, h, bitmap, rgba, look, clip, feather) {
        const g = this.glyphs
        if ((g.n + 1) * 64 > g.bytes.byteLength) {
            const more = new ArrayBuffer(g.bytes.byteLength * 2)
            new Uint8Array(more).set(new Uint8Array(g.bytes))
            Object.assign(g, { bytes: more, f: new Float32Array(more), u: new Uint32Array(more) })
        }
        const at = g.n * 16, a = (rgba >>> 24) / 255
        g.f[at] = x; g.f[at + 1] = y; g.f[at + 2] = w; g.f[at + 3] = h
        g.f[at + 4] = bitmap.x; g.f[at + 5] = bitmap.y; g.f[at + 6] = bitmap.w; g.f[at + 7] = bitmap.h
        g.f[at + 8] = (rgba & 255) / 255 * a; g.f[at + 9] = (rgba >> 8 & 255) / 255 * a; g.f[at + 10] = (rgba >> 16 & 255) / 255 * a; g.f[at + 11] = a
        g.u[at + 12] = clip; g.u[at + 13] = bitmap.color ? 2 : look; g.u[at + 14] = feather
        g.keys.push(key)
        g.n++
    }

    /** The clip a run or icon at `ptr` names or carries: [slot or NONE, x, y, w, h], or null when nothing of it shows. */
    clipOf(ptr, indexed, a) {
        const at = ptr + 16 >> 2
        if (indexed) {
            const slot = this.ints[at]
            if (slot === NONE) return [NONE, 0, 0, 0, 0]
            if (slot >= a.clipCount) return null
            const c = this.clipData.subarray(slot * 8, slot * 8 + 4)
            // A turned clip (a first radius below zero) is named even when it cuts nothing: it says how things turn.
            return this.clipData[slot * 8 + 4] < 0 || c[0] || c[1] || c[2] || c[3] ? [slot, ...c] : [NONE, 0, 0, 0, 0]
        }
        return [NONE, ...this.floats.subarray(at, at + 4)]
    }
    /** What of a turned thing's own coordinates reaches the screen, from top to bottom: the screen turned back, and the
     *  thing's own clip. */
    turnedShows(slot, has, ry, rh) {
        const d = this.clipData, t = (slot + 1) * 8, c = d[t], s = d[t + 1], tx = d[t + 2], ty = d[t + 3]
        const a = -c * ty, b = c * (this.height - ty), e = -s * tx, f = s * (this.width - tx)
        const from = Math.min(a, b) - Math.max(e, f), to = Math.max(a, b) - Math.min(e, f)
        return has ? [Math.max(from, ry), Math.min(to, ry + rh)] : [from, to]
    }
    addClip(x, y, w, h, like) {
        const at = this.clipCount * 8, d = this.clipData
        d[at] = x; d[at + 1] = y; d[at + 2] = w; d[at + 3] = h
        d.fill(0, at + 4, at + 8)
        if (like !== NONE) {
            // A corner stays round where it is still the same corner.
            const o = like * 8, l = x <= d[o] + 0.01, t = y <= d[o + 1] + 0.01, r = x + w >= d[o] + d[o + 2] - 0.01, b = y + h >= d[o + 1] + d[o + 3] - 0.01
            if (l && t) d[at + 4] = d[o + 4]
            if (r && t) d[at + 5] = d[o + 5]
            if (r && b) d[at + 6] = d[o + 6]
            if (l && b) d[at + 7] = d[o + 7]
        }
        return this.clipCount++
    }

    icon(ptr, a) {
        const { bytes, ints, floats, scale } = this, kinds = bytes[ptr + 42], weight = bytes[ptr + 43], kind = kinds & 3
        const rgba = ints[ptr + 44 >> 2], packed = ints[ptr + 36 >> 2], len = packed & 0x7FFF, zoom = packed >>> 16 ? (packed >>> 16) / 2048 : 1
        const [x, y, w, h] = floats.subarray(ptr >> 2, (ptr >> 2) + 4)
        if (kind & 1 || !len || !(rgba >>> 24) || !(w > 0.5) || !(h > 0.5)) return
        const clip = this.clipOf(ptr, kinds & 0x40, a)
        if (!clip) return
        let slot = clip[0]
        if (slot === NONE && (clip[1] || clip[2] || clip[3] || clip[4])) { if (!(clip[3] > 0 && clip[4] > 0)) return; slot = this.addClip(clip[1], clip[2], clip[3], clip[4], NONE) }
        const from = a.text + ints[ptr + 32 >> 2], words = this.decoder.decode(bytes.subarray(from, from + len))
        const pw = Math.max(1, Math.min(1024, Math.round(w * scale / zoom))), ph = Math.max(1, Math.min(1024, Math.round(h * scale / zoom)))
        const key = (kinds & 0x80 ? LAYER : 0) | weight & 0xF0 | kinds >> 2 & 15
        if (kind === 2) {
            const side = Math.max(pw, ph), b = this.bitmaps.emoji(words, side)
            if (b) this.push(key, x * scale + (w - Math.max(w, h)) * scale / 2, y * scale + (h - Math.max(w, h)) * scale / 2, Math.max(w, h) * scale, Math.max(w, h) * scale, b, rgba, 2, slot, 0)
            return
        }
        const b = this.bitmaps.symbol(words, weight & 7 | (packed & 0x8000 ? 8 : 0), this.half16(ptr + 40) / 16, pw, ph, scale)
        if (!b) return
        if (zoom === 1) this.push(key, Math.round(x * scale), Math.round(y * scale), pw, ph, b, rgba, 1, slot, 0)
        else this.push(key, x * scale, y * scale, w * scale, h * scale, b, rgba, 1, slot, 0)
    }
    half16(ptr) { return this.bytes[ptr] | this.bytes[ptr + 1] << 8 }

    run(ptr, a) {
        const { bytes, ints, floats, scale, fonts } = this, size = this.half16(ptr + 40) / 16, long = ints[ptr + 36 >> 2], len = long & 0xFFFFFF, rgba = ints[ptr + 44 >> 2]
        const at = ptr >> 2, x = floats[at], y = floats[at + 1], w = floats[at + 2], h = floats[at + 3]
        if (!size || !len || !(rgba >>> 24) || !(w > 1) || !(h > 1)) return
        // The face, and above it the letter spacing that came with the length.
        const face = bytes[ptr + 42] | long >>> 24 << 8, flags = bytes[ptr + 43], align = flags & 3, indexed = flags & 0x40
        const key = (flags & 0x80 ? LAYER : 0) | (indexed && flags & 8 ? ints[at + 5] & 255 : 0)
        const clip = this.clipOf(ptr, indexed, a)
        if (!clip) return
        const [ref, rx, ry, rw, rh] = clip, has = rx !== 0 || ry !== 0 || rw !== 0 || rh !== 0
        const sx = floats[at + 12] || 0, sy = floats[at + 13] || 0, l = floats[at + 14] || 0, zoom = l > 2 ? l - 2 : 1, loose = zoom !== 1 ? 0 : Math.min(Math.max(l, 0), 1), flat = l < 0 ? Math.min(-l, 1) : 1
        const left = x * zoom + sx, top = y * zoom + sy
        // Text that scrolls sideways in its own box.
        const slides = sx < 0 && has && rw > 0 && rh > 0 && rx >= x - 0.5 && zoom === 1 && rx + rw <= x + w + 0.5
        const reach = slides ? w - sx : w * zoom
        let x0 = left, y0 = top, x1 = left + reach, y1 = top + h * zoom
        if (has) { x0 = Math.max(x0, rx); y0 = Math.max(y0, ry); x1 = Math.min(x1, rx + rw); y1 = Math.min(y1, ry + rh) }
        if (!(x1 - x0 > 0.5) || !(y1 - y0 > 0.5)) return
        let feather = 0
        const fade = ints[at + 15] & 0xFFFF, set = ints[at + 15] >>> 16, settled = set >> 15 === 1, limited = (set & 0x4000) !== 0, leading = (set & 0x3FFF) / 64
        if (fade > 0 && has && rw > 0 && rh > 0) { feather = fade; y0 = ry; y1 = ry + rh }
        const from = a.text + ints[at + 8]
        if (from + len > a.text + a.textSize) return
        const words = this.decoder.decode(bytes.subarray(from, from + len))
        const [up, down, lead, cap] = fonts.of(face), trim = flags & 4

        // Every line of a run has the same clip, made when one needs it. A turned run keeps the one it names.
        let made = -1, drawn = size
        const turned = ref !== NONE && this.clipData[ref * 8 + 4] < 0
        const emit = (line, gx, gy) => {
            gx *= scale
            gy *= scale
            const b = this.bitmaps.line(face, drawn, line, scale, (rgba & 255) << 16 | rgba & 0xFF00 | rgba >> 16 & 255)
            if (!b) return
            const px = Math.round(gx), py = Math.round(gy)
            const bx = zoom !== 1 ? px * zoom + sx * scale : px + (sx || sy || loose ? sx * scale + loose * (gx - px) : 0)
            const by = zoom !== 1 ? py * zoom + sy * scale : py + (sx || sy || loose ? sy * scale + loose * (gy - py) : 0)
            const mid = (top + h / 2) * scale, qx = bx - b.left * zoom, qw = b.w * zoom, qh = b.h * zoom * flat
            const qy = flat !== 1 ? mid + (by - b.up - mid) * flat : by - b.up * zoom
            const within = (l, t, r, b) => qx >= l * scale && qy >= t * scale && qx + qw <= r * scale && qy + qh <= b * scale
            let slot = turned ? ref : 0xFFFF
            if (!turned && (feather || !within(x0, y0, x1, y1))) {
                if (!feather && ref !== NONE && within(left, top, left + reach, top + h * zoom)) slot = ref
                else slot = made = made < 0 ? this.addClip(x0, y0, x1 - x0, y1 - y0, ref) : made
            }
            this.push(key, qx, qy, qw, qh, b, rgba, 0, slot, feather)
        }
        // A bitmap wider than the atlas comes in parts.
        const lay = (line, gx, gy, wide) => {
            if (wide * scale < this.bitmaps.most - 64) return emit(line, gx, gy)
            const all = Array.from(line), n = Math.ceil(all.length / Math.ceil(wide * scale / (this.bitmaps.most / 2)))
            for (let i = 0, off = 0; i < all.length; i += n) { const part = all.slice(i, i + n).join(''); emit(part, gx + off, gy); off += fonts.width(face, size, part) }
        }
        const placed = (tw) => align === 1 && tw < w ? x + (w - tw) / 2 : align === 2 && tw < w ? x + w - tw : x

        if (!trim && h > size * 2.2) {
            const known = `${face}|${size}|${w}|${settled}|${words}`
            let lines = this.wrapped.get(known)
            if (!lines) { if (this.wrapped.size > 1000) this.wrapped.clear(); this.wrapped.set(known, lines = fonts.wrap(face, size, words, w, settled)) }
            const tall = (up + down + lead) * size, pitch = tall + leading
            const fits = Math.max(0, Math.min(lines.length, Math.floor((h - tall * 0.5) / pitch) + 1))
            // A long text makes a bitmap of only the lines on screen: all of them would not fit in the atlas.
            const shows = turned ? this.turnedShows(ref, has, ry, rh) : [Math.max(y0, 0), Math.min(y1, this.height)]
            const [first, end] = seenLines(fits, y, pitch, shows, zoom, sy, flat, top + h / 2)
            for (let i = first; i < end; i++) {
                let shown = lines[i].trimEnd()
                if (limited && i === fits - 1 && fits < lines.length) shown = fonts.more(face, size, shown, w)
                if (shown) { const tw = fonts.width(face, size, shown); lay(shown, placed(tw), y + i * pitch + up * size, tw) }
            }
            return
        }
        let line = words, tw = fonts.width(face, size, words)
        if (this.fits && !slides && tw > w && tw < w * 1.3) { drawn = size * w / tw; tw = w }
        const end = limited ? words.indexOf('\n') : -1
        if (!slides && (end >= 0 || (tw > w + 1 && w > 20))) { line = limited ? fonts.more(face, size, end < 0 ? words : words.slice(0, end), w) : fonts.cut(face, size, words, w); tw = fonts.width(face, size, line) }
        let gx = placed(tw)
        if (align === 1 && tw < w && trim && line === words && len <= 16) {
            const t = fonts.use(face, size).measureText(words), ink = t.actualBoundingBoxRight + t.actualBoundingBoxLeft
            if (ink > 0 && ink < w) gx = x + (w - ink) / 2 + t.actualBoundingBoxLeft
        }
        lay(line, gx, trim && cap ? y + (h + cap * size) / 2 : y + (h + (up - down) * size) / 2, tw)
    }

}
