// The browser's inputs for the field being typed in and for the others of its form. Blood paints every field, so
// these are never seen. They are there so that the browser shows the right keys, fills the whole form, and offers to
// keep a password. A browser fills only what has a size and is not see-through, so it is their ink that is.

// In the order of `ui.Content`: what `autocomplete` says, which keys a phone shows, capitals, and spelling help.
const holds = [
    ['off', 'text', 'sentences', true],
    ['name', 'text', 'words'], ['given-name', 'text', 'words'], ['family-name', 'text', 'words'],
    ['email', 'email', 'none'], ['username', 'text', 'none'],
    ['current-password', 'text', 'none'], ['new-password', 'text', 'none'],
    ['one-time-code', 'numeric', 'none'],
    ['tel', 'tel', 'none'],
    ['address-line1', 'text', 'words'], ['address-line2', 'text', 'words'], ['address-level2', 'text', 'words'], ['address-level1', 'text', 'words'],
    ['postal-code', 'text', 'characters'], ['country-name', 'text', 'words'],
    ['cc-name', 'text', 'words'], ['cc-number', 'numeric', 'none'], ['cc-exp', 'text', 'none'], ['cc-csc', 'numeric', 'none'],
    ['off', 'numeric', 'none'], ['off', 'decimal', 'none'], ['url', 'url', 'none'], ['off', 'search', 'none', true], ['off', 'text', 'none'],
]
// The words on the Return key, in the order the node gives them.
const returns = ['done', 'next', 'go', 'send', 'search']
const password = 6, newPassword = 7, email = 4, cardCode = 19

const unseen = 'position:absolute;margin:0;padding:0;border:0;outline:none;background:transparent;color:transparent;caret-color:transparent;font-size:16px;pointer-events:none;-webkit-text-fill-color:transparent;'
// A filled field is tinted by the browser: it would show over Blood's own.
const filled = '.blood-field:-webkit-autofill,.blood-field:autofill{-webkit-text-fill-color:transparent;transition:background-color 999999s,color 999999s}.blood-field::selection{background:transparent}'

export class Fields {
    /** `host` hears what happens in the inputs: `key`, `left`, `edited`, `fill(id, text)` and `touched(id)`. */
    constructor(parent, host) {
        this.host = host
        const style = document.createElement('style')
        style.textContent = filled
        this.form = document.createElement('form')
        this.form.noValidate = true
        this.form.style.display = 'contents'
        // Return is Blood's: the form is never sent anywhere.
        this.form.addEventListener('submit', (e) => e.preventDefault())
        parent.append(style, this.form)
        this.all = new Map()
        this.spare = this.make()
        this.active = this.spare
    }

    make() {
        const e = document.createElement('input')
        e.className = 'blood-field'
        e.style.cssText = `${unseen}left:0;top:0;width:1px;height:1px;`
        Object.assign(e, { type: 'text', autocomplete: 'off', spellcheck: false, tabIndex: -1, enterKeyHint: 'done' })
        e.setAttribute('autocorrect', 'off')
        // Until it is the field typed in, a screen reader is not to find it: it has no name of its own.
        e.setAttribute('aria-hidden', 'true')
        const host = this.host
        e.addEventListener('keydown', (k) => host.key(k))
        e.addEventListener('input', (k) => e === this.active ? host.edited(k.isComposing) : host.fill(e.blood, e.value))
        e.addEventListener('compositionend', () => { if (e === this.active) host.edited(false) })
        e.addEventListener('blur', () => host.left())
        // A phone's arrows above its keys move between the inputs of a form.
        e.addEventListener('focus', () => { if (!this.moving && e !== this.active) host.touched(e.blood) })
        this.form.append(e)
        return e
    }

    /** Whether `element` is one of these inputs. */
    owns(element) { return element !== null && element.form === this.form }

    /** Makes the inputs those of `nodes`, the form's fields in order, and gives the one with the keyboard. */
    show(nodes, height) {
        const keys = nodes.some((n) => n.content === password || n.content === newPassword)
        const ids = new Set(nodes.map((n) => n.id))
        for (const [id, e] of this.all) if (!ids.has(id)) { this.all.delete(id); e.remove() }
        this.spare.remove()
        let before = null
        for (const n of nodes) {
            let e = this.all.get(n.id)
            if (!e) { e = this.make(); this.all.set(n.id, e) }
            e.blood = n.id
            const next = before ? before.nextSibling : this.form.firstChild
            // Moving the input with the keyboard would take the keyboard away.
            if (next !== e && e !== document.activeElement) this.form.insertBefore(e, next)
            before = e
            const [fills, shows, capitals, spelled] = holds[n.content] ?? holds[0]
            const secret = n.content === password || n.content === newPassword || n.content === cardCode
            // Beside a password, the address is what the account goes by.
            const token = keys && n.content === email ? 'username' : fills
            const wanted = { type: secret ? 'password' : 'text', autocomplete: token, inputMode: shows, autocapitalize: capitals, spellcheck: !!spelled, enterKeyHint: returns[n.returns] ?? 'done', name: token === 'off' ? '' : token, tabIndex: 0 }
            for (const [key, value] of Object.entries(wanted)) if (e[key] !== value) e[key] = value
            e.setAttribute('autocorrect', spelled ? 'on' : 'off')
            e.setAttribute('aria-label', n.label)
            if (n.focused) { e.removeAttribute('aria-hidden'); this.active = e } else { e.setAttribute('aria-hidden', 'true'); if (e.value !== n.value) e.value = n.value }
            // One that is not on screen keeps a size, so that it is still filled.
            const [x, y, w, h] = n.w && n.h ? [n.x, Math.min(n.y, height - 24), n.w, n.h] : [0, 0, 100, 20]
            Object.assign(e.style, { left: `${x}px`, top: `${y}px`, width: `${w}px`, height: `${h}px` })
        }
        return this.active
    }

    /** Takes the keyboard to the input of the focused field. */
    focus() {
        if (document.activeElement === this.active) return
        this.moving = true
        this.active.focus({ preventScroll: true })
        this.moving = false
    }

    /** A form went: the browser is told, so that it can offer to keep what was typed. */
    sent() { this.form.requestSubmit?.() }

    /** Nothing is typed in: nothing stays in the page. */
    clear() {
        for (const e of this.all.values()) e.remove()
        this.all.clear()
        this.spare.value = ''
        this.form.append(this.spare)
        this.active = this.spare
    }
}
