// What `View.door` draws with: an app's or a package's own shaders, in the place of a picture among the others. Loaded
// only by a page that has a door. `ui.engine.Decl.door_calls` (pkg/ui/ext/door_engine.blood) says what comes; what a shader
// is given is in docs/design/door.md.

// The vertex formats a record or a shape may use: how many numbers, of what kind, and whether the shader reads them as
// whole numbers.
const formats = (gl) => {
    const all = {}
    const kinds = { float32: [gl.FLOAT, false, false], uint32: [gl.UNSIGNED_INT, true, false], sint32: [gl.INT, true, false], uint16: [gl.UNSIGNED_SHORT, true, false],
        sint16: [gl.SHORT, true, false], uint8: [gl.UNSIGNED_BYTE, true, false], sint8: [gl.BYTE, true, false], unorm8: [gl.UNSIGNED_BYTE, false, true],
        snorm8: [gl.BYTE, false, true], unorm16: [gl.UNSIGNED_SHORT, false, true], float16: [gl.HALF_FLOAT, false, false] }
    for (const [name, [type, whole, normalized]] of Object.entries(kinds)) for (let n = 1; n <= 4; n++) all[`${name}x${n}`] = { n, type, whole, normalized }
    return all
}

// The sections of what scripts/shaders.mjs wrote: the layout lines, then each stage after its `--- name` line.
function sections(code) {
    const found = { layout: '' }
    let now = 'layout'
    for (const line of code.split('\n')) {
        if (line.startsWith('--- ')) { now = line.slice(4); found[now] = '' } else found[now] += line + '\n'
    }
    return found
}

// What lays a layer into the frame. With `fine.z` the edges in it are smoothed on the way: the picture along an edge is
// mixed where neighbours differ, and nowhere else (FXAA, Timothy Lottes). Four samples a pixel cost a frame a third more.
const LAYING = `#version 300 es
precision highp float;
uniform highp sampler2D layer;
uniform vec3 fine;
uniform vec4 inner;
out vec4 color;
vec4 at(vec2 p) { return textureLod(layer, clamp(p, inner.xy, inner.zw) / vec2(textureSize(layer, 0)), 0.0); }
float much(vec4 c) { return dot(c, vec4(0.299, 0.587, 0.114, 0.4)); }
void main() {
    vec2 p = gl_FragCoord.xy * fine.xy;
    color = at(p);
    if (fine.z < 0.5) return;
    float m = much(color), a = much(at(p + vec2(-1.0, -1.0))), b = much(at(p + vec2(1.0, -1.0))), c = much(at(p + vec2(-1.0, 1.0))), d = much(at(p + vec2(1.0, 1.0)));
    float least = min(m, min(min(a, b), min(c, d))), most = max(m, max(max(a, b), max(c, d)));
    if (most - least < max(0.07, most * 0.16)) return;
    vec2 way = vec2((c + d) - (a + b), (a + c) - (b + d));
    way = clamp(way / (min(abs(way.x), abs(way.y)) + max((a + b + c + d) * 0.03125, 0.0078125)), -6.0, 6.0);
    vec4 near = 0.5 * (at(p - way * 0.16667) + at(p + way * 0.16667)), far = near * 0.5 + 0.25 * (at(p - way * 0.5) + at(p + way * 0.5));
    float x = much(far);
    color = x < least || x > most ? near : far;
}`

// What lays a layer of doors into the frame: one triangle over the screen, cut by the scissor to the door. `fine` is the
// layer's pixels to one of the screen, and `inner` the middles of the first and last of them that the door filled.
const laying = [
    '#version 300 es\nvoid main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); }',
    LAYING,
]
// In a frame's bytes, a count of instances or corners that the painter takes from a file's size.
const FROM_FILE = 0xFFFFFFFF
// What a name of 64 bits is called here, from its two halves. A number is exact to 53 bits, and a BigInt for each name of
// each draw of each frame is garbage, so the upper 11 bits are folded into the rest: names that differ only up there, as
// those of the same bytes kept as records and as indices do, stay two. Others come out as one by a chance of 1 in 2^53.
const named = (low, high) => low + ((high ^ (high >>> 21)) & 0x1FFFFF) * 4294967296
// Whether two boxes of pixels (x, y, w, h) have a pixel in common.
const meet = (a, b) => a[0] < b[0] + b[2] && b[0] < a[0] + a[2] && a[1] < b[1] + b[3] && b[1] < a[1] + a[3]
// Whether two stretches of bytes are the same.
const alike = (a, b) => {
    if (a?.length !== b.length) return false
    // Four bytes at a time: a crowd is some hundred kilobytes, and is asked for at every frame.
    const words = (a.byteOffset | b.byteOffset) & 3 ? 0 : a.length >>> 2
    const x = new Uint32Array(a.buffer, words && a.byteOffset, words), y = new Uint32Array(b.buffer, words && b.byteOffset, words)
    for (let i = 0; i < words; i++) if (x[i] !== y[i]) return false
    for (let i = words * 4; i < a.length; i++) if (a[i] !== b[i]) return false
    return true
}

// How many files are read at once: of some hundred, a server or a proxy before it turns the rest away.
const AT_ONCE = 24
const later = (ms) => new Promise((go) => setTimeout(go, ms))

export class Doors {
    constructor(renderer) {
        this.renderer = renderer
        this.reading = 0
        this.turns = []
        // How many files, and shaders a draw had to wait for, there have been, and how many of them wait no more.
        this.asked = this.here = 0
        this.lost()
    }

    /** Forgets everything: the context lost it, or there was none yet. */
    lost() {
        this.programs = new Map()
        this.kept = new Map()
        this.arrays = new Map()
        // How many buffers there have been: each has a number of its own.
        this.numbered = 0
        this.places = []
        this.made = null
        // For doors with depth or drawn coarser: the layers they are painted in, the depth buffer of those with one sample a pixel, the
        // buffers of those with four, what all of it was made for and what lays a layer.
        this.surfaces = []
        this.deep = null
        this.screen = ''
        this.wide = this.high = 0
        this.laid = null
        // The cast pictures of the doors that have one, in their order, and what the others are given: nothing is near in it.
        this.casts = []
        this.uncast = null
        // For the picture a layer holds to serve again: the last frame's words, whether bytes, pictures or shaders came
        // since, and whether a draw is still waiting for one of them.
        this.last = null
        this.fresh = true
        this.missed = false
    }

    make() {
        const gl = this.renderer.gl
        if (this.made) return this.made
        this.made = { uniforms: gl.createBuffer(), blocks: [], copy: gl.createFramebuffer(), formats: formats(gl), door: new Float32Array(28), laying: gl.createProgram() }
        // What lays a layer links along with the first door's shaders.
        for (const [i, kind] of [gl.VERTEX_SHADER, gl.FRAGMENT_SHADER].entries()) {
            const stage = gl.createShader(kind)
            gl.shaderSource(stage, laying[i])
            gl.compileShader(stage)
            gl.attachShader(this.made.laying, stage)
        }
        gl.linkProgram(this.made.laying)
        return this.made
    }

    call(op, id, bytes) {
        const gl = this.renderer.gl
        if (gl.isContextLost()) return
        this.make()
        // A name comes here as a signed number and in a frame's bytes as an unsigned one. The top bit says that it is
        // written each frame.
        const whole = BigInt.asUintN(64, id), anew = whole >> 63n > 0n
        id = named(Number(whole & 0xFFFFFFFFn), Number(whole >> 32n))
        if (op !== 2 && !(op === 1 && anew)) this.fresh = true
        if (op === 0) this.compile(id, new TextDecoder().decode(bytes))
        else if (op === 2) this.frame(bytes)
        else if (op === 4 || op === 5) this.read(id, new TextDecoder().decode(bytes), op === 5)
        else if (op === 1 && !bytes.length) {
            // Forgets indices and files too.
            this.forget(id)
        } else if (op === 1 || op === 3) {
            const kept = this.kept.get(id) ?? {}
            // Written each frame, and often as they were: then the chip has them.
            if (anew && op === 1) {
                if (alike(kept.bytes, bytes)) return
                kept.bytes = bytes.slice()
                this.fresh = true
            }
            this.put(kept, bytes, op === 3, anew)
            this.kept.set(id, kept)
        }
    }

    /** Puts `bytes` into the buffer of `kept`, which it makes first. `anew`: they are written again each frame. */
    put(kept, bytes, indices, anew) {
        const gl = this.renderer.gl
        // A browser wants to know from the start that a buffer holds indices.
        const target = indices ? gl.ELEMENT_ARRAY_BUFFER : gl.ARRAY_BUFFER
        kept.buffer ??= gl.createBuffer()
        kept.number ??= ++this.numbered
        kept.size = bytes.length
        kept.times = (kept.times ?? 0) + 1
        gl.bindVertexArray(null)
        gl.bindBuffer(target, kept.buffer)
        gl.bufferData(target, bytes, anew ? gl.STREAM_DRAW : gl.STATIC_DRAW)
    }

    forget(id) {
        const old = this.kept.get(id)
        if (old?.buffer) this.renderer.gl.deleteBuffer(old.buffer)
        for (const made of old?.bound ?? []) this.unbind(made)
        this.kept.delete(id)
    }

    /** Lets go of one way of reading buffers: its program and each of them forget it. */
    unbind(made) {
        this.renderer.gl.deleteVertexArray(made.vao)
        made.from.delete(made.key)
        for (const kept of made.of) kept?.bound.delete(made)
    }

    /** A file of assets/ when its turn has come. One the server had no time for is asked for again. */
    async file(name) {
        if (this.reading < AT_ONCE) this.reading++
        else await new Promise((go) => this.turns.push(go))
        try {
            for (let wait = 250; ; wait *= 3) {
                try { return await this.renderer.asset(name) } catch (error) { if (wait > 3000) throw error }
                await later(wait)
            }
        } finally {
            const next = this.turns.shift()
            if (next) next()
            else this.reading--
        }
    }

    /** One that was waited for is here, or does not come: said, and shown. Many come one after the other: one frame shows several. */
    came() {
        this.here++
        const say = () => {
            // A page in the background hears nothing until it is back.
            if (this.renderer.arrives(this.here, this.asked) === false) { this.coming = setTimeout(say, 250); return }
            this.coming = 0
            this.renderer.again()
        }
        this.coming ||= setTimeout(say, this.reading > 4 ? 120 : 0)
    }

    /** A file of assets/ as a buffer. Its door is painted without that draw until it is here. */
    read(id, name, indices) {
        this.forget(id)
        const kept = { name }
        this.asked++
        this.kept.set(id, kept)
        this.file(name).then((data) => {
            // Forgotten meanwhile, or the context was lost.
            if (this.kept.get(id) !== kept) return
            if (!data) throw new Error('not found')
            if (indices) kept.last = new Uint16Array(data, 0, data.byteLength >> 1).reduce((a, b) => (a > b ? a : b), 0)
            this.put(kept, new Uint8Array(data), indices)
        }).catch((e) => this.renderer.amiss(`A door cannot read assets/${name}: ${e.message}`)).finally(() => this.came())
    }

    /** How many instances and corners a draw has: what the frame says, or what its files hold. Null, said once, for a
     *  file that does not fit. */
    counts(draw, layout, records, vertices, indices) {
        const wrong = (file, words) => {
            if (!file.said) this.renderer.amiss(`assets/${file.name} is ${file.size} bytes: ${words}`)
            file.said = true
            return null
        }
        if (records?.name && records.size % layout.record) return wrong(records, `not a whole number of records of ${layout.record}.`)
        if (vertices?.name && vertices.size % layout.shape) return wrong(vertices, `not a whole number of corners of ${layout.shape}.`)
        if (indices?.name) {
            if (indices.size % 2) return wrong(indices, 'indices are 2 bytes each.')
            const there = vertices && layout.shape ? vertices.size / layout.shape : Infinity
            if (indices.last >= there) return wrong(indices, `one of them points at corner ${indices.last}, and there are ${there}.`)
        }
        return {
            instances: draw.instances === FROM_FILE ? records.size / layout.record : draw.instances,
            corners: draw.corners === FROM_FILE ? (indices ? indices.size / 2 : vertices.size / layout.shape) : draw.corners,
        }
    }

    compile(id, code) {
        const gl = this.renderer.gl, parts = sections(code), program = gl.createProgram(), old = this.programs.get(id)
        // Compiled anew, after a reload that starts the view over: nothing of the one before stays.
        if (old) {
            for (const made of old.bound.values()) this.unbind(made)
            gl.deleteProgram(old.program)
        }
        const stages = []
        for (const [kind, source] of [[gl.VERTEX_SHADER, parts.vertex], [gl.FRAGMENT_SHADER, parts.fragment]]) {
            const stage = gl.createShader(kind)
            gl.shaderSource(stage, source)
            gl.compileShader(stage)
            gl.attachShader(program, stage)
            stages.push(stage)
        }
        // Not asked here whether it linked, which waits until it has: so all that come with a page link side by side.
        gl.linkProgram(program)
        // `record 32`, `shape 16`, `field 0 float32x4 0`, `shape_field 1 uint16x4 0`.
        const layout = { program, stages, bound: new Map(), record: 0, shape: 0, fields: [], shapes: [] }
        for (const line of parts.layout.split('\n')) {
            const [what, a, b, c] = line.split(' ')
            if (what === 'record') layout.record = +a
            else if (what === 'shape') layout.shape = +a
            else if (what === 'field') layout.fields.push([+a, this.made.formats[b], +c])
            else if (what === 'shape_field') layout.shapes.push([+a, this.made.formats[b], +c])
        }
        this.programs.set(id, layout)
    }

    /** A program at its first draw: says where it takes things. False while the browser links it, and for one that did
     *  not link, which is said. */
    linked(id, layout) {
        const renderer = this.renderer, gl = renderer.gl, { program, stages } = layout
        // Where the browser can say whether it is done, the page does not stand still for it: the draw is left out, and a
        // frame asked for in which it may be there.
        if (renderer.parallel && !gl.getProgramParameter(program, renderer.parallel.COMPLETION_STATUS_KHR)) {
            if (!layout.waits) { layout.waits = true; this.asked++ }
            this.asking ||= requestAnimationFrame(() => { this.asking = 0; renderer.again() })
            return false
        }
        layout.stages = null
        if (layout.waits) this.came()
        if (this.on) this.on.program = null
        if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
            const errors = stages.map((stage) => gl.getShaderInfoLog(stage)).join('')
            renderer.amiss(`A door's shader: ${errors || gl.getProgramInfoLog(program)}`)
            this.programs.set(id, null)
            return false
        }
        gl.useProgram(program)
        for (const stage of ['vs', 'fs']) {
            for (const [block, at] of [[`door_${stage}`, 0], [`numbers_${stage}`, 1]]) {
                const i = gl.getUniformBlockIndex(program, block)
                if (i !== gl.INVALID_INDEX) gl.uniformBlockBinding(program, i, at)
            }
            // Units 0 to 2 are the clips and the pictures of everything else.
            for (let n = 0; n < 8; n++) {
                const at = gl.getUniformLocation(program, `picture${n}_${stage}`)
                if (at) gl.uniform1i(at, 3 + n)
            }
        }
        return true
    }

    frame(bytes) {
        // Some hundred draws with some hundred numbers each come with every frame: they are taken whole, not one by one.
        const at4 = bytes.byteOffset % 4 === 0 ? bytes : bytes.slice()
        const whole = new Uint32Array(at4.buffer, at4.byteOffset, at4.byteLength >> 2), parts = new Float32Array(at4.buffer, at4.byteOffset, at4.byteLength >> 2)
        let at = 0
        const name = () => { at += 2; return named(whole[at - 2], whole[at - 1]) }
        // How many words from the start are as they were.
        let as_before = 0
        while (as_before < whole.length && whole[as_before] === this.last?.[as_before]) as_before++
        this.last = whole
        this.places = []
        // The blocks of numbers that came with this frame, in their order: a later draw with the same names one.
        const blocks = [], none = new Float32Array(0)
        for (let p = whole[at++]; p > 0; p--) {
            const uniforms = parts.slice(at, at + 28), scissor = [parts[at + 28], parts[at + 29], parts[at + 30], parts[at + 31]]
            // `samples`: 0 for a door without depth, 1 for one with it, more where its edges are smoothed.
            const samples = whole[at + 32], dots = parts[at + 33], draws = [], casting = []
            let side = 0
            at += 34
            for (let d = whole[at++]; d > 0; d--) {
                const draw = { shader: name(), records: name(), vertices: name(), indices: name(), instances: whole[at], corners: whole[at + 1] }
                const count = whole[at + 2], textures = whole[at + 3], how = whole[at + 4]
                at += 5
                draw.cull = (how & 1) !== 0
                draw.sheer = (how & 2) !== 0
                draw.blend = (how & 4) !== 0
                if (how & 8) {
                    draw.numbers = blocks[count]
                } else if (count) {
                    const numbers = new Float32Array(Math.ceil(count / 4) * 4)
                    numbers.set(parts.subarray(at, at + count))
                    numbers.block = blocks.push(numbers) - 1
                    draw.numbers = numbers
                    at += count
                } else draw.numbers = none
                // A draw that casts is not seen: nothing of it is left out, and nothing blends.
                const casts = how >>> 8
                if (casts) { draw.cull = draw.sheer = draw.blend = false; side = Math.max(side, casts) }
                draw.textures = []
                for (let i = 0; i < textures; i++, at += 4) draw.textures.push({ slot: whole[at], across: whole[at + 1], down: whole[at + 2] })
                if (casts) casting.push(draw); else draws.push(draw)
            }
            // As it was, and so is all before it, by whose places in the frame a layer is told apart.
            this.places.push({ uniforms, scissor, samples, dots, draws, casting, side, cast: null, same: at <= as_before })
        }
    }

    /** A picture cut into layers that repeat, made from the picture in `slot` once. Making one binds its own framebuffer. */
    layers(slot, texture, across, down) {
        const gl = this.renderer.gl, key = `${slot} ${across} ${down}`, old = this.arrays.get(key)
        if (old?.from === texture) return old.array
        if (old) gl.deleteTexture(old.array)
        if (this.on) this.on.textures = []
        gl.activeTexture(gl.TEXTURE6)
        gl.bindFramebuffer(gl.FRAMEBUFFER, this.made.copy)
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0)
        gl.bindTexture(gl.TEXTURE_2D, texture)
        const wide = texture.wide, high = texture.high, w = Math.max(1, Math.floor(wide / across)), h = Math.max(1, Math.floor(high / (down || 1)))
        const array = gl.createTexture(), levels = 1 + Math.floor(Math.log2(Math.max(w, h)))
        gl.bindTexture(gl.TEXTURE_2D_ARRAY, array)
        gl.texStorage3D(gl.TEXTURE_2D_ARRAY, levels, gl.RGBA8, w, h, across * (down || 1))
        for (let y = 0; y < (down || 1); y++) for (let x = 0; x < across; x++) gl.copyTexSubImage3D(gl.TEXTURE_2D_ARRAY, 0, 0, 0, y * across + x, x * w, y * h, w, h)
        gl.generateMipmap(gl.TEXTURE_2D_ARRAY)
        for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.REPEAT], [gl.TEXTURE_WRAP_T, gl.REPEAT]]) gl.texParameteri(gl.TEXTURE_2D_ARRAY, k, v)
        gl.bindFramebuffer(gl.FRAMEBUFFER, null)
        this.arrays.set(key, { from: texture, array })
        return array
    }

    /** The pixels door `place` may paint within `within`: x, y, w, h from the bottom, or null. */
    box(place, within) {
        const { scale, canvas: { height } } = this.renderer
        const [sx, sy, sw, sh] = place.scissor
        const left = Math.max(Math.floor(sx * scale), within[0]), bottom = Math.max(height - Math.ceil((sy + sh) * scale), within[1])
        const right = Math.min(Math.ceil((sx + sw) * scale), within[0] + within[2]), top = Math.min(height - Math.floor(sy * scale), within[1] + within[3])
        return right > left && top > bottom ? [left, bottom, right - left, top - bottom] : null
    }

    /**
     * Before the frame's own drawing: paints each door with depth, and each that is drawn coarser, into a layer, which
     * `draw` then lays where the door stands. A door coarser than another fills only its layer's lower left, and is
     * stretched from there. Doors that do not meet there and are alike share a layer. Without one, nothing is held.
     */
    prepare() {
        const gl = this.renderer.gl, { width, height } = this.renderer.canvas, layers = []
        // Every picture is cut before anything is bound to paint into: cutting one binds another framebuffer.
        for (const { draws, casting } of this.places) for (const draw of [...casting, ...draws]) for (const t of draw.textures) {
            const texture = t.across && this.renderer.pictures.get(t.slot)
            if (texture) this.layers(t.slot, texture, t.across, t.down)
        }
        this.cast()
        for (const place of this.places) {
            // At most `dots` pixels to a point.
            const fine = place.dots > 0 ? Math.min(1, place.dots / this.renderer.scale) : 1
            place.layered = place.samples > 0 || fine < 1
            place.layer = -1
            const box = place.layered && this.box(place, [0, 0, width, height])
            if (!box) continue
            const view = [Math.round(width * fine), Math.round(height * fine)], by = [view[0] / width, view[1] / height]
            const [x, y] = [0, 1].map((i) => Math.floor(box[i] * by[i])), [right, top] = [0, 1].map((i) => Math.ceil((box[i] + box[i + 2]) * by[i]))
            const small = [x, y, right - x, top - y]
            place.inner = [...[0, 1].map((i) => Math.ceil(box[i] * by[i] - 0.5) + 0.5), ...[0, 1].map((i) => Math.floor((box[i] + box[i + 2]) * by[i] - 0.5) + 0.5)]
            place.by = by
            let n = layers.findIndex((all) => all.fine === fine && all.every((other) => !meet(other.box, small)))
            if (n < 0) n = layers.push(Object.assign([], { fine, view })) - 1
            layers[n].push({ place, box: small })
            place.layer = n
        }
        // As large as the finest of them needs.
        const most = layers.reduce(([w, h], { view }) => [Math.max(w, view[0]), Math.max(h, view[1])], [1, 1])
        this.hold(layers.length, ...most, layers.some((all) => all.some(({ place }) => place.samples)))
        if (!layers.length) return
        gl.enable(gl.BLEND)
        gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
        gl.depthFunc(gl.LEQUAL)
        const fresh = this.fresh
        this.fresh = false
        for (const [n, doors] of layers.entries()) {
            const sign = `${width} ${height} ${this.renderer.scale} ${doors.fine} ${doors.map(({ place, box }) => `${this.places.indexOf(place)}:${box}`)}`
            // The picture it holds is this one.
            if (!fresh && this.surfaces[n].sign === sign && doors.every(({ place }) => place.same)) continue
            this.missed = doors.some(({ place }) => place.cast?.sign === '')
            gl.bindFramebuffer(gl.FRAMEBUFFER, this.surfaces[n].frame)
            gl.disable(gl.SCISSOR_TEST)
            gl.clearColor(0, 0, 0, 0)
            gl.clearDepth(1)
            gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT)
            gl.viewport(0, 0, ...doors.view)
            for (const { place, box } of doors) {
                if (place.samples) gl.enable(gl.DEPTH_TEST)
                this.paint(place, box, doors.fine)
                gl.disable(gl.DEPTH_TEST)
            }
            // Nothing reads the depth again: a chip that works in tiles need not write it out.
            // With a draw still waited for, it is painted again.
            this.surfaces[n].sign = this.missed ? '' : sign
            gl.invalidateFramebuffer(gl.FRAMEBUFFER, [gl.DEPTH_ATTACHMENT])
        }
        gl.bindFramebuffer(gl.FRAMEBUFFER, null)
        gl.disable(gl.SCISSOR_TEST)
        gl.viewport(0, 0, width, height)
    }

    /**
     * Paints the cast picture of each door that has draws for one (`ui.Draw.casts`): how near the nearest thing is, and
     * nothing else. The door it is given is as large as the picture and has no camera, so that a picture whose draws are
     * as they were serves again however the ground is dragged.
     */
    cast() {
        const gl = this.renderer.gl, places = this.places.filter((place) => place.casting.length)
        for (const { depth, frame } of this.casts.splice(places.length)) { gl.deleteTexture(depth); gl.deleteFramebuffer(frame) }
        let painted = false
        for (const [n, place] of places.entries()) {
            const { side, casting } = place
            let cast = this.casts[n]
            if (cast?.side !== side) {
                if (cast) { gl.deleteTexture(cast.depth); gl.deleteFramebuffer(cast.frame) }
                cast = this.casts[n] = { side, depth: this.nearness(side), frame: gl.createFramebuffer(), sign: '' }
                gl.bindFramebuffer(gl.FRAMEBUFFER, cast.frame)
                gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, cast.depth, 0)
            }
            place.cast = cast
            if (cast.sign && place.same && !this.fresh) continue
            const what = (id) => (id ? `${id}.${this.kept.get(id)?.times}` : '')
            const sign = casting.map((d) => `${d.shader} ${what(d.records)} ${what(d.vertices)} ${what(d.indices)} ${d.instances} ${d.corners} ${d.textures.map((t) => t.slot)} ${d.numbers.words ??= d.numbers.join()}`).join(';')
            if (cast.sign === sign) continue
            painted = true
            this.missed = false
            gl.bindFramebuffer(gl.FRAMEBUFFER, cast.frame)
            gl.viewport(0, 0, side, side)
            gl.depthFunc(gl.LEQUAL)
            gl.enable(gl.DEPTH_TEST)
            gl.disable(gl.SCISSOR_TEST)
            gl.clearDepth(1)
            gl.clear(gl.DEPTH_BUFFER_BIT)
            // A little farther than it is, more on a slope: else what faces the light lies in its own shadow in stripes.
            gl.enable(gl.POLYGON_OFFSET_FILL)
            gl.polygonOffset(1.5, 4)
            const uniforms = new Float32Array(28)
            uniforms[0] = uniforms[1] = side
            this.run({ uniforms, draws: casting, cast: null }, [0, 0, side, side], [side, side, 1], true)
            gl.disable(gl.POLYGON_OFFSET_FILL)
            gl.disable(gl.DEPTH_TEST)
            // With a draw still waited for, it is painted again.
            cast.sign = this.missed ? '' : sign
        }
        if (!painted) return
        gl.bindFramebuffer(gl.FRAMEBUFFER, null)
        gl.disable(gl.SCISSOR_TEST)
        gl.viewport(0, 0, this.renderer.canvas.width, this.renderer.canvas.height)
    }

    /** A picture of how near things are, which a shader compares with: with no `side`, one in which nothing is near. */
    nearness(side) {
        const gl = this.renderer.gl, depth = gl.createTexture()
        gl.activeTexture(gl.TEXTURE10)
        gl.bindTexture(gl.TEXTURE_2D, depth)
        if (side) gl.texStorage2D(gl.TEXTURE_2D, 1, gl.DEPTH_COMPONENT16, side, side)
        else gl.texImage2D(gl.TEXTURE_2D, 0, gl.DEPTH_COMPONENT16, 1, 1, 0, gl.DEPTH_COMPONENT, gl.UNSIGNED_SHORT, new Uint16Array([65535]))
        for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE],
            [gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE], [gl.TEXTURE_COMPARE_FUNC, gl.LEQUAL]]) gl.texParameteri(gl.TEXTURE_2D, k, v)
        gl.bindTexture(gl.TEXTURE_2D, null)
        return depth
    }

    /**
     * Has `count` layers of at least `width` by `height` pixels, and with `deep` a depth buffer for them. With 0 it lets
     * all of it go. All of it is as large as a layer has been on this canvas, and stays when the pace
     * (ext/door_pace.blood) paints smaller, so that no step of it, back or forth, makes anything anew.
     */
    hold(count, width, height, deep) {
        const gl = this.renderer.gl, { canvas } = this.renderer
        const screen = count ? `${canvas.width} ${canvas.height}` : '', same = screen === this.screen
        const anew = !same || width > this.wide || height > this.high
        while (this.surfaces.length > (anew ? 0 : count)) {
            const { color, frame } = this.surfaces.pop()
            gl.deleteTexture(color)
            gl.deleteFramebuffer(frame)
        }
        if (anew) {
            gl.deleteRenderbuffer(this.deep)
            this.deep = null
            this.wide = count ? Math.max(width, same ? this.wide : 0) : 0
            this.high = count ? Math.max(height, same ? this.high : 0) : 0
            this.screen = screen
        }
        if (!count) return
        ;[width, height] = [this.wide, this.high]
        if (deep && !this.deep) {
            this.deep = gl.createRenderbuffer()
            gl.bindRenderbuffer(gl.RENDERBUFFER, this.deep)
            gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH_COMPONENT24, width, height)
            for (const { frame } of this.surfaces) {
                gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
                gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, this.deep)
            }
        }
        while (this.surfaces.length < count) {
            const color = gl.createTexture(), frame = gl.createFramebuffer()
            gl.activeTexture(gl.TEXTURE6)
            gl.bindTexture(gl.TEXTURE_2D, color)
            gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, width, height)
            gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR)
            gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR)
            gl.bindTexture(gl.TEXTURE_2D, null)
            gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
            gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, color, 0)
            gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, this.deep)
            this.surfaces.push({ color, frame })
        }
        gl.bindFramebuffer(gl.FRAMEBUFFER, null)
    }

    /** Lays what its layer holds of one door into the frame. */
    lay(place, box) {
        const gl = this.renderer.gl
        if (!this.laid) {
            this.laid = this.make().laying
            gl.useProgram(this.laid)
            gl.uniform1i(gl.getUniformLocation(this.laid, 'layer'), 3)
            this.laid.fine = gl.getUniformLocation(this.laid, 'fine')
            this.laid.inner = gl.getUniformLocation(this.laid, 'inner')
        }
        gl.enable(gl.SCISSOR_TEST)
        gl.scissor(...box)
        gl.useProgram(this.laid)
        gl.uniform3f(this.laid.fine, ...place.by, place.samples > 1 ? 1 : 0)
        gl.uniform4fv(this.laid.inner, place.inner)
        gl.activeTexture(gl.TEXTURE3)
        gl.bindTexture(gl.TEXTURE_2D, this.surfaces[place.layer].color)
        gl.bindVertexArray(this.renderer.empty)
        gl.drawArrays(gl.TRIANGLES, 0, 3)
        // Not bound while the next frame paints into it.
        gl.bindTexture(gl.TEXTURE_2D, null)
        gl.bindVertexArray(null)
        gl.disable(gl.SCISSOR_TEST)
    }

    /** Draws door number `at` of the frame. `within` is what of the canvas may be painted: x, y, w, h from the bottom. */
    draw(at, within) {
        const place = this.places[at]
        const box = place && this.box(place, within)
        if (!box) return
        if (place.layered) { if (place.layer >= 0) this.lay(place, box); return }
        this.paint(place, box)
        this.renderer.gl.disable(this.renderer.gl.SCISSOR_TEST)
    }

    /** Runs the draws of one door, inside `box`, into what is bound, with `fine` of the screen's pixels across. */
    paint(place, box, fine = 1) {
        const { width, height, scale } = this.renderer
        this.run(place, box, [width, height, scale * fine], place.samples > 0)
    }

    /** `screen` is its width and height in points and how many pixels one is; `deep` whether there is a depth buffer. */
    run(place, box, screen, deep) {
        const gl = this.renderer.gl, made = this.make()
        gl.activeTexture(gl.TEXTURE10)
        gl.bindTexture(gl.TEXTURE_2D, place.cast?.depth ?? (this.uncast ??= this.nearness(0)))
        gl.enable(gl.SCISSOR_TEST)
        gl.scissor(...box)
        const door = made.door
        door.set(place.uniforms)
        door.set(screen)
        gl.bindBuffer(gl.UNIFORM_BUFFER, made.uniforms)
        gl.bufferData(gl.UNIFORM_BUFFER, door, gl.STREAM_DRAW)
        gl.bindBufferBase(gl.UNIFORM_BUFFER, 0, made.uniforms)
        made.has = null
        // What the chip has on now, so that a draw that wants what is already on says nothing.
        const state = this.on = { blend: true, cull: false, sheer: false, program: null, textures: [] }
        gl.enable(gl.BLEND)
        gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
        for (const draw of place.draws) this.one(draw, state, deep)
        // Everything after a door expects what was on before it.
        if (!state.blend) { gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA) }
        if (state.cull) gl.disable(gl.CULL_FACE)
        if (state.sheer) gl.depthMask(true)
        gl.bindVertexArray(null)
    }

    /** Has the chip read a draw's buffers as its shader takes them. How is said once for the same buffers, and then kept. */
    bind(layout, records, vertices, indices) {
        const gl = this.renderer.gl, key = (records?.number ?? 0) * 67108864 + (vertices?.number ?? 0), old = layout.bound.get(key)
        if (old) {
            gl.bindVertexArray(old.vao)
            if (old.indices !== indices) gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, (old.indices = indices)?.buffer ?? null)
            return
        }
        const made = { vao: gl.createVertexArray(), indices, from: layout.bound, key, of: [records, vertices] }
        gl.bindVertexArray(made.vao)
        const attributes = (fields, buffer, stride, divisor) => {
            if (!fields.length) return
            gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
            for (const [at, f, offset] of fields) {
                gl.enableVertexAttribArray(at)
                if (f.whole) gl.vertexAttribIPointer(at, f.n, f.type, stride, offset)
                else gl.vertexAttribPointer(at, f.n, f.type, f.normalized, stride, offset)
                gl.vertexAttribDivisor(at, divisor)
            }
        }
        attributes(layout.fields, records?.buffer, layout.record, 1)
        attributes(layout.shapes, vertices?.buffer, layout.shape, 0)
        gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, indices?.buffer ?? null)
        layout.bound.set(key, made)
        // It goes with either of its buffers, and with its program.
        for (const kept of made.of) if (kept) (kept.bound ??= new Set()).add(made)
    }

    one(draw, state, deep) {
        const gl = this.renderer.gl, made = this.made, layout = this.programs.get(draw.shader)
        // `missed`: the draw is left out for now, and will be there later.
        if (layout === undefined) this.missed = true
        if (!layout || !draw.instances || !draw.corners) return
        if (layout.stages && !this.linked(draw.shader, layout)) { this.missed ||= this.programs.get(draw.shader) !== null; return }
        const records = draw.records ? this.kept.get(draw.records) : null
        const vertices = draw.vertices ? this.kept.get(draw.vertices) : null
        const indices = draw.indices ? this.kept.get(draw.indices) : null
        if ((layout.fields.length && !records) || (layout.shapes.length && !vertices) || (draw.indices && !indices)) { this.missed = true; return }
        // A file that is not here yet.
        if ([records, vertices, indices].some((kept) => kept && !kept.buffer)) { this.missed = true; return }
        const count = this.counts(draw, layout, records, vertices, indices)
        if (!count?.instances || !count.corners) return
        // Painted once its pictures are there.
        for (const t of draw.textures) if (!this.renderer.pictures.get(t.slot)) { this.missed = true; return }
        // A land is a hundred draws of ten shaders, and in Safari each call goes to another process.
        if (state.program !== layout.program) gl.useProgram(state.program = layout.program)
        for (let i = 0; i < draw.textures.length; i++) {
            const t = draw.textures[i], texture = this.renderer.pictures.get(t.slot)
            const array = t.across && this.layers(t.slot, texture, t.across, t.down)
            if (state.textures[i] === (array || texture)) continue
            state.textures[i] = array || texture
            gl.activeTexture(gl.TEXTURE3 + i)
            gl.bindTexture(array ? gl.TEXTURE_2D_ARRAY : gl.TEXTURE_2D, array || texture)
        }
        const numbers = draw.numbers
        if (numbers.length && made.has !== numbers) {
            // Each block has a buffer of its own, filled once however many draws of the frame come back to it.
            const buffer = made.blocks[numbers.block] ??= gl.createBuffer()
            if (numbers.on !== made) {
                gl.bindBuffer(gl.UNIFORM_BUFFER, buffer)
                gl.bufferData(gl.UNIFORM_BUFFER, numbers, gl.STREAM_DRAW)
                numbers.on = made
            }
            gl.bindBufferBase(gl.UNIFORM_BUFFER, 1, buffer)
            made.has = numbers
        }
        this.bind(layout, records, vertices, indices)
        // A solid draw writes its own colour; blended ones blend. Only changes when the draw differs from the last.
        // Only in a door with depth: one painted straight into the frame writes what its box's round corners cut away too.
        const blend = draw.blend || !deep
        if (blend !== state.blend) {
            state.blend = blend
            if (state.blend) { gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA) } else gl.disable(gl.BLEND)
        }
        // The front is what goes anticlockwise on screen, as GL has it from the start.
        if (draw.cull !== state.cull) {
            state.cull = draw.cull
            if (state.cull) gl.enable(gl.CULL_FACE); else gl.disable(gl.CULL_FACE)
        }
        if (draw.sheer !== state.sheer) { state.sheer = draw.sheer; gl.depthMask(!state.sheer) }
        if (indices) {
            gl.drawElementsInstanced(gl.TRIANGLES, count.corners, gl.UNSIGNED_SHORT, 0, count.instances)
        } else gl.drawArraysInstanced(gl.TRIANGLES, 0, count.corners, count.instances)
    }
}
