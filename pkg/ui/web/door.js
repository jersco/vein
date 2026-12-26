// What `View.door` draws with: an app's or a package's own shaders, in the place of a picture among the others. Loaded
// only by a page that has a door. `ui.engine.Decl.door_calls` (pkg/ui/door_engine.blood) says what comes; what a shader
// is given is in pkg/ui/door.wgsl.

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

export class Doors {
    constructor(renderer) {
        this.renderer = renderer
        this.lost()
    }

    /** Forgets everything: the context lost it, or there was none yet. */
    lost() {
        this.programs = new Map()
        this.kept = new Map()
        this.arrays = new Map()
        this.places = []
        this.made = null
    }

    make() {
        const gl = this.renderer.gl
        this.made ??= { uniforms: gl.createBuffer(), numbers: gl.createBuffer(), copy: gl.createFramebuffer(), formats: formats(gl), door: new Float32Array(24) }
        return this.made
    }

    call(op, id, bytes) {
        const gl = this.renderer.gl
        if (gl.isContextLost()) return
        this.make()
        // A name comes here as a signed number and in a frame's bytes as an unsigned one.
        id = BigInt.asUintN(64, id)
        if (op === 0) this.compile(id, new TextDecoder().decode(bytes))
        else if (op === 1) {
            const old = this.kept.get(id)
            if (!bytes.length) { if (old) gl.deleteBuffer(old.buffer); this.kept.delete(id); return }
            const buffer = old?.buffer ?? gl.createBuffer()
            gl.bindVertexArray(null)
            // An empty `op` 1 also forgets indices.
            gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
            // The top bit of a name says the bytes are written anew each frame.
            gl.bufferData(gl.ARRAY_BUFFER, bytes, id >> 63n ? gl.STREAM_DRAW : gl.STATIC_DRAW)
            this.kept.set(id, { buffer, size: bytes.length })
        } else if (op === 2) this.frame(bytes)
        else if (op === 3) {
            // A browser wants to know from the start that a buffer holds indices.
            const buffer = gl.createBuffer()
            gl.bindVertexArray(null)
            gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, buffer)
            gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, bytes, gl.STATIC_DRAW)
            const old = this.kept.get(id)
            if (old) gl.deleteBuffer(old.buffer)
            this.kept.set(id, { buffer })
        }
    }

    compile(id, code) {
        const gl = this.renderer.gl, parts = sections(code), program = gl.createProgram()
        for (const [kind, source] of [[gl.VERTEX_SHADER, parts.vertex], [gl.FRAGMENT_SHADER, parts.fragment]]) {
            const stage = gl.createShader(kind)
            gl.shaderSource(stage, source)
            gl.compileShader(stage)
            gl.attachShader(program, stage)
            if (!gl.getShaderParameter(stage, gl.COMPILE_STATUS)) console.error(`A door's shader: ${gl.getShaderInfoLog(stage)}`)
        }
        gl.linkProgram(program)
        if (!gl.getProgramParameter(program, gl.LINK_STATUS)) { console.error(`A door's shader: ${gl.getProgramInfoLog(program)}`); this.programs.set(id, null); return }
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
        // `record 32`, `shape 16`, `field 0 float32x4 0`, `shape_field 1 uint16x4 0`.
        const layout = { program, vao: gl.createVertexArray(), record: 0, shape: 0, fields: [], shapes: [] }
        for (const line of parts.layout.split('\n')) {
            const [what, a, b, c] = line.split(' ')
            if (what === 'record') layout.record = +a
            else if (what === 'shape') layout.shape = +a
            else if (what === 'field') layout.fields.push([+a, this.made.formats[b], +c])
            else if (what === 'shape_field') layout.shapes.push([+a, this.made.formats[b], +c])
        }
        this.programs.set(id, layout)
    }

    frame(bytes) {
        const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength)
        let at = 0
        const u32 = () => { at += 4; return view.getUint32(at - 4, true) }
        const f32 = () => { at += 4; return view.getFloat32(at - 4, true) }
        const u64 = () => { at += 8; return view.getBigUint64(at - 8, true) }
        this.places = []
        for (let p = u32(); p > 0; p--) {
            const uniforms = Float32Array.from({ length: 24 }, f32), scissor = [f32(), f32(), f32(), f32()], draws = []
            for (let d = u32(); d > 0; d--) {
                const draw = { shader: u64(), records: u64(), vertices: u64(), indices: u64(), instances: u32(), corners: u32() }
                const numbers = u32(), textures = u32()
                draw.numbers = new Float32Array(Math.ceil(numbers / 4) * 4)
                for (let i = 0; i < numbers; i++) draw.numbers[i] = f32()
                draw.textures = Array.from({ length: textures }, () => { const t = { slot: u32(), across: u32(), down: u32() }; u32(); return t })
                draws.push(draw)
            }
            this.places.push({ uniforms, scissor, draws })
        }
    }

    /** A picture cut into layers that repeat, made from the picture in `slot` once. */
    layers(slot, texture, across, down) {
        const gl = this.renderer.gl, key = `${slot} ${across} ${down}`, old = this.arrays.get(key)
        if (old?.from === texture) return old.array
        if (old) gl.deleteTexture(old.array)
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

    /** Draws door number `at` of the frame. `within` is what of the canvas may be painted: x, y, w, h from the bottom. */
    draw(at, within) {
        const place = this.places[at], renderer = this.renderer, gl = renderer.gl
        if (!place) return
        const made = this.make(), scale = renderer.scale, high = renderer.canvas.height
        const [sx, sy, sw, sh] = place.scissor
        const left = Math.max(Math.floor(sx * scale), within[0]), bottom = Math.max(high - Math.ceil((sy + sh) * scale), within[1])
        const right = Math.min(Math.ceil((sx + sw) * scale), within[0] + within[2]), top = Math.min(high - Math.floor(sy * scale), within[1] + within[3])
        if (right <= left || top <= bottom) return
        gl.enable(gl.SCISSOR_TEST)
        gl.scissor(left, bottom, right - left, top - bottom)
        const door = made.door
        door.set(place.uniforms)
        door[0] = renderer.width
        door[1] = renderer.height
        door[2] = scale
        gl.bindBuffer(gl.UNIFORM_BUFFER, made.uniforms)
        gl.bufferData(gl.UNIFORM_BUFFER, door, gl.STREAM_DRAW)
        gl.bindBufferBase(gl.UNIFORM_BUFFER, 0, made.uniforms)
        for (const draw of place.draws) this.one(draw)
        gl.bindVertexArray(null)
        gl.disable(gl.SCISSOR_TEST)
    }

    one(draw) {
        const gl = this.renderer.gl, made = this.made, layout = this.programs.get(draw.shader)
        if (!layout || !draw.instances || !draw.corners) return
        const records = draw.records ? this.kept.get(draw.records) : null
        const vertices = draw.vertices ? this.kept.get(draw.vertices) : null
        const indices = draw.indices ? this.kept.get(draw.indices) : null
        if ((layout.fields.length && !records) || (layout.shapes.length && !vertices) || (draw.indices && !indices)) return
        // Painted once its pictures are there.
        for (const t of draw.textures) if (!this.renderer.pictures.get(t.slot)) return
        gl.useProgram(layout.program)
        for (const [i, t] of draw.textures.entries()) {
            const texture = this.renderer.pictures.get(t.slot)
            if (t.across) {
                gl.activeTexture(gl.TEXTURE3 + i)
                const array = this.layers(t.slot, texture, t.across, t.down)
                gl.bindTexture(gl.TEXTURE_2D_ARRAY, array)
            } else {
                gl.activeTexture(gl.TEXTURE3 + i)
                gl.bindTexture(gl.TEXTURE_2D, texture)
            }
        }
        if (draw.numbers.length) {
            gl.bindBuffer(gl.UNIFORM_BUFFER, made.numbers)
            gl.bufferData(gl.UNIFORM_BUFFER, draw.numbers, gl.STREAM_DRAW)
            gl.bindBufferBase(gl.UNIFORM_BUFFER, 1, made.numbers)
        }
        gl.bindVertexArray(layout.vao)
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
        if (indices) {
            gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, indices.buffer)
            gl.drawElementsInstanced(gl.TRIANGLES, draw.corners, gl.UNSIGNED_SHORT, 0, draw.instances)
        } else gl.drawArraysInstanced(gl.TRIANGLES, 0, draw.corners, draw.instances)
    }
}
