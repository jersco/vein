// Swaps new code into the running page. `vein dev web` is on the other side.
import { Reader } from './native.js'

/**
 * The token of this `vein dev` run. It comes with the address vein opens, after `#vein=`, is kept for reloads and other
 * tabs and is taken out of the address bar, before the app reads the address. A page without it gets new code like any
 * other, but `vein do` does not speak to it.
 */
export function token() {
    const at = new URLSearchParams(location.hash.slice(1)), given = at.get('vein')
    if (!given) { try { return localStorage.getItem('vein-token') ?? '' } catch { return '' } }
    at.delete('vein')
    history.replaceState(history.state, '', location.pathname + location.search + (String(at) ? `#${at}` : ''))
    try { localStorage.setItem('vein-token', given) } catch { /* A private window: a reload asks for the address again. */ }
    return given
}

/** What a line of `vein dev` calls this page: the browser and the size, such as "Safari iPhone 390×844". */
function who() {
    const a = navigator.userAgent
    const name = /Edg\//.test(a) ? 'Edge' : /Firefox\//.test(a) ? 'Firefox' : /Chrome\/|CriOS\//.test(a) ? 'Chrome' : /Safari\//.test(a) ? 'Safari' : 'a browser'
    const on = /iPhone/.test(a) ? ' iPhone' : /iPad/.test(a) ? ' iPad' : /Android/.test(a) ? ' Android' : ''
    return encodeURIComponent(`${name}${on} ${innerWidth}×${innerHeight}`)
}

/**
 * New code shares the memory and the function table of the old code, so everything the app holds stays where it is. The
 * old code is never freed: text and functions the state points at live in it.
 */
export async function develop(view, about, key) {
    // A header no page of another site can send here.
    const own = { 'x-vein': '1' }
    const page = Math.random().toString(36).slice(2, 10)
    const say = (words) => fetch(`/blood/said?page=${page}&number=${number}&who=${who()}`, { method: 'POST', headers: own, body: words }).catch(() => {})
    const note = (words) => {
        if (!words) { view.note?.remove(); view.note = null; return }
        if (!view.note) { view.note = document.createElement('pre'); view.note.style.cssText = 'position:absolute;left:8px;right:8px;bottom:8px;z-index:10;max-height:60%;overflow:auto;margin:0;padding:14px 16px;border-radius:14px;background:#2b0d0d;color:#ffd7d3;font:12px/1.45 ui-monospace,Menlo,monospace;white-space:pre-wrap;'; view.box.append(view.note) }
        view.note.textContent = words
    }
    view.tell = (words) => { note(words); say(words) }
    view.failed = (words) => { note(`${words}\nSave a file to go on.`); say(`stopped: ${words}`) }
    drive(view, { ...own, 'x-vein-token': key })
    let { state, number } = about
    const swap = async (bytes) => {
        const old = view.code
        // What is not written yet goes to disk before any other code runs.
        if (!view.broken) await view.store.flush()
        const again = async (how) => {
            // Its own memory, from what the app saved.
            if (!view.broken) { view.store.changed(); await view.store.flush() }
            await say(how)
            location.reload()
        }
        if (view.broken || !view.handle) return again('restarted from saved data')
        // A page that was reloaded a hundred times has a lot of old code in it.
        if (view.memory.buffer.byteLength > 1 << 30) return again('restarted from saved data, to free memory')
        const table = old.__indirect_function_table ?? view.table, at = old.blood_alloc(bytes, 65536) >>> 0, first = table.length
        const answer = await fetch(`/blood/link?at=${at}&room=${bytes}&table=${first}`, { headers: own })
        // It did not link: the server has said why, on this page too, which goes on with the code it has.
        if (answer.status === 500) return
        if (!answer.ok) return again('restarted from saved data: the new code is much larger')
        const next = JSON.parse(answer.headers.get('x-blood')), module = await WebAssembly.compile(await answer.arrayBuffer())
        table.grow(next.table)
        const { exports } = await WebAssembly.instantiate(module, { env: { ...view.imports.env, memory: view.memory, __indirect_function_table: table } })
        // The runtime's own variables: the heap, the arenas and their free lists. The two codes exchange them, so the new one
        // goes on with everything the app holds.
        if (state.some(([a, b], i) => b - a !== next.state[i][1] - next.state[i][0])) return again('restarted from saved data: another compiler')
        const exchange = () => {
            const m = new Uint8Array(view.memory.buffer), [root, tid] = [2, 3].map((i) => [state[i][0], next.state[i][0]])
            for (const i of [0, 1]) { const [a, b] = state[i], [c, d] = next.state[i], old = m.slice(a, b); m.copyWithin(a, c, d); m.set(old, c) }
            rename(root[1], tid[0], tid[1])
            rename(root[0], tid[1], tid[0])
        }
        // `std.hot` notes which thread owns a value. Blood names a thread by an address inside its runtime. See BloodReload.m.
        const rename = (root, from, to) => {
            const v = new DataView(view.memory.buffer), u = (at) => v.getUint32(at, true)
            if (u(root + 256) !== 2) return
            for (let i = 1, base = u(root + 264), n = u(root + 272); i < n; i++) if (u(base + i * 64 + 40) === from) v.setUint32(base + i * 64 + 40, to, true)
        }
        exchange()
        let kept = 0
        try { kept = exports.blood_ios_adopt(view.handle) } catch (e) { console.error(e); view.broken = true }
        if (!kept) {
            // The app's fields changed shape: save with the old code.
            if (!view.broken) exchange()
            return again('restarted from saved data')
        }
        state = next.state
        number = next.number
        view.table = table
        view.code = exports
        if (kept !== 2) view.native.start()
        view.letGo()
        note(null)
        view.sendTraits(0)
        view.redraw()
        if (kept !== 2) view.bar?.tell(1)
        // What a person sees: the frame with the new code in it. A page in the background draws none until it is looked at.
        // Nor does one that is covered while it calls itself visible, and the next swap waits for this one: not for long.
        if (!document.hidden) await new Promise((r) => { requestAnimationFrame(r); setTimeout(r, 250) })
        await say(`${kept === 2 ? 'state kept' : 'data kept, view state reset'}${document.hidden ? ', the page is in the background' : ''}`)
    }
    let busy = Promise.resolve()
    const events = new EventSource(`/blood/events?t=${encodeURIComponent(key)}&page=${page}&who=${who()}`)
    let run = null
    events.onmessage = ({ data }) => {
        const [kind, words] = JSON.parse(data)
        // The first message of a connection: which start of `vein dev` this is, and the newest code it has.
        if (kind === 'run') { if ((run ?? words[0]) !== words[0] || number < words[1]) location.reload(); run = words[0] }
        if (kind === 'page') location.reload()
        if (kind === 'do') view.asked(words[0], words[1])
        // Literals changed since this code was built, in the order they and new code arrive. 272 is `ui.EV_TELL`.
        if (kind === 'tell') busy = busy.then(() => { if (view.send(272, 0, 0, 0, view.encoder.encode(words))) return say('told') })
        if (kind === 'error') note(words)
        if (kind === 'code') busy = busy.then(() => swap(words)).catch((e) => { console.error(e); say(`failed: ${e.message}`); location.reload() })
    }
}

/**
 * `vein do`: a request goes to the app's code as an event, and what the app says back is posted to the server. The app
 * takes the pictures' boxes; the page takes the picture, of what Blood draws (not of video, maps and other views of the
 * page's own).
 */
function drive(view, own) {
    const DRIVE = 280
    const done = (id, words) => fetch(`/blood/done?id=${id}`, { method: 'POST', headers: own, body: words }).catch(() => {})
    // The console's last lines, for `vein do logs`.
    const logged = [], keep = (kind, words) => { logged.push(`${new Date().toISOString().slice(11, 23)} ${kind} ${words.map(String).join(' ')}`.replace(/\n/g, ' ')); if (logged.length > 500) logged.shift() }
    for (const kind of ['log', 'info', 'warn', 'error', 'debug']) { const was = console[kind].bind(console); console[kind] = (...words) => { keep(kind, words); was(...words) } }
    addEventListener('error', (e) => keep('error', [e.message]))
    addEventListener('unhandledrejection', (e) => keep('error', [e.reason]))
    view.asked = (id, line) => {
        if (line.startsWith('logs|')) return done(id, `log|${logged.slice(-Number(line.slice(5))).join('\n').replace(/\\/g, '\\\\').replace(/\|/g, '\\p').replace(/\n/g, '\\n')}`)
        if (!view.send(DRIVE, 0, id, 0, view.encoder.encode(line))) return done(id, 'no|The app cannot take a request now. Is it still running?')
        // A page nobody looks at gets no refreshes, and the player needs them.
        if (document.hidden) { let left = 120; const t = setInterval(() => { view.send(1, 0, fixed(view.width), fixed(view.height)); if (--left === 0) clearInterval(t) }, 50) }
    }
    const fixed = (x) => Math.round(x * 16)
    view.drive = (id, name, args) => {
        if (name === '@drive') return done(id, new TextDecoder().decode(args))
        // A mistake of the app's: on the page and in the terminal, as a compile error is.
        if (name === '@drive.note') return view.tell(new TextDecoder().decode(args))
        if (name === '@drive.open') return done(id, reopen(view, args.slice()))
        const box = new Reader(args), [x, y, w, h] = [box.num(), box.num(), box.num(), box.num()]
        // Drawn and read in one turn of the page, or the browser has already thrown the drawing away.
        view.redraw()
        const scale = view.canvas.width / view.width
        const out = Object.assign(document.createElement('canvas'), { width: Math.max(1, Math.round(w)), height: Math.max(1, Math.round(h)) })
        const paint = out.getContext('2d')
        paint.fillStyle = getComputedStyle(document.body).backgroundColor
        paint.fillRect(0, 0, out.width, out.height)
        paint.drawImage(view.canvas, x * scale, y * scale, w * scale, h * scale, 0, 0, out.width, out.height)
        done(id, `png|${out.toDataURL('image/png').split(',')[1]}`)
    }
}

/** `vein do restore`: opens the app anew with what was kept, and goes on with what it held when it cannot be. */
function reopen(view, data) {
    if (view.broken || !view.handle) return 'no|The app does not run now.'
    const before = view.saved()
    let said = 'ok|opened'
    view.code.blood_ios_close(view.handle)
    try { view.open(data) } catch (error) { said = `no|The app could not open it: ${error.message}`; view.open(before) }
    view.native.start()
    view.letGo()
    view.sendTraits(0)
    view.redraw()
    view.bar?.tell(1)
    // It is what the app holds from now on, so it is what is on the disk.
    view.store.changed()
    return said
}
