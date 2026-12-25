// What `App.save` gave, kept for the next visit. Every host keeps one rule (docs/start.md, "When it is written"): a change is
// written at once when the last write is older than `EVERY`, else when it is that old, and at once when the person
// leaves. The copy is taken on the page's thread; the browser writes it.

/** The least time between two writes, in milliseconds. */
const EVERY = 1000
/** What the app changes as it hears that it was left is written at once too: a hidden page's timers can be a second late.
 * No longer than it takes to hear it, or an app that changes all the time would write at every change. */
const LEAVING = 100
/** A write the browser has said nothing about for this long is not waited for. */
const LATE = 2 * EVERY
/** How long the browser may take to hand over what it keeps, before the app starts without it. */
const PATIENCE = 4000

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
        // What was not yet known to be written when the page went: the time of the change, and it.
        this.word = `blood:${bundle}:last`
        this.name = `blood:${bundle}:state`
        this.take = take
        // When the newest change was made, how new what is known to be written is, and when the last write began.
        this.changedAt = this.writtenAt = 0
        this.began = -EVERY
        this.left = -LEAVING
        this.dirty = false
        // The write that is on its way, and what it writes.
        this.writing = this.data = null
    }

    /** Has to be called once, after `read`: the page is watched for being left. */
    watch() {
        const leave = () => { this.left = performance.now(); this.flush(true) }
        addEventListener('pagehide', leave)
        document.addEventListener('visibilitychange', () => { if (document.hidden) leave() })
        // Another window is in front, which may be the same app.
        addEventListener('blur', () => { this.left = performance.now(); this.flush() })
    }

    /** What was kept, empty when nothing was. */
    async read() {
        const before = small.get(this.before), word = small.get(this.word)
        const kept = await this.open()
        // What an older build wrote, or a tab that still runs one, is the newest there is.
        if (before !== null) {
            const data = this.decode(before)
            if (kept && await this.put(data, Date.now())) small.drop(this.before, before)
            return data
        }
        const at = word === null ? 0 : parseInt(word, 10)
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
        let late
        const patience = new Promise((ok) => { late = setTimeout(() => ok('late'), PATIENCE) })
        const read = async () => {
            const db = await this.connect()
            const t = db.transaction('state'), data = t.objectStore('state').get('data'), at = t.objectStore('state').get('at')
            await new Promise((done, fail) => { t.oncomplete = done; t.onabort = () => fail(t.error) })
            this.db = db
            return { data: data.result, at: at.result ?? 0 }
        }
        try {
            const got = await Promise.race([read(), patience])
            if (got !== 'late') return got
            // Something is kept there, perhaps. Writing over it without having read it could lose it.
            this.shut = true
            console.warn('Blood: the browser did not hand over what was saved. Nothing is saved until the page is loaded again.')
        } catch (error) { console.warn('Blood: no IndexedDB.', error) } finally { clearTimeout(late) }
        return null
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

    /** The app has something new to keep. */
    changed() {
        this.dirty = true
        this.changedAt = Date.now()
        const now = performance.now()
        // A write that is due is made from the change itself: a page that is typed at or drawing all the time keeps a
        // timer waiting for seconds. A timer that is waiting stays where it is, or a busy app would write nothing.
        if (now - this.left < LEAVING || now - this.began >= EVERY) queueMicrotask(() => this.write())
        else this.timer ??= setTimeout(() => this.write(), this.began + EVERY - now)
    }

    /**
     * Writes what is new. One write at a time, unless it cannot wait (`now`) or the one before is late: a busy page can
     * keep the browser's answer waiting as it keeps timers, and the write itself needs neither.
     */
    write(now) {
        clearTimeout(this.timer)
        this.timer = undefined
        if (!this.dirty || this.writing && !now && performance.now() - this.began < LATE) return this.writing
        const data = this.take()
        if (!data) return this.writing
        this.dirty = false
        this.began = performance.now()
        this.data = data
        const written = this.writing = this.put(data, this.changedAt).then(() => {
            if (this.writing !== written) return
            this.writing = this.data = null
            if (!this.dirty) return
            if (performance.now() - this.left < LEAVING) this.write()
            else this.timer ??= setTimeout(() => this.write(), Math.max(0, this.began + EVERY - performance.now()))
        })
        return written
    }

    /** Writes now. `gone`: the page may be gone before the browser is done, so it keeps a last word as well. */
    flush(gone) {
        const written = this.write(true)
        if (gone && this.db && this.data && this.writtenAt < this.changedAt) {
            const old = small.get(this.word)
            if (old === null || parseInt(old, 10) <= this.changedAt) small.set(this.word, `${this.changedAt} ${text(this.data)}`)
        }
        return written
    }
}
