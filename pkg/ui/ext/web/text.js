// Fonts, measuring, and one bitmap for each line of text and each icon, kept in two atlases the GPU draws from.

const system = 'system-ui, -apple-system, "Segoe UI", Roboto, "Noto Sans", sans-serif'
const designs = [
    `ui-rounded, "SF Pro Rounded", ${system}`,
    'ui-serif, "New York", "Iowan Old Style", Georgia, "Noto Serif", serif',
    'ui-monospace, "SF Mono", SFMono-Regular, Menlo, Consolas, "Noto Sans Mono", monospace',
]
const weights = [400, 500, 600, 700]
const TABULAR = 6
// Digits of one width: `ui.FACE_TABULAR_MONO` and the four of `ui.FACE_WIDE_FIGURES`.
const evenDigits = (face) => face === TABULAR || (face >= 36 && face < 44) || face >= 160
const emoji = /\p{Emoji_Presentation}|\p{Extended_Pictographic}\uFE0F|[\u{1F1E6}-\u{1F1FF}]/u
const segments = new Intl.Segmenter(undefined, { granularity: 'grapheme' })
export const clusters = (s) => Array.from(segments.segment(s), (x) => x.segment)
const spaced = 'letterSpacing' in OffscreenCanvasRenderingContext2D.prototype

/** Weight and family of a face number, in the order of `ui.FACE_*` and `vein.Design`. `own` is the family of `.Custom`,
    `families` those of app.json. */
function faceOf(face, own, families) {
    if (face >= 40 && face < 44) return [weights[face - 40], system]
    // `ui.FACE_FAMILY_FIGURES`: a family's own face, its digits set one width apart by `digits`. A canvas cannot ask a
    // font for those digits, so each family has a second face whose style sheet asks (`cli/fonts.blood`).
    const figures = face >= 160
    if (figures) face -= 96
    if (face >= 64) {
        const at = face - 64, name = families[at >> 3]
        return [weights[at & 3], name ? `${figures ? `"${name} tnum", ` : ''}"${name}", ${system}` : system, '', at & 4 ? 'italic ' : '']
    }
    if (face >= 8 && face < 12) return [weights[face - 8], system, '', 'italic ']
    if (face < 4) return [weights[face], system]
    if (face === 4) return [400, designs[2]]
    if (face === 5) return [300, system]
    if (face === 7) return [800, system]
    if (face >= 16 && face < 32) return [weights[face & 3], face < 28 ? designs[(face - 16) >> 2] : own ? `"${own}", ${system}` : system]
    // `ui.FACE_WIDE`: a browser widens the system font on Apple's devices.
    if (face >= 32 && face < 40) return [[400, 500, 700, 800][face & 3], system, 'expanded ']
    return [400, system]
}

/** The room after each letter, in points. Text is asked for by a word: the face, and above it the spacing in tenths. */
export const spacing = (word) => (word << 16 >> 24) / 10

export class Fonts {
    constructor(own, families = []) {
        this.own = own ?? families[0]
        this.families = families
        this.pen = new OffscreenCanvas(8, 8).getContext('2d')
        this.pen.textRendering = 'geometricPrecision'
        this.metrics = new Map()
        this.widths = new Map()
        this.used = ''
    }
    css(word, size) {
        const [weight, family, stretch = '', style = ''] = faceOf(word & 255, this.own, this.families)
        return `${style}${weight} ${stretch}${size}px ${family}`
    }
    /** Sets `pen` to a face. Older Safari has no letter spacing of its own, then `advance` and `spread` add it. */
    set(pen, word, size) {
        pen.font = this.css(word, size)
        if (spaced) pen.letterSpacing = `${spacing(word)}px`
    }
    use(word, size) {
        const key = `${word}|${size}`
        if (key !== this.used) { this.set(this.pen, word, size); this.used = key }
        return this.pen
    }
    /** How wide `words` are with the pen set to `word`. */
    advance(pen, word, words) {
        const own = spaced ? 0 : spacing(word)
        return pen.measureText(words).width + (own ? own * clusters(words).length : 0)
    }
    /** Calls `draw` with each piece that has its own place and where it starts: all at once where the browser spaces. */
    spread(pen, word, words, draw) {
        const own = spaced ? 0 : spacing(word)
        if (!own) return draw(words, 0)
        let x = 0
        for (const c of clusters(words)) { draw(c, x); x += pen.measureText(c).width + own }
    }
    /** Ascent, descent, leading and cap height, a point high. Browsers round them, so they are read from large letters. */
    of(face) {
        let m = this.metrics.get(face)
        if (!m) {
            const t = this.use(face, 400).measureText('H')
            m = [t.fontBoundingBoxAscent / 400, t.fontBoundingBoxDescent / 400, 0, t.actualBoundingBoxAscent / 400]
            this.metrics.set(face, m)
        }
        return m
    }
    width(face, size, words) {
        const key = face * 65536 + Math.round(size * 16)
        let known = this.widths.get(key)
        if (!known) this.widths.set(key, known = new Map())
        let w = known.get(words)
        if (w === undefined) {
            if (known.size > 4096) known.clear()
            const pen = this.use(face, size)
            w = evenDigits(face & 255) ? this.digits(pen, words, () => {}) : this.advance(pen, face, words)
            known.set(words, w)
        }
        return w
    }
    /** Digits that all take the room of a 0. Calls `draw` with each piece and its place. */
    digits(pen, words, draw) {
        const cell = pen.measureText('0').width
        let x = 0
        for (const part of words.match(/\d|\D+/g) ?? []) {
            const w = pen.measureText(part).width, digit = part >= '0' && part <= '9'
            draw(part, digit ? x + (cell - w) / 2 : x)
            x += digit ? cell : w
        }
        return x
    }
    /** The lines Blood's layout broke `words` into: `HostText.wrap` in pkg/ui/host/text.blood. */
    wrap(face, size, words, limit, settled) {
        const lines = [], space = this.width(face, size, ' '), fits = limit + 0.01
        for (const part of words.split('\n')) {
            const from = lines.length
            let line = '', w = 0, spaces = 0
            for (const word of part.split(' ')) {
                const ww = word && this.width(face, size, word)
                if (word) {
                    if (line && w + spaces * space + ww > fits) { lines.push(line); line = ''; w = 0 } else { line += ' '.repeat(spaces); w += spaces * space }
                    spaces = 0
                    if (!line.trim() && ww > fits) {
                        for (const c of clusters(word)) {
                            if (line && this.width(face, size, line + c) > fits) { lines.push(line); line = '' }
                            line += c
                        }
                        w = this.width(face, size, line)
                    } else { line += word; w += ww }
                }
                spaces++
            }
            lines.push(line)
            if (settled && lines.length === from + 2) this.settle(face, size, lines, space, limit)
        }
        return lines
    }
    /** Brings a word down to a last word that would be alone: `ui.engine.moves_down` in pkg/ui/ext/text/settle.blood. */
    settle(face, size, lines, space, limit) {
        const last = lines.at(-1), over = lines.at(-2).trimEnd(), gap = over.lastIndexOf(' ')
        if (!last || last.includes(' ') || gap <= 0) return
        const both = `${over.slice(gap + 1)} ${last}`, first = this.width(face, size, over.slice(0, gap)) + space, w = this.width(face, size, last), wide = this.width(face, size, both)
        if (Array.from(last).length > 10 || wide > limit || first < w || first < wide * 0.6) return
        lines.splice(-2, 2, over.slice(0, gap), both)
    }
    /** `words`, of which more follows, cut to `room` with an ellipsis, at a word; inside one where a word would leave
        under half the line. */
    more(face, size, words, room) {
        let shown = words.trimEnd()
        while (this.width(face, size, shown + '…') > room) {
            const gap = shown.lastIndexOf(' ')
            if (gap <= 0 || this.width(face, size, shown.slice(0, gap)) < room * 0.5) return this.cut(face, size, shown, room)
            shown = shown.slice(0, gap).trimEnd()
        }
        return shown + '…'
    }
    /** `words` cut to `room` with an ellipsis. */
    cut(face, size, words, room) {
        const all = clusters(words)
        let lo = 0, hi = all.length
        while (lo < hi) {
            const mid = (lo + hi + 1) >> 1
            if (this.width(face, size, all.slice(0, mid).join('').trimEnd() + '…') <= room) lo = mid; else hi = mid - 1
        }
        return all.slice(0, lo).join('').trimEnd() + '…'
    }
}

/** A texture filled row by row. Full, it starts over, and what is on screen is drawn into it again. */
class Atlas {
    constructor(gl, side, color) {
        this.gl = gl
        this.color = color
        this.make(side)
    }
    make(side) {
        const gl = this.gl
        this.side = side
        this.texture = gl.createTexture()
        gl.bindTexture(gl.TEXTURE_2D, this.texture)
        gl.texStorage2D(gl.TEXTURE_2D, 1, this.color ? gl.RGBA8 : gl.R8, side, side)
        for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.NEAREST], [gl.TEXTURE_MAG_FILTER, gl.NEAREST], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v)
        this.clear()
    }
    /** `over`: something found no room. */
    clear() { this.found = new Map(); this.shelves = []; this.top = 0; this.over = false }
    /** Twice the side, if something found no room and `most` allows. */
    grow(most) {
        if (!this.over || this.side >= most) return false
        this.gl.deleteTexture(this.texture)
        this.make(Math.min(most, this.side * 2))
        return true
    }
    room(w, h) {
        // The lowest row this fits in without much waste.
        let best = null
        for (const s of this.shelves) if (s.h >= h && s.h <= h * 1.3 + 2 && s.x + w <= this.side && (!best || s.h < best.h)) best = s
        if (!best) {
            const tall = Math.min(Math.ceil(h / 4) * 4, this.side - this.top)
            if (tall < h || w > this.side) return null
            this.shelves.push(best = { x: 0, y: this.top, h: tall })
            this.top += tall
        }
        const at = [best.x, best.y]
        best.x += w
        return at
    }
    /** Keeps `pixels`, a canvas's RGBA with premultiplied alpha or straight, under `key`. */
    keep(key, w, h, pixels, more) {
        const at = this.room(w, h)
        if (!at) { this.over = true; return null }
        const gl = this.gl
        let bytes = pixels
        if (!this.color) {
            bytes = new Uint8Array(w * h)
            for (let i = 0, k = 3; i < bytes.length; i++, k += 4) bytes[i] = pixels[k]
        } else {
            bytes = new Uint8Array(pixels.length)
            for (let i = 0; i < bytes.length; i += 4) {
                const a = bytes[i + 3] = pixels[i + 3]
                for (let k = 0; k < 3; k++) bytes[i + k] = (pixels[i + k] * a + 127) / 255
            }
        }
        gl.bindTexture(gl.TEXTURE_2D, this.texture)
        gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1)
        gl.texSubImage2D(gl.TEXTURE_2D, 0, at[0], at[1], w, h, this.color ? gl.RGBA : gl.RED, gl.UNSIGNED_BYTE, bytes)
        const made = { x: at[0], y: at[1], w, h, color: this.color, ...more }
        this.found.set(key, made)
        return made
    }
}

export class Bitmaps {
    constructor(gl, fonts, symbols) {
        this.fonts = fonts
        this.symbols = symbols  // find(name, weight) -> { view, fill, line, width, rule }, null, or a promise of it
        const side = this.side = Math.min(4096, gl.getParameter(gl.MAX_TEXTURE_SIZE))
        this.masks = new Atlas(gl, side, false)
        // Color takes four times the memory, so it starts at half the side and grows if a screen needs it.
        this.colors = new Atlas(gl, Math.min(2048, side), true)
        this.most = side - 8
        // Read back often, so the browser keeps it in memory instead of on the GPU.
        this.canvas = new OffscreenCanvas(256, 64)
        this.pen = this.canvas.getContext('2d', { willReadFrequently: true })
        this.pen.textRendering = 'geometricPrecision'
    }
    clear() { this.masks.clear(); this.colors.clear() }
    get full() { return this.masks.over || this.colors.over }
    /** A bigger atlas for what found no room, if there can be one. */
    grow() { return [this.masks, this.colors].filter((a) => a.grow(this.side)).length > 0 }
    room(w, h) {
        if (this.canvas.width < w || this.canvas.height < h) {
            this.canvas.width = Math.max(this.canvas.width, Math.ceil(w / 256) * 256)
            this.canvas.height = Math.max(this.canvas.height, Math.ceil(h / 64) * 64)
            this.pen.textRendering = 'geometricPrecision'
        } else this.pen.clearRect(0, 0, w, h)
    }

    /** A line of text at `scale` pixels to the point. `left` and `up` is where its start and baseline are in the bitmap. */
    line(face, size, words, scale, rgb) {
        const color = emoji.test(words)
        const atlas = color ? this.colors : this.masks
        const key = `${color ? rgb : ''}|${face}|${size}|${scale}|${words}`
        const known = atlas.found.get(key)
        if (known !== undefined) return known
        // Set at its size in points and enlarged, so it is exactly as wide as it was measured. A larger font has other proportions.
        const pen = this.pen
        this.fonts.set(pen, face, size)
        const t = pen.measureText(words), tabular = evenDigits(face & 255) ? this.fonts.digits(pen, words, () => {}) : 0
        const wide = spaced || !spacing(face) ? t.actualBoundingBoxRight : Math.max(t.actualBoundingBoxRight, this.fonts.advance(pen, face, words))
        const left = Math.ceil(Math.max(0, t.actualBoundingBoxLeft) * scale) + 2, up = Math.ceil(Math.max(0, t.actualBoundingBoxAscent) * scale) + 2
        const w = Math.ceil(Math.max(wide, tabular, 0) * scale) + left + 2, h = Math.ceil(Math.max(0, t.actualBoundingBoxDescent) * scale) + up + 2
        if (w > this.most || h > 1024) return null
        this.room(w, h)
        this.fonts.set(pen, face, size)
        pen.fillStyle = color ? `rgb(${rgb >> 16 & 255} ${rgb >> 8 & 255} ${rgb & 255})` : '#fff'
        pen.setTransform(scale, 0, 0, scale, left, up)
        if (tabular) this.fonts.digits(pen, words, (part, x) => pen.fillText(part, x, 0))
        else this.fonts.spread(pen, face, words, (part, x) => pen.fillText(part, x, 0))
        pen.resetTransform()
        if (spaced) pen.letterSpacing = '0px'
        return atlas.keep(key, w, h, pen.getImageData(0, 0, w, h).data, { left, up })
    }

    /** A symbol for a box of `w` by `h` pixels, drawn as large as SF Symbols draws one at `size` points. With 8 in
     *  `weight` it is drawn mirrored. */
    symbol(name, weight, size, w, h, scale, ready) {
        const key = `${name}|${weight}|${size}|${w}|${h}`
        const known = this.masks.found.get(key)
        if (known !== undefined) return known
        const found = this.symbols.find(name, weight & 7)
        if (found?.then) { found.then(ready); return null }
        this.room(w, h)
        const pen = this.pen
        // A symbol is a little wider than its font is high.
        const side = size ? Math.min(w * 0.96, h * 0.96, size * scale * 1.2) : Math.min(w, h) * 0.86
        pen.save()
        if (weight & 8) { pen.translate(w, 0); pen.scale(-1, 1) }
        pen.fillStyle = '#fff'
        if (found) {
            const [x, y, vw, vh] = found.view, k = side / Math.max(vw, vh)
            pen.translate((w - vw * k) / 2 - x * k, (h - vh * k) / 2 - y * k)
            pen.scale(k, k)
            if (found.fill) pen.fill(found.fill, found.rule)
            if (found.line) {
                pen.strokeStyle = '#fff'
                pen.lineWidth = found.width
                pen.lineCap = pen.lineJoin = 'round'
                pen.stroke(found.line)
            }
        } else {
            const line = Math.max(1, side * 0.08)
            pen.lineWidth = line
            pen.strokeStyle = '#fff'
            pen.setLineDash([line * 2, line * 2])
            pen.beginPath()
            pen.roundRect((w - side * 0.8) / 2, (h - side * 0.8) / 2, side * 0.8, side * 0.8, side * 0.2)
            pen.stroke()
        }
        pen.restore()
        return this.masks.keep(key, w, h, pen.getImageData(0, 0, w, h).data, {})
    }

    /** An emoji that fills most of a box of `side` pixels. */
    emoji(words, side) {
        const key = `emoji|${words}|${side}`
        const known = this.colors.found.get(key)
        if (known !== undefined) return known
        this.room(side, side)
        const pen = this.pen
        pen.font = `${side * 0.8}px ${system}`
        const t = pen.measureText(words)
        pen.fillStyle = '#000'
        pen.fillText(words, (side - (t.actualBoundingBoxRight - t.actualBoundingBoxLeft)) / 2, (side + t.actualBoundingBoxAscent - t.actualBoundingBoxDescent) / 2)
        return this.colors.keep(key, side, side, pen.getImageData(0, 0, side, side).data, {})
    }
}
