// Swaps new code into the running page. `vein dev web` is on the other side.

/**
 * New code shares the memory and the function table of the old code, so everything the app holds stays where it is. The
 * old code is never freed: text and functions the state points at live in it.
 */
export async function develop(view, about) {
    const say = (words) => fetch('/blood/said', { method: 'POST', body: words }).catch(() => {})
    const note = (words) => {
        if (!words) { view.note?.remove(); view.note = null; return }
        if (!view.note) { view.note = document.createElement('pre'); view.note.style.cssText = 'position:absolute;left:8px;right:8px;bottom:8px;z-index:10;max-height:60%;overflow:auto;margin:0;padding:14px 16px;border-radius:14px;background:#2b0d0d;color:#ffd7d3;font:12px/1.45 ui-monospace,Menlo,monospace;white-space:pre-wrap;'; view.box.append(view.note) }
        view.note.textContent = words
    }
    view.tell = (words) => { note(words); say(words) }
    view.failed = (words) => { note(`${words}\nSave a file to go on.`); say(`stopped: ${words}`) }
    let { state, number } = about
    const swap = async (bytes) => {
        const old = view.code
        const again = async (how) => {
            // Its own memory, from what the app saved.
            const saved = view.broken ? null : view.saved()
            if (saved) { try { localStorage.setItem(view.storage, btoa(String.fromCharCode(...saved))) } catch { /* Too large to pass on. */ } }
            await say(how)
            location.reload()
        }
        if (view.broken || !view.handle) return again('restarted from saved data')
        // A page that was reloaded a hundred times has a lot of old code in it.
        if (view.memory.buffer.byteLength > 1 << 30) return again('restarted from saved data, to free memory')
        const table = old.__indirect_function_table ?? view.table, at = old.blood_alloc(bytes, 65536) >>> 0, first = table.length
        const answer = await fetch(`/blood/link?at=${at}&room=${bytes}&table=${first}`)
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
        view.finger = null
        view.coast = 0
        view.told.fill(0)
        note(null)
        view.sendTraits(0)
        view.redraw()
        view.tellGlass()
        // What a person sees: the frame with the new code in it.
        await new Promise((r) => requestAnimationFrame(r))
        await say(kept === 2 ? 'state kept' : 'data kept, view state reset')
    }
    let busy = Promise.resolve()
    const events = new EventSource('/blood/events')
    let run = null
    events.onmessage = ({ data }) => {
        const [kind, words] = JSON.parse(data)
        // The first message of a connection: which start of `vein dev` this is, and the newest code it has.
        if (kind === 'run') { if ((run ?? words[0]) !== words[0] || number < words[1]) location.reload(); run = words[0] }
        if (kind === 'page') location.reload()
        if (kind === 'error') note(words)
        if (kind === 'code') busy = busy.then(() => swap(words)).catch((e) => { console.error(e); say(`failed: ${e.message}`); location.reload() })
    }
}
