// What `App.save` gave, kept for the next visit. Every host keeps one rule (docs/start.md, "When it is written"): a change is
// written at once when the last write is older than `EVERY`, else when it is that old, and at once when the person
// leaves. The copy is taken on the page's thread; the browser writes it.

/** The least time between two writes, in milliseconds. */
const EVERY = 1000
/** What the app changes as it hears that it was left is written at once too: for this long, and this many times, so that
 * an app that changes all the time does not write at every change. */
const LEAVING = 1000
const HURRIED = 3
/** A state up to this many bytes is copied to the small store in the turn of a tap, which takes about 3 ms at this size.
 * A larger one is copied right after the frame that shows the change, so that the tap does not hold the frame up. */
const AT_ONCE = 600_000
/** How long the browser may take to hand over what it keeps, before the app starts without it. It is waited for in
 * steps: a page that stands still for seconds, on a slow phone, is late itself, and one step late is all it counts. */
const PATIENCE = 4000
const STEP = 500

const text = (data) => {
    if (data.toBase64) return data.toBase64()
    let all = ''
    for (let i = 0; i < data.length; i += 8192) all += String.fromCharCode.apply(null, data.subarray(i, i + 8192))
    return btoa(all)
}
const bytes = (words) => Uint8Array.fromBase64 ? Uint8Array.fromBase64(words) : Uint8Array.from(atob(words), (c) => c.charCodeAt(0))
/** The page's own small store. Where the browser refuses it, it reads as empty and keeps nothing. */
const small = {
    get(key) { try { return localStorage.getItem(key) } catch { return null } },
    set(key, value) { try { localStorage.setItem(key, value); return true } catch { return false } },
    drop(key, value) { try { if (localStorage.getItem(key) === value) localStorage.removeItem(key) } catch { /* Refused. */ } },
}

export class Saved {
    /** `take` copies what the app wants kept, or gives null when it cannot be asked. */
    constructor(bundle, take) {
        // Where all of it was kept before, as base64. A browser without IndexedDB still keeps it there.
        this.before = `blood:${bundle}`
        // What was not yet known to be written: the time of the change, and it. For a page that goes before it is.
        this.word = `blood:${bundle}:last`
        this.name = `blood:${bundle}:state`
        this.take = take
        // When the newest change was made, how new what is known to be written is, and when the last write began. The first
        // two only ever rise, as the newest of what is kept is found by them: see `changed`.
        this.changedAt = this.writtenAt = 0
        // Which of them the app started with, and the browser's answer while it is overdue.
        this.startedAt = 0
        this.late = null
        this.began = -EVERY
        this.left = -LEAVING
        this.hurried = 0
        this.dirty = false
        // The write that is on its way, and what it writes.
        this.writing = this.data = null
        // How large the state was when last copied, and whether a copy waits for the next frame.
        this.size = 0
        this.later = false
    }

    /** Has to be called once, after `read`: the page is watched for being left. */
    watch() {
        const leave = (gone) => { this.left = performance.now(); this.hurried = HURRIED; this.flush(gone) }
        addEventListener('pagehide', () => leave(true))
        document.addEventListener('visibilitychange', () => { if (document.hidden) leave(true) })
        // Another window is in front, which may be the same app.
        addEventListener('blur', () => leave(false))
    }

    /** What was kept, empty when nothing was. */
    async read() {
        const before = small.get(this.before), word = small.get(this.word)
        const kept = await this.open()
        this.late?.then((found) => this.answered(found, before, word), () => { /* Refused after all. */ })
        // What an older build wrote, or a tab that still runs one, is the newest there is.
        if (before !== null) {
            const data = this.decode(before)
            this.startedAt = this.changedAt = Date.now()
            if (kept && await this.put(data, this.changedAt)) small.drop(this.before, before)
            return data
        }
        const at = parseInt(word, 10) || 0
        this.startedAt = this.changedAt = this.writtenAt = Math.max(at, kept?.at ?? 0)
        if (at > (kept?.at ?? 0)) {
            const data = this.decode(word.slice(word.indexOf(' ') + 1))
            if (kept && await this.put(data, at)) small.drop(this.word, word)
            return data
        }
        if (word !== null) small.drop(this.word, word)
        return kept?.data ?? new Uint8Array(0)
    }

    decode(words) { try { return bytes(words) } catch { return new Uint8Array(0) } }

    /** Opens the store and reads it. Null where the browser has none, refuses it or does not answer. */
    async open() {
        let step
        const patience = (async () => {
            for (let i = 0; i < PATIENCE; i += STEP) await new Promise((ok) => { step = setTimeout(ok, STEP) })
            return 'late'
        })()
        const read = async () => {
            const db = await this.connect()
            const t = db.transaction('state'), data = t.objectStore('state').get('data'), at = t.objectStore('state').get('at')
            await new Promise((done, fail) => { t.oncomplete = done; t.onabort = () => fail(t.error) })
            this.db = db
            return { data: data.result, at: at.result ?? 0 }
        }
        try {
            const reading = read()
            const got = await Promise.race([reading, patience])
            if (got !== 'late') return got
            // Something is kept there, perhaps. Writing over it without having read it could lose it.
            this.shut = true
            this.late = reading
            console.warn('Blood: the browser has not handed over what was saved. Nothing is saved until it does.')
        } catch (error) { console.warn('Blood: no IndexedDB.', error) } finally { clearTimeout(step) }
        return null
    }

    /** The browser handed over `kept` after the app had started without it, with what `before` or `word` held. */
    async answered(kept, before, word) {
        const at = before === null ? parseInt(word, 10) || 0 : Infinity
        if (kept.data && (at === 0 || kept.at > at)) {
            console.warn('Blood: what was saved came too late for this visit. It is kept as it is, and nothing is saved until the page is loaded again.')
            return
        }
        // The app has the newest there was, so it may write.
        this.shut = false
        if (before !== null && await this.put(this.decode(before), this.startedAt)) small.drop(this.before, before)
        // What was changed meanwhile had nowhere to go.
        if (this.changedAt > this.startedAt) { this.dirty = true; this.write() }
    }

    async connect() {
        return new Promise((done, fail) => {
            const r = indexedDB.open(this.name, 1)
            r.onupgradeneeded = () => r.result.createObjectStore('state')
            r.onsuccess = () => { r.result.onversionchange = () => r.result.close(); done(r.result) }
            r.onerror = r.onblocked = () => fail(r.error)
        })
    }

    /** Writes in one step: a page that goes in the middle leaves the one before. Answers whether it was written. */
    async put(data, at, again) {
        if (this.shut) return false
        if (!this.db) {
            const done = small.set(this.before, text(data))
            if (done) this.writtenAt = at
            else console.warn('Cannot save: the browser does not let the page keep this much.')
            return done
        }
        try {
            // Nothing is awaited before this: a page that is going has no later turn.
            await new Promise((done, fail) => {
                const t = this.db.transaction('state', 'readwrite'), s = t.objectStore('state')
                s.put(data, 'data')
                s.put(at, 'at')
                t.oncomplete = done
                t.onabort = () => fail(t.error)
                // A page that is going may not get another turn to say that nothing follows.
                t.commit?.()
            })
            this.writtenAt = Math.max(this.writtenAt, at)
            return true
        } catch (error) {
            // Safari loses the connection of a page that was away for long. A new one does.
            if (!again && error?.name !== 'QuotaExceededError') {
                try { this.db = await this.connect(); return this.put(data, at, true) } catch { /* Said below. */ }
            }
            console.warn('Cannot save:', error)
            return false
        }
    }

    /**
     * The app has something new to keep. `acted`: the person did it, with a key, words typed or the end of a tap or a
     * drag. A page can go and run nothing, as in a crash, and what they saw of their own doing has to be there again.
     */
    changed(acted) {
        this.dirty = true
        // Two changes may fall into one millisecond, and a clock may be set back. The later change is newer all the same.
        this.changedAt = Math.max(Date.now(), this.changedAt + 1)
        const now = performance.now()
        const hurry = this.hurried > 0 && now - this.left < LEAVING
        if (hurry) this.hurried--
        // A write that is due is made from the change itself: a page that is typed at or drawing all the time keeps a
        // timer waiting for seconds. A timer that is waiting stays where it is, or a busy app would write nothing.
        if (hurry || now - this.began >= EVERY) queueMicrotask(() => this.write())
        else {
            this.timer ??= setTimeout(() => this.write(), this.began + EVERY - now)
            if (acted && !this.shut) this.size <= AT_ONCE ? this.hold() : this.holdAfterFrame()
        }
    }

    /** Puts a change that waits for its turn where the page going cannot take it: in the small store, in this turn. */
    hold() {
        if (!this.dirty) return
        // Without IndexedDB the small store is where all is kept, and writing there takes no turn.
        if (!this.db) { this.write(); return }
        const data = this.take()
        if (!data) return
        this.size = data.length
        this.keepLast(data)
    }

    holdAfterFrame() {
        if (this.later) return
        this.later = true
        requestAnimationFrame(() => setTimeout(() => { this.later = false; this.hold() }))
    }

    /** Keeps `data` as the last word, unless another tab keeps a newer one. */
    keepLast(data) {
        const old = small.get(this.word)
        if (old === null || parseInt(old, 10) <= this.changedAt) small.set(this.word, `${this.changedAt} ${text(data)}`)
    }

    /**
     * Writes what is new. The browser's answer to the write before is not waited for: a busy page can keep it waiting as
     * it keeps timers, and the write itself needs neither.
     */
    write() {
        clearTimeout(this.timer)
        this.timer = undefined
        if (!this.dirty) return this.writing
        const data = this.take()
        if (!data) return this.writing
        this.dirty = false
        this.began = performance.now()
        this.data = data
        this.size = data.length
        const written = this.writing = this.put(data, this.changedAt).then(() => {
            if (this.writing === written) this.writing = this.data = null
        })
        return written
    }

    /** Writes now. `gone`: the page may be gone before the browser is done, so it keeps a last word as well. */
    flush(gone) {
        const written = this.write()
        if (gone && this.db && this.data && this.writtenAt < this.changedAt) this.keepLast(this.data)
        return written
    }
}
