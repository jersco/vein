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

/**
 * A page in a frame. A browser lets nothing of another site be read or followed, so only pages of the app's own address
 * have a history, a title and the rules at their links here; `webview.Browser` opens any other in a tab.
 */
function view({ say }) {
    const frame = document.createElement('iframe')
    frame.style.cssText = 'width:100%;height:100%;border:0;display:block;background:#fff;'
    let name = '', source = '', rules = { hosts: [] }, refused = [], html = false, alone = false, slow = 0, tucked = false, anchor = 0
    // Our own history: the frame's is one with the app's, and going back in that could leave the app.
    let trail = [], at = -1
    // `shown` is the address of the page that is there, `asked` the one on its way: only the first is told.
    let shown = '', asked = ''
    const own = () => { try { return frame.contentWindow.location.href !== 'about:blank' && frame.contentWindow.location.origin === location.origin } catch { return false } }
    const changed = (more) => say({ changed: {
        url: shown, title: '', progress: more.loading ? 0.3 : 1, loading: false, back: at > 0, forward: at < trail.length - 1,
        secure: /^https:/i.test(shown), slow: false, browser: 'a new tab', ...more,
    } })
    const broke = (cause, url) => say({ broke: { cause, words: '', url } })
    const away = (link) => { if (tab(link)) say({ left: link }); else say({ elsewhere: link }) }

    const load = (link) => {
        clearTimeout(slow)
        html = link.startsWith('<')
        // A frame needs a name for a screen reader: the page's own title where it is ours to read, else whose it is.
        frame.title = (html ? new DOMParser().parseFromString(link, 'text/html').title : URL.canParse(link, location.href) && new URL(link, location.href).host) || location.host
        if (html) {
            // Without allow-same-origin a page given as HTML cannot touch the app around it.
            frame.sandbox = 'allow-scripts allow-forms allow-popups allow-modals'
            // What pages say on a phone: webkit.messageHandlers.app.postMessage("…").
            // Nothing outside can reach into it either, so it is asked by a message to find in itself.
            frame.srcdoc = `<script>window.webkit={messageHandlers:{app:{postMessage:(words)=>parent.postMessage({blood:'said',words},'*')}}};addEventListener('message',(e)=>{if(e.source===parent&&e.data?.blood==='mark')(${mark})(window,e.data.words)})</script>${link}`
            return
        }
        const what = verdict(link, rules.hosts, refused)
        if (what === 'refused') return broke('refused', link)
        if (what === 'out') return away(link)
        if (!navigator.onLine) return broke('offline', link)
        const mine = new URL(link).origin === location.origin
        // Another site may refuse to be framed, with nothing to tell that it did: the browser does not try.
        if (alone && !mine) return away(link)
        frame.removeAttribute('srcdoc')
        // Never allow-top-navigation: a page does not move the app.
        frame.sandbox = 'allow-scripts allow-same-origin allow-forms allow-popups allow-modals'
        asked = link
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
            else if (what !== 'refused') tab(a.href)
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
        if (html) return changed({ url: '', secure: false, back: false, forward: false })
        if (!own()) {
            // Of another site in a screen, only that it arrived is known. The browser never has one: it came from a link.
            if (!alone) { arrived(asked); return changed({}) }
            frame.removeAttribute('src')
            return say({ elsewhere: asked })
        }
        const now = frame.contentWindow.location.href
        if (verdict(now, rules.hosts, refused) !== 'here') { frame.removeAttribute('src'); return away(now) }
        arrived(now)
        inside()
        changed({ title: frame.contentDocument.title })
    }
    const hear = (e) => { if (e.source === frame.contentWindow && html && e.data?.blood === 'said') say({ said: typeof e.data.words === 'string' ? e.data.words : JSON.stringify(e.data.words) }) }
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
    const it = {
        element: frame,
        update(a) {
            if (a.name !== name) {
                pages.delete(name)
                name = a.name
                pages.set(name, told)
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
        gone() { clearTimeout(slow); removeEventListener('message', hear); if (pages.get(name) === told) pages.delete(name) },
    }
    return it
}

export default {
    tell({ page, what }) { pages.get(page)?.(what) },
    views: { page: view },
}
