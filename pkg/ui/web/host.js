// Runs a Blood app in a web page: what pkg/ui/ios/BloodViewController.m does on Apple devices, with the same events.
import { Fonts } from './text.js'
import { Renderer } from './render.js'
import { Native } from './native.js'

const LATER = 0x10000 // ui.ios.LATER: nothing to draw yet, the next refresh does
const Tick = 1, Resize = 2, Move = 3, Down = 4, Up = 5, Scroll = 6, Key = 7, Blur = 12, Mods = 14, Preedit = 15, Commit = 16, Action = 17, KeyUp = 18
const Select = 256, Traits = 257, Answer = 258, Picture = 259, Pan = 260, GlassSeen = 261, Family = 262
const PanBegin = 0, PanMove = 1, PanEnd = 2, PanCancel = 3, PanHold = 4
const WantsFrame = 1, WantsKeyboard = 2, Snapshot = 4, Dragging = 8, PastEnd = 16, Panning = 32, FeelsTick = 64, FeelsKnock = 128
const keys = { Escape: 27, Tab: 9, Enter: 13, ' ': 32, Backspace: 127, ArrowUp: 0xF700, ArrowDown: 0xF701, ArrowLeft: 0xF702, ArrowRight: 0xF703, Delete: 0xF728, Home: 0xF729, End: 0xF72B, PageUp: 0xF72C, PageDown: 0xF72D }
const roles = { 3: 'list', 4: 'listitem', 5: 'heading', 7: 'button', 8: 'textbox', 9: 'switch', 10: 'dialog' }
const modifiers = ['Meta', 'Shift', 'Alt', 'Control']
const codeOf = (e) => keys[e.key] ?? (e.key.length === 1 ? e.key.toLowerCase().charCodeAt(0) : 0)
// `HostEvent.mods`: command, shift, option and, on Apple's keyboards, control.
const held = (e) => ((apple ? e.metaKey : e.ctrlKey) ? 1 : 0) | (e.shiftKey ? 2 : 0) | (e.altKey ? 4 : 0) | (apple && e.ctrlKey ? 8 : 0)
const fixed = (x) => Math.round(x * 16)
const apple = /Mac|iPhone|iPad/.test(navigator.platform)
const element = (kind, css, parent) => { const e = document.createElement(kind); e.style.cssText = css; parent?.append(e); return e }
const fill = 'position:absolute;inset:0;'

export class BloodView {
    /**
     * `box` is the element to fill. `config` comes from the build: name, bundle, font, version.
     * `modules` are the app's native modules by name.
     */
    constructor(box, { config, symbols, modules, whole = false }) {
        this.box = box
        // Whether the app is the page, not a part of one.
        this.whole = whole
        this.config = config
        this.storage = `blood:${config.bundle}`
        this.encoder = new TextEncoder()
        this.decoder = new TextDecoder()
        if (getComputedStyle(box).position === 'static') box.style.position = 'relative'
        box.style.overflow = 'hidden'
        // From back to front: views of the page, what Blood draws, what screen readers see, and the glass that takes touches.
        this.views = element('div', fill, box)
        this.canvas = element('canvas', 'position:absolute;left:0;top:0;pointer-events:none;', box)
        this.tree = element('div', `${fill}pointer-events:none;overflow:hidden;`, box)
        this.touch = element('div', `${fill}touch-action:none;-webkit-tap-highlight-color:transparent;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;outline:none;`, box)
        this.touch.tabIndex = 0
        this.touch.setAttribute('aria-hidden', 'true')
        this.insets = element('div', 'position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left);', box)
        // The browser's input session. Blood paints the entire field, this one is never seen. 16 px keeps phones from zooming in.
        this.input = element('input', 'position:absolute;left:0;top:0;width:1px;height:1px;opacity:0;border:0;padding:0;margin:0;font-size:16px;pointer-events:none;', box)
        Object.assign(this.input, { type: 'text', autocomplete: 'off', spellcheck: false, tabIndex: -1, enterKeyHint: 'done' })
        this.input.setAttribute('autocorrect', 'off')

        this.fonts = new Fonts(config.font, config.families)
        this.native = new Native(this, modules)
        this.nodes = []
        this.shown = new Map()
        this.told = new Uint8Array(64)
        this.covered = this.coast = this.sampled = this.remainder = this.coasted = this.moved = 0
        this.speeds = [0, 0, 0]
        this.origin = this.previous = { x: 0, y: 0 }
        this.hover = null
        // Moving pictures: the size Blood knows of each, the ones that differ now, and one with a frame not on screen yet.
        this.sizes = new Map()
        this.grew = new Map()
        this.newest = 0
        this.finger = null
        // The newest time given to Blood, when the refresh being drawn is seen (0 between refreshes), and when the last one began.
        this.stamp = this.shows = this.refreshed = 0
        this.refresh = 1000 / 60
        this.renderer = new Renderer(this.canvas, this.fonts, symbols, { again: () => this.redraw(), glass: () => this.tellGlass() })
        this.canvas.addEventListener('webglcontextlost', (e) => e.preventDefault())
        this.canvas.addEventListener('webglcontextrestored', () => { this.renderer.targets = this.renderer.behind = this.renderer.answer = null; this.renderer.dots = undefined; this.renderer.pictures.clear(); this.renderer.setup(); this.native.reload(); this.redraw() })
        this.imports = { env: this.functions() }
    }

    // MARK: What Blood calls

    functions() {
        const words = (p, n) => n ? this.decoder.decode(new Uint8Array(this.memory.buffer, p >>> 0, n >>> 0)) : ''
        return {
            blood_ui_font_metrics: (_, size, face, out, room) => {
                if (room < 4) return 0n
                new Float32Array(this.memory.buffer, out >>> 0, 4).set(this.fonts.of(Number(face)).map((v) => v * size))
                return 4n
            },
            blood_ui_measure_text: (_, p, n, size, face) => this.fonts.width(Number(face), size, words(p, n)),
            blood_native_call: (_, id, name, size, args, room) => this.native.asked(id, words(name, size), new Uint8Array(this.memory.buffer, args >>> 0, room >>> 0).slice()),
            blood_native_now: () => Date.now() / 1000,
            blood_native_zone: () => -new Date().getTimezoneOffset() * 60,
            blood_native_over: () => 1,
            blood_ui_a11y_update: (_, nodes, count, _removed, _n, bytes) => { this.describe(nodes >>> 0, count >>> 0, bytes >>> 0); return 1n },
            // Kind 2 is for whoever is building the app.
            blood_ui_a11y_announce: (_, p, n, kind) => {
                if (Number(kind) === 2) { const note = words(Number(p), Number(n)); console.warn(`Blood: ${note}`); this.tell?.(note) }
                return 1n
            },
            blood_ui_set_ime_cursor: (_, at) => { const c = new Uint32Array(this.memory.buffer, (at >>> 0) + 16, 2); this.selection = [c[0], c[1]]; return 1n },
            blood_ui_present_frame: (_, quads, quadCount, tris, triCount, icons, iconCount, runs, runCount, text, textSize, strokes, strokeCount, images, imageCount, clips, clipCount) => {
                const began = performance.now()
                const a = { quads, quadCount, tris, triCount, icons, iconCount, runs, runCount, text, textSize, strokes, strokeCount, images, imageCount, clips, clipCount }
                for (const k in a) a[k] >>>= 0
                this.ground(a.quads, a.quadCount)
                this.newest = 0
                this.renderer.present(this.memory.buffer, a)
                this.drawing = performance.now() - began
                return 1n
            },
        }
    }

    /** The page around the app, and the browser's own bars, take the color of the app's ground. */
    ground(quads, count) {
        if (!count) return
        const half = new Uint16Array(this.memory.buffer, quads + 56, 4), rect = new Float32Array(this.memory.buffer, quads, 4), key = half.join()
        if (half[3] !== 0x3C00 || rect[2] < this.width || rect[3] < this.height || key === this.grounded) return
        this.grounded = key
        const value = (h) => { const e = h >> 10 & 31, m = h & 1023, l = e ? (1 + m / 1024) * 2 ** (e - 15) : m * 2 ** -24; return Math.round(255 * Math.min(1, l <= 0.0031308 ? l * 12.92 : 1.055 * l ** (1 / 2.4) - 0.055)) }
        const css = `rgb(${value(half[0])} ${value(half[1])} ${value(half[2])})`
        if (this.whole) document.documentElement.style.background = css
        else { this.box.style.background = css; return }
        let meta = document.querySelector('meta[name=theme-color]:not([media])')
        if (!meta) { meta = document.createElement('meta'); meta.name = 'theme-color'; document.head.append(meta) }
        meta.content = css
    }

    // MARK: Starting

    /** Starts the app from compiled code. */
    async start(module) {
        const instance = await WebAssembly.instantiate(module, this.imports)
        this.adopt(instance.exports)
        const saved = localStorage.getItem(this.storage)
        this.open(saved ? Uint8Array.from(atob(saved), (c) => c.charCodeAt(0)) : new Uint8Array(0))
        this.listen()
        this.measure()
        this.native.start()
        this.touch.focus({ preventScroll: true })
    }
    adopt(code) {
        this.code = code
        this.memory = code.memory
        code.__wasm_call_ctors?.()
    }
    open(data) {
        const [p, n] = this.lend(data)
        this.handle = this.code.blood_ios_open(p, n)
        this.free(p, n)
    }
    /** Copies bytes to Blood's memory. */
    lend(data) {
        if (!data.length) return [0, 0]
        const p = this.code.blood_alloc(data.length, 1) >>> 0
        new Uint8Array(this.memory.buffer, p, data.length).set(data)
        return [p, data.length]
    }
    free(p, n) { if (n) this.code.blood_free(p, n) }
    /** What the app wants to keep. */
    saved() {
        for (let room = 8192; ;) {
            const p = this.code.blood_alloc(room, 1) >>> 0, n = Number(this.code.blood_ios_snapshot(this.handle, p, room))
            const data = n <= room ? new Uint8Array(this.memory.buffer, p, n).slice() : null
            this.code.blood_free(p, room)
            if (data) return data
            room = n
        }
    }

    listen() {
        const { touch, input } = this, on = (e, name, f, o) => e.addEventListener(name, f, o)
        on(touch, 'pointerdown', (e) => this.began(e))
        on(touch, 'pointermove', (e) => this.went(e))
        on(touch, 'pointerup', (e) => this.ended(e))
        on(touch, 'pointercancel', (e) => this.cancelled(e))
        on(touch, 'pointerleave', () => { if (!this.finger) { this.hover = { x: -1, y: -1 }; this.wake() } })
        // Every place a finger moves arrives with the frame it is drawn in. Without this, phones scroll or select instead.
        on(touch, 'touchstart', (e) => e.preventDefault(), { passive: false })
        on(touch, 'contextmenu', (e) => { if (this.finger?.pointerType === 'touch' || e.pointerType === 'touch') e.preventDefault() })
        on(this.box, 'wheel', (e) => this.wheel(e), { passive: false })
        on(touch, 'keydown', (e) => this.key(e))
        on(input, 'keydown', (e) => this.key(e))
        on(window, 'keyup', (e) => this.released(e))
        // Another window has the keyboard now, and will hear the keys come up instead.
        on(window, 'blur', () => { this.send(Mods, 0, 0, 0); this.send(KeyUp, 0, 0, 0) })
        on(input, 'input', (e) => this.edited(e.isComposing))
        on(input, 'compositionend', () => this.edited(false))
        on(input, 'blur', () => this.left())
        on(document, 'selectionchange', () => { if (document.activeElement === input) this.selected() })
        new ResizeObserver(() => this.measure()).observe(this.box)
        on(window.visualViewport ?? window, 'resize', () => this.measure())
        on(window.visualViewport ?? window, 'scroll', () => this.measure())
        for (const q of ['(prefers-color-scheme: dark)', '(prefers-reduced-motion: reduce)', '(pointer: fine)']) on(matchMedia(q), 'change', () => this.sendTraits(0))
        const density = () => on(matchMedia(`(resolution: ${devicePixelRatio}dppx)`), 'change', () => { this.measure(); density() }, { once: true })
        density()
        on(document, 'visibilitychange', () => {
            this.suspended = document.hidden
            if (document.hidden) { this.finger = null; this.coast = 0 } else this.redraw()
        })
        document.fonts?.addEventListener?.('loadingdone', () => { this.fonts.metrics.clear(); this.fonts.widths.clear(); this.renderer.bitmaps.clear(); this.renderer.wrapped.clear(); this.redraw() })
    }

    // MARK: Size and system settings

    measure() {
        const b = this.box.getBoundingClientRect(), width = Math.floor(b.width), full = Math.floor(b.height), scale = devicePixelRatio || 1
        if (width < 1 || full < 1) return
        // A phone's keyboard covers the page instead of making it smaller.
        const seen = window.visualViewport, hidden = seen && Math.abs(seen.scale - 1) < 0.01 ? Math.max(0, Math.round(b.bottom - (seen.offsetTop + seen.height))) : 0
        const covered = hidden > 100 ? hidden : 0
        if (this.width === width && this.full === full && this.scale === scale && this.covered === covered) return
        Object.assign(this, { width, full, scale, covered, height: full - covered })
        this.finger = null
        this.canvas.style.width = `${width}px`
        this.canvas.style.height = `${full}px`
        this.renderer.resize(width, full, scale)
        this.sendTraits(4)
        this.send(Resize, 0, fixed(width), fixed(this.height))
        this.tellGlass()
        // Moved out of view by the browser to show the invisible input. Blood scrolls to the field itself.
        if (covered && this.whole) scrollTo(0, 0)
    }

    sendTraits(more) {
        const dark = matchMedia('(prefers-color-scheme: dark)').matches, pad = getComputedStyle(this.insets), px = (v) => Math.round(parseFloat(v) || 0)
        const text = parseFloat(getComputedStyle(document.documentElement).fontSize) / 16 || 1
        this.renderer.night = dark
        this.tellFamilies()
        const bottom = this.covered ? 0 : px(pad.paddingBottom) & 0x7FFF
        this.send(Traits, dark | (this.covered > 0) << 1 | matchMedia('(prefers-reduced-motion: reduce)').matches << 3 | matchMedia('(pointer: fine)').matches << 4 | more | (px(pad.paddingLeft) & 0xFF) << 8 | (px(pad.paddingRight) & 0xFF) << 16, Math.round(text * 1000), bottom << 16 | px(pad.paddingTop) & 0xFFFF)
    }

    /** Which font family of app.json has which number, so that `sui.family("Name")` finds its faces. */
    tellFamilies() {
        for (const [index, name] of (this.config.families ?? []).entries()) {
            // `ui.ios.family_key`: FNV-1a of the name.
            let key = 0x811C9DC5
            for (const byte of this.encoder.encode(name)) key = Math.imul(key ^ byte, 0x01000193)
            this.send(Family, index | LATER, key & 0x7FFFFFFF, 0)
        }
    }

    tellGlass() {
        const seen = this.renderer.glasses
        for (let slot = 1; slot < 64; slot++) if (seen[slot] && seen[slot] !== this.told[slot] && this.send(GlassSeen, slot, ((seen[slot] >> 2) + 1) << 1 | (seen[slot] & 3) === 2, 0)) this.told[slot] = seen[slot]
    }

    // MARK: Events

    /** Sends an event and draws what changed. False when Blood cannot take one now. */
    send(kind, mods, a, b, data) {
        if (this.broken || !this.handle || this.busy || !this.width || (this.suspended && kind !== Answer)) return false
        this.busy = true
        const [p, n] = data?.length ? this.lend(data) : [0, 0]
        const began = performance.now(), now = this.stamp = Math.max(this.stamp, this.shows || began)
        let wants = 0
        this.field = 0n
        this.fieldText = null
        this.drawing = 0
        try {
            wants = this.code.blood_ios_event(this.handle, kind, mods, a, b, BigInt(Math.round(now * 1e6)), matchMedia('(prefers-reduced-motion: reduce)').matches ? 1 : 0, p, n) >>> 0
            this.free(p, n)
        } catch (error) {
            this.busy = false
            this.fail(error)
            return false
        }
        this.busy = false
        this.timed?.(performance.now() - began, this.drawing, kind)
        if (wants & WantsFrame) this.wake()
        this.grabbed = !!(wants & Dragging)
        this.pastEnd = !!(wants & PastEnd)
        this.panning = !!(wants & Panning)
        if (wants & (FeelsTick | FeelsKnock) && this.finger?.pointerType === 'touch') navigator.vibrate?.(wants & FeelsKnock ? 14 : 4)
        if (wants & Snapshot) this.keep()
        this.room = wants >>> 8
        if (wants & WantsKeyboard) this.type(kind === Commit || kind === Preedit)
        else if (document.activeElement === this.input) { this.input.value = ''; this.mirrored = 0n; this.touch.focus({ preventScroll: true }) }
        this.native.flush()
        return true
    }

    keep() {
        clearTimeout(this.keeping)
        this.keeping = setTimeout(() => {
            if (this.broken) return
            const data = this.saved()
            let text = ''
            for (let i = 0; i < data.length; i += 8192) text += String.fromCharCode(...data.subarray(i, i + 8192))
            try { localStorage.setItem(this.storage, btoa(text)) } catch (error) { console.warn('Cannot save:', error) }
        }, 0)
    }

    /** Blood's code stopped in the middle of something, so nothing it holds can be trusted any more. */
    fail(error) {
        this.broken = true
        let words = String(error?.message ?? error)
        const p = this.code.__blood_last_trap_ptr?.() >>> 0
        if (p) {
            const [kind, , at, size] = new Uint32Array(this.memory.buffer, p, 4)
            if (kind || size) words = `Blood stopped${size && at + size <= this.memory.buffer.byteLength ? ` in ${this.decoder.decode(new Uint8Array(this.memory.buffer, at, size))}` : ''} (trap ${kind})`
        }
        console.error(words, error)
        if (this.failed) { this.failed(words); return }
        const note = element('div', `${fill}z-index:9;display:grid;place-content:center;gap:16px;text-align:center;padding:24px;font:17px system-ui;background:Canvas;color:CanvasText;`, this.box)
        const say = element('div', '', note), again = element('button', 'font:inherit;padding:10px 20px;justify-self:center;', note)
        say.textContent = 'Something went wrong.'
        again.textContent = 'Start again'
        again.onclick = () => location.reload()
        again.focus()
    }

    wake() {
        if (this.waiting) return
        this.waiting = true
        requestAnimationFrame((at) => {
            this.waiting = false
            this.shows = this.seenAt(at)
            this.showFresh()
            this.tock(at)
            this.shows = 0
        })
    }
    /** When the screen shows what is drawn in the refresh that began at `at`: one refresh later. What moves is placed
     *  for that moment, so it steps evenly however late in the refresh its turn comes. */
    seenAt(at) {
        const gap = at - this.refreshed
        this.refreshed = at
        // The shortest gap is the screen's own. A longer one is a refresh that was missed, or a slower screen.
        if (gap > 3 && gap < 40) this.refresh = gap < this.refresh ? gap : this.refresh + (gap - this.refresh) * 0.05
        return at + this.refresh
    }
    /** A frame of a moving picture arrived. It goes on screen together with everything else that moves. */
    fresh(slot, w, h) {
        if (this.sizes.get(slot) !== `${w} ${h}`) this.grew.set(slot, [w, h])
        this.newest = slot
        this.wake()
    }
    forget(slot) { this.sizes.delete(slot); this.grew.delete(slot); if (this.newest === slot) this.newest = 0 }
    showFresh() {
        for (const [slot, [w, h]] of this.grew) {
            if (!this.send(259, slot | LATER, w, h)) return
            this.sizes.set(slot, `${w} ${h}`)
            this.grew.delete(slot)
        }
        const slot = this.newest, size = this.sizes.get(slot)
        this.newest = 0
        if (size) this.send(259, slot | LATER, ...size.split(' ').map(Number))
    }
    redraw() { this.send(Resize, 0, fixed(this.width), fixed(this.height)) }
    tock(now) {
        if (this.moving) { this.follow(); return }
        if (this.hover) { const p = this.hover; this.hover = null; this.point(Move, p); this.pointer(p); return }
        if (this.coast) {
            const dt = Math.min(Math.max(now - this.coasted, 0), 50)
            this.coasted = now
            this.coast *= 0.998 ** dt
            if (this.pastEnd) this.coast *= 0.6
            this.scroll(this.coast * dt / 1000)
            if (Math.abs(this.coast) < 10) { this.coast = 0; this.leave() } else this.wake()
            return
        }
        this.send(Tick, 0, fixed(this.width), fixed(this.height))
    }

    // MARK: Fingers and mice

    place(e) { const b = this.touch.getBoundingClientRect(); return { x: e.clientX - b.left, y: e.clientY - b.top } }
    point(kind, p) {
        // While typing, a press waits: outside the field it would take the focus and close the keyboard.
        if (kind === Down) {
            this.held = document.activeElement === this.input
            if (this.held) return
        } else if (this.held) {
            this.held = false
            if (this.finger) this.send(kind === Blur ? Move : Down, 0, fixed(this.origin.x), fixed(this.origin.y))
        }
        this.send(kind, 0, fixed(p.x), fixed(p.y))
    }
    pan(phase, p) {
        const clamp = (v) => Math.max(0, Math.min(v | 0, 0x3FFF))
        this.send(Pan, phase << 28 | clamp(this.origin.x) << 14 | clamp(this.origin.y), fixed(p.x), fixed(p.y))
        if (phase === PanBegin || phase === PanHold) this.pans = this.panning
        if (this.pans) this.held = false
        return this.pans
    }
    scroll(dy) {
        dy += this.remainder
        const b = fixed(dy)
        this.remainder = dy - b / 16
        this.send(Scroll, Math.max(0, this.origin.x) << 16 | Math.max(0, this.origin.y) & 0xFFFF, 0, b)
    }
    scrollAt(p, dy) { this.origin = p; this.scroll(dy) }
    glide(v) {
        const now = performance.now()
        this.coast = Math.max(-12000, Math.min(12000, v))
        // From the frame that showed the finger last, so that the first step is as long as the rest.
        this.coasted = now - this.refreshed < 40 ? this.refreshed : now
        this.wake()
    }
    /** A finger leaves nothing highlighted. A mouse stays where it is. */
    leave() { this.point(Move, this.mouse ? this.previous : { x: -1, y: -1 }) }

    began(e) {
        if (this.finger || e.button > 0) return
        // The input keeps the focus, and with it the keyboard, until Blood says otherwise. So does a native text field
        // while the press is on something to press.
        e.preventDefault()
        const writing = document.activeElement !== this.input && /^(TEXTAREA|INPUT)$/.test(document.activeElement?.tagName)
        if (document.activeElement !== this.input && !(writing && this.pressable(this.place(e)))) this.touch.focus({ preventScroll: true })
        this.touch.setPointerCapture?.(e.pointerId)
        this.finger = e
        this.hover = null
        this.mouse = e.pointerType === 'mouse'
        this.origin = this.previous = this.place(e)
        this.dragging = this.sliding = this.pans = this.moving = false
        this.remainder = 0
        this.sampled = this.origin.y
        this.speeds = [0, 0, 0]
        clearTimeout(this.resting)
        this.resting = setTimeout(() => {
            if (this.finger && !this.dragging && !this.sliding && !this.pans && !this.caught && this.pan(PanHold, this.previous) && !this.mouse) navigator.vibrate?.(14)
        }, 420)
        this.moved = e.timeStamp
        // A finger on a moving list stops it. A click means what it points at.
        this.caught = !this.mouse && this.coast !== 0
        this.coast = 0
        if (!this.caught) this.point(Down, this.origin)
    }
    went(e) {
        if (!this.finger) { if (e.pointerType === 'mouse' && !this.wheeling) { this.mouse = true; this.hover = this.previous = this.place(e); this.wake() } return }
        if (e.pointerId !== this.finger.pointerId) return
        this.last = e
        this.moving = true
        this.wake()
    }
    follow() {
        this.moving = false
        if (!this.finger || !this.last) return
        const p = this.place(this.last)
        if (this.held && Math.abs(p.x - this.origin.x) > Math.max(7, Math.abs(p.y - this.origin.y))) this.point(Move, this.origin)
        this.sample(p.y, this.last.timeStamp)
        this.track(this.last, p)
        this.wake()
    }
    /** Remembers how fast the finger went, newest first. */
    sample(y, time) {
        const dt = (time - this.moved) / 1000
        if (dt <= 0) return
        this.speeds = [(y - this.sampled) / dt, this.speeds[0], this.speeds[1]]
        this.sampled = y
        this.moved = time
    }
    /** How fast UIScrollView lets go of a page: see BloodViewController.m. */
    letGo() { const [a, b, c] = this.speeds; return 0.25 * (0.2 * a + 0.8 * b) + 0.75 * (0.2 * b + 0.8 * c) }
    track(e, p) {
        const { origin } = this, dx = p.x - origin.x, dy = p.y - origin.y
        if (this.pans) { this.previous = p; this.pan(PanMove, p); return }
        if (this.sliding) { this.point(Move, p); return }
        if (!this.dragging && Math.hypot(dx, dy) > 7) {
            // A sideways drag belongs to the control under the finger, an up or down drag to the list.
            if (this.grabbed && Math.abs(dx) > Math.abs(dy)) { this.sliding = true; this.point(Move, p); return }
            clearTimeout(this.resting)
            if (this.pan(PanBegin, p)) return
            // A mouse has a wheel to scroll with. Held down, it only presses.
            if (this.mouse) { this.sliding = true; this.point(Move, p); return }
            this.dragging = true
            this.previous = p
            if (!this.caught) this.point(Blur, origin)
        }
        if (this.dragging) {
            const by = p.y - this.previous.y
            this.previous = p
            if (by) this.scroll(by)
        }
    }
    ended(e) {
        if (!this.finger || e.pointerId !== this.finger.pointerId) return
        // A move that no frame has taken yet still counts for the speed: with slow frames it is the newest there is.
        if (this.moving) this.follow()
        const still = e.timeStamp - this.moved, end = this.place(e)
        clearTimeout(this.resting)
        if (this.pans) { this.pan(PanEnd, end); this.pans = false; this.finger = null; this.previous = end; this.leave(); return }
        if (this.sliding || !this.dragging || end.y !== this.previous.y) this.track(e, end)
        if (this.pans) { this.pan(PanEnd, end); this.pans = false; this.finger = null; this.previous = end; this.leave(); return }
        if (!this.dragging && !this.caught) this.point(Up, end)
        this.finger = null
        if (this.mouse) this.previous = end
        if (this.dragging && still < 60 && Math.abs(this.letGo()) > 30) this.glide(this.letGo())
        else this.leave()
    }
    cancelled(e) {
        if (!this.finger || e.pointerId !== this.finger.pointerId) return
        clearTimeout(this.resting)
        this.moving = false
        if (this.pans) this.pan(PanCancel, this.previous)
        this.pans = false
        this.finger = null
        if (!this.caught) this.point(Blur, this.origin)
        this.leave()
    }

    /** Wheels jump and trackpads glide by themselves. Sideways, two fingers move what one would: a swiped row, the page to go back. */
    wheel(e) {
        if (e.ctrlKey || this.finger) return
        if (e.target.closest?.('[data-scrolls]')) return
        e.preventDefault()
        const line = e.deltaMode === 1 ? 20 : e.deltaMode === 2 ? this.height : 1, dx = -e.deltaX * line, dy = -e.deltaY * line, p = this.place(e), now = performance.now()
        const fresh = now - (this.wheeled ?? 0) > 140
        this.wheeled = now
        if (fresh) { this.over = false; this.pushed = 0 }
        if (this.wheeling || (fresh && Math.abs(dx) > Math.abs(dy))) {
            if (!this.wheeling) {
                this.coast = 0
                this.origin = p
                this.by = dx
                const begin = () => this.pan(PanBegin, { x: this.origin.x + Math.sign(dx) * Math.max(8, Math.abs(dx)), y: p.y })
                let taken = begin()
                // Going back starts at the screen's edge for a finger, and anywhere for two on a trackpad.
                if (!taken && dx > 0) { this.origin = { x: 1, y: p.y }; taken = begin() }
                this.wheeling = taken ? 'pans' : 'nothing'
            } else { this.by += dx; if (this.wheeling === 'pans') this.pan(PanMove, { x: this.origin.x + this.by, y: this.origin.y }) }
            clearTimeout(this.resting)
            this.resting = setTimeout(() => {
                if (this.wheeling === 'pans') this.pan(PanEnd, { x: this.origin.x + this.by, y: this.origin.y })
                this.wheeling = null
                this.pans = false
            }, 90)
            return
        }
        if (!dy) return
        this.origin = p
        // A notched wheel sends the same large step again and again. A push of v slides v / 2 far.
        if (e.deltaMode === 1 || (Math.abs(e.deltaY) >= 60 && Number.isInteger(e.wheelDeltaY / 120))) { this.glide((this.coast * dy > 0 ? this.coast : 0) + dy * 2); return }
        this.coast = 0
        // Past the end, what is left of a flick would hold the page there. Only a new push moves it again.
        if (this.over) { if (Math.abs(dy) <= Math.abs(this.pushed) * 1.3 + 1 && dy * this.pushed >= 0) { this.pushed = dy; return } this.over = false }
        this.pushed = dy
        this.scroll(dy)
        if (this.pastEnd) this.over = true
    }

    /** Whether something to press is there, by what a screen reader is told: a button, a field or a switch. */
    pressable(p) { return this.nodes.some((n) => n.role >= 7 && n.role <= 9 && p.x >= n.x && p.x < n.x + n.w && p.y >= n.y && p.y < n.y + n.h) }

    /** The hand over what can be pressed, as on any page. */
    pointer(p) {
        const over = this.nodes.findLast((n) => p.x >= n.x && p.x < n.x + n.w && p.y >= n.y && p.y < n.y + n.h)
        const cursor = !over || over.flags & 8 ? '' : over.role === 8 ? 'text' : over.role === 7 || over.role === 9 ? 'pointer' : ''
        if (cursor !== this.cursor) this.touch.style.cursor = this.cursor = cursor
    }

    // MARK: Keys and typing

    key(e) {
        if (e.isComposing || e.keyCode === 229) return
        if (modifiers.includes(e.key)) { if (!e.repeat) this.send(Mods, held(e), 0, 0); return }
        const typing = e.target === this.input, command = apple ? e.metaKey : e.ctrlKey
        let code = codeOf(e)
        // While typing, letters, arrows and the browser's own shortcuts belong to the text. So do those of the browser anywhere.
        if (typing && ![9, 13, 27, 0xF72C, 0xF72D].includes(code) && !(code < 127 && e.key.length === 1 && command && !'acvxzy'.includes(e.key.toLowerCase()))) return
        if (!code || code > 0xFFFF || e.altKey && e.key.length === 1) return
        if (command && 'rtwnlq0123456789+-=pfgj'.includes(e.key.toLowerCase())) return
        const mods = held(e) | (e.repeat ? 16 : 0)
        if (!command) e.preventDefault()
        this.send(Key, mods, code, 0)
    }

    /** A key or a modifier came up: what shows the keys held lets it go. */
    released(e) {
        if (e.isComposing || e.keyCode === 229) return
        if (modifiers.includes(e.key)) this.send(Mods, held(e), 0, 0)
        else if (codeOf(e)) this.send(KeyUp, held(e), codeOf(e), 0)
    }
    /** Blood's field is the truth, except for the selection right after the browser made an edit. */
    type(edited) {
        const { input } = this, text = this.fieldText
        if (text === null) return
        this.mirroring = true
        const switched = this.mirrored !== this.field
        // Which keys a phone shows, in the order of `ui.Keyboard`.
        const shows = ['text', 'numeric', 'decimal', 'email', 'url', 'tel'][this.fieldKeyboard] ?? 'text'
        if (this.input.inputMode !== shows) { this.input.inputMode = shows; this.input.autocapitalize = shows === 'email' || shows === 'url' ? 'none' : 'sentences' }
        let [start, end] = this.selection ?? [text.length, text.length]
        if (edited && !switched) {
            const tail = input.value.length - input.selectionEnd
            ;[start, end] = input.value === text ? [input.selectionStart, input.selectionEnd] : [Math.max(0, text.length - tail), Math.max(0, text.length - tail)]
        }
        if ((switched || input.value !== text) && !(this.composing && !switched)) input.value = text
        this.mirrored = this.field
        const box = this.nodes.find((n) => n.id === this.field)
        if (box) Object.assign(input.style, { left: `${box.x}px`, top: `${Math.min(box.y, this.height - 24)}px`, width: `${Math.max(1, box.w)}px`, height: `${Math.max(1, box.h)}px` })
        if (box?.label) input.setAttribute('aria-label', box.label)
        if (document.activeElement !== input) input.focus({ preventScroll: true })
        if (!this.composing && (input.selectionStart !== start || input.selectionEnd !== end)) input.setSelectionRange(Math.min(start, end), Math.max(start, end))
        this.mirroring = false
    }
    edited(composing) {
        this.composing = composing
        const text = this.input.value.replace(/[\r\n]+/g, ' '), data = this.encoder.encode(text)
        if (this.room && data.length > this.room) { this.input.value = this.fieldText ?? ''; return }
        this.send(composing ? Preedit : Commit, 0, 0, 0, data)
        this.selected()
    }
    selected() {
        const { input } = this
        if (this.mirroring || this.busy || this.composing || this.mirrored !== this.field || input.value !== this.fieldText) return
        const { selectionStart: a, selectionEnd: b } = input
        if (a !== this.selection?.[0] || b !== this.selection?.[1]) this.send(Select, 0, a, b)
    }
    /** Something else took the focus, or a phone's keyboard was put away. */
    left() {
        if (this.busy || this.mirroring || document.hidden || this.fieldText === null) return
        setTimeout(() => { if (document.activeElement !== this.input && document.activeElement !== this.touch && this.mirrored) { this.mirrored = 0n; this.send(Key, 0, keys.Enter, 0) } }, 0)
    }

    // MARK: Screen readers

    describe(at, count, bytes) {
        const view = new DataView(this.memory.buffer), text = (p, n) => n ? this.decoder.decode(new Uint8Array(this.memory.buffer, bytes + p, n)) : ''
        const read = (i) => {
            const p = at + i * 64, u = (o) => view.getUint32(p + o, true), f = (o) => view.getFloat32(p + o, true)
            return { id: view.getBigUint64(p, true), x: f(16), y: f(20), w: f(24), h: f(28), label: text(u(32), u(36)), value: text(u(40), u(44)), role: view.getUint8(p + 56), flags: view.getUint8(p + 57) }
        }
        // The focused field comes last and alone, without a size.
        if (count === 1) { const n = read(0); if (n.role === 8 && !n.w && !n.h) { this.field = n.id; this.fieldText = n.value; this.fieldKeyboard = view.getUint16(at + 58, true); return } }
        this.nodes = Array.from({ length: count }, (_, i) => read(i))
        clearTimeout(this.telling)
        this.telling = setTimeout(() => this.mirrorTree(), this.shown.size ? 80 : 0)
    }
    mirrorTree() {
        const seen = new Set()
        let last = null
        for (const n of this.nodes) {
            seen.add(n.id)
            let e = this.shown.get(n.id)
            if (!e) {
                e = element('div', 'position:absolute;left:0;top:0;overflow:hidden;', null)
                const act = (what) => this.send(Action, what, Number(BigInt.asIntN(32, n.id)), Number(BigInt.asIntN(32, n.id >> 32n)))
                e.addEventListener('click', () => act(e.getAttribute('role') === 'textbox' ? 2 : 1))
                // A screen reader moves a slider with the arrow keys.
                e.addEventListener('keydown', (k) => {
                    const what = { ArrowRight: 5, ArrowUp: 5, ArrowLeft: 4, ArrowDown: 4 }[k.key]
                    if (what && e.getAttribute('role') === 'slider') { act(what); k.preventDefault(); k.stopPropagation() }
                })
                this.shown.set(n.id, e)
            }
            if ((last ? last.nextSibling : this.tree.firstChild) !== e) this.tree.insertBefore(e, last ? last.nextSibling : this.tree.firstChild)
            last = e
            const key = JSON.stringify([n.x, n.y, n.w, n.h, n.label, n.value, n.role, n.flags])
            if (e.key === key) continue
            e.key = key
            e.style.transform = `translate(${n.x}px,${n.y}px)`
            e.style.width = `${n.w}px`
            e.style.height = `${n.h}px`
            const set = (name, v) => v === null || v === undefined ? e.removeAttribute(name) : e.setAttribute(name, v), adjusts = n.flags & 64, role = adjusts ? 'slider' : roles[n.role]
            set('role', role ?? null)
            if (role) { set('aria-label', n.label); if (e.textContent) e.textContent = '' } else if (e.textContent !== n.label) e.textContent = n.label
            e.style.color = 'transparent'
            set('aria-valuetext', n.value && n.role !== 8 ? n.value : null)
            if (n.value && role === 'button') set('aria-label', `${n.label}, ${n.value}`)
            set('aria-valuenow', adjusts ? parseFloat(n.value) || 0 : null)
            set('tabindex', adjusts ? '-1' : null)
            set('aria-checked', n.role === 9 ? String(!!(n.flags & 1)) : null)
            set('aria-pressed', n.role === 7 && n.flags & 16 ? String(!!(n.flags & 4)) : null)
            set('aria-disabled', n.flags & 8 ? 'true' : null)
            set('aria-expanded', n.flags & 2 ? 'true' : null)
        }
        for (const [id, e] of this.shown) if (!seen.has(id)) { e.remove(); this.shown.delete(id) }
    }
}
