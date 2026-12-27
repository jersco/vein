// The browser's editor with looks of the app's own: see pkg/ui/ext/styled.blood. A `plaintext-only` box whose words are set
// in spans, a line at a time, with an undo of its own, for the browser's own is lost when the spans change.

/** Whether this browser can edit plain text in a box that holds spans. Where it cannot, the editor is a plain textarea. */
export function styles() {
    const probe = document.createElement('div')
    probe.setAttribute('contenteditable', 'plaintext-only')
    return probe.contentEditable === 'plaintext-only'
}

/** Reads what `native.Args` packed about an editor's looks, after the rest of its arguments; `null` when there are none. */
export function readLooks(r) {
    if (!r.flag()) return null
    const looks = { gen: r.int(), base: r.int(), from: r.int(), to: r.int(), runs: [] }
    for (let n = r.int(); n > 0; n--) {
        const run = { from: r.int(), to: r.int(), face: r.byte(), size: r.num(), marks: r.byte(), ink: '' }
        if (r.flag()) run.ink = r.color()
        looks.runs.push(run)
    }
    looks.edit = r.flag() ? { serial: r.int(), from: r.int(), to: r.int(), words: r.text(), start: r.int(), end: r.int(), undo: r.flag() } : null
    looks.selects = r.flag()
    looks.heard = r.int()
    return looks
}

const css = `.blood-styled{position:relative;overflow:auto;white-space:pre-wrap;overflow-wrap:break-word;cursor:text}
.blood-styled[data-empty]::before{content:attr(data-hint);color:var(--hint);position:absolute;pointer-events:none}`

/** How the words of one run are set, as CSS. */
function styleOf(run) {
    let s = ''
    if (run.face === 1 || run.face === 3) s += 'font-weight:700;'
    if (run.face === 2 || run.face === 3) s += 'font-style:italic;'
    if (run.face === 4) s += 'font-family:ui-monospace,SFMono-Regular,Menlo,monospace;'
    if (run.size !== 1) s += `font-size:${run.size}em;`
    if (run.ink) s += `color:${run.ink};`
    const lines = [run.marks & 1 ? 'line-through' : '', run.marks & 2 ? 'underline' : ''].join(' ').trim()
    if (lines) s += `text-decoration-line:${lines};`
    if (run.marks & 4) s += 'background:rgb(127 127 127 / 0.16);border-radius:3px;'
    return s
}

/** The bytes two texts share at their start and end, in UTF-16 units. */
function common(a, b) {
    const most = Math.min(a.length, b.length)
    let head = 0
    while (head < most && a.charCodeAt(head) === b.charCodeAt(head)) head++
    let tail = 0
    while (tail < most - head && a.charCodeAt(a.length - 1 - tail) === b.charCodeAt(b.length - 1 - tail)) tail++
    return [head, tail]
}

// The app's words and edits are changes to the words it had. A host that has typed since carries them past what was
// typed; where both changed one place, what was typed stays.

/** The one stretch of `was`, from `a` to before `b`, that `now` has `words` in place of. */
function hunk(was, now) {
    const [head, tail] = common(was, now)
    return { a: head, b: was.length - tail, words: now.slice(head, now.length - tail) }
}

/** Where the place `at` in `was` is in `now`: after what was put in at it, unless the place `stays`. */
function moved(at, was, now, stays = false) {
    const h = hunk(was, now)
    if (stays && at <= h.a) return at
    return at >= h.b ? at + now.length - was.length : at <= h.a ? at : Math.min(at, h.a + h.words.length)
}

/** The app's words, `theirs`, made of `base`, with what `mine` made of it too; `null` where both changed one place. */
function carried(base, theirs, mine) {
    const t = hunk(base, theirs), m = hunk(base, mine)
    // Both put words in at one place: what was typed comes first.
    if (m.b <= t.a) return base.slice(0, m.a) + m.words + base.slice(m.b, t.a) + t.words + base.slice(t.b)
    if (t.b <= m.a) return base.slice(0, t.a) + t.words + base.slice(t.b, m.a) + m.words + base.slice(m.b)
    return null
}

/** The app's edit `x` of `base` as one of `mine`, where `at` is selected; `null` when it has to be dropped. */
function edited(x, base, mine, at) {
    if (mine === base) return x
    if (x.undo) return null
    const m = hunk(base, mine)
    if (x.to > m.a && x.from < m.b) return null
    const by = x.to <= m.a ? 0 : mine.length - base.length, from = x.from + by, to = x.to + by
    // The person has gone on: the caret stays theirs.
    const after = (c) => c >= to ? c + x.words.length - (to - from) : c <= from ? c : from + x.words.length
    return { ...x, from, to, start: after(at[0]), end: after(at[1]) }
}

/** `runs` of `was` moved to where their words are in `now`, until the app says how they look there. */
function shifted(runs, was, now) {
    if (was === now) return runs
    const [head, tail] = common(was, now), delta = now.length - was.length, end = was.length - tail
    const at = (x, grows) => x < head || (x === head && !grows) ? x : x >= end ? x + delta : head
    return runs.map((r) => ({ ...r, from: at(r.from, true), to: at(r.to, false) })).filter((r) => r.to > r.from)
}

/** The stretches of the line from `from` to `to`, each with how it looks. */
function pieces(text, runs, from, to) {
    const out = []
    let at = from
    for (const run of runs) {
        const a = Math.max(run.from, from), b = Math.min(run.to, to)
        if (b <= a) continue
        if (a > at) out.push([text.slice(at, a), ''])
        out.push([text.slice(a, b), styleOf(run)])
        at = b
    }
    if (to > at) out.push([text.slice(at, to), ''])
    return out
}

/** Whether a line's nodes already show these stretches, so that nothing has to be touched. */
function shows(line, parts) {
    const nodes = [...line.childNodes].filter((n) => n.nodeType !== 3 || n.data !== '')
    if (nodes.length !== parts.length) return false
    return nodes.every((n, i) => n.nodeType === 3 ? parts[i][1] === '' && n.data === parts[i][0] : n.textContent === parts[i][0] && n.dataset.look === parts[i][1])
}

function lineOf(parts) {
    const line = document.createElement('span')
    line.dataset.line = ''
    for (const [words, look] of parts) {
        if (!look) { line.append(words); continue }
        const span = document.createElement('span')
        span.dataset.look = look
        span.style.cssText = look
        span.textContent = words
        line.append(span)
    }
    return line
}

/** The editor's element and what `update` sets it up with. `say` tells the app. */
export function styledEditor({ say }) {
    if (!document.querySelector('#blood-styled')) document.head.append(Object.assign(document.createElement('style'), { id: 'blood-styled', textContent: css }))
    const e = document.createElement('div')
    e.className = 'blood-text blood-styled'
    e.setAttribute('contenteditable', 'plaintext-only')
    e.setAttribute('role', 'textbox')
    e.setAttribute('aria-multiline', 'true')
    let value = '', runs = [], gen = 0, serial = 0, composing = false, waiting = [], selects = false, selected = '', escaped = false, said = 0
    /** What the app chose while composing went on, each with the words that were here then. */
    let chosen = []
    const past = [], future = []
    let step = { kind: '', at: 0, end: -1 }
    /** What was there when composing began: the whole of it is one step of undo. */
    let composed = null

    const read = () => {
        let words = ''
        const walk = (node) => {
            for (const n of node.childNodes) {
                if (n.nodeType === 3) words += n.data
                // A break the browser adds at the very end only holds the empty line open.
                else if (n.tagName === 'BR') { if (n !== e.lastChild) words += '\n' }
                else walk(n)
            }
        }
        walk(e)
        return words
    }
    const offset = (node, at) => {
        const range = document.createRange()
        range.selectNodeContents(e)
        range.setEnd(node, at)
        return range.toString().length
    }
    const selection = () => {
        const s = getSelection()
        if (!s.rangeCount || !e.contains(s.anchorNode) || !e.contains(s.focusNode)) return null
        const a = offset(s.anchorNode, s.anchorOffset), b = offset(s.focusNode, s.focusOffset)
        return [Math.min(a, b), Math.max(a, b)]
    }
    const place = (at) => {
        const walker = document.createTreeWalker(e, NodeFilter.SHOW_TEXT)
        let left = at, node, last = null
        while ((node = walker.nextNode())) {
            // At the end of a line the caret belongs to the next one.
            if (left < node.length || (left === node.length && !node.data.endsWith('\n'))) return [node, left]
            left -= node.length
            last = node
        }
        const end = e.lastChild?.tagName === 'BR' ? e.childNodes.length - 1 : e.childNodes.length
        return last && !value.endsWith('\n') ? [last, last.length] : [e, Math.max(0, end)]
    }
    const select = (from, to) => {
        const [a, i] = place(from), [b, j] = place(to)
        getSelection().setBaseAndExtent(a, i, b, j)
    }
    /** Shows `value` in its looks, touching only the lines that look different. */
    const show = () => {
        const keep = document.activeElement === e ? selection() : null
        const lines = []
        for (let from = 0; from < value.length;) {
            const next = value.indexOf('\n', from), to = next < 0 ? value.length : next + 1
            lines.push(pieces(value, runs, from, to))
            from = to
        }
        const old = [...e.children].filter((c) => 'line' in c.dataset)
        const clean = old.length + (e.lastElementChild?.tagName === 'BR' ? 1 : 0) === e.childNodes.length
        let head = 0, tail = 0
        if (clean) {
            while (head < old.length && head < lines.length && shows(old[head], lines[head])) head++
            while (tail < old.length - head && tail < lines.length - head && shows(old[old.length - 1 - tail], lines[lines.length - 1 - tail])) tail++
        }
        let touched = false
        if (!clean) { e.textContent = ''; touched = true }
        for (const gone of old.slice(head, old.length - tail)) { gone.remove(); touched = true }
        const before = tail ? old[old.length - tail] : e.lastElementChild?.tagName === 'BR' ? e.lastElementChild : null
        for (const parts of lines.slice(head, lines.length - tail)) { e.insertBefore(lineOf(parts), before); touched = true }
        const open = value === '' || value.endsWith('\n')
        const br = e.lastChild?.tagName === 'BR' ? e.lastChild : null
        if (open && !br) e.append(document.createElement('br'))
        if (!open && br) br.remove()
        e.toggleAttribute('data-empty', value === '')
        if (keep && touched) select(...keep)
    }
    const told = () => {
        if (!selects || composing) return
        const at = document.activeElement === e ? selection() : null
        if (!at) return
        const now = `${at[0]} ${at[1]} ${value.length} ${value}`
        if (now === selected) return
        selected = now
        say('select', (w) => w.text(value).int(at[0]).int(at[1]))
    }
    const sayText = () => { said++; say('text', (w) => w.text(value)) }
    /** Keeps what was there before a change, a run of typing in one place as one step. `end` is the caret after it. */
    const remember = (kind, was, at, end = -1) => {
        future.length = 0
        const now = performance.now()
        const same = kind === step.kind && (kind === 'insertText' || kind === 'deleteContentBackward') && now - step.at < 1000 && at[0] === step.end && at[1] === step.end
        step = { kind, at: now, end }
        if (same) return
        past.push({ words: was, at })
        if (past.length > 200) past.shift()
    }
    /** A change the editor makes itself: in one step of its undo. */
    const put = (from, to, words, start, end, kind) => {
        const was = value, at = selection() ?? [from, to]
        value = value.slice(0, from) + words + value.slice(to)
        remember(kind, was, at)
        step.kind = ''
        runs = shifted(runs, was, value)
        show()
        select(start, end)
        sayText()
        told()
    }
    /** Puts words the app chose in, the caret staying by the words it was at; after what was just composed, `stays`. */
    const theirs = (text, stays = false) => {
        const keep = document.activeElement === e ? selection() : null, was = value
        // Undo is of what the person did: in words the app chose, the old steps would put back other words.
        past.length = future.length = 0
        step = { kind: '', at: 0, end: -1 }
        runs = shifted(runs, was, text)
        value = text
        show()
        if (keep) select(moved(keep[0], was, text, stays), moved(keep[1], was, text, stays))
    }
    /** Keeps the app's words for after composing. A frame made of the same report as the last takes its place: it
     * holds what that one did. A later one leaves out what collides with what was typed since. */
    const hold = (text, heard) => {
        chosen = chosen.filter(([base, words]) => carried(base, words, value) != null)
        const last = chosen.at(-1)
        if (last && last[2] === heard) last[1] = text
        else chosen.push([value, text, heard])
    }
    const travel = (from, to) => {
        if (composing || e.dataset.locked || !from.length) return
        const entry = from.pop(), at = selection() ?? [value.length, value.length]
        to.push({ words: value, at })
        runs = shifted(runs, value, entry.words)
        value = entry.words
        step.kind = ''
        show()
        select(...entry.at)
        sayText()
        told()
    }
    const insert = (words, kind) => {
        const [a, b] = selection() ?? [value.length, value.length], under = value.slice(a, b)
        put(a, b, words, a + words.length, a + words.length, kind)
        // Return, and words over a selection, are also said as what they are.
        if (kind === 'break' || under) say('entered', (w) => w.text(value).int(a).int(a + words.length).text(under))
    }

    /** Typing or deleting over a selection, made here: Firefox takes the lines apart and a line break comes or goes. */
    const over = (words, kind) => {
        const [a, b] = before, was = value, end = a + words.length
        value = was.slice(0, a) + words + was.slice(b)
        remember(kind, was, before, end)
        if (words === ' ') step.kind = ''
        runs = shifted(runs, was, value)
        show()
        select(end, end)
        sayText()
        told()
    }

    let before = [0, 0]
    e.addEventListener('beforeinput', (i) => {
        if (i.inputType === 'historyUndo' || i.inputType === 'historyRedo') { i.preventDefault(); return i.inputType === 'historyUndo' ? travel(past, future) : travel(future, past) }
        // One break for Return, whichever way the browser would make it.
        if (i.inputType === 'insertParagraph' || i.inputType === 'insertLineBreak') { i.preventDefault(); if (!e.dataset.locked) insert('\n', 'break'); return }
        if (i.inputType === 'insertFromPaste' || i.inputType === 'insertFromDrop') {
            // Plain words alone: with none, as for a picture, nothing is typed over what is selected.
            i.preventDefault()
            const words = i.dataTransfer?.getData('text/plain') || i.data
            if (words) insert(words.replace(/\r\n?/g, '\n'), 'paste')
            return
        }
        if (i.inputType.startsWith('format')) return i.preventDefault()
        before = selection() ?? before
        const words = i.inputType === 'insertText' ? i.data ?? '' : i.inputType.startsWith('delete') && i.inputType !== 'deleteByDrag' ? '' : null
        if (words === null || composing || before[0] === before[1] || e.dataset.locked) return
        i.preventDefault()
        over(words, i.inputType)
    })
    e.addEventListener('input', (i) => {
        const was = value
        value = read()
        if (value === was) return
        if (!composing) remember(i.inputType, was, before, selection()?.[1] ?? -1)
        if (i.data === ' ') step.kind = ''
        runs = shifted(runs, was, value)
        if (!composing) show()
        sayText()
        told()
    })
    e.addEventListener('compositionstart', () => {
        composing = true
        composed = { words: value, at: selection() ?? [value.length, value.length] }
    })
    e.addEventListener('compositionend', (c) => {
        composing = false
        value = read()
        // Composed over a selection, Firefox leaves the line breaks wrong: where the letters are the same, they are put right.
        let end
        if (composed && composed.at[0] !== composed.at[1] && typeof c.data === 'string') {
            const [a, b] = composed.at, right = composed.words.slice(0, a) + c.data + composed.words.slice(b)
            if (value !== right && value.replaceAll('\n', '') === right.replaceAll('\n', '')) { runs = shifted(runs, value, right); value = right; end = a + c.data.length }
        }
        if (composed && value !== composed.words) { remember('composition', composed.words, composed.at); step.kind = '' }
        show()
        if (end !== undefined) select(end, end)
        // The app's words that came meanwhile go in around what was composed.
        for (const [base, text] of chosen.splice(0)) {
            const both = carried(base, text, value) ?? (composed && carried(composed.words, text, value))
            if (both != null && both !== value) theirs(both, true)
        }
        sayText()
        // Each in its turn: a later one changes the one before it.
        for (const looks of waiting.splice(0)) take(looks, looks.words)
        told()
    })
    document.addEventListener('selectionchange', () => { if (e.isConnected) told() })
    e.addEventListener('keydown', (k) => {
        if (k.isComposing || k.keyCode === 229 || e.dataset.locked) return
        const command = (k.metaKey || k.ctrlKey) && !k.altKey, key = k.key.toLowerCase()
        if (command && key === 'z') { k.preventDefault(); return k.shiftKey ? travel(future, past) : travel(past, future) }
        if (command && k.ctrlKey && key === 'y') { k.preventDefault(); return travel(future, past) }
        const which = command ? { b: 2, i: 3, k: 4 }[key] : k.key === 'Tab' && !escaped ? (k.shiftKey ? 1 : 0) : undefined
        // Escape lets the next Tab leave the box.
        escaped = k.key === 'Escape'
        if (which === undefined || k.defaultPrevented) return
        k.preventDefault()
        say('command', (w) => w.int(which))
    })

    /** Takes looks that came with `words` as the app had them. */
    function take(looks, words) {
        if (composing) {
            if (looks.base === 0) waiting = []
            waiting.push({ ...looks, words })
            return
        }
        if (looks.gen !== gen) {
            if (looks.base === 0 || looks.base === gen) {
                const rest = []
                for (const r of looks.base === 0 ? [] : runs) {
                    if (r.from < looks.from) rest.push({ ...r, to: Math.min(r.to, looks.from) })
                    if (r.to > looks.to) rest.push({ ...r, from: Math.max(r.from, looks.to) })
                }
                // The person may have typed on since the app saw these words.
                const made = looks.base === 0 ? looks.runs : [...rest, ...looks.runs].sort((a, b) => a.from - b.from)
                runs = shifted(made, words, value)
                gen = looks.gen
                show()
            } else { gen = 0; say('restyle') }
        }
        if (looks.edit && looks.edit.serial !== serial) {
            serial = looks.edit.serial
            const x = looks.edit
            // Once the update is over: typed now, the app would answer while more of this update is still to come,
            // and that older part would undo it.
            queueMicrotask(() => {
                if (e.dataset.locked) return
                const now = edited(x, words, value, selection() ?? [value.length, value.length])
                if (!now) return
                if (now.undo) travel(past, future)
                else if (now.to <= value.length) put(now.from, now.to, now.words, now.start, now.end, 'edit')
            })
        }
    }

    return {
        element: e,
        /** Whether the keyboard has it, and what it says of its caret's line, from its corner. */
        value: () => value,
        selection,
        line() {
            const s = getSelection()
            if (!s.rangeCount) return { x: 0, y: 0, h: 0 }
            const range = s.getRangeAt(0).cloneRange()
            let box = range.getClientRects()[0]
            if (!box) box = (range.startContainer.nodeType === 1 ? range.startContainer.childNodes[range.startOffset] ?? range.startContainer : range.startContainer.parentNode).getBoundingClientRect?.()
            const own = e.getBoundingClientRect()
            return box ? { x: box.left - own.left, y: box.top - own.top, h: box.height || parseFloat(getComputedStyle(e).lineHeight) || 20 } : { x: 0, y: 0, h: 0 }
        },
        /** The app's words, when they are news. */
        /** `heard` is how many of the words said here the app had when it sent `text`: fewer than were said, and
         * what it sent is older than what is here. */
        words(text, heard = Infinity) {
            if (heard >= said && (composing || text !== value)) {
                // Changing the box would move what is being composed.
                if (composing) hold(text, heard)
                else theirs(text)
            } else if (!e.firstChild) show()
        },
        place(at) { select(at, at) },
        /** Types as a person would: `type` puts `words` in place of all there is, `write` and `enter` at the caret. */
        drive(what, words) {
            if (e.dataset.locked) return
            if (what === 'type') put(0, value.length, words, words.length, words.length, 'type')
            else insert(words, words === '\n' ? 'break' : 'write')
        },
        /** Disabled, it can still be reached and read, and nothing changes it. */
        locked(on) {
            e.dataset.locked = on ? '1' : ''
            e.setAttribute('contenteditable', on ? 'false' : 'plaintext-only')
            e.tabIndex = 0
            e.setAttribute('aria-readonly', on)
        },
        looks(looks, text) {
            selects = looks.selects
            take(looks, text)
            told()
        }
    }
}
