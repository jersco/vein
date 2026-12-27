// A gradient that softens what lies behind it (`Gradient.soften`): most at its strong end, not at all at the other. Metal
// does the same in pkg/ui/ext/mac/soften.metal.inc.
//
// What is under the box is copied at half size and blurred there, so nothing of the full size is kept and the sharp
// picture on the screen is its own: the blurred one is laid over it, as much as the curve says at each point, with the
// gradient on it. Two widths are blurred, half and all of the one asked for, and a very wide wash at a sixteenth, which
// takes the last shapes out. A frame with no such box does none of this. Android's OpenGL ES painter runs the same
// shaders, in the same passes: pkg/ui/ext/android/host/gl.cpp.
import { fragment, quad, shapes } from './shaders.js'

/** The kind of the quad in the frame: `ui.engine.QUAD_SOFTEN`. */
export const SOFTEN = 6

// The quad's shadow: x upright, y the blur's sigma, w the opacity. The strong end is the one with more alpha, and the
// curve is the painters' eased one. The gradient is laid at six tenths, the blur carrying the rest of the way, and as
// much of a very wide wash is mixed in at the strong end: both measured against iOS's soft scroll edge.
const composite = fragment + shapes + `
flat in vec4 rect, clip, round, radii, border, fill, second, shadow; flat in uvec2 kind;
uniform sampler2D half_way, all_way, wash;
uniform vec4 area;    // the copied part of the screen in pixels from the bottom left: x, y, width, height
const float VEIL = 0.58, WASH = 0.6;
void main() {
    vec2 pt = place(), half_sz = rect.zw * 0.5, p = pt - (rect.xy + half_sz);
    float aa = half_px, cover = turn_cover(clip, round, pt, aa);
    if (most(radii) > 0.01) cover *= sat(0.5 - sdf_rrect(p, half_sz, corner_radius(p, radii), (kind.y & 1u) != 0u) / (2.0 * aa));
    else if (!(within(pt.x, rect.x, rect.z) && within(pt.y, rect.y, rect.w))) discard;
    if (cover <= 0.0005) discard;
    float t = shadow.x > 0.5 ? sat((pt.y - rect.y) / max(rect.w, 1.0)) : sat((pt.x - rect.x) / max(rect.z, 1.0));
    bool back = fill.a < second.a;
    float x = back ? 1.0 - t : t;
    float much = 1.0 - smoothstep(0.0, 1.0, x * x);
    vec4 veil = mix(back ? fill : second, back ? second : fill, much) * (VEIL * cover);
    float on = sat(much * 2.0) * shadow.w * cover;
    vec2 at = (gl_FragCoord.xy - area.xy) / area.zw;
    vec3 c = mix(texture(half_way, at).rgb, texture(all_way, at).rgb, sat(much * 2.0 - 1.0));
    c = mix(c, texture(wash, at).rgb, WASH * much);
    vec4 under = vec4(c * on, on);
    ink = dithered(veil + under * (1.0 - veil.a));
}`

const corner = `#version 300 es
precision highp float;
out vec2 uv;
void main() {
    uv = vec2(gl_VertexID == 1 ? 2.0 : 0.0, gl_VertexID == 2 ? 2.0 : 0.0);
    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);
}`

// One way of a Gaussian, two texels to a fetch.
const gauss = `#version 300 es
precision highp float; precision highp sampler2D;
uniform sampler2D from;
uniform vec2 step;     // one texel, along the way blurred
uniform float sigma;   // in texels
in vec2 uv; out vec4 ink;
void main() {
    vec4 sum = texture(from, uv);
    float total = 1.0;
    for (float i = 1.0; i < 2.5 * sigma; i += 2.0) {
        float a = exp(-0.5 * i * i / (sigma * sigma)), b = exp(-0.5 * (i + 1.0) * (i + 1.0) / (sigma * sigma)), w = a + b;
        vec2 off = step * (i + b / w);
        sum += (texture(from, uv + off) + texture(from, uv - off)) * w;
        total += 2.0 * w;
    }
    ink = sum / total;
}`

const copy = `#version 300 es
precision highp float; precision highp sampler2D;
uniform sampler2D from;
in vec2 uv; out vec4 ink;
void main() { ink = texture(from, uv); }`

/** What the passes run, for this painter and for Android's (make-shaders.mjs). */
export const passes = {
    composite: { vertex: quad.vertex, fragment: composite },
    gauss: { vertex: corner, fragment: gauss },
    copy: { vertex: corner, fragment: copy },
}

export class Softener {
    constructor(gl) {
        this.gl = gl
        this.programs = {}
        for (const [name, { vertex, fragment }] of Object.entries(passes)) {
            const p = gl.createProgram()
            for (const [type, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
                const x = gl.createShader(type)
                gl.shaderSource(x, source)
                gl.compileShader(x)
                gl.attachShader(p, x)
            }
            gl.linkProgram(p)
            if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw Error(`soften ${name}: ${gl.getProgramInfoLog(p)}`)
            const at = {}
            for (let i = 0; i < gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS); i++) { const u = gl.getActiveUniform(p, i); at[u.name] = gl.getUniformLocation(p, u.name) }
            this.programs[name] = { p, at }
        }
        this.empty = gl.createVertexArray()
        this.less = matchMedia('(prefers-reduced-transparency: reduce)')
        // The textures of the last few sizes of box: a top bar's and a tab bar's.
        this.kept = []
    }

    target(w, h) {
        const gl = this.gl, texture = gl.createTexture(), frame = gl.createFramebuffer()
        gl.bindTexture(gl.TEXTURE_2D, texture)
        gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, w, h)
        for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v)
        gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0)
        return { texture, frame, w, h }
    }

    targets(w, h) {
        const found = this.kept.find((k) => k.w === w && k.h === h)
        if (found) return found
        if (this.kept.length >= 4) for (const t of Object.values(this.kept.shift().all)) { this.gl.deleteTexture(t.texture); this.gl.deleteFramebuffer(t.frame) }
        const part = (n) => this.target(Math.max(1, Math.ceil(w / n)), Math.max(1, Math.ceil(h / n)))
        const made = { w, h, all: { copy: part(2), across: part(2), half: part(2), small: part(4), across4: part(4), full: part(4), eighth: part(8), sixteenth: part(16), across16: part(16), wash: part(16) } }
        this.kept.push(made)
        return made
    }

    pass(name, from, to, set) {
        const gl = this.gl, { p, at } = this.programs[name]
        gl.useProgram(p)
        if (at.from) gl.uniform1i(at.from, 1)
        set?.(at)
        gl.bindFramebuffer(gl.FRAMEBUFFER, to.frame)
        gl.viewport(0, 0, to.w, to.h)
        gl.bindTexture(gl.TEXTURE_2D, from.texture)
        gl.drawArrays(gl.TRIANGLES, 0, 3)
    }

    blur(from, between, to, sigma) {
        this.pass('gauss', from, between, (at) => { this.gl.uniform2f(at.step, 1 / from.w, 0); this.gl.uniform1f(at.sigma, sigma) })
        this.pass('gauss', between, to, (at) => { this.gl.uniform2f(at.step, 0, 1 / between.h); this.gl.uniform1f(at.sigma, sigma) })
    }

    /** Lays the box `rect`, in points, which blurs `sigma` points at its strong end, over what is on the screen now.
     *  `draw` draws its one quad with the program bound here. False, with nothing done, where it is not to be blurred:
     *  it is then drawn as any gradient. */
    lay(rect, sigma, scale, width, height, draw) {
        const gl = this.gl
        if (this.less.matches || !(sigma > 0)) return false
        // A little around it, so that its own edges have something to blur.
        const around = 24
        const x = Math.max(0, Math.floor((rect[0] - around) * scale)), y = Math.max(0, Math.floor((rect[1] - around) * scale))
        const x1 = Math.min(width, Math.ceil((rect[0] + rect[2] + around) * scale)), y1 = Math.min(height, Math.ceil((rect[1] + rect[3] + around) * scale))
        const w = x1 - x, h = y1 - y
        if (w < 2 || h < 2) return false
        // The frame may be cut to what shows above an opaque page; the copies are whole.
        const cut = gl.isEnabled(gl.SCISSOR_TEST)
        gl.disable(gl.SCISSOR_TEST)
        gl.activeTexture(gl.TEXTURE1)
        const t = this.targets(w, h).all
        // Half size: a blit's linear filter takes the mean of each four pixels.
        gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null)
        gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, t.copy.frame)
        gl.blitFramebuffer(x, height - y1, x1, height - y, 0, 0, t.copy.w, t.copy.h, gl.COLOR_BUFFER_BIT, gl.LINEAR)
        gl.disable(gl.BLEND)
        gl.bindVertexArray(this.empty)
        // Half of the width asked for at half size, all of it at a quarter: what is asked for is in points.
        const px = sigma * scale
        this.blur(t.copy, t.across, t.half, px / 4)
        this.pass('copy', t.half, t.small)
        this.blur(t.small, t.across4, t.full, px * 0.215)
        this.pass('copy', t.full, t.eighth)
        this.pass('copy', t.eighth, t.sixteenth)
        this.blur(t.sixteenth, t.across16, t.wash, sigma * 9 * scale / 16)
        gl.bindFramebuffer(gl.FRAMEBUFFER, null)
        gl.viewport(0, 0, width, height)
        gl.enable(gl.BLEND)
        if (cut) gl.enable(gl.SCISSOR_TEST)
        const { p, at } = this.programs.composite
        gl.useProgram(p)
        gl.uniform2f(at.view, width / scale, height / scale)
        gl.uniform1f(at.scale, scale)
        gl.uniform1f(at.flip, height)
        gl.uniform4f(at.area, x, height - y1, w, h)
        gl.uniform1i(at.half_way, 1)
        gl.uniform1i(at.all_way, 2)
        gl.uniform1i(at.wash, 3)
        for (const [unit, part] of [[1, t.half], [2, t.full], [3, t.wash]]) { gl.activeTexture(gl.TEXTURE0 + unit); gl.bindTexture(gl.TEXTURE_2D, part.texture) }
        gl.activeTexture(gl.TEXTURE0)
        draw()
        return true
    }
}
