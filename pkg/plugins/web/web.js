import { Failure } from 'blood'

const isWeb = (link) => /^https?:/i.test(link) && URL.canParse(link)
const check = (link) => { if (!isWeb(link)) throw new Failure('failed', `"${link}" is not a web address.`); return link }
const closed = (tab) => new Promise((done) => { const t = setInterval(() => { if (tab.closed) { clearInterval(t); done() } }, 300) })
const signInWindow = (link) => window.open(link, 'sign-in', 'popup,width=480,height=720')
const tab = (link) => { const t = window.open(link, '_blank'); if (t) t.opener = null; return t }
// The page `open` or a sign-in waits on, and the window `prepare` opened for one still to come, for `finish`.
let shown = null, ready = null

export default {
    async open({ url }) {
        const t = tab(check(url))
        if (!t) throw new Failure('unavailable', 'The browser did not let the page open. It has to come right after a tap.')
        await closed(shown = t)
        return 'closed'
    },
    returnAddress: () => ({ returnAddress: new URL('back.html', document.baseURI).href }),
    // A window opened in the tap may be sent anywhere later: `signIn` asks for the same name.
    prepare(_, answers) {
        const t = ready = signInWindow('')
        answers.onStop(() => { if (t && ready === t) { ready = null; t.close() } })
    },
    // A browser cannot catch `myapp://`. The sign-in page sends the person to `back.html` beside this page instead, which passes the address on.
    signIn({ url }) {
        const held = ready
        ready = null
        if (held?.closed) throw new Failure('cancelled', 'Cancelled.')
        if (!isWeb(url)) held?.close()
        const t = signInWindow(check(url))
        if (!t) throw new Failure('unavailable', 'The browser did not let the page open. It has to come right after a tap.')
        shown = t
        const back = new BroadcastChannel(`blood:${this.config.bundle}:back`)
        return new Promise((done, fail) => {
            let answered = false
            back.onmessage = ({ data }) => { answered = true; back.close(); t.close(); done({ back: String(data) }) }
            closed(t).then(() => setTimeout(() => { if (!answered) { back.close(); fail(new Failure('cancelled', 'Cancelled.')) } }, 300))
        })
    },
    // `ready` is kept: the `signIn` it was for finds it closed, and is cancelled.
    finish() { shown?.close(); ready?.close(); shown = null },
}
