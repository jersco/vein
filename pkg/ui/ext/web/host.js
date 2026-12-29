// Runs a Blood app in a web page: what pkg/ui/ext/ios/BloodViewController.m does on Apple devices, with the same events.
import { Fonts } from './text.js'
import { Renderer } from './render.js'
import { Native } from './native.js'
import { AddressBar } from './address.js'
import { Saved } from './saved.js'
import { localeLines } from './locale.js'
import { Fields } from './fields.js'

const LATER = 0x10000 // ui.ios.LATER: nothing to draw yet, the next refresh does
const Tick = 1, Resize = 2, Key = 7, Mods = 14, Preedit = 15, Commit = 16, Action = 17, KeyUp = 18
const Select = 256, Traits = 257, Answer = 258, Picture = 259, Family = 262, LocaleLines = 266, Away = 272
// Raw touches, which `ui.touch` in Blood makes presses, scrolls and pans of.
const Pinch = 263, Touch = 264, Wheel = 265
// ui.EV_CARRY and what happened.
const Carry = 271, CarryOver = 0, CarryAway = 1, CarryDrop = 2
const DownPhase = 0, MovePhase = 1, UpPhase = 2, CancelPhase = 3, HoverPhase = 4, MouseBit = 8, OtherButton = 32, MiddleButton = 64, Notched = 1
const WantsFrame = 1, WantsKeyboard = 2, Snapshot = 4, TookKey = 16, IfBound = 32, Pans = 32, FeelsTick = 64, FeelsKnock = 128, HasAddress = 1 << 25, TakesDrop = 1 << 26, FormSent = 1 << 28
// In `mods` of Return: the keyboard was put away. Of `Commit`: the browser filled the field `a` and `b` name.
const PutAway = 64, Fill = 1
// `way` of a node that is an input and not of the tree.
const Editor = 0xFFFFFFFF
const keys = { Escape: 27, Tab: 9, Enter: 13, ' ': 32, Backspace: 127, ArrowUp: 0xF700, ArrowDown: 0xF701, ArrowLeft: 0xF702, ArrowRight: 0xF703, Delete: 0xF728, Home: 0xF729, End: 0xF72B, PageUp: 0xF72C, PageDown: 0xF72D, ContextMenu: 0xF70D }
// F1 to F12, numbered as on a Mac. The Menu key is sent as Shift+F10, which asks for the same.
for (let n = 1; n <= 12; n += 1) keys['F' + n] = 0xF703 + n
const roles = { 3: 'list', 4: 'listitem', 5: 'heading', 7: 'button', 8: 'textbox', 9: 'switch', 10: 'dialog', 12: 'radio', 13: 'img', 14: 'checkbox', 15: 'button' }
const modifiers = ['Meta', 'Shift', 'Alt', 'Control']
const codeOf = (e) => keys[e.key] ?? (e.key.length === 1 ? e.key.toLowerCase().charCodeAt(0) : 0)
// The letter a US keyboard has where the key is, for keys that go by their place (`drive.blood`): 0 where there is none.
const placeOf = (e) => /^Key[A-Z]$/.test(e.code) ? e.code.charCodeAt(3) + 32 : 0
// `HostEvent.mods`: command, shift, option and, on Apple's keyboards, control.
const held = (e) => ((apple ? e.metaKey : e.ctrlKey) ? 1 : 0) | (e.shiftKey ? 2 : 0) | (e.altKey ? 4 : 0) | (apple && e.ctrlKey ? 8 : 0)
const Keys = 20 // `ui.touch.KEYS`: where `held` goes in a touch's `mods`
const Ticks = 1 << 13, TICK = 4.000244140625 // `ui.touch.TICKS`, and the step a browser makes of a Mac's wheel
const fixed = (x) => Math.round(x * 16)
const same = (a, b) => a.length === b.length && a.every((x, i) => x === b[i])
const apple = /Mac|iPhone|iPad/.test(navigator.platform)
const element = (kind, css, parent) => { const e = document.createElement(kind); e.style.cssText = css; parent?.append(e); return e }
const fill = 'position:absolute;inset:0;'
// What a dragged thing of a type is, by the names `files.pick` uses, and the type itself.
const wider = { image: 'public.image', video: 'public.movie', audio: 'public.audio', text: 'public.text' }
// What a page or a file's name says cannot pass for one more thing.
const plain = (words) => words.replace(/[\u001E\u001F]/g, '')
const conforms = (type) => [type, wider[type.split('/')[0]], 'public.item', 'public.data'].filter(Boolean).join(' ')

export class BloodView {
    /**
     * `box` is the element to fill. `config` comes from the build: name, bundle, font, version.
     * `plugins` are the app's native plugins by name.
     */
    constructor(box, { config, symbols, plugins, whole = false }) {
        this.box = box
        // Whether the app is the page, not a part of one.
        this.whole = whole
        this.config = config
        // Read while the app's code is still on its way.
        // The share screen keeps its own, or it would write over the app's.
        this.store = new Saved(config.sharing ? `${config.bundle}.share` : config.bundle, () => {
            if (this.broken || !this.handle) return null
            try { return this.saved() } catch (error) { this.fail(error); return null }
        })
        this.restored = this.store.read()
        this.encoder = new TextEncoder()
        this.decoder = new TextDecoder()
        if (getComputedStyle(box).position === 'static') box.style.position = 'relative'
        box.style.overflow = 'hidden'
        // From back to front: views of the page, what Blood draws, what screen readers see, and an empty layer on top that takes touches.
        this.views = element('div', fill, box)
        this.canvas = element('canvas', 'position:absolute;left:0;top:0;pointer-events:none;', box)
        this.tree = element('div', `${fill}pointer-events:none;overflow:hidden;`, box)
        // Screen readers say each line added to one of these: what waits its turn, and what is urgent.
        this.aloud = ['polite', 'assertive'].map((how) => { const e = element('div', 'position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap;', box); e.setAttribute('aria-live', how); return e })
        this.touch = element('div', `${fill}touch-action:none;-webkit-tap-highlight-color:transparent;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;outline:none;`, box)
        this.touch.tabIndex = 0
        this.touch.setAttribute('aria-hidden', 'true')
        this.insets = element('div', 'position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left);', box)
        // The browser's input session: see `fields.js`.
        this.fields = new Fields(box, { key: (e) => this.key(e), edited: (composing) => this.edited(composing), left: () => this.left(), fill: (id, text) => this.fill(id, text), touched: (id) => this.touchedField(id) })

        this.fonts = new Fonts(config.font, config.families)
        this.native = new Native(this, plugins)
        this.nodes = []
        this.shown = new Map()
        this.covered = 0
        // Moving pictures: the size Blood knows of each, the ones that differ now, and one with a frame not on screen yet.
        this.sizes = new Map()
        this.grew = new Map()
        this.newest = 0
        // The fingers that are down, by the browser's numbers, each with Blood's number for it and where it was last.
        this.fingers = new Map()
        this.counted = 0
        // The newest time given to Blood, when the refresh being drawn is seen (0 between refreshes), and when the last one began.
        this.stamp = this.shows = this.refreshed = 0
        this.refresh = 1000 / 60
        const asset = (name) => this.native.files.find(`asset:${name}`).then((found) => found?.arrayBuffer())
        this.renderer = new Renderer(this.canvas, this.fonts, symbols, { again: () => this.redraw(), asset, failed: (file, error) => this.without(file, error), arrives: (here, all) => this.send(259, LATER, here, all), amiss: (words) => this.amiss(words) })
        this.canvas.addEventListener('webglcontextlost', (e) => e.preventDefault())
        this.canvas.addEventListener('webglcontextrestored', () => { this.renderer.pictures.clear(); this.renderer.setup(); this.renderer.doors?.lost(); this.renderer.losses++; this.native.reload(); this.redraw() })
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
            blood_ui_a11y_update: (_, nodes, count, _removed, _n, bytes, size) => { this.describe(nodes >>> 0, Number(count), bytes >>> 0, Number(size)); return 1n },
            // Kind 2 is for whoever is building the app, 3 is urgent.
            blood_ui_a11y_announce: (_, p, n, kind) => {
                const said = words(Number(p), Number(n))
                if (Number(kind) === 2) { console.warn(`Blood: ${said}`); this.tell?.(said) } else {
                    const line = element('div', '', this.aloud[Number(kind) === 3 ? 1 : 0])
                    line.textContent = said
                    setTimeout(() => line.remove(), 10000)
                }
                return 1n
            },
            blood_ui_door: (_, op, id, data, length) => {
                this.renderer.door(Number(op), id, new Uint8Array(this.memory.buffer, Number(data) >>> 0, Number(length)).slice())
                return BigInt(this.renderer.losses) | BigInt(this.renderer.chip) << 32n | BigInt(Math.round(this.renderer.scale * 16)) << 48n
            },
            blood_ui_set_ime_cursor: (_, at) => { const c = new Uint32Array(this.memory.buffer, (at >>> 0) + 16, 2); this.selection = [c[0], c[1]]; return 1n },
            blood_ui_present_frame: (_, quads, quadCount, tris, triCount, icons, iconCount, runs, runCount, text, textSize, strokes, strokeCount, images, imageCount, clips, clipCount, flags) => {
                const began = performance.now()
                const a = { quads, quadCount, tris, triCount, icons, iconCount, runs, runCount, text, textSize, strokes, strokeCount, images, imageCount, clips, clipCount }
                for (const k in a) a[k] >>>= 0
                this.ground(a.quads, a.quadCount)
                this.newest = 0
                // Where only the doors changed (ios/surface.blood) the last frame serves again.
                this.renderer.timed(() => { if (!(Number(flags) & 0x1000 && this.renderer.repeat())) this.renderer.present(this.memory.buffer, a) })
                this.drawing = performance.now() - began
                // For how long a start takes: `vein measure APP web` reads it.
                if (!this.drawn) { this.drawn = true; performance.mark('blood:frame') }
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
        // Half floats, already as a screen shows them.
        const value = (h) => { const e = h >> 10 & 31, m = h & 1023; return Math.round(255 * Math.min(1, e ? (1 + m / 1024) * 2 ** (e - 15) : m * 2 ** -24)) }
        const css = `rgb(${value(half[0])} ${value(half[1])} ${value(half[2])})`
        // The body lies over the document, and is what Safari colors the edges of an iPhone's screen by.
        if (this.whole) document.documentElement.style.background = document.body.style.background = css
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
        this.open(await this.restored)
        this.listen()
        // An app that is only a part of a page leaves the page's address alone.
        if (this.whole) this.bar = new AddressBar(this)
        this.measure()
        this.native.start()
        // After the app and its modules listen, so that what they do as the page is left is in what is written then.
        this.store.watch()
        this.touch.focus({ preventScroll: true })
    }
    adopt(code) {
        // The share screen is in the same program as the app, under names of its own.
        const theirs = this.config.sharing ? Object.entries(code).filter(([name]) => name.startsWith('blood_share_')) : []
        this.code = theirs.length ? { ...code, ...Object.fromEntries(theirs.map(([name, f]) => [name.replace('blood_share_', 'blood_ios_'), f])) } : code
        this.memory = code.memory
        code.__wasm_call_ctors?.()
    }
    open(data) {
        const [p, n] = this.lend(data)
        try { this.handle = this.code.blood_ios_open(p, n) } catch (error) { throw new Error(this.stopped() ?? String(error?.message ?? error), { cause: error }) }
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
        // Room for what it was last time, so that `App.save` is asked once.
        for (let room = this.largest ?? 8192; ;) {
            const p = this.code.blood_alloc(room, 1) >>> 0, n = Number(this.code.blood_ios_snapshot(this.handle, p, room))
            const data = n <= room ? new Uint8Array(this.memory.buffer, p, n).slice() : null
            this.code.blood_free(p, room)
            this.largest = Math.max(8192, n + (n >> 3))
            if (data) return data
            room = this.largest
        }
    }

    listen() {
        const { touch } = this, on = (e, name, f, o) => e.addEventListener(name, f, o)
        on(touch, 'pointerdown', (e) => { this.reading = false; this.began(e) })
        on(touch, 'pointermove', (e) => this.went(e))
        on(touch, 'pointerup', (e) => this.ended(e))
        on(touch, 'pointercancel', (e) => this.ended(e, CancelPhase))
        on(touch, 'pointerleave', () => { if (!this.fingers.size) this.send(Touch, HoverPhase | MouseBit, fixed(-1), fixed(-1), undefined, performance.now()) })
        // Every place a finger moves arrives with the frame it is drawn in. Without this, phones scroll or select instead.
        on(touch, 'touchstart', (e) => e.preventDefault(), { passive: false })
        // The browser's own menu would lie over the app's.
        on(touch, 'contextmenu', (e) => e.preventDefault())
        // Nor does the middle button scroll the page by itself: it drags what is zoomed.
        on(touch, 'mousedown', (e) => e.button === 1 && e.preventDefault())
        on(this.box, 'wheel', (e) => this.wheel(e), { passive: false })
        // Safari's own words for two fingers on a trackpad. A phone's fingers are heard as touches.
        for (const [phase, name] of ['gesturestart', 'gesturechange', 'gestureend'].entries()) on(this.box, name, (e) => this.gesture(phase, e))
        on(touch, 'keydown', (e) => { this.reading = false; this.key(e) })
        on(window, 'keyup', (e) => this.released(e))
        // Files, links and words dragged in from outside. Beside the app, where it is the page, is the app's too.
        const page = this.whole ? window : this.box
        on(page, 'dragenter', (e) => this.over(e))
        on(page, 'dragover', (e) => this.over(e))
        on(page, 'dragleave', (e) => { if (!e.relatedTarget || !(this.whole || this.box.contains(e.relatedTarget))) this.send(Carry, CarryAway, 0, 0) })
        on(page, 'drop', (e) => this.dropped(e))
        // Another window has the keyboard now, and will hear the keys come up instead.
        on(window, 'blur', () => { this.send(Mods, 0, 0, 0); this.send(KeyUp, 0, 0, 0); this.behind = true; this.sendTraits(0) })
        on(window, 'focus', () => { this.behind = false; this.sendTraits(0) })
        on(document, 'selectionchange', () => { if (document.activeElement === this.input) this.selected() })
        new ResizeObserver(() => this.measure()).observe(this.box)
        on(window.visualViewport ?? window, 'resize', () => this.measure())
        on(window.visualViewport ?? window, 'scroll', () => this.measure())
        for (const q of ['(prefers-color-scheme: dark)', '(prefers-reduced-motion: reduce)', '(pointer: fine)']) on(matchMedia(q), 'change', () => this.sendTraits(0))
        on(window, 'languagechange', () => { this.localeTold = 0; this.sendTraits(0) })
        const density = () => on(matchMedia(`(resolution: ${devicePixelRatio}dppx)`), 'change', () => { this.measure(); density() }, { once: true })
        density()
        on(document, 'visibilitychange', () => {
            // What was in view is gone for `View.on_visible`, while the app still hears of it.
            if (document.hidden) { this.send(Away, 1, 0, 0); this.letGo() }
            this.suspended = document.hidden
            if (!document.hidden) { this.send(Away, LATER, 0, 0); this.redraw() }
        })
        document.fonts?.addEventListener?.('loadingdone', () => { this.fonts.metrics.clear(); this.fonts.widths.clear(); this.renderer.bitmaps.clear(); this.renderer.wrapped.clear(); this.redraw() })
    }

    // MARK: Dragged in from outside

    /** What is held, as far as a browser tells before it is let go: each thing's letter and types. */
    held(e) {
        const types = [...e.dataTransfer.types], files = [...e.dataTransfer.items].filter((i) => i.kind === 'file')
        if (files.length || types.includes('Files')) return (files.length ? files : [{ type: '' }]).map((i) => ['f', conforms(i.type)])
        if (types.includes('text/uri-list')) return [['l', 'public.url']]
        return types.includes('text/plain') ? [['w', 'public.plain-text']] : []
    }

    carry(phase, e, things) {
        const at = this.place(e), text = things.map(([sort, types, value = '']) => `${plain(sort + ' ' + types)}\u001F${plain(value)}`).join('\u001E')
        return this.send(Carry, phase, fixed(at.x), fixed(at.y), this.encoder.encode(text))
    }

    over(e) {
        const things = this.held(e)
        if (!things.length) return
        this.takes = false
        this.carry(CarryOver, e, things)
        // Words that nothing here takes may be for one of the page's own fields.
        if (!this.takes && things[0][0] === 'w') return
        // Left to itself the browser opens a file or a link that is dropped on the page.
        e.preventDefault()
        const allowed = e.dataTransfer.effectAllowed
        e.dataTransfer.dropEffect = !this.takes ? 'none' : allowed === 'link' || allowed === 'move' ? allowed : 'copy'
    }

    async dropped(e) {
        const sort = this.held(e)[0]?.[0]
        if (!sort || (sort === 'w' && !this.takes)) return
        e.preventDefault()
        // All of the event's data is read before anything is awaited: the browser takes it away after.
        const at = { clientX: e.clientX, clientY: e.clientY }, data = e.dataTransfer
        let things
        if (sort === 'l') things = [['l', 'public.url', data.getData('text/uri-list').split(/\r?\n/).find((l) => l && !l.startsWith('#')) ?? '']]
        else if (sort === 'w') things = [['w', 'public.plain-text', data.getData('text/plain')]]
        else {
            // A folder is no file.
            const files = [...data.items].filter((i) => i.kind === 'file' && !i.webkitGetAsEntry?.()?.isDirectory).map((i) => i.getAsFile()).filter(Boolean)
            things = (await Promise.all(files.map(async (f) => {
                const path = `tmp:dropped/${Math.random().toString(36).slice(2, 10)}/${plain(f.name)}`
                // One the browser has no room for is left out.
                try { await this.native.files.write(path, f) } catch (error) { return this.amiss(`A dropped file could not be kept: ${error.message}`, error) }
                return ['f', conforms(f.type), path]
            }))).filter(Boolean)
        }
        this.carry(CarryDrop, at, things)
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
        if (this.fingers.size) this.letGo()
        this.canvas.style.width = `${width}px`
        this.canvas.style.height = `${full}px`
        this.renderer.resize(width, full, scale)
        this.sendTraits(4)
        // The address before the size, so that the first picture is of the page it names.
        this.bar?.start()
        this.send(Resize, 0, fixed(width), fixed(this.height))
        // Moved out of view by the browser to show the invisible input. Blood scrolls to the field itself.
        if (covered && this.whole) scrollTo(0, 0)
    }

    sendTraits(more) {
        const dark = matchMedia('(prefers-color-scheme: dark)').matches, pad = getComputedStyle(this.insets), px = (v) => Math.round(parseFloat(v) || 0)
        const text = parseFloat(getComputedStyle(document.documentElement).fontSize) / 16 || 1
        this.tellFamilies()
        this.tellLocale()
        const bottom = this.covered ? 0 : px(pad.paddingBottom) & 0x7FFF
        this.send(Traits, dark | (this.covered > 0) << 1 | matchMedia('(prefers-reduced-motion: reduce)').matches << 3 | matchMedia('(pointer: fine)').matches << 4 | this.behind << 7 | more | (px(pad.paddingLeft) & 0xFF) << 8 | (px(pad.paddingRight) & 0xFF) << 16, Math.round(text * 1000), bottom << 16 | px(pad.paddingTop) & 0xFFFF)
    }

    /** Which font family of app.json has which number, so that `vein.family("Name")` finds its faces. */
    tellFamilies() {
        for (const [index, name] of (this.config.families ?? []).entries()) {
            // `ui.ios.family_key`: FNV-1a of the name.
            let key = 0x811C9DC5
            for (const byte of this.encoder.encode(name)) key = Math.imul(key ^ byte, 0x01000193)
            this.send(Family, index | LATER, key & 0x7FFFFFFF, 0)
        }
    }

    /** How the owner writes numbers and dates: said once to each handle of Blood's, and again when it changes. */
    tellLocale() {
        if (this.localeTold !== this.handle && this.send(LocaleLines, LATER, 0, 0, this.encoder.encode(localeLines(this.config.languages)))) this.localeTold = this.handle
    }

    // MARK: Events

    /** Sends an event and draws what changed. False when Blood cannot take one now. */
    /** `at` is a finger's own time, for a raw touch. Other events happen when the frame they lead to is shown. */
    send(kind, mods, a, b, data, at) {
        if (this.broken || !this.handle || this.busy || !this.width || (this.suspended && kind !== Answer)) return false
        this.busy = true
        const [p, n] = data?.length ? this.lend(data) : [0, 0]
        // An event's time is taken only where it is on the page's clock. Safari's engine has been seen to stamp a mouse's
        // events with the seconds since 2001: given to Blood, everything that moves would stand still from then on.
        const began = performance.now(), now = Math.abs(at - began) < 60000 ? at : (this.stamp = Math.max(this.stamp, this.shows || began))
        let wants = 0, wait = 0
        this.field = 0n
        this.fieldText = null
        this.editing = null
        this.drawing = 0
        try {
            const answer = this.code.blood_ios_event(this.handle, kind, mods, a, b, BigInt(Math.round(now * 1e6)), matchMedia('(prefers-reduced-motion: reduce)').matches ? 1 : 0, p, n)
            // What is asked, and above it how long until the next timer.
            wants = Number(answer & 0xFFFFFFFFn)
            wait = Number(answer >> 32n)
            this.took = (wants & TookKey) !== 0
            this.takes = (wants & TakesDrop) !== 0
            this.free(p, n)
        } catch (error) {
            this.busy = false
            this.fail(error)
            return false
        }
        this.busy = false
        this.timed?.(performance.now() - began, this.drawing, kind)
        // While nothing moves, a timer is waited for without refreshes.
        clearTimeout(this.due)
        if (wants & WantsFrame) this.wake()
        else if (wait) this.due = setTimeout(() => this.wake(), wait)
        if (wants & (FeelsTick | FeelsKnock) && this.felt) navigator.vibrate?.(wants & FeelsKnock ? 14 : 4)
        // What the person did, and sees the end of, is kept at once; what the app does by itself waits its turn.
        if (wants & Snapshot) this.store.changed(kind === Key || kind === Commit || kind === Action || kind === Touch && (mods & 7) === UpPhase)
        if (wants & HasAddress) this.bar?.take()
        this.room = wants >>> 8 & 0xFFFF
        this.pans = (wants & Pans) !== 0
        if (wants & FormSent) this.fields.sent()
        if (wants & WantsKeyboard) this.type((kind === Commit && !(mods & Fill)) || kind === Preedit)
        // The inputs go whether or not the focus is still in one: a keyboard that was put away has left them already.
        else if (this.fields.all.size) {
            this.mirrored = 0n
            if (this.fields.owns(document.activeElement)) this.touch.focus({ preventScroll: true })
            this.fields.clear()
        }
        this.native.flush()
        return true
    }

    /** A plugin that listens for `blood-stopped` on the window is told, such as one that keeps a record. Not under `vein dev`. */
    record(words) {
        const { bundle, version, dev } = this.config
        if (!dev) globalThis.dispatchEvent(new CustomEvent('blood-stopped', { detail: { bundle, version, words } }))
    }

    /** What Blood says of where it stopped, or null when it did not. */
    stopped() {
        const p = this.code.__blood_last_trap_ptr?.() >>> 0
        if (!p) return null
        const [kind, , at, size] = new Uint32Array(this.memory.buffer, p, 4)
        if (!kind && !size) return null
        this.record(`trap: ${kind}`)
        return `Blood stopped${size && at + size <= this.memory.buffer.byteLength ? ` in ${this.decoder.decode(new Uint8Array(this.memory.buffer, at, size))}` : ''} (trap ${kind})`
    }

    /** Blood's code stopped in the middle of something, so nothing it holds can be trusted any more. */
    fail(error) {
        this.broken = true
        const words = this.stopped() ?? String(error?.message ?? error)
        console.error(words, error)
        if (this.failed) { this.failed(words); return }
        const note = element('div', `${fill}z-index:9;display:grid;place-content:center;gap:16px;text-align:center;padding:24px;font:17px system-ui;background:Canvas;color:CanvasText;`, this.box)
        const say = element('div', '', note), again = element('button', 'font:inherit;padding:10px 20px;justify-self:center;', note)
        say.textContent = this.config.stopped
        again.textContent = this.config.startAgain
        // A screen reader says the words as the button takes the focus. It reads nothing behind an app that fills the page.
        for (const [name, value] of [['role', 'alertdialog'], ['aria-modal', this.whole], ['aria-label', this.config.stopped]]) note.setAttribute(name, value)
        again.onclick = () => location.reload()
        again.focus()
    }

    /** A part of the page's own code did not come, or does not run: a stop like Blood's, so it is said and not left empty. */
    without(file, error) {
        if (this.broken) return
        this.record(`${file}: ${error.name}`)
        this.fail(new Error(`${file}: ${error.message}`, { cause: error }))
    }

    /** Something of the page did not work and the app goes on: said in the console, and on the page under `vein dev`. */
    amiss(words, error) {
        console.error(`Blood: ${words}`, error ?? '')
        this.tell?.(words)
    }

    wake() {
        if (this.waiting) return
        this.waiting = true
        // Asked for while a refresh is drawn, this is the very next one.
        const next = this.shows > 0
        requestAnimationFrame((at) => {
            this.waiting = false
            this.shows = this.seenAt(at, next)
            this.showFresh()
            this.tock(at)
            this.shows = 0
        })
    }
    /** When the screen shows what is drawn in the refresh that began at `at`: one refresh later. What moves is placed
     *  for that moment, so it steps evenly however late in the refresh its turn comes. */
    seenAt(at, next) {
        const gap = at - this.refreshed
        this.refreshed = at
        // Shorter gaps count for more, as a longer one can be a refresh that was missed. Neither is taken whole: after a
        // late refresh comes a short one, which would move everything that glides by the difference. A longer gap counts
        // only between a refresh and the very next one: a finger that moves may ask for every other one.
        if (gap > 3 && gap < 40 && (next || gap < this.refresh)) this.refresh += (gap - this.refresh) * (gap < this.refresh ? 0.2 : 0.05)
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
    tock() { this.send(Tick, 0, fixed(this.width), fixed(this.height)) }

    // MARK: Fingers and mice
    // Where they are and when, and no more: what that means is decided in Blood (`ui.touch`).

    place(e) { const b = this.touch.getBoundingClientRect(); return { x: e.clientX - b.left, y: e.clientY - b.top } }
    touched(phase, number, mouse, p, at, keys = 0) { this.send(Touch, (phase | (mouse ? MouseBit : 0) | number << 8 | keys << Keys) >>> 0, fixed(p.x), fixed(p.y), undefined, at) }
    /** Takes every finger away, and stops a page that is still gliding. */
    letGo() {
        for (const f of this.fingers.values()) this.touched(CancelPhase, f.number, f.mouse, f, performance.now())
        if (!this.fingers.size) this.touched(CancelPhase, 0, false, { x: 0, y: 0 }, performance.now())
        this.fingers.clear()
    }

    began(e) {
        // The right button, or ctrl and the click on a Mac, asks for what holding shows. The middle one only drags.
        const asked = e.button === 0 && e.ctrlKey && e.pointerType === 'mouse' && /Mac/.test(navigator.platform)
        const other = e.button === 2 || asked ? OtherButton : e.button === 1 ? MiddleButton : 0
        if ((e.button > 0 && !other) || this.fingers.has(e.pointerId)) return
        // The input keeps the focus, and with it the keyboard, until Blood says otherwise. So does a native text field
        // while the press is on something to press.
        e.preventDefault()
        const ours = this.fields.owns(document.activeElement)
        const p = this.place(e), writing = !ours && (/^(TEXTAREA|INPUT)$/.test(document.activeElement?.tagName) || !!document.activeElement?.isContentEditable)
        if (!ours && !(writing && this.pressable(p))) this.touch.focus({ preventScroll: true })
        this.touch.setPointerCapture?.(e.pointerId)
        const mouse = e.pointerType === 'mouse', number = this.fingers.size ? this.counted = this.counted % 255 + 1 : (this.counted = 0)
        this.fingers.set(e.pointerId, { number, mouse, ...p })
        this.felt = e.pointerType === 'touch'
        // The control key that made a right click of it is not held with it.
        this.touched(DownPhase | other, number, mouse, p, e.timeStamp, asked ? held(e) & ~8 : held(e))
    }
    went(e) {
        const f = this.fingers.get(e.pointerId)
        if (!f) {
            if (e.pointerType !== 'mouse') return
            const p = this.place(e)
            this.touched(HoverPhase, 0, true, p, e.timeStamp)
            this.pointer(p)
            return
        }
        // Every place since the last one, each with its time.
        const all = e.getCoalescedEvents?.()
        for (const one of all?.length ? all : [e]) {
            Object.assign(f, this.place(one))
            this.touched(MovePhase, f.number, f.mouse, f, one.timeStamp, held(e))
        }
    }
    ended(e, phase = UpPhase) {
        const f = this.fingers.get(e.pointerId)
        if (!f) return
        this.fingers.delete(e.pointerId)
        this.touched(phase, f.number, f.mouse, this.place(e), e.timeStamp, held(e))
    }

    /** Wheels jump and trackpads glide by themselves. */
    wheel(e) {
        if (this.fingers.size) return
        if (e.target.closest?.('[data-scrolls]')) return
        // The wheel with Ctrl or Command down is a pinch; with Command, where nothing is pinched, it is a wheel.
        const line = e.deltaMode === 1 ? 20 : e.deltaMode === 2 ? this.height : 1, p = this.place(e)
        // A mouse's wheel on a Mac sends one small step many times over, in exact ticks of it. A fast turn is many ticks in
        // one event, which may look like whole wheel steps as well: ticks are asked for first.
        const ticks = e.deltaMode === 0 && e.deltaY !== 0 && Math.abs(e.deltaY / TICK - Math.round(e.deltaY / TICK)) < 1e-6
        // A notched wheel says so by its lines or its wheel steps, whatever the pixels of one event are.
        const stepped = (by, wheel) => wheel != null && Math.abs(by) >= 60 && Number.isInteger(wheel / 120)
        const notched = !ticks && (e.deltaMode === 1 || e.deltaMode === 2 || stepped(e.deltaY, e.wheelDeltaY) || (!e.deltaY && stepped(e.deltaX, e.wheelDeltaX)))
        if ((e.ctrlKey || e.metaKey) && (this.wheelPinch(e) || e.ctrlKey)) return
        e.preventDefault()
        // The bit over the place across is for Ctrl or Command held, which here is a pinch already.
        const at = (v) => Math.max(0, Math.min(v | 0, 0x1FFF))
        this.send(Wheel, (((notched ? Notched : 0) << 28) | at(p.x) << 14 | (ticks ? Ticks : 0) | at(p.y)) >>> 0, fixed(-e.deltaX * line), fixed(-e.deltaY * line), undefined, e.timeStamp)
    }

    /** What two fingers on a screen would say (`gesture.blood`): `scale` times as far apart as when they began.
     *  Answers whether something is pinched. Where nothing is, the browser zooms its page, unless app.json says
     *  `"page_zoom": false`: then the pinch is for what is in the middle of the page, and the page keeps its size. */
    pinch(phase, e, scale, turn = 0) {
        if (phase === 0) this.pinchAt = null
        const p = this.pinchAt ?? this.place(e), at = (v) => Math.max(0, Math.min(fixed(v), 0xFFFF))
        const much = Math.min(Math.round(scale * 4096), 0x0FFFFFFF)
        this.send(Pinch, ((phase << 28) | much) >>> 0, Math.round(turn * 4096), ((at(p.x) << 16) | at(p.y)) >>> 0, undefined, e.timeStamp)
        if (phase > 0 || this.pans || this.config.page_zoom !== false) return this.pans
        // What was begun over a button or a menu, begins again over the middle.
        this.pinchAt = { x: this.width / 2, y: this.height / 2 }
        this.send(Pinch, much, 0, ((at(this.pinchAt.x) << 16) | at(this.pinchAt.y)) >>> 0, undefined, e.timeStamp)
        return this.pans
    }

    /** A trackpad's pinch, or the wheel with Ctrl down. Neither says when it ends, so a pause ends it. */
    wheelPinch(e) {
        const now = this.pinched ??= { scale: 1, taken: this.pinch(0, e, 1) }
        clearTimeout(now.end)
        now.end = setTimeout(() => { this.pinched = null; if (now.taken) this.pinch(2, e, now.scale) }, 200)
        if (!now.taken && this.config.page_zoom !== false) return false
        e.preventDefault()
        if (!now.taken) return true
        const step = Math.max(-50, Math.min(e.deltaY * (e.deltaMode === 1 ? 20 : 1), 50))
        now.scale *= Math.exp(-step / 100)
        this.pinch(1, e, now.scale)
        return true
    }

    /** Command (or Ctrl) with + or -, where the page may not be zoomed: the same way in or out over the middle, in a glide.
     *  With 0 the browser puts its own size right, as it may have been changed before. */
    keyZoom(e) {
        const way = ['+', '='].includes(e.key) ? -1 : e.key === '-' ? 1 : 0
        if (!way) return false
        e.preventDefault()
        const b = this.box.getBoundingClientRect(), left = (n) => {
            this.wheelPinch({ clientX: b.left + this.width / 2, clientY: b.top + this.height / 2, deltaY: way * 4, deltaMode: 0, timeStamp: performance.now(), preventDefault() {} })
            if (n > 1) requestAnimationFrame(() => left(n - 1))
        }
        left(8)
        return true
    }

    gesture(phase, e) {
        if (phase === 0) this.gesturing = !this.fingers.size && this.pinch(0, e, 1)
        if (this.config.page_zoom === false) e.preventDefault()
        if (!this.gesturing) return
        e.preventDefault()
        if (phase > 0) this.pinch(phase, e, e.scale, e.rotation)
    }

    /** Whether something to press is there, by what a screen reader is told: a button, a field or a switch. */
    pressable(p) { return this.nodes.some((n) => n.role >= 7 && n.role <= 9 && p.x >= n.x && p.x < n.x + n.w && p.y >= n.y && p.y < n.y + n.h) }

    /** The hand over what can be pressed, as on any page. */
    pointer(p) {
        const over = this.nodes.findLast((n) => n.role !== 15 && p.x >= n.x && p.x < n.x + n.w && p.y >= n.y && p.y < n.y + n.h)
        const cursor = !over || over.flags & 8 ? '' : over.role === 8 ? 'text' : over.role === 7 || over.role === 9 || over.role === 12 || over.role === 14 ? 'pointer' : ''
        if (cursor !== this.cursor) this.touch.style.cursor = this.cursor = cursor
    }

    // MARK: Keys and typing

    key(e) {
        if (e.isComposing || e.keyCode === 229) return
        if (modifiers.includes(e.key)) { if (!e.repeat) this.send(Mods, held(e), 0, 0); return }
        const typing = this.fields.owns(e.target), command = apple ? e.metaKey : e.ctrlKey
        if (command && this.config.page_zoom === false && this.keyZoom(e)) return
        let code = codeOf(e)
        // While typing, letters belong to the text, and so do arrows and backspace: plain up, down and backspace unless
        // the app has bound them. With a modifier they move and delete by words and lines, which stays.
        const unless = typing && [127, 0xF700, 0xF701].includes(code) && !(e.metaKey || e.ctrlKey || e.altKey || e.shiftKey)
        if (typing && !unless && ![9, 13, 27, 0xF72C, 0xF72D].includes(code) && !(code < 127 && e.key.length === 1 && command && !'acvxzy'.includes(e.key.toLowerCase()))) return
        if (!code || code > 0xFFFF || e.altKey && e.key.length === 1) return
        const mods = held(e) | (e.repeat ? 16 : 0) | (unless ? IfBound : 0) | (e.key === 'ContextMenu' ? 2 : 0)
        // The browser loses a shortcut of its own (find, print, reload) only while the app has that one bound.
        this.took = false
        this.send(Key, mods, code, placeOf(e))
        // So is its menu, on Shift+F10 and the Menu key, and F5 and its like.
        if (this.took || !command && !unless && !(code >= 0xF704 && code <= 0xF70F)) e.preventDefault()
    }

    /** A key or a modifier came up: what shows the keys held lets it go. */
    released(e) {
        if (e.isComposing || e.keyCode === 229) return
        // The browser has moved its caret and may not have said so yet, and what follows writes Blood's back over it.
        if (document.activeElement === this.input) this.selected()
        if (modifiers.includes(e.key)) this.send(Mods, held(e), 0, 0)
        else if (codeOf(e)) this.send(KeyUp, held(e), codeOf(e), placeOf(e))
    }
    /** Blood's field is the truth, except for the selection right after the browser made an edit. */
    type(edited) {
        const text = this.fieldText
        if (text === null) return
        this.mirroring = true
        const switched = this.mirrored !== this.field
        if (switched && this.composing) {
            // A word still being put together is the other field's. It goes there, read before that input is written.
            const left = this.mirrored, word = this.input.value
            if (left) queueMicrotask(() => this.fill(left, word))
            this.composing = false
        }
        const input = this.fields.show(this.editing, this.height)
        let [start, end] = this.selection ?? [text.length, text.length]
        if (edited && !switched) {
            const tail = input.value.length - input.selectionEnd
            ;[start, end] = input.value === text ? [input.selectionStart, input.selectionEnd] : [Math.max(0, text.length - tail), Math.max(0, text.length - tail)]
        }
        if ((switched || input.value !== text) && !this.composing) input.value = text
        this.mirrored = this.field
        this.mirroredText = text
        this.fields.focus()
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
    get input() { return this.fields.active }
    fill(id, text) { this.send(Commit, Fill, Number(BigInt.asIntN(32, id)), Number(BigInt.asIntN(32, id >> 32n)), this.encoder.encode(text)) }
    touchedField(id) { this.send(Action, 2, Number(BigInt.asIntN(32, id)), Number(BigInt.asIntN(32, id >> 32n))) }
    selected() {
        const { input } = this
        // By what was last mirrored: a tick that drew nothing told nothing of the field.
        if (this.mirroring || this.busy || this.composing || !this.mirrored || input.value !== this.mirroredText) return
        const { selectionStart: a, selectionEnd: b } = input
        if (a !== this.selection?.[0] || b !== this.selection?.[1]) this.send(Select, 0, a, b)
    }
    /** Something else took the focus, or a phone's keyboard was put away. */
    left() {
        // Not by what the last event told of the field: a tick that drew nothing told nothing.
        if (this.busy || this.mirroring || document.hidden || !this.mirrored) return
        setTimeout(() => { if (!this.fields.owns(document.activeElement) && document.activeElement !== this.touch && this.mirrored) { this.mirrored = 0n; this.send(Key, PutAway, keys.Enter, 0); this.send(KeyUp, 0, keys.Enter, 0) } }, 0)
    }

    // MARK: Screen readers

    describe(at, count, bytes, size) {
        const view = new DataView(this.memory.buffer), text = (p, n) => n ? this.decoder.decode(new Uint8Array(this.memory.buffer, bytes + p, n)) : ''
        const read = (i) => {
            const p = at + i * 64, u = (o) => view.getUint32(p + o, true), f = (o) => view.getFloat32(p + o, true)
            return { id: view.getBigUint64(p, true), parent: view.getBigUint64(p + 8, true), x: f(16), y: f(20), w: f(24), h: f(28), label: text(u(32), u(36)), value: text(u(40), u(44)), role: view.getUint8(p + 56), flags: view.getUint8(p + 57), keys: view.getUint16(p + 58, true), opens: view.getUint16(p + 58, true) & 3, turn: view.getUint16(p + 58, true) >> 8, way: u(60), from: u(48), to: u(52) }
        }
        // After the tree come the inputs: the focused field's and its form's.
        if (count && view.getUint32(at + 60, true) === Editor) {
            this.editing = Array.from({ length: count }, (_, i) => { const n = read(i); return { ...n, content: n.keys & 31, returns: n.keys >> 5 & 7, focused: (n.keys & 32768) !== 0 } })
            const n = this.editing.find((n) => n.focused)
            if (n) { this.field = n.id; this.fieldText = n.value }
            return
        }
        // Something that keeps moving, such as a spinner, sends the same list with every frame.
        const now = [new Uint8Array(this.memory.buffer, at, count * 64), new Uint8Array(this.memory.buffer, bytes, size)]
        if (this.told?.every((b, i) => same(b, now[i]))) return
        this.told = now.map((b) => b.slice())
        this.nodes = Array.from({ length: count }, (_, i) => read(i))
        // One that is on its way tells this too. Begun again with every change, it would never come while things move.
        this.telling ||= setTimeout(() => { this.telling = 0; this.mirrorTree() }, this.shown.size ? 80 : 0)
    }
    mirrorTree() {
        const seen = new Set()
        let last = null
        for (const n of this.nodes) {
            // What can be done with a thing is told after it, again for each thing that offers it: one button each.
            if (n.role === 15 && seen.has(n.id)) continue
            seen.add(n.id)
            let e = this.shown.get(n.id)
            if (!e) {
                e = element('div', 'position:absolute;left:0;top:0;overflow:hidden;outline:none;', null)
                // Not in the Tab order. The page can still put a screen reader on it.
                e.setAttribute('tabindex', '-1')
                const act = (what) => this.send(Action, what, Number(BigInt.asIntN(32, n.id)), Number(BigInt.asIntN(32, n.id >> 32n)))
                e.addEventListener('click', () => { this.reading = true; act(e.getAttribute('role') === 'textbox' ? 2 : 1) })
                // 6 is `ui.A11Y_ACT_SEEN`: a screen reader is on it, and a further page comes into sight.
                e.addEventListener('focus', () => act(6))
                // A screen reader moves a slider with the arrow keys.
                e.addEventListener('keydown', (k) => {
                    const what = { ArrowRight: 5, ArrowUp: 5, ArrowLeft: 4, ArrowDown: 4 }[k.key]
                    if (what && e.getAttribute('role') === 'slider') { this.reading = true; act(what); k.preventDefault(); k.stopPropagation() }
                    else this.key(k)
                })
                this.shown.set(n.id, e)
            }
            if ((last ? last.nextSibling : this.tree.firstChild) !== e) this.tree.insertBefore(e, last ? last.nextSibling : this.tree.firstChild)
            last = e
            // No screen reader has actions of an element: a button after it, which it describes, says of what.
            const action = n.role === 15
            e.id = `blood-${n.id}`
            if (action) e.setAttribute('aria-describedby', `blood-${n.parent}`)
            else e.removeAttribute('aria-describedby')
            const key = JSON.stringify([n.x, n.y, n.w, n.h, n.label, n.value, n.role, n.flags, n.opens, n.from, n.to])
            if (e.key === key) continue
            e.key = key
            e.style.transform = `translate(${n.x}px,${n.y}px)`
            e.style.width = `${action ? 1 : n.w}px`
            e.style.height = `${action ? 1 : n.h}px`
            const set = (name, v) => v === null || v === undefined ? e.removeAttribute(name) : e.setAttribute(name, v), adjusts = n.flags & 64, role = adjusts ? 'slider' : roles[n.role]
            set('role', role ?? null)
            // Only a slider's value has a place of its own, and a field holds what was typed. Any other comes after the name.
            const name = n.value && !adjusts && n.role !== 8 ? `${n.label}, ${n.value}` : n.label
            const holds = role ? n.role === 8 ? n.value : '' : name
            set('aria-label', role ? name : null)
            if (e.textContent !== holds) e.textContent = holds
            e.style.color = 'transparent'
            set('aria-valuetext', adjusts && n.value ? n.value : null)
            set('aria-level', role === 'heading' ? '2' : null)
            set('aria-valuenow', adjusts ? parseFloat(n.value) || 0 : null)
            // Where a slider does not go from 0 to 100, as what zooms does not, its ends are said.
            set('aria-valuemin', adjusts && n.to ? n.from : null)
            set('aria-valuemax', adjusts && n.to ? n.to : null)
            set('aria-checked', n.role === 9 || n.role === 12 || n.role === 14 ? String(!!(n.flags & 1)) : null)
            set('aria-pressed', n.role === 7 && n.flags & 16 ? String(!!(n.flags & 4)) : null)
            set('aria-disabled', n.flags & 8 ? 'true' : null)
            set('aria-expanded', n.opens ? String(n.opens === 2) : null)
        }
        const held = document.activeElement
        for (const [id, e] of this.shown) if (!seen.has(id)) { e.remove(); this.shown.delete(id) }
        // Keys are heard by what has the focus, so it does not leave the app with what was removed.
        if (held !== document.activeElement) this.touch.focus({ preventScroll: true })
        // A sheet or a menu came up or went after a press in this tree: the screen reader goes where the app says. A
        // field that has the keyboard keeps it.
        const to = this.nodes.find((n) => n.turn)
        if (!to || to.turn === this.turn) return
        this.turn = to.turn
        if (this.reading && !this.fields.owns(document.activeElement)) this.shown.get(to.id).focus({ preventScroll: true })
    }
}
