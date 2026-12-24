// Draws Blood's frames with WebGL2: what pkg/ui/mac/metal_mac.m does on Apple devices.
import { Bitmaps } from './text.js'
import * as shaders from './shaders.js'

const { PIECES } = shaders
const LAYER = 256  // A key is a layer (0 or 256) and a band in it.
const NONE = 0xFFFFFFFF
const lost = () => {}

/** A 16-bit float's value. */
function half(h) {
    const e = h >> 10 & 31, m = h & 1023, s = h & 0x8000 ? -1 : 1
    return e === 0 ? s * m * 2 ** -24 : e === 31 ? (m ? NaN : s * Infinity) : s * (1 + m / 1024) * 2 ** (e - 15)
}

const f = 'FLOAT', h = 'HALF_FLOAT', u = 'UNSIGNED_INT'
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
    /** `again` asks for another frame, `glass(slot, dark)` tells what is behind a piece of glass. */
    constructor(canvas, fonts, symbols, { again = lost, glass = lost } = {}) {
        this.canvas = canvas
        this.fonts = fonts
        this.symbols = symbols
        this.again = again
        this.tell = glass
        this.pictures = new Map()
        this.night = false
        // Whether a line a little too wide for its place is drawn smaller, not cut short. A test's layout is not this browser's to the point.
        this.fits = false
        this.decoder = new TextDecoder()
        this.wrapped = new Map()
        this.glasses = new Uint8Array(64)
        const gl = this.gl = canvas.getContext('webgl2', { alpha: true, premultipliedAlpha: true, antialias: false, depth: false, stencil: false })
        if (!gl) throw Error('This browser has no WebGL 2.')
        this.setup()
    }

    setup() {
        const gl = this.gl
        this.floats = !!(gl.getExtension('EXT_color_buffer_float') || gl.getExtension('EXT_color_buffer_half_float'))
        // Started together, so that a browser that can compiles them side by side.
        const parts = Object.entries({ ...shaders }).filter(([, s]) => s.vertex)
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
        this.programs = {}
        for (const [name, p, stages] of started) {
            if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw Error(`${name}: ${stages.map((x) => gl.getShaderInfoLog(x)).join('\n')}${gl.getProgramInfoLog(p)}`)
            const at = {}
            for (let i = 0; i < gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS); i++) { const { name } = gl.getActiveUniform(p, i); at[name.replace('[0]', '')] = gl.getUniformLocation(p, name) }
            this.programs[name] = { p, at }
        }
        const units = { clips: 0, picture: 1, masks: 1, colors: 2, from: 1, sharp: 1, soft0: 2, soft1: 3, light: 4, wide: 5 }
        for (const { p, at } of Object.values(this.programs)) { gl.useProgram(p); for (const name in units) if (at[name]) gl.uniform1i(at[name], units[name]) }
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
        this.targets = null
        this.behind = null
        this.answer = null
    }

    resize(width, height, scale) {
        this.width = width
        this.height = height
        this.scale = scale
        const w = Math.max(1, Math.round(width * scale)), h = Math.max(1, Math.round(height * scale))
        if (this.canvas.width !== w || this.canvas.height !== h) { this.canvas.width = w; this.canvas.height = h }
    }

    target(w, h, kind) {
        const gl = this.gl, texture = gl.createTexture(), frame = gl.createFramebuffer()
        gl.activeTexture(gl.TEXTURE6)
        gl.bindTexture(gl.TEXTURE_2D, texture)
        gl.texStorage2D(gl.TEXTURE_2D, 1, kind === 'wide' && this.floats ? gl.RGBA16F : gl.RGBA8, w, h)
        for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v)
        gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0)
        return { texture, frame, w, h }
    }
    drop(targets) { for (const t of Object.values(targets ?? {})) { this.gl.deleteTexture(t.texture); this.gl.deleteFramebuffer(t.frame) } }

    /** Puts a decoded picture in a slot, or empties it. */
    picture(slot, bitmap) {
        const gl = this.gl, old = this.pictures.get(slot)
        if (old) { gl.deleteTexture(old); this.pictures.delete(slot) }
        if (!bitmap) return
        const t = gl.createTexture()
        gl.activeTexture(gl.TEXTURE6)
        gl.bindTexture(gl.TEXTURE_2D, t)
        gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false)
        gl.pixelStorei(gl.UNPACK_ALIGNMENT, 4)
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, bitmap)
        for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v)
        this.pictures.set(slot, t)
    }

    /** The next frame of a moving picture, in the texture of the one before. */
    frame(slot, source, w, h) {
        const gl = this.gl, t = this.pictures.get(slot)
        if (!t || t.w !== w || t.h !== h) { this.picture(slot, source); const made = this.pictures.get(slot); if (made) Object.assign(made, { w, h }); return }
        gl.activeTexture(gl.TEXTURE6)
        gl.bindTexture(gl.TEXTURE_2D, t)
        gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false)
        gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, gl.RGBA, gl.UNSIGNED_BYTE, source)
    }

    use(name) {
        const { p, at } = this.programs[name], gl = this.gl
        gl.useProgram(p)
        if (at.view) gl.uniform2f(at.view, this.width, this.height)
        if (at.scale) gl.uniform1f(at.scale, this.scale)
        if (at.flip) gl.uniform1f(at.flip, this.flip)
        return at
    }

    /** Draws a frame. `memory` is Blood's, the rest are pointers into it and how many of each there are. */
    present(memory, a) {
        const gl = this.gl
        if (gl.isContextLost() || !this.width) return false
        const w = this.canvas.width, h = this.canvas.height
        if (this.targets && (this.targets.scene.w !== w || this.targets.scene.h !== h)) {
            this.drop(this.targets)
            this.drop(this.behind)
            this.behind = this.targets = null
        }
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

        // Frame clips first: strokes and triangles name them by number. Text adds its own.
        this.clipCount = a.clipCount
        while (this.clipData.length < (a.clipCount + a.runCount + a.iconCount) * 8) this.clipData = new Float32Array(this.clipData.length * 2)
        this.clipData.set(floats.subarray(a.clips >> 2, (a.clips >> 2) + a.clipCount * 8))
        for (let round = 0; round < 2; round++) {
            this.glyphs.n = 0
            this.glyphs.keys = []
            this.clipCount = a.clipCount
            for (let i = 0; i < a.iconCount; i++) this.icon(a.icons + i * 48, a)
            for (let i = 0; i < a.runCount; i++) this.run(a.runs + i * 64, a)
            if (!this.bitmaps.full) break
            this.bitmaps.clear()
        }
        const keys = this.glyphs.keys
        this.batches.glyph.load(new Uint8Array(this.glyphs.bytes), 0, this.glyphs.n, (i) => keys[i])
        this.loadClips()

        // Only glass looks at what is drawn: without it a frame goes straight to the screen, with no texture and no copy.
        this.findSpecial()
        const direct = !this.frosted.size
        if (!direct) this.targets ??= { scene: this.target(w, h, 'scene') }
        this.flip = direct ? h : 0
        gl.bindFramebuffer(gl.FRAMEBUFFER, direct ? null : this.targets.scene.frame)
        gl.viewport(0, 0, w, h)
        gl.disable(gl.SCISSOR_TEST)
        gl.clearColor(0, 0, 0, 0)
        gl.clear(gl.COLOR_BUFFER_BIT)
        gl.enable(gl.BLEND)
        gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
        gl.activeTexture(gl.TEXTURE0)
        gl.bindTexture(gl.TEXTURE_2D, this.clips)

        const bands = new Set()
        for (const b of Object.values(this.batches)) for (const k of b.ranges.keys()) bands.add(k)
        this.probes = []
        const { hides } = this, ordered = [...bands].sort((x, y) => x - y)
        if (hides) for (const [k, list] of this.frosted) if (k < hides.key) this.frosted.set(k, hides.y <= 0 ? [] : list.filter((g) => g.rect[1] - g.pad <= hides.y + 8))
        const looks = this.plan(ordered)
        for (const k of ordered) {
            const under = hides && k < hides.key
            // Glass looks 52 points around itself.
            if (under && hides.y <= 0) continue
            const glass = this.frosted.get(k)
            if (glass?.length) this.lay(glass, looks.get(k))
            if (under) { const rows = Math.min(Math.ceil((hides.y + 60) * h / this.height), h); gl.enable(gl.SCISSOR_TEST); gl.scissor(0, direct ? h - rows : 0, w, rows) }
            this.band(k)
            if (under) gl.disable(gl.SCISSOR_TEST)
        }
        gl.disable(gl.BLEND)
        if (!direct) {
            gl.bindFramebuffer(gl.FRAMEBUFFER, null)
            gl.viewport(0, 0, w, h)
            this.use('show')
            gl.activeTexture(gl.TEXTURE1)
            gl.bindTexture(gl.TEXTURE_2D, this.targets.scene.texture)
            gl.bindVertexArray(this.empty)
            gl.drawArrays(gl.TRIANGLES, 0, 3)
        }
        this.ask()
        this.bytes = this.ints = this.floats = null
        return true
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

    /** Finds the quads that are not simply painted: holes for views of the page, and glass, by key. And `hides`: an opaque page
     *  or sheet over the screen's whole width. From `y` down nothing with a lower key shows. */
    findSpecial() {
        const { quad } = this.batches
        this.frosted = new Map()
        this.holes = new Set()
        this.hides = null
        if (!quad.count) return
        // What was uploaded, in drawing order.
        const data = quad.data
        const ints = new Uint32Array(data.buffer, data.byteOffset, data.length >> 2), floats = new Float32Array(data.buffer, data.byteOffset, data.length >> 2), halves = new Uint16Array(data.buffer, data.byteOffset, data.length >> 1)
        const four = (i) => [half(halves[i]), half(halves[i + 1]), half(halves[i + 2]), half(halves[i + 3])]
        let found = 0
        for (const [key, [start, n]] of quad.ranges) {
            for (let i = start; i < start + n; i++) {
                const at = i * 20, all = ints[at + 8], kind = all & 255, flags = ints[at + 9]
                if (kind === 1) { this.holes.add(i); continue }
                if (kind === 0 && key && !(flags & 32) && floats[at] <= 0 && floats[at] + floats[at + 2] >= this.width && half(halves[i * 40 + 31]) >= 0.9999 && !(half(halves[i * 40 + 24]) > 0.01 && half(halves[i * 40 + 35]) > 0.001)) {
                    const [tl, tr, br, bl] = four(i * 40 + 20), y = Math.max(floats[at + 1] + Math.max(tl, tr), 0), foot = floats[at + 1] + floats[at + 3] - Math.max(br, bl)
                    const [cx, cy, cw, ch] = floats.subarray(at + 4, at + 8), whole = (!cw && !ch) || (cx <= 0 && cx + cw >= this.width && cy <= y && cy + ch >= this.height)
                    if (whole && foot >= this.height && y < this.height * 0.9 && (!this.hides || y < this.hides.y || (y === this.hides.y && key > this.hides.key))) this.hides = { key, y }
                }
                const alpha = half(halves[i * 40 + 27])
                if (!(flags & 16) || (kind === 0 && half(halves[i * 40 + 31]) >= 0.996) || !(alpha > 0.004) || !(floats[at + 2] >= 1) || !(floats[at + 3] >= 1) || found++ >= 32) continue
                const border = four(i * 40 + 24), shadow = four(i * 40 + 36)
                const g = {
                    rect: floats.slice(at, at + 4), radii: four(i * 40 + 20), border, fill: four(i * 40 + 28), second: four(i * 40 + 32), shadow, kind, flags, clip: floats.slice(at + 4, at + 8),
                    alpha: Math.min(alpha, 1), pad: kind === 6 ? shadow[0] * 2.8 + 2 : 0, slot: all >> 8 & 63, gap: all >> 14 & 63, group: all >>> 20,
                }
                const list = this.frosted.get(key)
                if (list) list.push(g); else this.frosted.set(key, [g])
            }
        }
    }

    band(key) {
        const gl = this.gl, { quad, triangle, stroke, image, glyph } = this.batches
        let r = quad.ranges.get(key)
        if (r) {
            this.use('quad')
            let from = r[0]
            const end = r[0] + r[1]
            if (this.holes.size) for (let i = from; i < end; i++) {
                if (!this.holes.has(i)) continue
                quad.draw(from, i - from)
                gl.blendFuncSeparate(gl.ONE, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE_MINUS_SRC_ALPHA)
                quad.draw(i, 1)
                gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
                from = i + 1
            }
            quad.draw(from, end - from)
        }
        r = triangle.ranges.get(key)
        if (r) { this.use('triangle'); triangle.draw(...r) }
        r = image.ranges.get(key)
        if (r) {
            this.use('image')
            gl.activeTexture(gl.TEXTURE1)
            const slots = new DataView(image.data.buffer, image.data.byteOffset)
            for (let i = r[0], end = r[0] + r[1]; i < end;) {
                const slot = slots.getUint32(i * 64 + 56, true)
                let n = 1
                while (i + n < end && slots.getUint32((i + n) * 64 + 56, true) === slot) n++
                const t = this.pictures.get(slot)
                if (t) { gl.bindTexture(gl.TEXTURE_2D, t); image.draw(i, n) }
                i += n
            }
        }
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
        const rgba = ints[ptr + 44 >> 2], packed = ints[ptr + 36 >> 2], len = packed & 0xFFFF, zoom = packed >>> 16 ? (packed >>> 16) / 2048 : 1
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
        const b = this.bitmaps.symbol(words, weight & 7, this.half16(ptr + 40) / 16, pw, ph, scale, this.again)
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
        const fade = ints[at + 15] & 0xFFFF, set = ints[at + 15] >>> 16, settled = set >> 15 === 1, leading = (set & 0x7FFF) / 64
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
            const tall = (up + down + lead) * size
            lines.forEach((line, i) => {
                const shown = line.trimEnd()
                if (shown && (i + 1) * tall + i * leading <= h + tall * 0.5) { const tw = fonts.width(face, size, shown); lay(shown, placed(tw), y + i * (tall + leading) + up * size, tw) }
            })
            return
        }
        let line = words, tw = fonts.width(face, size, words)
        if (this.fits && !slides && tw > w && tw < w * 1.3) { drawn = size * w / tw; tw = w }
        if (!slides && tw > w + 1 && w > 20) { line = fonts.cut(face, size, words, w); tw = fonts.width(face, size, line) }
        let gx = placed(tw)
        if (align === 1 && tw < w && trim && line === words && len <= 16) {
            const t = fonts.use(face, size).measureText(words), ink = t.actualBoundingBoxRight + t.actualBoundingBoxLeft
            if (ink > 0 && ink < w) gx = x + (w - ink) / 2 + t.actualBoundingBoxLeft
        }
        lay(line, gx, trim && cap ? y + (h + cap * size) / 2 : y + (h + (up - down) * size) / 2, tw)
    }

    // MARK: Glass

    /** What to blur before which key. Glass that sees nothing new since the last blur is part of that one: blurring anew
     *  is most of what glass costs. As `plan_frame` in metal_mac.m. */
    plan(ordered) {
        const looks = new Map()
        let from, seen
        for (const k of ordered) {
            const next = this.frosted.get(k)
            if (!next?.length) continue
            if (seen && !this.between(from, k, seen, next)) seen.push(...next)
            else looks.set(from = k, seen = [...next])
        }
        return looks
    }
    /** Whether anything drawn from the band `from` up to `to` changes what the glass `next` sees. What lies on the glass
     *  `seen` doesn't count: glass doesn't show the glass beside it. */
    between(from, to, seen, next) {
        const boxes = seen.map(({ rect: r }) => [r[0] - 2, r[1] - 2, r[0] + r[2] + 2, r[1] + r[3] + 2])
        if (next.some(({ rect: r }) => boxes.some((b) => b[0] < r[0] + r[2] && r[0] < b[2] && b[1] < r[1] + r[3] && r[1] < b[3]))) return true
        const near = next.map(({ rect: r }) => [r[0] - 52, r[1] - 52, r[0] + r[2] + 52, r[1] + r[3] + 52])
        const touches = (l, t, r, b) => r > l && b > t && near.some((n) => n[0] < r && l < n[2] && n[1] < b && t < n[3]) && !boxes.some((g) => l >= g[0] && t >= g[1] && r <= g[2] && b <= g[3])
        const any = (batch, look) => {
            if (!batch.count) return false
            const { data } = batch, f = new Float32Array(data.buffer, data.byteOffset, data.length >> 2), n = batch.stride >> 2
            for (const [k, [start, count]] of batch.ranges) if (k >= from && k < to) for (let i = start; i < start + count; i++) if (look(f, i * n)) return true
            return false
        }
        const { quad, triangle, stroke, image, glyph } = this.batches, px = 1 / this.scale, { min, max, abs } = Math
        const words = (batch) => new Uint32Array(batch.data.buffer, batch.data.byteOffset, batch.data.length >> 2)
        return any(quad, (f, at) => {
            const w = words(quad), all = w[at + 8], flags = w[at + 9]
            // Glass itself is among the pieces.
            if ((all & 255) === 6) return false
            const soft = (all & 255) === 0 && half(w[at + 19] >>> 16) > 0.001 ? half(w[at + 18] & 0xFFFF) * 1.2 + abs(half(w[at + 18] >>> 16)) : 0
            const c = flags & 32 ? this.clipData.subarray((flags >>> 16) * 8, (flags >>> 16) * 8 + 4) : f.subarray(at + 4, at + 8), cut = c[2] !== 0 || c[3] !== 0
            const l = f[at] - soft, t = f[at + 1] - soft, r = f[at] + f[at + 2] + soft, b = f[at + 1] + f[at + 3] + soft
            return cut ? touches(max(l, c[0]), max(t, c[1]), min(r, c[0] + c[2]), min(b, c[1] + c[3])) : touches(l, t, r, b)
        }) || any(glyph, (f, at) => touches(f[at] * px, f[at + 1] * px, (f[at] + abs(f[at + 2])) * px, (f[at + 1] + abs(f[at + 3])) * px))
            || any(image, (f, at) => touches(f[at], f[at + 1], f[at] + f[at + 2], f[at + 1] + f[at + 3]))
            || any(triangle, (f, at) => touches(min(f[at], f[at + 2], f[at + 4]), min(f[at + 1], f[at + 3], f[at + 5]), max(f[at], f[at + 2], f[at + 4]), max(f[at + 1], f[at + 3], f[at + 5])))
            || any(stroke, (f, at) => {
                const wide = f[at + 6] + 1, far = wide + f[at + 4]
                if (words(stroke)[at + 15] === 2) return touches(f[at] - far, f[at + 1] - far, f[at] + far, f[at + 1] + far)
                return touches(min(f[at], f[at + 2], f[at + 4]) - wide, min(f[at + 1], f[at + 3], f[at + 5]) - wide, max(f[at], f[at + 2], f[at + 4]) + wide, max(f[at + 1], f[at + 3], f[at + 5]) + wide)
            })
    }

    /** Parts of the screen around some glass, in points. Those that overlap become one. */
    areas(list) {
        const reach = 52, out = []
        for (const { rect: r } of list) {
            let a = [Math.max(r[0] - reach, 0), Math.max(r[1] - reach, 0), Math.min(r[0] + r[2] + reach, this.width), Math.min(r[1] + r[3] + reach, this.height)]
            if (!(a[2] > a[0]) || !(a[3] > a[1])) continue
            for (let k = 0; k < out.length;) {
                const b = out[k]
                if ((b[0] >= a[2] || a[0] >= b[2] || b[1] >= a[3] || a[1] >= b[3]) && !(k === 0 && out.length === 6)) { k++; continue }
                a = [Math.min(a[0], b[0]), Math.min(a[1], b[1]), Math.max(a[2], b[2]), Math.max(a[3], b[3])]
                out.splice(k, 1)
                k = 0
            }
            out.push(a)
        }
        return out
    }
    pixels(a, t) {
        const kx = t.w / this.width, ky = t.h / this.height
        const x = Math.min(Math.max(Math.floor(a[0] * kx), 0), t.w - 1), y = Math.min(Math.max(Math.floor(a[1] * ky), 0), t.h - 1)
        return [x, y, Math.max(Math.min(Math.ceil(a[2] * kx), t.w), x + 1) - x, Math.max(Math.min(Math.ceil(a[3] * ky), t.h), y + 1) - y]
    }

    /** Copies what is drawn around some glass and blurs it, a little and a lot. */
    look(list) {
        const gl = this.gl, { scene } = this.targets, w2 = Math.max(this.width >> 1, 1), h2 = Math.max(this.height >> 1, 1)
        this.behind ??= {
            sharp: this.target(scene.w, scene.h, 'scene'), soft0: this.target(Math.max(scene.w >> 1, 2), Math.max(scene.h >> 1, 2), 'wide'), soft1: this.target(Math.max(scene.w >> 2, 1), Math.max(scene.h >> 2, 1), 'wide'),
            light: this.target(w2, h2, 'wide'), wide: this.target(w2, h2, 'wide'), spare: this.target(w2, h2, 'wide'), dots: this.target(32, 1, 'plain'),
        }
        const b = this.behind, areas = this.areas(list), sx = 1 / b.wide.w, sy = 1 / b.wide.h
        if (!areas.length) return false
        gl.bindFramebuffer(gl.READ_FRAMEBUFFER, scene.frame)
        gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, b.sharp.frame)
        for (const a of areas) { const [x, y, w, h] = this.pixels(a, scene); gl.blitFramebuffer(x, y, x + w, y + h, x, y, x + w, y + h, gl.COLOR_BUFFER_BIT, gl.NEAREST) }
        gl.disable(gl.BLEND)
        gl.enable(gl.SCISSOR_TEST)
        gl.activeTexture(gl.TEXTURE1)
        gl.bindVertexArray(this.empty)
        const step = (at, from, to, x, y) => {
            gl.bindFramebuffer(gl.FRAMEBUFFER, to.frame)
            gl.viewport(0, 0, to.w, to.h)
            gl.bindTexture(gl.TEXTURE_2D, from.texture)
            gl.uniform2f(at.size, to.w, to.h)
            gl.uniform2f(at.apart, x, y)
            for (const a of areas) { gl.scissor(...this.pixels(a, to)); gl.drawArrays(gl.TRIANGLES, 0, 3) }
        }
        let at = this.use('shrink')
        step(at, b.sharp, b.soft0, 0, 0)
        step(at, b.soft0, b.soft1, 0, 0)
        step(at, b.soft1, b.wide, 0.25 * sx, 0.25 * sy)
        at = this.use('blur')
        step(at, b.wide, b.spare, 1.5 * sx, 0)
        step(at, b.spare, b.light, 0, 1.5 * sy)
        // Enough for the softest glass here.
        const most = Math.max(14.5, ...list.map((g) => g.kind === 6 ? g.border[2] : 0)), far = Math.min(Math.sqrt(most * most / 4 - 6.4) / 1.69, 8)
        this.widest = 2 * Math.sqrt(6.4 + far * far * 2.856)
        step(at, b.light, b.spare, far * sx, 0)
        step(at, b.spare, b.wide, 0, far * sy)
        gl.disable(gl.SCISSOR_TEST)
        if (!this.answer) {
            const told = list.filter((g) => g.slot && this.probes.length < 32)
            if (told.length) {
                at = this.use('probe')
                gl.bindFramebuffer(gl.FRAMEBUFFER, b.dots.frame)
                gl.bindTexture(gl.TEXTURE_2D, b.wide.texture)
                for (const g of told) {
                    if (this.probes.length === 32) break
                    gl.viewport(this.probes.length, 0, 1, 1)
                    gl.enable(gl.SCISSOR_TEST)
                    gl.scissor(this.probes.length, 0, 1, 1)
                    gl.uniform4f(at.area, g.rect[0] / this.width, g.rect[1] / this.height, g.rect[2] / this.width, g.rect[3] / this.height)
                    gl.drawArrays(gl.TRIANGLES, 0, 3)
                    this.probes.push([g.slot, g.rect[2] * g.rect[3]])
                }
                gl.disable(gl.SCISSOR_TEST)
            }
        }
        return true
    }

    /** Lays glass over what is drawn so far, after blurring what is behind `fresh`, or with the last blur. */
    lay(list, fresh) {
        const gl = this.gl, { scene } = this.targets
        if (fresh) this.blurred = this.look(fresh)
        const { blurred } = this
        gl.bindFramebuffer(gl.FRAMEBUFFER, scene.frame)
        gl.viewport(0, 0, scene.w, scene.h)
        gl.enable(gl.BLEND)
        if (!blurred) return
        const at = this.use('glass'), b = this.behind
        ;[b.sharp, b.soft0, b.soft1, b.light, b.wide].forEach((t, i) => { gl.activeTexture(gl.TEXTURE1 + i); gl.bindTexture(gl.TEXTURE_2D, t.texture) })
        gl.bindVertexArray(this.empty)
        gl.uniform1f(at.widest, this.widest)
        const groups = new Set()
        for (const g of list) {
            let pieces = [g], [x, y, w, h] = g.rect, pad = g.pad, alpha = g.alpha, gap = 0
            if (g.group) {
                // The first piece draws the whole group, over the box around it.
                if (groups.has(g.group)) continue
                groups.add(g.group)
                pieces = list.filter((o) => o.group === g.group).slice(0, PIECES)
                let r = x + w, d = y + h
                for (const o of pieces) {
                    x = Math.min(x, o.rect[0]); y = Math.min(y, o.rect[1])
                    r = Math.max(r, o.rect[0] + o.rect[2]); d = Math.max(d, o.rect[1] + o.rect[3])
                    pad = Math.max(pad, o.pad); alpha = Math.max(alpha, o.alpha); gap = Math.max(gap, o.gap)
                }
                w = r - x; h = d - y
                pad = Math.max(pad, gap)
            }
            const data = new Float32Array(pieces.length * 24)
            let squircles = 0
            pieces.forEach((o, i) => { [o.rect, o.radii, o.border, o.fill, o.second, o.shadow].forEach((v, k) => data.set(v, i * 24 + k * 4)); if (o.flags & 1) squircles |= 1 << i })
            gl.uniform4fv(at.pieces, data)
            gl.uniform1ui(at.squircles, squircles >>> 0)
            gl.uniform1i(at.count, pieces.length)
            gl.uniform1ui(at.kind, g.kind)
            gl.uniform1f(at.opacity, alpha)
            gl.uniform1f(at.melt, gap * 2)
            const clip = g.flags & 32 ? this.clipData.subarray((g.flags >>> 16) * 8, (g.flags >>> 16) * 8 + 8) : [...g.clip.map((v) => Math.min(v, 9e8)), 0, 0, 0, 0]
            gl.uniform4f(at.clip, clip[0], clip[1], clip[2], clip[3])
            gl.uniform4f(at.round, clip[4], clip[5], clip[6], clip[7])
            gl.uniform4f(at.box, x - 1 - pad, y - 1 - pad, w + 2 + 2 * pad, h + 2 + 2 * pad)
            gl.drawArrays(gl.TRIANGLES, 0, 6)
        }
    }

    /** Asks the GPU how bright it was behind the glass, without waiting for it. */
    ask() {
        const gl = this.gl, notes = this.probes
        if (!notes.length || this.answer) return
        this.dots ??= gl.createBuffer()
        gl.bindBuffer(gl.PIXEL_PACK_BUFFER, this.dots)
        gl.bufferData(gl.PIXEL_PACK_BUFFER, 128, gl.STREAM_READ)
        gl.bindFramebuffer(gl.FRAMEBUFFER, this.behind.dots.frame)
        gl.readPixels(0, 0, 32, 1, gl.RGBA, gl.UNSIGNED_BYTE, 0)
        gl.bindFramebuffer(gl.FRAMEBUFFER, null)
        gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null)
        const fence = this.answer = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0)
        gl.flush()
        const check = () => {
            if (this.answer !== fence || gl.isContextLost()) return
            const s = gl.clientWaitSync(fence, 0, 0)
            if (s === gl.TIMEOUT_EXPIRED) { setTimeout(check, 4); return }
            gl.deleteSync(fence)
            this.answer = null
            if (s === gl.WAIT_FAILED) return
            const got = new Uint8Array(128)
            gl.bindBuffer(gl.PIXEL_PACK_BUFFER, this.dots)
            gl.getBufferSubData(gl.PIXEL_PACK_BUFFER, 0, got)
            gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null)
            this.settle(notes, got)
        }
        setTimeout(check, 4)
    }
    /** Between light and dark is a gap, so glass doesn't flicker, and the system's own mode wins when in doubt. */
    settle(notes, got) {
        const sum = new Map()
        notes.forEach(([slot, area], i) => { const s = sum.get(slot) ?? [0, 0]; sum.set(slot, [s[0] + got[i * 4] / 255 * area, s[1] + area]) })
        const [to_dark, to_light] = this.night ? [0.60, 0.72] : [0.36, 0.48]
        for (const [slot, [light, area]] of sum) {
            const l = light / area, was = this.glasses[slot], dark = (was ? (was & 3) === 2 : this.night) ? l < to_light : l < to_dark
            // As in metal_mac.m: 1 for light or 2 for dark, and 4 times how bright it is.
            const bright = Math.min(Math.max(l, 0), 1) * 63, level = was && Math.abs(bright - (was >> 2)) < 0.8 ? was >> 2 : Math.round(bright)
            this.glasses[slot] = level << 2 | (dark ? 2 : 1)
        }
        this.tell()
    }
}
