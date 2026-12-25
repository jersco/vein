import { Failure } from 'blood'

const isWeb = (link) => /^https?:/i.test(link) && URL.canParse(link)
const check = (link) => { if (!isWeb(link)) throw new Failure('failed', `"${link}" is not a web address.`); return link }
const closed = (tab) => new Promise((done) => { const t = setInterval(() => { if (tab.closed) { clearInterval(t); done() } }, 300) })
const tab = (link) => { const t = window.open(link, '_blank'); if (t) t.opener = null; return t }
/** Kinds of link that could run code or read a file of the app's. */
const REFUSED = ['', 'javascript:', 'data:', 'file:', 'blob:', 'vbscript:', 'about:', 'content:', 'intent:']

export default {
    async open({ url }) {
        const t = tab(check(url))
        if (!t) throw new Failure('unavailable', 'The browser did not let the page open. It has to come right after a tap.')
        await closed(t)
        return 'closed'
    },
    // A browser cannot catch `myapp://`. The sign-in page sends the person to `back.html` beside this page instead, which passes the address on.
    signIn({ url }) {
        const t = window.open(check(url), 'sign-in', 'popup,width=480,height=720')
        if (!t) throw new Failure('unavailable', 'The browser did not let the page open. It has to come right after a tap.')
        const back = new BroadcastChannel(`blood:${this.config.bundle}:back`)
        return new Promise((done, fail) => {
            let answered = false
            back.onmessage = ({ data }) => { answered = true; back.close(); t.close(); done({ back: String(data) }) }
            closed(t).then(() => setTimeout(() => { if (!answered) { back.close(); fail(new Failure('cancelled', 'Cancelled.')) } }, 300))
        })
    },
    outside({ url }) {
        if (!URL.canParse(url) || REFUSED.includes(new URL(url).protocol)) throw new Failure('failed', `"${url}" cannot be opened.`)
        // A link for another app leaves the page where it is.
        if (isWeb(url)) tab(url)
        else location.href = url
    },
}
