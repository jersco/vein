import { Failure } from 'blood'

const isWeb = (link) => /^https?:/i.test(link) && URL.canParse(link)
const tab = (link) => { const t = window.open(link, '_blank'); if (t) t.opener = null; return t }

/** What `webview.judge` says in Blood, for the links Blood never sees. `hosts` come from it in the form compared here. */
const verdict = (link, hosts, refused) => {
    let url
    try { url = new URL(link) } catch { return 'refused' }
    const kind = url.protocol.slice(0, -1)
    if (refused.includes(kind)) return 'refused'
    if (kind !== 'http' && kind !== 'https') return 'out'
    const host = url.hostname.replace(/\.+$/, '')
    return !hosts.length || hosts.some((h) => host === h || host.endsWith(`.${h}`)) ? 'here' : 'out'
}

/** Selects the next place `words` stand in `win` and scrolls to it, or with no words takes the selection off. */
const mark = (win, words) => words ? win.find?.(words, false, false, true) : win.getSelection().removeAllRanges()

/** The pages on screen, by the name the app tells them things by. */
const pages = new Map()

// What reads a page, as Blood sends it ahead of each call that needs it.
let reader = ''

const sleep = (ms) => new Promise((done) => setTimeout(done, ms))
const after = (seconds) => performance.now() + seconds * 1000
const otherSite = () => new Failure('unavailable', 'A browser lets no app read a page of another site.')
const notAllowed = () => new Failure('denied', 'The rules do not let this page be shown.')

/**
 * What the page answers to `script`, once it is there, may be asked, and has an answer. Asked again a tenth of a second
 * on until the time is up, which also carries a step over a page that was left for another.
 */
async function asked(page, script, late, end, again = true) {
    for (;;) {
        const over = performance.now() >= end, view = page()
        if (view?.answerable()) {
            try {
                const said = await view.evaluate(over ? late : script)
                if (typeof said === 'string') {
                    // A page that has taken over the script's own tools may answer anything.
                    if (said.length > 4_000_000) throw new Failure('failed', "The page's answer is too large.")
                    return said
                }
                if (over || !again) throw new Failure('failed', 'The page gave no answer.')
            } catch (e) {
                if (e instanceof Failure) throw e
                if (over || !again) throw new Failure('failed', String(e?.message ?? e))
            }
        } else if (over) throw new Failure('missing', view ? 'The page did not load in time.' : 'There is no such page.')
        await sleep(100)
    }
}

const element = (o) => ({
    words: String(o?.words ?? ''), value: String(o?.value ?? ''),
    attributes: (Array.isArray(o?.attributes) ? o.attributes : []).map((a) => ({ name: String(a?.name ?? ''), value: String(a?.value ?? '') })),
    x: Number(o?.x) || 0, y: Number(o?.y) || 0, width: Number(o?.width) || 0, height: Number(o?.height) || 0, seen: o?.seen === true,
})

async function answers(page, script, steps, end) {
    const all = { url: '', title: '', steps: [], cut: false }
    for (const step of steps) {
        const said = await asked(page, `(${script})(${step}, false)`, `(${script})(${step}, true)`, end)
        let o
        try { o = JSON.parse(said) } catch { throw new Failure('failed', "The page's answer could not be read.") }
        if (typeof o?.error === 'string') throw new Failure('failed', o.error)
        all.url = String(o?.url ?? '')
        all.title = String(o?.title ?? '')
        all.cut ||= o?.cut === true
        all.steps.push((Array.isArray(o?.found) ? o.found : []).map(element))
    }
    return { found: all }
}

/**
 * A page in a frame. A browser lets nothing of another site be read or followed, so only pages of the app's own address
 * have a history, a title and the rules at their links here; `webview.Browser` opens any other in a tab.
 */
function view({ say }, unseen = false) {
    const frame = document.createElement('iframe')
    frame.style.cssText = 'width:100%;height:100%;border:0;display:block;background:#fff;'
    let name = '', source = '', rules = { hosts: [] }, refused = [], html = false, alone = false, slow = 0, tucked = false, anchor = 0
    // Our own history: the frame's is one with the app's, and going back in that could leave the app.
    let trail = [], at = -1
    // `shown` is the address of the page that is there, `asked` the one on its way: only the first is told.
    let shown = '', coming = ''
    // Why there will be no page to ask, and whether a page given as HTML has arrived.
    let lost = null, loaded = false, asks = 0
    const waiting = new Map()
    const dialogs = unseen ? '' : ' allow-popups allow-modals'
    const own = () => { try { return frame.contentWindow.location.href !== 'about:blank' && frame.contentWindow.location.origin === location.origin } catch { return false } }
    const changed = (more) => say({ changed: {
        url: shown, title: '', progress: more.loading ? 0.3 : 1, loading: false, back: at > 0, forward: at < trail.length - 1,
        secure: /^https:/i.test(shown), slow: false, browser: 'a new tab', ...more,
    } })
    const broke = (cause, url) => say({ broke: { cause, words: '', url } })
    // A page nobody sees opens nothing.
    const open = (link) => !unseen && tab(link)
    const away = (link) => { if (open(link)) say({ left: link }); else say({ elsewhere: link }) }

    const load = (link) => {
        clearTimeout(slow)
        html = link.startsWith('<')
        // A frame needs a name for a screen reader: the page's own title where it is ours to read, else whose it is.
        frame.title = (html ? new DOMParser().parseFromString(link, 'text/html').title : URL.canParse(link, location.href) && new URL(link, location.href).host) || location.host
        lost = null
        loaded = false
        if (html) {
            // Without allow-same-origin a page given as HTML cannot touch the app around it.
            frame.sandbox = `allow-scripts allow-forms${dialogs}`
            // What pages say on a phone: webkit.messageHandlers.app.postMessage("…").
            // Nothing outside can reach into it either, so it is asked by a message to find in itself.
            frame.srcdoc = `<script>window.webkit={messageHandlers:{app:{postMessage:(words)=>parent.postMessage({blood:'said',words},'*')}}};addEventListener('message',(e)=>{if(e.source!==parent)return;const d=e.data;if(d?.blood==='mark')(${mark})(window,d.words);if(d?.blood==='ask'){let value,error;try{value=(0,eval)(d.expr)}catch(x){error=String(x?.message??x)}parent.postMessage({blood:'answer',n:d.n,value,error},'*')}})</script>${link}`
            return
        }
        const what = verdict(link, rules.hosts, refused)
        if (what !== 'here') lost = notAllowed()
        if (what === 'refused') return broke('refused', link)
        if (what === 'out') return away(link)
        if (!navigator.onLine) { lost = new Failure('unavailable', 'This device is offline.'); return broke('offline', link) }
        const mine = new URL(link).origin === location.origin
        if (!mine) lost = otherSite()
        // Nothing could be read of it, so it is not even fetched.
        if (!mine && unseen) return
        // Another site may refuse to be framed, with nothing to tell that it did: the browser does not try.
        if (alone && !mine) return away(link)
        frame.removeAttribute('srcdoc')
        // Never allow-top-navigation: a page does not move the app.
        frame.sandbox = `allow-scripts allow-same-origin allow-forms${dialogs}`
        coming = link
        changed({ loading: true })
        slow = setTimeout(() => changed({ loading: true, slow: true }), 10000)
        frame.src = link
    }
    /** The page at `link` is there: it takes its place in the history. */
    const arrived = (link) => {
        shown = link
        if (link === trail[at]) return
        if (link === trail[at - 1]) at--
        else if (link === trail[at + 1]) at++
        else { trail = [...trail.slice(0, at + 1), link]; at = trail.length - 1 }
    }

    /** What a page of our own address lets be seen and done. */
    const inside = () => {
        const win = frame.contentWindow, doc = win.document
        win.webkit = { messageHandlers: { app: { postMessage: (words) => say({ said: typeof words === 'string' ? words : JSON.stringify(words) }) } } }
        doc.addEventListener('click', (e) => {
            const a = e.target.closest?.('a[href]')
            if (!a) return
            const what = verdict(a.href, rules.hosts, refused)
            if (what === 'here' && new URL(a.href).origin === location.origin && a.target !== '_blank') return
            e.preventDefault()
            if (what === 'here' && new URL(a.href).origin === location.origin) load(a.href)
            else if (what !== 'refused') open(a.href)
        }, true)
        win.addEventListener('scroll', () => {
            const y = win.scrollY, end = doc.documentElement.scrollHeight - win.innerHeight
            let down = tucked
            if (y <= 0) { down = false; anchor = 0 } else if (end < 200 || y > end - 80) return
            else if (tucked) { anchor = Math.max(anchor, y); if (anchor - y > 40) down = false }
            else { anchor = Math.min(anchor, y); if (y - anchor > 40) down = true }
            if (down === tucked) return
            tucked = down
            anchor = y
            say({ scrolled: down })
        }, { passive: true })
    }
    frame.onload = () => {
        if (!source) return
        clearTimeout(slow)
        loaded = true
        if (html) return changed({ url: '', secure: false, back: false, forward: false })
        if (!own()) {
            // Of another site in a screen, only that it arrived is known. The browser never has one: it came from a link.
            if (!alone) { arrived(coming); return changed({}) }
            frame.removeAttribute('src')
            return say({ elsewhere: coming })
        }
        const now = frame.contentWindow.location.href
        if (verdict(now, rules.hosts, refused) !== 'here') { frame.removeAttribute('src'); return away(now) }
        arrived(now)
        inside()
        changed({ title: frame.contentDocument.title })
    }
    const hear = (e) => {
        if (e.source !== frame.contentWindow || !html) return
        if (e.data?.blood === 'said') say({ said: typeof e.data.words === 'string' ? e.data.words : JSON.stringify(e.data.words) })
        if (e.data?.blood === 'answer') waiting.get(e.data.n)?.(e.data)
    }
    addEventListener('message', hear)

    const find = (words) => {
        if (html) frame.contentWindow?.postMessage({ blood: 'mark', words }, '*')
        else if (own()) mark(frame.contentWindow, words)
    }
    const told = (what) => {
        if (what?.outside !== undefined) { if (isWeb(what.outside)) tab(what.outside) }
        else if (what === 'back' && at > 0) load(trail[at - 1])
        else if (what === 'forward' && at < trail.length - 1) load(trail[at + 1])
        else if (what === 'reload') load(shown || source)
        else if (what === 'stop') { clearTimeout(slow); if (own()) frame.contentWindow.stop(); changed({}) }
        else if (what === 'unfind') find('')
        else if (what?.go !== undefined) load(what.go)
        else if (what?.find !== undefined) find(what.find)
    }
    /** Whether there is a page to ask now. It throws where there never will be, or where the app may not. */
    const answerable = () => {
        if (html) return loaded
        let at
        try { at = frame.contentWindow.location.href } catch { throw otherSite() }
        if (at === 'about:blank') { if (lost) throw lost; return false }
        if (verdict(at, rules.hosts, refused) !== 'here') throw notAllowed()
        return true
    }
    /**
     * The page's script run on a page of the app's own address, from here: what the page's content policy says is about
     * its own scripts. A page given as HTML cannot be reached into, and is sent it to run by itself.
     */
    const evaluate = (script) => {
        if (!html) {
            try { return new Function('window', `with (window) return ${script}`)(frame.contentWindow) }
            catch (e) { throw e instanceof EvalError ? new Failure('unavailable', "The app's content policy lets no script be run.") : e }
        }
        return new Promise((done, fail) => {
            const n = ++asks
            const end = (then) => { clearTimeout(timer); waiting.delete(n); then() }
            const timer = setTimeout(() => end(() => done(null)), 5000)
            waiting.set(n, ({ value, error }) => end(() => error === undefined ? done(value) : fail(new Error(error))))
            frame.contentWindow.postMessage({ blood: 'ask', n, expr: script }, '*')
        })
    }
    const it = {
        element: frame,
        told,
        answerable,
        evaluate,
        update(a) {
            if (a.name !== name) {
                pages.delete(name)
                name = a.name
                pages.set(name, it)
                // The name `webview.Browser` gives its page: there it is all that is shown.
                alone = name.startsWith('browser ')
            }
            rules = a.rules
            refused = a.refused
            if (a.url === source) return
            source = a.url
            trail = []
            at = -1
            shown = ''
            if (source.startsWith('<') || URL.canParse(source)) load(source)
            else broke('refused', source)
        },
        gone() { clearTimeout(slow); removeEventListener('message', hear); if (pages.get(name) === it) pages.delete(name) },
    }
    return it
}

export default {
    tell({ page, what }) { pages.get(page)?.told(what) },
    script({ text }) { reader = text },
    perform({ page, steps, seconds }) { return answers(() => pages.get(page), reader, steps, after(seconds)) },
    async read({ url, steps, rules, refused, seconds }) {
        const script = reader, end = after(seconds), it = view({ say() {} }, true)
        // Off the screen and at a phone's size. Not `visibility: hidden`, which a browser may hold back for.
        it.element.style.cssText = 'position:fixed;left:-10000px;top:0;width:390px;height:844px;border:0;opacity:0;pointer-events:none'
        it.element.inert = true
        document.body.append(it.element)
        try {
            it.update({ name: '', url, rules, refused })
            return await answers(() => it, script, steps, end)
        } finally { it.element.remove(); it.gone() }
    },
    async run({ page, script }) {
        const said = await asked(() => pages.get(page), script, script, after(10), false)
        if (!said.startsWith('=')) throw new Failure('failed', said.slice(1))
        return { ran: said.slice(1) }
    },
    views: { page: view },
}
