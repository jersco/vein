import { Failure } from 'blood'
export default (m) => {
    const check = (link) => { if (!/^https?:/.test(link) || !URL.canParse(link)) throw new Failure('failed', `"${link}" is not a web address.`); return link }
    const wait = (page, f) => { const t = setInterval(() => { if (page.closed) { clearInterval(t); f() } }, 300); return t }
    m.on('open', (call) => {
        const page = open(check(call.args.text()), '_blank')
        if (!page) throw new Failure('unavailable', 'The browser did not let the page open. It has to come right after a tap.')
        page.opener = null
        wait(page, () => call.reply('closed'))
    })
    // A browser cannot catch `myapp://`. The sign-in page sends the person to `back.html` beside this page instead, which passes the address on.
    m.on('sign_in', (call) => {
        const link = check(call.args.text()), page = open(link, 'sign-in', 'popup,width=480,height=720')
        if (!page) throw new Failure('unavailable', 'The browser did not let the page open. It has to come right after a tap.')
        const back = new BroadcastChannel(`blood:${m.config.bundle}:back`), end = () => { clearInterval(timer); back.close() }
        const timer = wait(page, () => setTimeout(() => { if (!done) { end(); call.fail('cancelled', 'Cancelled.') } }, 300))
        let done = false
        back.onmessage = ({ data }) => { done = true; end(); page.close(); call.reply('back', (w) => w.text(String(data))) }
    })
    m.view('page', ({ say }) => {
        const page = document.createElement('iframe')
        page.style.cssText = 'width:100%;height:100%;border:0;display:block;background:#fff;'
        // Without allow-same-origin a page given as HTML cannot touch the app around it.
        let source = '', own = false
        page.onload = () => { if (!source) return; let title = ''; try { title = page.contentDocument?.title ?? '' } catch { /* Another site. */ } say('loaded', (w) => w.text(own ? '' : source).text(title)) }
        const hear = (e) => { if (e.source === page.contentWindow && own && e.data?.blood === 'said') say('said', (w) => w.text(typeof e.data.words === 'string' ? e.data.words : JSON.stringify(e.data.words))) }
        addEventListener('message', hear)
        return {
            element: page,
            update(r) {
                const next = r.text()
                if (next === source) return
                source = next
                own = next.startsWith('<')
                if (own) {
                    page.sandbox = 'allow-scripts allow-forms allow-popups allow-modals'
                    // What pages say on a phone: webkit.messageHandlers.app.postMessage("…").
                    page.srcdoc = `<script>window.webkit={messageHandlers:{app:{postMessage:(words)=>parent.postMessage({blood:'said',words},'*')}}}</script>${next}`
                } else if (/^https?:/.test(next)) { page.removeAttribute('sandbox'); page.removeAttribute('srcdoc'); page.src = next } else say('problem', (w) => w.text(`"${next}" is not a web address.`))
            },
            gone() { removeEventListener('message', hear) },
        }
    })
}
