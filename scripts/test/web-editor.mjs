// The web's editor with looks (pkg/ui/ext/web/styled.js), used as a person uses it, in a browser without a window:
// node scripts/test/web-editor.mjs
import { readFileSync } from 'node:fs'
import { browser, kind } from '../../pkg/testing/browser.mjs'

const source = readFileSync(new URL('../../pkg/ui/ext/web/styled.js', import.meta.url), 'utf8').replace(/^export /gm, '')
const b = await browser()
const page = await b.newPage()
await page.setContent('<style>#host{width:320px;height:200px;font:17px sans-serif}</style><div id=host></div><input id=after aria-label=after>')
await page.addScriptTag({ content: `${source}
window.said = []
window.ed = styledEditor({ say(event, fill) {
    const got = []
    const w = { text(v) { got.push(v); return w }, int(v) { got.push(v); return w } }
    fill?.(w)
    said.push([event, ...got])
} })
ed.element.style.cssText = 'width:100%;height:100%;white-space:pre-wrap'
ed.element.setAttribute('aria-label', 'Note')
host.append(ed.element)
ed.words('')
window.gen = 0
window.style = (runs, words = ed.value()) => { const base = gen; gen++; ed.looks({ gen, base, from: 0, to: words.length, runs, edit: null, selects: true }, words) }
window.run = (from, to, more = {}) => ({ from, to, face: 1, size: 1, marks: 0, ink: '', ...more })
` })

let failed = 0
const check = (what, got, wanted) => {
    const ok = JSON.stringify(got) === JSON.stringify(wanted)
    if (!ok) failed++
    console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}${ok ? '' : `: ${JSON.stringify(got)}, not ${JSON.stringify(wanted)}`}`)
}
const run = (f, a) => page.evaluate(f, a)
const value = () => run(() => ed.value())
const caret = () => run(() => ed.selection())
const last = (kind) => run((k) => said.filter((s) => s[0] === k).at(-1)?.slice(1) ?? null, kind)
const undo = () => page.keyboard.press('ControlOrMeta+z')
const redo = () => page.keyboard.press('ControlOrMeta+Shift+z')
const clear = () => run(() => { ed.words('-'); ed.words('') })
const pause = () => page.waitForTimeout(1100)

await page.click('#host')
await page.keyboard.type('a bold word')
check('typing is said', await last('text'), ['a bold word'])
await run(() => style([run(2, 6)]))
check('looks become spans', await run(() => [...ed.element.querySelectorAll('[data-look]')].map((s) => [s.textContent, s.style.fontWeight])), [['bold', '700']])
check('the words stay plain', await value(), 'a bold word')
check('the caret stays where it was', await caret(), [11, 11])
await page.keyboard.type('s')
check('typing goes on after restyling', [await value(), await caret()], ['a bold words', [12, 12]])
await page.keyboard.press('ArrowLeft')
await page.keyboard.press('ArrowLeft')
await page.keyboard.press('ArrowLeft')
await page.keyboard.press('ArrowLeft')
await page.keyboard.press('ArrowLeft')
await page.keyboard.press('ArrowLeft')
await page.keyboard.press('ArrowLeft')
await page.keyboard.type('X')
check('typing inside a span lands there', [await value(), await caret()], ['a bolXd words', [6, 6]])
await undo()
check('undo takes it back and puts the caret back', [await value(), await caret()], ['a bold words', [5, 5]])
await redo()
check('redo puts it again', await value(), 'a bolXd words')
await undo(); await undo(); await undo(); await undo()
check('undo goes back over restyles', await value(), '')

await clear(); await pause()
await page.keyboard.type('one')
await page.keyboard.press('Enter')
check('Return is one line break', await value(), 'one\n')
await page.keyboard.type('two')
await page.keyboard.press('Enter')
await page.keyboard.press('Enter')
await page.keyboard.type('four')
check('empty lines hold', await value(), 'one\ntwo\n\nfour')
await run(() => style([run(0, 3, { size: 1.5 }), run(9, 13, { face: 4 })]))
check('the lines are restyled and the words kept', [await value(), await caret()], ['one\ntwo\n\nfour', [13, 13]])

// A paste: plain, one step.
await run(() => ed.element.dispatchEvent(new InputEvent('beforeinput', { inputType: 'insertFromPaste', bubbles: true, cancelable: true, data: ' p\r\nq' })))
check('a paste comes in plain', await value(), 'one\ntwo\n\nfour p\nq')
await undo()
check('a paste is one step', await value(), 'one\ntwo\n\nfour')

// Autocorrect replaces a range.
await run(() => { const n = ed.element.querySelectorAll('[data-look]')[1].firstChild; getSelection().setBaseAndExtent(n, 0, n, 4) })
await page.keyboard.insertText('five')
check('a replaced range keeps the caret', [await value(), await caret()], ['one\ntwo\n\nfive', [13, 13]])
// The last line's whole word, taken out and typed over: Firefox's own editing would add a break or lose one.
const pick = async (letters) => { for (let i = 0; i < letters; i++) await page.keyboard.press('Shift+ArrowLeft') }
await pick(4)
await page.keyboard.type('six')
check('typing over it keeps the lines', [await value(), await caret()], ['one\ntwo\n\nsix', [12, 12]])
await pick(3)
await page.keyboard.press('Backspace')
check('and deleting it keeps the lines', [await value(), await caret()], ['one\ntwo\n\n', [9, 9]])
await undo(); await undo()
await page.keyboard.press('ArrowRight')

// A redraw sends the app's words again. Older than what is here, they are left alone; current, they are the app's say.
const said = await page.evaluate(() => window.said.filter((x) => x[0] === 'text').length)
const before = await value()
await run((n) => ed.words('old words', n - 1), said)
check('words older than the typing are ignored', await value(), before)
await run(([w, n]) => ed.words(w, n), [before, said])
check('words the app kept change nothing', await value(), before)

const texts = () => run(() => said.filter((x) => x[0] === 'text').length)
const caretTo = (at) => run((n) => ed.place(n), at)

// Only Chromium lets a test compose as an input method does.
const cdp = kind === 'chromium' && await page.context().newCDPSession(page)
if (!cdp) console.log(`skipped: what the editor does while an input method composes, as Playwright cannot compose in ${kind}`)
if (cdp) {
    // While an input method composes nothing is restyled or edited.
    await cdp.send('Input.imeSetComposition', { text: 'か', selectionStart: 1, selectionEnd: 1 })
    const spans = await run(() => ed.element.innerHTML)
    await run(() => { const base = gen; gen++; ed.looks({ gen, base, from: 0, to: 4, runs: [run(0, 3, { face: 2 })], edit: { serial: 1, from: 0, to: 0, words: '- ', start: 2, end: 2 }, selects: true }, ed.value()) })
    check('nothing is restyled while composing', await run(() => ed.element.innerHTML), spans)
    await cdp.send('Input.insertText', { text: '漢' })
    await page.waitForTimeout(50)
    check('what was held comes after', await value(), '- one\ntwo\n\nfive漢')
    await undo()
    check('an edit of the app is one step', await value(), 'one\ntwo\n\nfive漢')
}

await clear(); await pause()
await page.keyboard.type('tab here')
await page.keyboard.press('Tab')
check('Tab is a command', [await last('command'), await value()], [[0], 'tab here'])
await page.keyboard.press('ControlOrMeta+b')
check('Ctrl or Cmd+B is bold', await last('command'), [2])
await page.keyboard.press('Escape')
await page.keyboard.press('Tab')
check('Escape lets Tab leave', await run(() => document.activeElement.id), 'after')

await page.click('#host')
await run(() => { style([]); const n = ed.element.querySelector('[data-line]').firstChild; getSelection().setBaseAndExtent(n, 0, n, 3) })
await page.waitForTimeout(50)
check('the selection is said when asked', await last('select'), ['tab here', 0, 3])
const tree = await page.accessibility?.snapshot?.() ?? null
const named = await page.getByRole('textbox', { name: 'Note' }).count()
check('a screen reader meets one text field with its name', [named, tree ? JSON.stringify(tree).split('"textbox"').length - 1 : 1], [1, 1])
check('spelling is checked', await run(() => ed.element.spellcheck), true)

// Words the app chose start undo over: the old steps would put another note's words back.
await clear(); await pause()
await page.keyboard.type('first note')
await run(() => ed.words('second note', 1e6))
await undo()
check('undo does not reach past the app\'s own words', await value(), 'second note')

if (cdp) {
    // Composing is one step of undo, however many times it changes.
    await clear(); await pause()
    await page.keyboard.type('a ')
    await cdp.send('Input.imeSetComposition', { text: 'か', selectionStart: 1, selectionEnd: 1 })
    await cdp.send('Input.imeSetComposition', { text: 'かん', selectionStart: 2, selectionEnd: 2 })
    await cdp.send('Input.insertText', { text: '漢' })
    await page.waitForTimeout(50)
    await undo()
    check('composing is one step', await value(), 'a ')
}

// Return and a paste over words are said as what they are, after the words.
await clear(); await pause()
await page.keyboard.type('- ab')
await page.keyboard.press('Enter')
check('Return is said', await last('entered'), ['- ab\n', 4, 5, ''])
await run(() => { const n = ed.element.querySelector('[data-line]').firstChild; getSelection().setBaseAndExtent(n, 2, n, 4); ed.element.dispatchEvent(new InputEvent('beforeinput', { inputType: 'insertFromPaste', bubbles: true, cancelable: true, data: 'https://x.y' })) })
check('a paste over words is said', await last('entered'), ['- https://x.y\n', 2, 13, 'ab'])

// Disabled, it is reached and read, and nothing changes it.
await clear(); await pause()
await page.keyboard.type('kept')
await run(() => ed.locked(true))
await page.click('#host')
await run(() => ed.element.focus())
const commands = await run(() => said.filter((x) => x[0] === 'command').length)
await page.keyboard.type('x')
await page.keyboard.insertText('y')
await undo()
await page.keyboard.press('ControlOrMeta+b')
check('a disabled editor stays as it is', [await value(), await run(() => said.filter((x) => x[0] === 'command').length) - commands], ['kept', 0])
check('and can still be reached', await run(() => [document.activeElement === ed.element, ed.element.getAttribute('aria-readonly')]), [true, 'true'])
await run(() => ed.locked(false))
await page.click('#host')
await page.keyboard.press('End')
await page.keyboard.type('!')
check('and changes again once on', await value(), 'kept!')

// A paste with no words in it, such as a picture, leaves the words and the selection as they are.
await clear(); await pause()
await page.keyboard.type('keep these words')
await run(() => getSelection().selectAllChildren(ed.element))
const stopped = await run(() => {
    const data = new DataTransfer()
    data.items.add(new File(['x'], 'a.png', { type: 'image/png' }))
    const paste = new InputEvent('beforeinput', { inputType: 'insertFromPaste', bubbles: true, cancelable: true, dataTransfer: data })
    ed.element.dispatchEvent(paste)
    return paste.defaultPrevented
})
check('a picture pasted takes no words away', [await value(), await caret(), stopped], ['keep these words', [0, 16], true])

if (cdp) {
    // The app's words that arrive while an input method composes wait, and go in around what was composed.
    for (const [what, theirs] of [['without', 'ab\ncd\nfrom the server'], ['with', 'ab\nにcd\nfrom the server']]) {
        await clear(); await pause()
        await page.keyboard.type('ab')
        await page.keyboard.press('Enter')
        await page.keyboard.type('cd')
        await caretTo(3)
        await cdp.send('Input.imeSetComposition', { text: 'に', selectionStart: 1, selectionEnd: 1 })
        await run(([w, n]) => ed.words(w, n), [theirs, await texts() + 100])
        await cdp.send('Input.insertText', { text: '日本' })
        await page.waitForTimeout(50)
        check(`the app's words ${what} the composing ones go in around them`, [await value(), await caret(), await last('text')], ['ab\n日本cd\nfrom the server', [5, 5], ['ab\n日本cd\nfrom the server']])
    }

    // The app's words come again and again while composing: only the latest go in, once, after what was composed.
    const composing = async () => {
        await clear(); await pause()
        await page.keyboard.type('ab')
        await cdp.send('Input.imeSetComposition', { text: 'に', selectionStart: 1, selectionEnd: 1 })
        return await texts() + 100
    }
    const appSays = (words, heard) => run(([w, n]) => ed.words(w, n), [words, heard])
    const commit = async (text) => { await cdp.send('Input.insertText', { text }); await page.waitForTimeout(50) }
    let heard = await composing()
    for (const more of ['\none', '\none', '\none\ntwo']) await appSays('abに' + more, heard)
    await commit('日本')
    check('the app\'s words sent again while composing go in once', await value(), 'ab日本\none\ntwo')

    // Typed on where the app adds: what was typed stays together, and the caret with it.
    heard = await composing()
    await appSays('abに\nfrom the server', heard)
    await cdp.send('Input.imeSetComposition', { text: 'にほ', selectionStart: 2, selectionEnd: 2 })
    await appSays('abにほ', heard + 1)
    await commit('にほ')
    check('what is composed where the app adds stays together', [await value(), await caret()], ['abにほ\nfrom the server', [4, 4]])
}

// An edit of the app's that comes after more was typed moves past it, or is dropped where both changed one place.
let serial = 100
const late = (edit, words) => run(([x, w]) => { ed.looks({ gen, base: gen, from: 0, to: 0, runs: [], edit: x, selects: true }, w) }, [{ serial: ++serial, undo: false, ...edit }, words])
await clear(); await pause()
await page.keyboard.type('- one')
await page.keyboard.press('Enter')
await page.keyboard.type('t')
await late({ from: 6, to: 6, words: '- ', start: 8, end: 8 }, '- one\n')
await page.waitForTimeout(50)
await page.keyboard.type('wo')
check('an edit that comes late lands where it was meant', [await value(), await caret()], ['- one\n- two', [11, 11]])
await late({ from: 0, to: 2, words: '> ', start: 2, end: 2 }, '- one\n')
await page.waitForTimeout(50)
check('one before what was typed moves nothing of it', [await value(), await caret()], ['> one\n- two', [11, 11]])
await caretTo(3)
await page.keyboard.type('X')
await late({ from: 2, to: 5, words: 'ONE', start: 5, end: 5 }, '> one\n- two')
await page.waitForTimeout(50)
check('one that reaches into what was typed is dropped', await value(), '> oXne\n- two')
await late({ from: 0, to: 0, words: '', start: 0, end: 0, undo: true }, '> one\n- two')
await page.waitForTimeout(50)
check('an Undo that comes late is dropped', await value(), '> oXne\n- two')

// The app's words keep the caret where its words were.
await clear(); await pause()
await page.keyboard.type('abc def')
await caretTo(2)
await run((n) => ed.words('ABC def', n), await texts() + 100)
check('words the app changes leave the caret', [await value(), await caret()], ['ABC def', [2, 2]])

await b.close()
console.log(failed ? `${failed} failed` : 'all passed')
process.exit(failed ? 1 : 0)
