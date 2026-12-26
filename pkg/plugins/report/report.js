// The queue behind `report`, kept in the browser. `report.blood` says what it promises; `Report.swift` and
// `ReportQueue.kt` keep the same rules.
//
// Tabs of one app share the storage, so every entry is a key of its own and no tab writes over another's:
// `<app>|<kind>|<when>|<size>|<number>`, with `|out` once it has been handed to the app. `<app>|no` is the person's no,
// looked at before anything is kept or handed over. One tab at a time hands batches over: the one that holds the lock.
let app = null, hear = null, leading = false, release = null, timer = null, writing = null, pause = 30_000, over = false
// The numbers of the batch that is out; what was last kept under each name and fields, for counting a flood up in place.
const out = new Set(), last = new Map(), dirty = new Set()
const kinds = ['event', 'error', 'crash']

// A browser may refuse to keep anything. That must never stop the app, and is said once.
let refused = false
const store = (f, otherwise) => {
    try { return f(localStorage) } catch (error) {
        if (!refused) console.warn('The reports cannot be kept:', error)
        refused = true
        return otherwise
    }
}
const allowed = () => store((s) => s.getItem(`${app}|no`) === null, false)

// What the storage holds, so that noting one more entry does not walk all of it: read anew before a batch is handed
// over and before entries are deleted, and told by the storage what other tabs do in between.
let index = null, total = 0
const know = (key) => {
    if (!index || index.has(key) || !key.startsWith(`${app}|`) || key === `${app}|no`) return
    const [, rank, at, size, number, sealed] = key.split('|')
    index.set(key, { key, rank: +rank, at: +at, size: +size, number: +number, sealed: !!sealed })
    total += +size
}
const unknow = (key) => {
    total -= index?.get(key)?.size ?? 0
    index?.delete(key)
}
/** The entries' keys, taken apart, as the storage has them now. */
const keys = () => {
    index = new Map()
    total = 0
    store((s) => Array.from({ length: s.length }, (_, i) => s.key(i)).forEach(know))
    return [...index.values()]
}
const remove = (key) => { unknow(key); store((s) => s.removeItem(key)) }
const forget = () => keys().forEach((k) => remove(k.key))

/** What a key holds, or null when it makes no sense. */
const entry = (key) => store((s) => {
    try {
        const e = JSON.parse(s.getItem(key))
        const words = (w) => typeof w === 'string'
        const whole = words(e?.name) && kinds.includes(e.kind) && words(e.version) && words(e.system)
            && Array.isArray(e.fields) && e.fields.every((f) => words(f?.[0]) && words(f?.[1]))
            && [e.number, e.at, e.count].every(Number.isSafeInteger)
        return whole ? e : null
    } catch { return null }
}, null)

const stopRing = () => { clearTimeout(timer); timer = null }
const ringAfter = (ms) => {
    stopRing()
    timer = setTimeout(() => {
        timer = null
        if (out.size) { out.clear(); pause = Math.min(pause * 2, 3_600_000) }
        give()
    }, ms)
}
/** Something waits: hand it over at once when there is a batch's worth, else in ten seconds. */
const wait = () => {
    if (!leading || out.size) return
    const n = index?.size ?? keys().length
    if (n >= 20) give()
    else if (n && timer === null) ringAfter(10_000)
}

const letters = (s) => [...s].length
/** Keeps an entry under a number and a key of its own, which says what a trim needs to know. Null when it cannot. */
const put = (e) => {
    const [high, low] = crypto.getRandomValues(new Uint32Array(2))
    e.number = (high % 2 ** 20) * 2 ** 32 + low
    const size = 100 + letters(e.name) + letters(e.version) + letters(e.system) + e.fields.reduce((n, [a, b]) => n + 8 + letters(a) + letters(b), 0)
    const key = `${app}|${kinds.indexOf(e.kind)}|${e.at}|${size}|${e.number}`
    if (!store((s) => (s.setItem(key, JSON.stringify(e)), true), false)) return null
    know(key)
    return key
}

// A flood of entries costs one write a second.
const write = () => {
    clearTimeout(writing)
    writing = null
    // What is gone from under its name was handed over or forgotten, perhaps by another tab: it is not put back. What
    // was counted here since it was last written goes as an entry of its own.
    if (allowed()) for (const d of dirty) {
        if (store((s) => s.getItem(d.key) === null, true)) {
            if (d.entry.count === d.written) continue
            d.entry = { ...d.entry, count: d.entry.count - d.written }
            d.key = put(d.entry)
        } else store((s) => s.setItem(d.key, JSON.stringify(d.entry)))
        d.written = d.entry.count
    }
    dirty.clear()
}

// Hands the app one batch, crashes first, unless one is already out.
const give = () => {
    stopRing()
    if (!leading || !hear || out.size || !allowed()) return
    write()
    const batch = []
    for (const k of keys().sort((a, b) => (b.rank === 2) - (a.rank === 2) || a.at - b.at)) {
        if (batch.length === 20) break
        const e = entry(k.key)
        if (!e) { remove(k.key); continue }
        // Under another name from now on, so that no tab counts onto what has left.
        if (!k.sealed) {
            store((s) => { const raw = s.getItem(k.key); s.removeItem(k.key); s.setItem(`${k.key}|out`, raw) })
            unknow(k.key)
            know(`${k.key}|out`)
        }
        out.add(e.number)
        batch.push(e)
    }
    if (!batch.length) return
    hear(batch.map((e) => ({ ...e, fields: e.fields.map(([name, value]) => ({ name, value })) })))
    ringAfter(pause)
}

// At most 1,000 entries and 1,000,000 characters: the oldest events go first, then errors, crashes last.
const trim = () => {
    if (!index) keys()
    while (index.size > 1000 || total > 1_000_000) {
        let old = null
        for (const k of index.values()) if (!old || (k.rank - old.rank || k.at - old.at) < 0) old = k
        remove(old.key)
    }
}

const note = (version, kind, name, fields) => {
    if (!allowed()) return
    const at = Date.now(), steady = performance.now(), what = JSON.stringify([kind, name, fields])
    const same = kind !== 'crash' && last.get(what)
    if (same && steady - same.seen < 1000 && store((s) => s.getItem(same.key) !== null, false)) {
        same.seen = steady
        same.entry.count += 1
        dirty.add(same)
        writing ??= setTimeout(write, 1000)
        return
    }
    const e = { number: 0, kind, name, fields, at, count: 1, version, system: navigator.userAgent.slice(0, 200) }
    const key = put(e)
    if (!key) return
    if (last.size > 500) last.clear()
    last.set(what, { key, entry: e, seen: steady, written: 1 })
    trim()
    wait()
}

const quiet = () => {
    stopRing()
    out.clear()
    last.clear()
    dirty.clear()
}

// The first tab to ask holds the lock until it closes or its app stops; then the next one does. Without locks, as on a
// page that is not served securely, every tab hands over and a server drops the doubles by their number.
const lead = () => {
    const take = () => {
        if (over) return
        leading = true
        out.clear()
        pause = 30_000
        // What an earlier visit or another tab left goes out at once.
        if (keys().length) give()
    }
    if (!navigator.locks) return void setTimeout(take, 0)
    // A tab whose app stopped while it waited must not take the lock: nothing would ever be handed over again.
    navigator.locks.request(app, () => over ? Promise.resolve() : new Promise((done) => { release = done; take() })).catch((error) => { console.warn('The reports go out without a lock:', error); take() })
}

// The host says it when Blood stops, not under `vein dev`. Listened for from the start, not from the first call, as the
// app can stop while it opens.
globalThis.addEventListener?.('blood-stopped', ({ detail: { bundle, version, words } }) => {
    app ??= `blood.report:${bundle}`
    // This page's app is over: nothing is handed to it any more, and another tab may hand over from now on.
    over = true
    hear = null
    leading = false
    stopRing()
    release?.()
    release = null
    note(version, 'crash', '', [['words', words]])
})

export default {
    start() {
        app ??= `blood.report:${this.config.bundle}`
        hear = (batch) => this.emit({ batch })
        // Anything another tab wrote while its no was on the way goes.
        if (!allowed()) forget()
        document.addEventListener('visibilitychange', () => {
            if (writing !== null) write()
            if (document.hidden && !out.size) give()
        })
        addEventListener('pagehide', () => { if (writing !== null) write() })
        addEventListener('storage', ({ key, newValue }) => {
            if (!key?.startsWith(`${app}|`)) return
            if (newValue === null) return unknow(key)
            if (key === `${app}|no`) return quiet()
            know(key)
            wait()
        })
        lead()
    },
    add({ kind, name, fields }) { note(this.config.version, kind, name, fields.map((f) => [f.name, f.value])) },
    sent({ numbers }) {
        const gone = new Set(numbers.map(Number))
        for (const k of keys()) if (gone.has(k.number)) remove(k.key)
        for (const n of gone) out.delete(n)
        if (out.size) return
        pause = 30_000
        stopRing()
        wait()
    },
    allowed: () => ({ allowed: allowed() }),
    flush() {
        out.clear()
        pause = 30_000
        give()
    },
    allow({ yes }) {
        if (yes === allowed()) return
        // Forgotten either way, so that nothing from the time of a no is ever handed over.
        if (yes) { forget(); store((s) => s.removeItem(`${app}|no`)) }
        else { store((s) => s.setItem(`${app}|no`, '1')); forget() }
        quiet()
    },
}
