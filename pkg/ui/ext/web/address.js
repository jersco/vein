// The browser's address bar, history and Back. What to do is decided in Blood (`pkg/ui/ext/address_bar.blood`), which says it
// a line at a time: this does it, and tells Blood where the person is.
const Address = 267, Load = 1, Step = 2, Moved = 16, LATER = 0x10000 // ui.ios.LATER

// Back or Forward pressed while the app is still loading: where the person lands is their choice, not the site opened anew.
let moved = false
addEventListener('popstate', () => { moved = true })

export class AddressBar {
    constructor(view) {
        this.view = view
        // The folder the app is served from: what <base> says, where the app has addresses.
        this.root = new URL('./', document.baseURI).pathname
        this.lines = []
        this.waiting = 0
    }

    /** Where the person is, from the app's folder on: "/recipes/5?sort=new". */
    path() {
        const { pathname, search } = location
        const path = pathname.startsWith(this.root) ? pathname.slice(this.root.length - 1) : pathname
        return (path === '/index.html' ? '/' : path) + search
    }
    url(path) { return this.root + path.slice(1) }
    /** What is kept with each entry: its number, whether it stands for a step, and the path of the one below. */
    entry() { const s = history.state; return Number.isInteger(s?.blood) ? s : { blood: 0, step: false, below: '' } }

    start() {
        if (this.started) return
        this.started = true
        history.scrollRestoration = 'manual'
        if (!Number.isInteger(history.state?.blood)) history.replaceState({ ...history.state, ...this.entry() }, '')
        this.tell(moved ? Load | Moved : Load)
        addEventListener('popstate', () => this.popped())
    }
    tell(how) {
        const s = this.entry()
        // On a load the size is yet to be said, and its frame is the first.
        this.view.send(Address, how & Load ? LATER : 0, s.blood, how | (s.step ? Step : 0), this.view.encoder.encode(`${this.path()}\n${s.below}`))
    }
    popped() {
        // Our own going back and forth says nothing new.
        if (this.waiting) { this.done(); return }
        this.lines.length = 0
        this.tell(0)
    }
    done() { clearTimeout(this.waiting); this.waiting = 0; this.run() }

    /** Takes what Blood has to say. */
    take() {
        const { code } = this.view
        for (let room = 1024; ;) {
            const p = code.blood_alloc(room, 1) >>> 0, n = Number(code.blood_ios_address(this.view.handle, p, room))
            const text = n <= room ? this.view.decoder.decode(new Uint8Array(this.view.memory.buffer, p, n)) : null
            code.blood_free(p, room)
            if (text === null) { room = n; continue }
            this.lines.push(...text.split('\n').filter(Boolean))
            break
        }
        this.run()
    }
    run() {
        while (!this.waiting && this.lines.length) {
            const line = this.lines.shift(), what = line[0], rest = line.slice(1), s = this.entry()
            // Going back and forth happens later, and what follows waits for it. A browser that cannot go says nothing.
            const wait = () => { this.waiting = setTimeout(() => this.done(), 1000) }
            if (what === '+') history.pushState({ blood: s.blood + 1, step: false, below: this.path() }, '', this.url(rest))
            else if (what === '^') history.pushState({ blood: s.blood + 1, step: true, below: this.path() }, '', this.url(rest))
            else if (what === '=') history.replaceState({ blood: s.blood, step: false, below: s.below }, '', this.url(rest))
            else if (what === '<') { wait(); history.go(-Number(rest)) }
            else if (what === '>') { wait(); history.forward() }
            else if (what === '*') document.title = rest || this.view.config.name
        }
    }
}
