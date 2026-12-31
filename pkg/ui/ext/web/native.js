// Finds plugins, runs calls and brings the answers back: pkg/native/ios for web pages. See docs/native.md.
import { readLooks, styledEditor, styles } from './styled.js'
import { raster, unpacked } from './unpack.js'

/** Reads what `native.Args` packed. A value that is not there reads as 0, false or "". */
export class Reader {
    constructor(bytes) { this.bytes = bytes; this.view = new DataView(bytes.buffer, bytes.byteOffset, bytes.length); this.at = 0 }
    #word(read) {
        if (this.at + 8 > this.bytes.length) { this.at = this.bytes.length; return null }
        this.at += 8
        return read(this.at - 8)
    }
    /** A whole number that may not fit in a JavaScript number, as a BigInt. */
    big() { return this.#word((p) => this.view.getBigInt64(p, true)) ?? 0n }
    int() { return Number(this.big()) }
    /** A plugin's whole number: a BigInt when a JavaScript number cannot hold it. */
    whole() { const n = this.big(); return n >= Number.MIN_SAFE_INTEGER && n <= Number.MAX_SAFE_INTEGER ? Number(n) : n }
    num() { return this.#word((p) => this.view.getFloat64(p, true)) ?? 0 }
    flag() { return this.at < this.bytes.length && this.bytes[this.at++] !== 0 }
    byte() { return this.at < this.bytes.length ? this.bytes[this.at++] : 0 }
    data() {
        const n = this.int()
        if (n < 0 || n > this.bytes.length - this.at) { this.at = this.bytes.length; return new Uint8Array(0) }
        this.at += n
        return this.bytes.slice(this.at - n, this.at)
    }
    text() { return new TextDecoder().decode(this.data()) }
    list(item) { return Array.from({ length: Math.max(0, Math.min(this.int(), this.bytes.length)) }, item) }
    /** A color packed as `0xRRGGBB` and an opacity, for CSS. */
    color() { const c = this.int(), a = this.num(); return `rgb(${c >> 16 & 255} ${c >> 8 & 255} ${c & 255} / ${a})` }
}

/** Packs values for `native.Reply`. */
export class Writer {
    #bytes = new Uint8Array(256)
    #at = 0
    #room(n) {
        if (this.#at + n > this.#bytes.length) { const old = this.#bytes; this.#bytes = new Uint8Array(Math.max(old.length * 2, this.#at + n)); this.#bytes.set(old) }
        this.#at += n
        return new DataView(this.#bytes.buffer, this.#at - n, n)
    }
    int(x) { this.#room(8).setBigInt64(0, typeof x === 'bigint' ? x : BigInt(Math.trunc(x) || 0), true); return this }
    num(x) { this.#room(8).setFloat64(0, x ?? 0, true); return this }
    flag(on) { this.#room(1).setUint8(0, on ? 1 : 0); return this }
    data(d) { this.int(d.length); return this.raw(d) }
    raw(d) { this.#room(d.length); this.#bytes.set(d, this.#at - d.length); return this }
    text(s) { return this.data(new TextEncoder().encode(s ?? '')) }
    list(items, write) { this.int(items.length); for (const x of items) write(this, x); return this }
    get bytes() { return this.#bytes.subarray(0, this.#at) }
}

/** Why something could not be done. The codes are the ones `native.Error` promises: denied, missing, cancelled, unavailable, failed. */
export class Failure extends Error {
    /** `theirCode` is what a company's library or a server called it, as that one writes it. */
    constructor(code, words, theirCode = '') { super(words); this.code = code; this.theirCode = theirCode }
}
const failure = (e) => e instanceof Failure ? e : new Failure({ NotAllowedError: 'denied', SecurityError: 'denied', NotFoundError: 'missing', AbortError: 'cancelled', NotSupportedError: 'unavailable', QuotaExceededError: 'failed' }[e?.name] ?? 'failed', e?.message || String(e))

/** One call from Blood. */
const LATER = 0x10000 // ui.ios.LATER: nothing to draw yet, the next refresh does

class Call {
    #native
    #stop = null
    constructor(native, id, plugin, args) { this.#native = native; this.id = id; this.plugin = plugin; this.args = new Reader(args) }
    /** Runs when the app calls `native.stop`, or closes. Setting it keeps the call open for more replies. */
    get onStop() { return this.#stop }
    set onStop(f) { this.#stop = f; if (f) this.#native.running.set(this.id, this); else this.#native.running.delete(this.id) }
    reply(event, fill) { this.#native.deliver(this.id, this.plugin, event, fill) }
    fail(code, words) { this.#native.deliver(this.id, this.plugin, 'failed', null, code instanceof Error ? failure(code) : new Failure(code, words)) }
}

/**
 * Connects a plugin's JavaScript to what its Blood file declares. `plugin` is what the file exports: an object with one
 * function for each call, and `views`, `live` and `start` where it has them. What comes back connects it to a `Plugin`.
 */
export const bound = (plugin, declared) => (m) => {
    // What goes to the app: its name, what writes it, and why it failed. An event is `'held'` or `{ changed: { on } }`.
    const told = (event) => {
        const name = typeof event === 'string' ? event : Object.keys(event ?? {})[0]
        if (name === 'failed') return ['failed', null, failure(event.failed)]
        const known = declared?.events[name]
        if (!known) throw new Failure('failed', `${m.name}.${name} is not an event of this plugin`)
        return [known.name, (w) => known.write(w, event[name]), undefined, known.newest]
    }
    // The plugin's own object, with what every plugin can do.
    const self = Object.assign(Object.create(plugin), {
        files: m.files, config: m.config,
        emit: (event) => m.native.deliver(0n, m.name, ...told(event)),
        sheet: (label) => m.sheet(label),
    })
    for (const [wire, call] of Object.entries(declared?.calls ?? {})) {
        m.on(wire, async (from) => {
            const body = plugin[call.name]
            if (!body) throw new Failure('missing', `${m.name}.${wire} does not exist in a browser.`)
            const say = (event) => m.native.deliver(from.id, m.name, ...told(event))
            const args = call.args(from.args)
            if (!call.stays) {
                const event = await body.call(self, args)
                if (!call.silent) say(event)
                return
            }
            // Open from the start, so that a stop which comes before the plugin has begun is not lost.
            let stopped = false, cleanup = null
            from.onStop = () => { stopped = true; cleanup?.(); cleanup = null }
            try {
                await body.call(self, args, {
                    id: Number(from.id),
                    send: say,
                    fail: (e) => from.fail(e),
                    onStop: (run) => { if (stopped) run(); else cleanup = run },
                    end: () => { from.onStop = null },
                })
            } catch (e) {
                // A call that stays open is over when it could not be begun.
                cleanup?.()
                from.onStop = null
                throw e
            }
        })
    }
    for (const [wire, view] of Object.entries(declared?.views ?? {})) {
        const make = plugin.views?.[view.name]
        if (!make) continue
        m.view(wire, ({ say, box }) => {
            const made = make.call(self, { box, say: (event) => say(...told(event)) })
            return { element: made.element, over: made.over, gone: made.gone, update: (r) => made.update?.(view.args(r)) }
        })
    }
    if (plugin.live) m.live((how) => plugin.live.call(self, how))
    plugin.start?.call(self)
    // `end` may be the name of a call, so a plugin of a web page says it as `gone`, as a view does.
    m.gone = () => plugin.gone?.call(self)
}

/** A native plugin, as its `.js` file sees it. */
class Plugin {
    functions = {}
    views = {}
    constructor(native, name) { this.native = native; this.name = name; this.files = native.files; this.config = native.host.config }
    /** Answers `plugin.name`. The function may wait. Answer with `call.reply` or `call.fail`, or throw. */
    on(name, body) { this.functions[name] = body }
    /**
     * Makes the views `native.view` asks for. `make(view)` returns `{ element, update(args), over(on), gone() }`. `update` runs once at
     * the start and again whenever the arguments change. `over` says whether it lies on top of Blood's drawing now. `view.say(event, fill)` tells the app something.
     */
    view(kind, make) { this.views[kind] = make }
    /**
     * Makes the moving picture that `View.picture` shows for `live:plugin`. `make({ show })` returns `{ update(options), stop() }`.
     * `update` runs once at the start and again whenever the words after `?` in `live:plugin?words` change.
     * `show(source, w, h)` puts a frame on screen: a video, a canvas or a bitmap.
     */
    live(make) { this.moving = make }
    /** Tells the app about something it did not ask for. */
    emit(event, fill) { this.native.deliver(0n, this.name, event, fill) }
    /**
     * Shows a page over the app, for a question the browser asks in its own way, until `close`.
     * Returns the element to fill and resolves `done` when the person puts it away.
     */
    sheet(label) { return this.native.sheet(label) }
}

/** A page is opened with `#link=myapp://…` where a phone would open the link itself. Reads it from an address, and takes
 * it out of the address bar. */
function takeLink(url = location.href) {
    const link = new URLSearchParams(new URL(url).hash.slice(1)).get('link')
    if (link && location.hash) history.replaceState(history.state, '', location.pathname + location.search)
    return link
}

export class Native {
    constructor(host, plugins) {
        this.host = host
        this.sources = { text: textPlugin, ...plugins }
        this.plugins = new Map()
        this.running = new Map()
        this.waiting = []
        this.queue = []
        this.files = new Files(host.config)
        this.views = new Views(this)
        this.pictures = new Map()
        this.live = new Map()
        // Read now: the app may write an address of its own, without this, before `start`.
        this.link = takeLink()
    }
    plugin(name) {
        let made = this.plugins.get(name)
        if (!made && Object.hasOwn(this.sources, name)) { this.plugins.set(name, made = new Plugin(this, name)); this.sources[name](made) }
        return made
    }
    start() {
        for (const call of [...this.running.values()]) call.onStop?.()
        this.running.clear()
        this.waiting = []
        clearTimeout(this.clock)
        this.stopPictures()
        // The share screen is not the app: only what is made for it starts there.
        for (const [name, make] of Object.entries(this.sources)) if (make.early && (!this.host.config.sharing || make.share)) this.plugin(name)
        this.deliver(0n, '@app', 'started')
        this.seen ??= (this.listen(), true)
        if (this.link) this.opened(this.link)
        this.link = null
    }
    opened(link) { this.deliver(0n, '@app', 'opened', (w) => w.text(link)) }
    /** What the page hears of for as long as it lives. */
    listen() {
        // A timer of a page put away can run late: the clock is looked at when the page is seen again.
        document.addEventListener('visibilitychange', () => { if (!document.hidden) this.woke() })
        // From the event's own address: the app may have written another one since.
        addEventListener('hashchange', (e) => { const link = takeLink(e.newURL); if (link) this.opened(link) })
        // Kept for Back is not gone.
        addEventListener('pagehide', (e) => { if (!e.persisted) this.leave() })
    }
    /** The page is left for good: what runs is stopped, each plugin told, and nothing more is answered. */
    leave() {
        if (this.ended) return
        this.ended = true
        for (const call of [...this.running.values()]) call.onStop?.()
        this.running.clear()
        this.waiting = []
        for (const m of this.plugins.values()) m.gone?.()
    }
    woke() { this.deliver(0n, '@clock', 'woke') }
    /** Blood asks for something. It is still in the middle of a frame, so the call runs right after. */
    asked(id, name, args) {
        this.queue.push([BigInt.asUintN(64, id), name, args])
        if (this.queue.length === 1) queueMicrotask(() => { const all = this.queue; this.queue = []; for (const [id, name, args] of all) this.run(id, name, args).catch((error) => this.host.amiss(`${name}: ${error.message}`, error)) })
    }
    async run(id, name, args) {
        if (name === 'picture.load') return this.picture(new Reader(args))
        if (name === 'view.place') return this.views.place(new Reader(args))
        if (name === '@drive.field') return this.views.drive(new Reader(args))
        // The one wake the app asked for: a new one takes its place.
        if (name === '@clock.wake') { clearTimeout(this.clock); this.clock = setTimeout(() => this.woke(), new Reader(args).num() * 1000); return }
        // `vein do`'s answers, and the pictures it asks for: only a `vein dev` page has them.
        if (name === '@drive' || name === '@drive.picture' || name === '@drive.open' || name === '@drive.note') return this.host.drive?.(Number(id), name, args)
        if (name === 'native.done') return // a page goes on running: there is nothing to tell the browser
        if (name === 'native.refuse') {
            const said = new Reader(args), who = said.text(), words = said.text()
            if (said.flag()) console.warn(`Blood: ${words}`) // a mistake in the app, said to whoever builds it
            return this.deliver(id, who, 'failed', null, new Failure('failed', words))
        }
        const [plugin, kind] = name.split(/\.(.*)/s), call = new Call(this, id, plugin, args)
        if (name === 'native.stop') { const id = BigInt.asUintN(64, call.args.big()), stopped = this.running.get(id); this.running.delete(id); stopped?.onStop?.(); return }
        try {
            const made = this.plugin(plugin)
            if (!made) throw new Failure('missing', `This app has no plugin "${plugin}" for the web. It needs a "js" file in its plugin.json.`)
            const f = made.functions[kind]
            if (!f) throw new Failure('missing', `${name} does not exist in a browser.`)
            await f(call)
        } catch (e) { call.fail(e) }
    }
    deliver(id, plugin, event, fill, failed, newest) {
        if (this.ended) return
        const w = new Writer().text(plugin).text(event).flag(!failed)
        if (failed) w.text(failed.code).text(failed.message).text(failed.theirCode)
        else fill?.(w)
        // One of which only the newest counts takes the place of the one still waiting.
        const only = newest ? `${plugin}.${event}` : null
        const old = only && !this.flushing ? this.waiting.findLastIndex((x) => x[0] === id && x[2] === only) : -1
        if (old >= 0) this.waiting[old] = [id, w.bytes, only]
        else this.waiting.push([id, w.bytes, only])
        this.flush()
    }
    flush() {
        // An answer given inside a call waits for its turn, so events arrive in order.
        if (this.flushing) return
        this.flushing = true
        while (this.waiting.length) {
            // A refresh that is owed goes first, or thousands of answers, each asking for the next, would hold the screen
            // still. The answers wait in line meanwhile.
            if (this.holding()) { setTimeout(() => { this.flushing = false; this.flush() }); return }
            const [id, bytes] = this.waiting[0], n = BigInt.asIntN(64, id)
            if (!this.host.send(258, LATER, Number(BigInt.asIntN(32, n)), Number(n >> 32n), bytes)) break
            this.waiting.shift()
        }
        this.flushing = false
    }
    /** Whether a refresh is asked for and answers have been handed out for 50 ms without the page getting a turn: only
     *  then do they keep it from coming. One that arrives as a task of its own never waits. */
    holding() {
        if (!this.since) { this.since = performance.now(); setTimeout(() => { this.since = 0 }) }
        return !!this.host.waiting && !document.hidden && performance.now() - this.since > 50
    }

    // MARK: Pictures

    stopPictures() { for (const p of this.pictures.values()) p.stop.abort(); this.pictures.clear(); for (const slot of this.live.keys()) this.end(slot) }
    /** Starts `live:plugin?options`, or changes the options of the one in `slot`. */
    begin(slot, rest) {
        const [name, words = ''] = rest.split(/\?(.*)/s), options = words.split(',').filter(Boolean), old = this.live.get(slot)
        if (old?.name === name) { old.it.update(options); return true }
        this.end(slot)
        const make = this.plugin(name)?.moving, { host } = this
        if (!make) return false
        const entry = { name, it: null }
        this.live.set(slot, entry)
        entry.it = make({ show: (source, w, h) => {
            if (this.live.get(slot) !== entry || document.hidden) return
            host.renderer.frame(slot, source, w, h)
            host.fresh(slot, w, h)
        } })
        entry.it.update(options)
        return true
    }
    end(slot) {
        const old = this.live.get(slot)
        if (!old) return
        this.live.delete(slot)
        old.it?.stop()
        this.host.forget(slot)
        this.host.renderer.picture(slot, null)
    }
    /** The graphics card forgot everything. */
    reload() { const all = [...this.pictures.values()]; for (const p of all) this.load(p.slot, p.source, p.w, p.h) }
    picture(r) { return this.load(r.int(), r.text(), r.num(), r.num()) }
    async load(slot, source, w, h) {
        const { host } = this
        this.pictures.get(slot)?.stop.abort()
        this.pictures.delete(slot)
        if (source.startsWith('live:') && this.begin(slot, source.slice(5))) return
        this.end(slot)
        if (!source) { host.renderer.picture(slot, null); return }
        const stop = new AbortController(), entry = { slot, source, w, h, stop }
        this.pictures.set(slot, entry)
        let bitmap = null, unreached = false
        try {
            // `fetch` and a body cut off on its way throw a TypeError. A server that answers, even with 404, does not.
            const blob = /^https?:/.test(source) ? await fetch(source, { signal: stop.signal }).then((r) => { if (!r.ok) throw new Error(`${r.status}`); return r.blob() })
                .catch((e) => { unreached = e instanceof TypeError; throw e }) : await this.files.blob(source)
            const unpack = () => decode(blob, w * devicePixelRatio, h * devicePixelRatio)
            bitmap = await (blob.size < LARGE ? unpack() : turn(stop.signal, unpack))
        } catch (e) { if (!stop.signal.aborted) console.warn(`Blood: the picture ${source} did not load.`, e) }
        if (stop.signal.aborted) { for (const one of bitmap?.parts ?? [bitmap]) one?.close(); return }
        // Without a picture, a height of 1 says the server was not reached, so another try is worth it.
        const size = bitmap ? [bitmap.width, bitmap.height] : [0, unreached ? 1 : 0]
        if (bitmap) {
            if (!bitmap.parts) { host.renderer.picture(slot, bitmap); bitmap.close() }
            else if (!await host.renderer.brought(slot, bitmap, () => stop.signal.aborted)) return
        }
        // A page in the background takes no events, so this waits until it is back.
        while (!host.send(259, slot, ...size)) { await new Promise((r) => setTimeout(r, 200)); if (stop.signal.aborted || host.broken) return }
    }

    sheet(label) {
        const page = document.createElement('dialog')
        page.setAttribute('aria-label', label)
        page.style.cssText = 'margin:auto;padding:0;border:0;border-radius:20px;max-width:92vw;max-height:92vh;overflow:auto;font:17px system-ui;box-shadow:0 20px 60px #0006;'
        this.host.box.append(page)
        page.showModal()
        const done = new Promise((r) => page.addEventListener('close', () => { page.remove(); r() }))
        return { element: page, done, close: () => page.close() }
    }
}

// A photo takes its whole size in memory while it is unpacked, so of the large files two are at a time and the rest
// wait, in the order they were asked for. What has left the screen is given up by Blood, so those waiting are on it.
// Small files go at once: waiting would only make them later.
const LARGE = 500_000, SMALL = 40_000
let unpacking = 0
const waiting = []
function turn(signal, work) {
    return new Promise((done, fail) => { waiting.push({ signal, work, done, fail }); next() })
}
function next() {
    while (unpacking < 2 && waiting.length) {
        const { signal, work, done, fail } = waiting.shift()
        if (signal.aborted) { done(null); continue }
        unpacking++
        let held = true
        const leave = () => { if (held) { held = false; clearTimeout(late); unpacking--; next() } }
        // One that never comes to an end holds the others back no longer than this.
        const late = setTimeout(leave, 10000)
        work().then(done, fail).finally(leave)
    }
}

/** No larger than the screen needs, turned the way the camera was held: a bitmap, or a large one's strips (unpack.js). */
async function decode(blob, w, h) {
    const plain = { premultiplyAlpha: 'none', colorSpaceConversion: 'default' }
    if (blob.type.startsWith('image/svg')) {
        const image = new Image(), url = URL.createObjectURL(blob)
        image.src = url
        await image.decode()
        URL.revokeObjectURL(url)
        const s = Math.max(w / image.naturalWidth, h / image.naturalHeight, 0.01), c = new OffscreenCanvas(Math.min(4096, Math.ceil(image.naturalWidth * s)), Math.min(4096, Math.ceil(image.naturalHeight * s)))
        c.getContext('2d').drawImage(image, 0, 0, c.width, c.height)
        return createImageBitmap(c, plain)
    }
    // Off this thread, but for small ones, which are no work.
    return (blob.size > SMALL && await unpacked(blob, w, h)) || raster(blob, w, h)
}

// MARK: Files

/**
 * How plugins name files. A path is relative to the app's documents, which the browser keeps for this address.
 * `tmp:` paths last until the page closes, and `asset:` paths are files in the app's `assets` folder.
 */
export class Files {
    #db
    #tmp = new Map()
    constructor(config) { this.config = config }
    /** One request to the browser's own store, `documents` for files. */
    async store(mode, body, name = 'documents') {
        this.#db ??= new Promise((done, fail) => {
            const r = indexedDB.open(`blood:${this.config.bundle}`, 1)
            r.onupgradeneeded = () => { r.result.createObjectStore('documents'); r.result.createObjectStore('kept') }
            r.onsuccess = () => done(r.result)
            r.onerror = () => { this.#db = null; fail(r.error) }
        })
        const t = (await this.#db).transaction(name, mode), r = body(t.objectStore(name))
        // The request's error says why: the transaction's own can still be empty.
        return new Promise((done, fail) => { t.oncomplete = () => done(r?.result); t.onerror = t.onabort = () => fail(r?.error ?? t.error ?? new Error('The browser did not keep it.')) })
    }
    #file(kept) { return kept?.bytes instanceof ArrayBuffer ? new File([kept.bytes], kept.name, { type: kept.type, lastModified: kept.at }) : kept }
    #clean(path) { return path.replace(/^\/+|\/+$/g, '') }
    /** Undefined when there is no such file. */
    async find(path) {
        if (path.startsWith('tmp:')) return this.#tmp.get(this.#clean(path.slice(4)))
        if (path.startsWith('asset:')) {
            // The file's checksum in its address: a page is given the file its own build means (sw.js).
            const name = path.slice(6), sum = this.config.sums?.[name]
            const r = await fetch(new URL(`assets/${name.split('/').map(encodeURIComponent).join('/')}${sum ? `?blood=${sum}` : ''}`, document.baseURI))
            // Not that there is none, only that it did not come.
            if (r.status >= 500 || r.status === 429) throw new Failure('failed', `The server did not send ${path} (${r.status}).`)
            return r.ok ? r.blob() : undefined
        }
        return this.#file(await this.store('readonly', (s) => s.get(this.#clean(path))))
    }
    async blob(path) {
        const found = await this.find(path)
        if (!found) throw new Failure('missing', `There is no file ${path}.`)
        return found
    }
    async read(path) { return new Uint8Array(await (await this.blob(path)).arrayBuffer()) }
    async write(path, data) {
        const blob = data instanceof Blob ? data : new Blob([data])
        if (path.startsWith('asset:')) throw new Failure('denied', 'Files in assets cannot be changed.')
        if (path.startsWith('tmp:')) this.#tmp.set(this.#clean(path.slice(4)), blob)
        else {
            const at = this.#clean(path)
            await this.store('readwrite', (s) => s.put(blob, at)).catch(async (e) => {
                // Safari's engine keeps no `Blob` in a private window: there the file's bytes are kept.
                if (e.name !== 'UnknownError') throw e
                const kept = { bytes: await blob.arrayBuffer(), name: blob.name ?? '', type: blob.type, at: blob.lastModified ?? 0 }
                await this.store('readwrite', (s) => s.put(kept, at))
            })
        }
    }
    async remove(path) {
        const at = this.#clean(path.replace(/^tmp:/, ''))
        if (path.startsWith('tmp:')) { for (const k of [...this.#tmp.keys()]) if (k === at || k.startsWith(`${at}/`)) this.#tmp.delete(k) } else {
            await this.store('readwrite', (s) => { s.delete(at); if (at) s.delete(IDBKeyRange.bound(`${at}/`, `${at}/\uFFFF`)) })
        }
    }
    /** Names, sizes and folders directly inside a folder. */
    async list(folder) {
        const tmp = folder.startsWith('tmp:'), at = this.#clean(folder.replace(/^tmp:/, '')), start = at ? `${at}/` : '', found = new Map()
        const add = (path, blob) => {
            if (!path.startsWith(start)) return
            const [name, more] = path.slice(start.length).split(/\/(.*)/s)
            found.set(name, { name, size: more === undefined ? blob.size : 0, folder: more !== undefined })
        }
        if (tmp) for (const [k, v] of this.#tmp) add(k, v)
        else {
            const [keys, values] = await Promise.all([this.store('readonly', (s) => s.getAllKeys()), this.store('readonly', (s) => s.getAll())])
            keys.forEach((k, i) => add(k, this.#file(values[i])))
        }
        return [...found.values()].sort((a, b) => a.name < b.name ? -1 : 1)
    }
    /** An address the page can play or show. Give it back with `URL.revokeObjectURL`. */
    async url(path) { return /^https?:/.test(path) ? path : URL.createObjectURL(await this.blob(path)) }
}

/** Lets the person choose files. It has to run while the page still counts a click as recent. */
export function choose(options) {
    return new Promise((done, fail) => {
        const input = Object.assign(document.createElement('input'), { type: 'file', ...options })
        input.style.display = 'none'
        document.body.append(input)
        const end = (f) => { input.remove(); f() }
        input.addEventListener('change', () => end(() => done([...input.files])))
        input.addEventListener('cancel', () => end(() => fail(new Failure('cancelled', 'Nothing was picked.'))))
        input.click()
    })
}

// MARK: Views

/** Keeps the page's own elements where Blood's layout wants them, behind its own drawing or on top of it. */
class Views {
    constructor(native) { this.native = native; this.entries = new Map(); this.holes = '' }
    place(r) {
        const { host } = this.native, rect = () => ({ x: r.num(), y: r.num(), w: r.num(), h: r.num() }), seen = new Set(), open = []
        for (let n = r.int(); n > 0; n--) {
            const key = BigInt.asUintN(64, r.big()), kind = r.text(), args = r.data(), at = rect(), clip = rect(), radius = r.num(), turn = r.num(), visible = r.flag(), over = r.flag(), covers = r.list(rect)
            const e = this.entry(key, kind)
            if (!e) continue
            seen.add(key)
            // On top it is above the canvas and the layer that takes touches, which has a hole there anyway.
            if (e.over !== over) { e.over = over; e.clip.style.zIndex = over ? 1 : 'auto'; e.view.over?.(over) }
            // An all-zero clip is none.
            const all = !clip.x && !clip.y && !clip.w && !clip.h, x = all ? 0 : Math.max(0, clip.x), y = all ? 0 : Math.max(0, clip.y)
            const w = (all ? host.width : Math.min(host.width, clip.x + clip.w)) - x, h = (all ? host.height : Math.min(host.height, clip.y + clip.h)) - y
            const shown = visible && w > 0 && h > 0
            e.clip.style.display = shown ? 'block' : 'none'
            if (shown) {
                Object.assign(e.clip.style, { transform: `translate(${x}px,${y}px)`, width: `${w}px`, height: `${h}px` })
                Object.assign(e.box.style, { transform: `translate(${at.x - x}px,${at.y - y}px)${turn ? ` rotate(${turn}deg)` : ''}`, width: `${at.w}px`, height: `${at.h}px`, borderRadius: `${Math.min(radius, Math.min(at.w, at.h) / 2)}px` })
                const l = Math.max(x, at.x), t = Math.max(y, at.y), hole = { x: l, y: t, w: Math.min(x + w, at.x + at.w) - l, h: Math.min(y + h, at.y + at.h) - t }
                if (hole.w > 0 && hole.h > 0) open.push(...covers.reduce((left, c) => left.flatMap((r) => without(r, c)), [hole]))
            }
            const same = e.args && e.args.length === args.length && e.args.every((b, i) => b === args[i])
            if (!same) { e.args = args; e.view.update?.(new Reader(args)) }
        }
        for (const [key, e] of this.entries) if (!seen.has(key)) this.gone(key, e)
        // Touches on these places go to the elements, everything else to Blood.
        const holes = open.map((r) => `M${r.x} ${r.y}h${r.w}v${r.h}h${-r.w}z`).join('')
        if (holes !== this.holes) { this.holes = holes; host.touch.style.clipPath = holes ? `path(evenodd, "M0 0H${host.width}V${host.full}H0z${holes}")` : '' }
    }
    gone(key, e) { this.entries.delete(key); e.view.gone?.(); e.clip.remove() }
    /** `vein do`, and a test played here, do to a text view what a person would: see pkg/drive. */
    drive(r) {
        const key = BigInt.asUintN(64, r.big()), what = r.text(), words = r.text()
        this.entries.get(key)?.view.drive?.(what, words)
    }
    entry(key, kind) {
        const old = this.entries.get(key)
        if (old?.kind === kind) return old
        if (old) this.gone(key, old)
        const [name, part] = kind.split(/\.(.*)/s), make = this.native.plugin(name)?.views[part]
        if (!make) { if (!this.warned) { this.warned = true; console.error(`Blood: no view "${kind}" for the web. Does its plugin have a "js" file?`) } return null }
        const clip = document.createElement('div'), box = document.createElement('div')
        clip.style.cssText = 'position:absolute;left:0;top:0;overflow:hidden;pointer-events:none;'
        box.style.cssText = 'position:absolute;left:0;top:0;overflow:hidden;pointer-events:auto;'
        const { host } = this.native, view = make({ say: (event, fill, failed) => this.native.deliver(key, 'view', event, fill, failed), box })
        if (view.element) box.append(view.element)
        clip.append(box)
        host.views.append(clip)
        const e = { kind, clip, box, view }
        this.entries.set(key, e)
        return e
    }
}
/** What is left of a rectangle when another one is cut out. */
function without(r, c) {
    const l = Math.max(r.x, c.x), t = Math.max(r.y, c.y), e = Math.min(r.x + r.w, c.x + c.w), b = Math.min(r.y + r.h, c.y + c.h)
    if (l >= e || t >= b) return [r]
    return [{ x: r.x, y: r.y, w: r.w, h: t - r.y }, { x: r.x, y: b, w: r.w, h: r.y + r.h - b }, { x: r.x, y: t, w: l - r.x, h: b - t }, { x: e, y: t, w: r.x + r.w - e, h: b - t }].filter((x) => x.w > 0 && x.h > 0)
}

// MARK: Text the browser edits itself

/**
 * Keeps the app's text and the element's in step. The app hears every change and answers with the text it kept, by
 * which time the person may have typed on: an answer to an older change must not undo that.
 */
class Echo {
    said = []
    say(text) { this.said.push(text); if (this.said.length > 64) this.said.shift() }
    isNew(text) {
        const i = this.said.indexOf(text)
        if (i < 0) this.said = []; else this.said.splice(0, i + 1)
        return i < 0
    }
}
/** Text input that needs the browser's own: many lines with selection and spelling, and passwords with AutoFill. */
function textPlugin(m) {
    const field = (kind, style) => {
        const e = document.createElement(kind)
        e.className = 'blood-text'
        e.style.cssText = `display:block;box-sizing:border-box;width:100%;height:100%;border:0;outline:none;resize:none;background:none;margin:0;border-radius:0;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;${style}`
        if (!document.querySelector('#blood-text')) document.head.append(Object.assign(document.createElement('style'), { id: 'blood-text', textContent: '.blood-text::placeholder{color:var(--hint);opacity:1}' }))
        return e
    }
    const wire = (e, say, echo) => {
        e.addEventListener('focus', () => say('focus'))
        e.addEventListener('blur', () => say('blur'))
        e.addEventListener('input', () => { echo.say(e.value); say('text', (w) => w.text(e.value)) })
    }
    const put = (e, text, echo) => { if (echo.isNew(text) && text !== e.value) e.value = text }
    const look = (e, r) => {
        e.style.fontSize = `${r.num()}px`
        e.style.color = r.color()
        e.style.setProperty('--hint', r.color())
        e.style.caretColor = r.color()
        e.style.backgroundColor = r.color()
    }
    // Where the caret's line is from a textarea's corner. A textarea does not say, so its words are laid out again beside it.
    const caretLine = (e) => {
        const style = getComputedStyle(e), copy = document.createElement('div'), at = document.createElement('span')
        for (const name of ['boxSizing', 'paddingTop', 'paddingRight', 'paddingBottom', 'paddingLeft', 'fontFamily', 'fontSize', 'fontWeight', 'letterSpacing', 'lineHeight', 'textAlign', 'direction']) copy.style[name] = style[name]
        Object.assign(copy.style, { position: 'absolute', left: '0', top: '0', visibility: 'hidden', width: `${e.clientWidth}px`, whiteSpace: 'pre-wrap', overflowWrap: 'break-word' })
        at.textContent = '\u200b'
        copy.append(e.value.slice(0, e.selectionStart), at)
        e.parentNode.append(copy)
        const line = { x: at.offsetLeft - e.scrollLeft, y: at.offsetTop - e.scrollTop, h: at.offsetHeight }
        copy.remove()
        return line
    }
    const keys = { ArrowUp: 0, ArrowDown: 1, Enter: 2, Escape: 3, Tab: 4 }
    // The plain textarea, and the box of styled.js where the app gives the words looks of its own.
    m.view('editor', ({ say }) => {
        const box = document.createElement('div'), echo = new Echo()
        box.style.cssText = 'width:100%;height:100%'
        box.dataset.scrolls = ''
        let e = null, rich = null, begins = false, on = false, behind = ''
        const back = () => { if (e) e.style.backgroundColor = on ? 'transparent' : behind }
        // Whether the app asks where the caret is, what it was last told, whether a list takes keys, and the number of the
        // last caret it set.
        let asked = false, told = '', claimed = false, serial = 0, telling = false
        const chosenAt = () => rich ? rich.selection() : document.activeElement === e ? [e.selectionStart, e.selectionEnd] : null
        // How far up the words have gone: what Blood draws for a covered editor stands at the same place.
        let toldAt = -1
        const scrolled = () => {
            const at = Math.round(e.scrollTop)
            if (at !== toldAt) { toldAt = at; say('@scrolled', (w) => w.num(at)) }
        }
        // Once what is changing it is over, and only when it is news.
        const tell = () => {
            if (!asked || telling) return
            telling = true
            queueMicrotask(() => {
                telling = false
                if (!asked || !e.isConnected) return
                const at = document.activeElement === e ? chosenAt() : null
                const has = !!at && at[0] === at[1]
                const line = !has ? { x: 0, y: 0, h: 0 } : rich ? rich.line() : caretLine(e)
                const words = has ? rich ? rich.value() : e.value : '', units = has ? at[0] : 0
                const now = JSON.stringify([has, words, units, line])
                if (now === told) return
                told = now
                say('caret', (w) => w.flag(has).text(words).int(units).num(line.x).num(line.y).num(line.h))
            })
        }
        const make = (looks) => {
            if (looks && styles()) {
                rich = styledEditor({ say })
                e = rich.element
                e.style.cssText = `display:block;box-sizing:border-box;width:100%;height:100%;border:0;outline:none;background:none;margin:0;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;line-height:1.21;`
                e.addEventListener('focus', () => say('focus'))
                e.addEventListener('blur', () => say('blur'))
            } else {
                e = field('textarea', 'line-height:1.21;')
                wire(e, say, echo)
            }
            for (const event of ['input', 'selectionchange', 'keyup', 'click', 'focus', 'blur', 'scroll']) e.addEventListener(event, tell)
            e.addEventListener('scroll', scrolled)
            queueMicrotask(scrolled)
            // While a list is open its keys go to it, except those an input method is composing with. Before the editor's own.
            e.addEventListener('keydown', (k) => {
                const which = keys[k.key]
                if (!claimed || which === undefined || k.isComposing || k.keyCode === 229 || k.shiftKey || k.ctrlKey || k.metaKey || k.altKey) return
                k.preventDefault()
                k.stopImmediatePropagation()
                say('key', (w) => w.int(which))
            }, true)
            box.append(e)
        }
        const drive = (what, words) => {
            e.focus({ preventScroll: true })
            if (what === 'focus' || e.readOnly) return
            const typed = what === 'enter' ? '\n' : words
            // An open list takes Return.
            if (claimed && typed === '\n') return say('key', (w) => w.int(keys.Enter))
            if (rich) return rich.drive(what, typed)
            if (what === 'type') e.value = typed
            else e.setRangeText(typed, e.selectionStart, e.selectionEnd, 'end')
            e.dispatchEvent(new Event('input'))
        }
        return { element: box, drive, over(x) { on = x; back() }, update(r) {
            const text = r.text(), hint = r.text(), size = r.num(), ink = r.color(), faint = r.color(), tint = r.color(), under = r.color()
            const side = r.num(), locked = r.flag(), begin = r.flag(), sends = r.flag(), asks = r.flag()
            const claims = r.flag(), number = r.int(), units = r.int()
            const looks = readLooks(r)
            if (!e) make(looks)
            claimed = claims
            if (rich) { e.dataset.hint = hint; rich.locked(locked) }
            else { e.placeholder = hint; e.readOnly = locked }
            e.setAttribute('aria-label', hint)
            Object.assign(e.style, { fontSize: `${size}px`, color: ink, caretColor: tint, padding: `12px ${side}px` })
            e.style.setProperty('--hint', faint)
            behind = under
            back()
            if (begin && !begins) setTimeout(() => e.focus({ preventScroll: true }), 0)
            begins = begin
            e.enterKeyHint = sends ? 'send' : ''
            // A new caret to set means the app chose these words, whatever was typed before.
            const chosen = number !== 0 && number !== serial
            if (chosen) serial = number
            if (rich) {
                rich.words(text, chosen ? Infinity : looks?.heard)
                if (chosen) rich.place(units)
                if (looks) rich.looks(looks, text)
            } else if (chosen) { if (text !== e.value) e.value = text; e.setSelectionRange(units, units) }
            else put(e, text, echo)
            if (asks !== asked) { asked = asks; told = '' }
            tell()
        } }
    })
}
