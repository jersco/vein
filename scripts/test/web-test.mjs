// Parts of the web half that can be checked without a browser: the reader of codes, on a bar code drawn here, what the
// camera does when that reader cannot be loaded, and what the page needs to start in every browser.
//   node scripts/test/web-test.mjs
import assert from 'node:assert/strict'
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'
import { allCodes, codeReader, lean } from '../../pkg/plugins/zxing/web/codes.js'
import { Native, Reader } from '../../pkg/ui/ext/web/native.js'

const file = (path) => readFileSync(new URL(`../../${path}`, import.meta.url))

/** The bars of an EAN-13, as ones and zeros. */
function ean13(digits) {
    const left = ['0001101', '0011001', '0010011', '0111101', '0100011', '0110001', '0101111', '0111011', '0110111', '0001011']
    const parity = ['LLLLLL', 'LLGLGG', 'LLGGLG', 'LLGGGL', 'LGLLGG', 'LGGLLG', 'LGGGLL', 'LGLGLG', 'LGLGGL', 'LGGLGL']
    const right = left.map((bars) => [...bars].map((b) => 1 - b).join('')), [first, ...rest] = [...digits].map(Number)
    const half = rest.slice(0, 6).map((d, i) => (parity[first][i] === 'L' ? left[d] : [...right[d]].reverse().join('')))
    return `101${half.join('')}01010${rest.slice(6).map((d) => right[d]).join('')}101`
}

/** A picture of 640 by 640 with those bars in its middle, turned by so many degrees. */
function drawn(bars, degrees) {
    const side = 640, wide = 4, data = new Uint8ClampedArray(side * side * 4).fill(255)
    const c = Math.cos(degrees * Math.PI / 180), s = Math.sin(degrees * Math.PI / 180)
    for (let y = 0; y < side; y++) for (let x = 0; x < side; x++) {
        const along = (x - side / 2) * c + (y - side / 2) * s, up = (y - side / 2) * c - (x - side / 2) * s
        if (Math.abs(up) < 70 && bars[Math.floor(along / wide + bars.length / 2)] === '1') data.set([0, 0, 0], (y * side + x) * 4)
    }
    return { data, width: side, height: side }
}

async function looks(read, picture, most) {
    for (let i = 1; i <= most; i++) if ((await read(picture))?.text === '4006381333931') return i
    return 0
}

const wasm = { wasmBinary: file('pkg/plugins/zxing/web/zxing/reader/zxing_reader.wasm') }, bars = ean13('4006381333931')
assert.equal(await looks(await codeReader(wasm), drawn(bars, 0), 2), 1, 'a level code is read at once')
assert.ok(await looks(await codeReader(wasm), drawn(bars, 63), 80), 'a leaning code is read after a few looks')
assert.equal(await (await codeReader(wasm))(drawn('', 0)), null, 'an empty picture has no code')
const whole = [{ text: '4006381333931', kind: 'ean13' }]
assert.deepEqual(await allCodes(drawn(bars, 0), wasm), whole, 'a still picture gives every code in it, with its kind')
assert.deepEqual(await allCodes(drawn(bars, 63), wasm), whole, 'also one that leans')
assert.deepEqual(await allCodes(drawn('', 0), wasm), [], 'and none where there is none')
// The bars of a UPC-A are those of an EAN-13 that begins with 0, and every platform says it as that.
assert.deepEqual(await allCodes(drawn(ean13('0036000291452'), 0), wasm), [{ text: '0036000291452', kind: 'ean13' }], 'a UPC-A has a 0 in front')
const turned = lean({ data: new Uint8ClampedArray(8 * 4 * 4), width: 8, height: 4 }, 45)
assert.deepEqual([turned.width, turned.height, turned.data.length], [4, 4, 64], 'the middle square is what is turned')

// The camera where the browser has no reader of its own and ours does not load, with everything around it made up here.
const folder = mkdtempSync(join(tmpdir(), 'vein-camera-'))
writeFileSync(join(folder, 'blood.mjs'), 'export class Failure { constructor(code, words) { this.code = code; this.words = words } }\nexport const choose = async () => []')
writeFileSync(join(folder, 'camera.mjs'), String(file('pkg/plugins/camera/camera.js')).replace("from 'blood'", "from './blood.mjs'").replace("from '../zxing/web/reader.js'", `from '${new URL('../../pkg/plugins/zxing/web/reader.js', import.meta.url)}'`))

/** How many of the readers to come fail to load. */
let failing = 0
const workers = []
globalThis.Worker = class {
    constructor() {
        workers.push(this)
        const fails = failing > 0 && failing--
        setTimeout(() => this.onmessage({ data: fails ? { failed: true } : {} }), 20)
    }
    postMessage() { setTimeout(() => this.onmessage({ data: { code: { text: '4006381333931', kind: 'ean13' } } }), 1) }
    terminate() { this.ended = true }
}
const page_ = new EventTarget()
globalThis.addEventListener = page_.addEventListener.bind(page_)
globalThis.removeEventListener = page_.removeEventListener.bind(page_)
globalThis.document = { createElement: (kind) => kind === 'video'
    ? { style: {}, readyState: 4, videoWidth: 64, videoHeight: 48, play: async () => {} }
    : { getContext: () => ({ drawImage() {}, getImageData: () => ({ data: new Uint8ClampedArray(4), width: 1, height: 1 }) }) } }
const track = { getSettings: () => ({}), getCapabilities: () => ({}), stop() {} }
Object.defineProperty(globalThis, 'navigator', { configurable: true, value: { mediaDevices: { getUserMedia: async () => ({ getTracks: () => [track], getVideoTracks: () => [track] }) } } })

const camera = (await import(pathToFileURL(join(folder, 'camera.mjs')))).default
const wait = (ms) => new Promise((done) => setTimeout(done, ms))
/** A camera with codes on, whose reader fails so many times, and what it says. */
function opened(fails) {
    failing = fails
    workers.length = 0
    // What it says it can do as it opens is not what these are about, and is looked at once, below.
    const said = [], can = [], view = camera.views.preview({ say: (x) => x.opened ? can.push(x.opened) : said.push(x.code?.text ?? x.failed.words) })
    const codes = (on) => view.update({ front: false, torch: false, codes: on, shots: 0 })
    codes(true)
    return { said, can, view, codes, again: () => page_.dispatchEvent(new Event('online')) }
}

const COULD_NOT = 'The reader for codes could not be loaded. It is tried again when the network is back.'
let c = opened(2)
await wait(100)
assert.deepEqual(c.said, [COULD_NOT], 'a reader that does not load is told')
assert.deepEqual(c.can, [{ mostZoom: 1, flash: false, torch: false }], 'a camera with no zoom and no light says so')
c.again()
await wait(100)
assert.deepEqual([c.said, workers.length], [[COULD_NOT], 2], 'it is tried again when the network is back, and told once')
c.again()
await wait(100)
assert.deepEqual(c.said, [COULD_NOT, '4006381333931'], 'and then codes are read')
c.view.gone()
await wait(300)
assert.ok(workers[2].ended, 'the reader ends with the camera')

for (const [name, leave] of [['codes are turned off', (c) => c.codes(false)], ['the camera is taken away', (c) => c.view.gone()]]) {
    c = opened(1)
    leave(c)
    await wait(100)
    c.again()
    await wait(100)
    assert.deepEqual([c.said, workers.length], [[], 1], `nothing is said or tried once ${name} while the reader loads`)
    c.view.gone()
}

// A page given as HTML is shut off from the app around it: `.Find` reaches it only as a message, and it finds in itself.
writeFileSync(join(folder, 'webview.mjs'), String(file('pkg/plugins/webview/webview.js')).replace("from 'blood'", "from './blood.mjs'"))
const sent = [], frame = { style: {}, contentWindow: { postMessage: (data) => sent.push(data) } }
globalThis.document = { createElement: () => frame }
globalThis.DOMParser = class { parseFromString = (html) => ({ title: html.match(/<title>(.*?)<\/title>/)?.[1] }) }
const webview = (await import(pathToFileURL(join(folder, 'webview.mjs')))).default
const shown = webview.views.page({ say: () => {} })
shown.update({ name: 'help', url: '<title>Fruit</title><p>a banana</p>', rules: { hosts: [] }, refused: [] })
for (const what of [{ find: 'banana' }, 'unfind']) webview.tell({ page: 'help', what })
assert.equal(frame.title, 'Fruit', 'a screen reader hears the title of a page given as HTML')
const marked = [], app = {}, inside = { find: (words) => marked.push(words), getSelection: () => ({ removeAllRanges: () => marked.push('') }) }
let asked
new Function('window', 'parent', 'addEventListener', frame.srcdoc.match(/<script>([^]*?)<\/script>/)[1])(inside, app, (_, f) => { asked = f })
for (const data of sent) for (const source of [{}, app]) asked({ source, data })
assert.deepEqual(marked, ['banana', ''], 'the page finds and unfinds, asked by the app around it and by nothing else')
shown.gone()
rmSync(folder, { recursive: true })

// A `.Run` script's answer comes whole up to 8 million letters, past what the rest of an answer may hold, and a longer
// one is an error that says how long it was.
const reads = String(file('pkg/plugins/webview/script.blood')).match(/const SCRIPT: str = r#"([^]*?)"#/)[1]
const reading = new Function('window', 'document', 'location', `return ${reads}`)({}, { readyState: 'complete', title: '' }, { href: '' })
for (const n of [8_000_000, 8_000_001]) {
    const step = { act: 'run', name: `${n}`, body: async () => 'x'.repeat(n) }
    assert.equal(reading(step, false), null)
    await wait(0)
    const said = JSON.parse(reading(step, false))
    if (n === 8_000_000) assert.deepEqual([said.found[0].words.length, said.cut], [n, false])
    else assert.equal(said.error, 'A script answered 8000001 letters, and 8000000 is the most.')
}
// A host may take it a million letters at a time, and a page left in between joins nothing to it.
const long = { act: 'run', name: 'pieces', body: async () => 'a'.repeat(1_000_000) + 'bb' }
reading(long, false, 0)
await wait(0)
const [first, rest] = [0, 1_000_000].map((from) => JSON.parse(reading(long, false, from)))
assert.deepEqual([first.found[0].words.length, first.more, rest.found[0].words, rest.more], [1_000_000, true, 'bb', undefined])
assert.equal(JSON.parse(reading({ ...long, name: 'gone' }, false, 1_000_000)).error, 'The page was left before the whole answer was read.')

// After a search an iPhone and a Mac run this in the page. The selection, whose handles would stay, is let go only where
// our own mark is there in its place.
const showFound = String(file('pkg/plugins/webview/Webview.swift')).match(/let showFound = """\n([^]*?)\n"""/)[1]
for (const marks of [true, false]) {
    const did = [], words = { cloneRange: () => 'the words', getBoundingClientRect: () => ({ top: 900, bottom: 920 }), startContainer: { parentElement: { scrollIntoView: () => did.push('into view') } } }
    const selection = { getRangeAt: () => words, collapseToEnd: () => did.push('let go') }
    const highlights = { get: () => ({ clear: () => {}, add: (range) => did.push(`marked ${range}`) }) }
    new Function('getSelection', 'innerHeight', 'scrollBy', 'CSS', 'globalThis', showFound)(() => selection, 800, (_, y) => did.push(`down ${y}`), { highlights }, { Highlight: marks })
    assert.deepEqual(did, ['into view', 'down 500', ...marks ? ['marked the words', 'let go'] : []])
}

// Stripe's sheet, with Stripe.js and the page made up here: from the press on Pay to Stripe's answer nothing may say
// "cancelled", since the money may be taken.
{
    const folder = mkdtempSync(join(tmpdir(), 'vein-stripe-'))
    writeFileSync(join(folder, 'blood.mjs'), 'export class Failure { constructor(code, words, theirCode = "") { Object.assign(this, { code, words, theirCode }) } }')
    writeFileSync(join(folder, 'stripe.mjs'), String(file('pkg/plugins/stripe/stripe.js')).replace("from 'blood'", "from './blood.mjs'"))
    const made = [], kept = new Map()
    const element = (kind) => ({ kind, style: {}, heard: {}, setAttribute(k, v) { this[k] = v }, removeAttribute(k) { delete this[k] }, addEventListener(k, f) { this.heard[k] = f }, append() {} })
    globalThis.document = { fonts: [], createElement: (kind) => made[made.push(element(kind)) - 1] }
    globalThis.matchMedia = () => ({ matches: false })
    Object.defineProperty(globalThis, 'sessionStorage', { configurable: true, value: { setItem: (k, v) => kept.set(k, v), getItem: (k) => kept.get(k), removeItem: (k) => kept.delete(k) } })
    globalThis.location = { href: 'https://shop.example/' }
    const OPEN = { paymentIntent: { amount: 100, currency: 'usd', status: 'requires_payment_method' } }, PAID = { paymentIntent: { status: 'succeeded' } }
    let intent, confirm
    globalThis.Stripe = () => ({
        retrievePaymentIntent: async () => intent,
        confirmPayment: () => confirm,
        elements: () => ({ create: () => ({ on: (k, f) => k === 'ready' && f(), mount() {}, destroy() {} }) }),
    })
    const stripe = (await import(pathToFileURL(join(folder, 'stripe.mjs')))).default
    const tick = () => new Promise((done) => setTimeout(done, 5))
    /** A sheet that is open, with what there is to press and how it ends. */
    async function sheet() {
        intent = OPEN
        made.length = 0
        const page = element('dialog')
        let close
        const done = new Promise((r) => close = r)
        const plugin = Object.assign(Object.create(stripe), { config: {}, sheet: () => ({ element: page, done, close }) })
        const said = plugin.paymentSheet({ publishableKey: 'pk_test_1', merchantDisplayName: 'Shop', intent: { payment: 'pi_1_secret_2' }, look: { light: {}, dark: {} } })
        await tick()
        const [x, pay] = made.filter((e) => e.kind === 'button')
        return { said, page, x, pay, close }
    }
    const asked = () => { let answer, fail; confirm = new Promise((a, f) => { answer = a; fail = f }); return { answer, fail } }

    let s = await sheet(), stripes = asked()
    s.pay.onclick()
    let held = false
    s.page.heard.cancel({ preventDefault: () => held = true })
    assert.deepEqual([s.x.disabled, s.page.closedby, held], [true, 'none', true], 'nothing closes a sheet that is paying')
    s.close()
    await tick()
    stripes.answer(PAID)
    assert.equal(await s.said, 'completed', 'closed all the same, it still tells how the payment went')

    for (const [how, after, expected] of [['breaks off after paying', PAID, 'completed'], ['breaks off', OPEN, 'broke off']]) {
        s = await sheet(), stripes = asked()
        s.pay.onclick()
        intent = after
        stripes.fail(new Error('broke off'))
        const said = await s.said
        assert.deepEqual([said.failed?.words ?? said, kept.size], [expected, 0], `a confirm that ${how} ends the sheet and keeps nothing`)
    }

    s = await sheet(), asked()
    s.pay.onclick()
    const back = new Event('pageshow')
    back.persisted = true
    page_.dispatchEvent(back)
    assert.equal(await s.said, 'cancelled', 'back from the bank by the back button, the sheet is not held for good')

    const type = 'api_error'
    for (const [error, theirs] of [[{ decline_code: 'insufficient_funds', code: 'card_declined', type }, 'insufficient_funds'], [{ code: 'card_declined', type }, 'card_declined'], [{ type }, type]]) {
        s = await sheet(), stripes = asked()
        s.pay.onclick()
        stripes.answer({ error: { ...error, message: 'No.' } })
        const { failed } = await s.said
        assert.deepEqual([failed.code, failed.words, failed.theirCode], ['failed', 'No.', theirs], 'their_code is the most telling Stripe has')
    }
    rmSync(folder, { recursive: true })
}

// The kinds of address that are never opened are listed once, in pkg/native: Blood asks there before a call leaves, and
// a host that decides alone is sent the list. A host with a list of its own would differ from it one day.
for (const host of ['web/web.js', 'web/Web.swift', 'web/Web.kt', 'webview/webview.js', 'webview/Webview.swift', 'webview/Webview.kt']) {
    assert.ok(!/vbscript/.test(String(file(`pkg/plugins/${host}`))), `pkg/plugins/${host} lists the refused kinds again: take them from native.never_opened_schemes()`)
}

// Firefox refuses an import map that comes after a module or a preload of one, which {head} has.
const page = String(file('pkg/ui/ext/web/index.html'))
assert.ok(page.indexOf('type="importmap"') > 0 && page.indexOf('type="importmap"') < page.indexOf('{head}'), 'the import map comes before {head}')
// Every word in braces is filled in as the app is built, in a comment as well.
assert.ok(![...page.matchAll(/<!--[^]*?-->/g)].some((m) => /\{[a-z]+\}/.test(m[0])), 'no comment names a place that is filled in')

// A page opened at `#link=` hears `opened` after `started`, though the app writes addresses of its own in between.
const at = 'https://example.com/#link=' + encodeURIComponent('myapp://notes/1'), listeners = {}, heard = []
const rewrite = (url) => { globalThis.location = new URL(url, globalThis.location) }
globalThis.location = new URL(at)
globalThis.history = { state: null, replaceState: (_state, _title, url) => rewrite(url) }
globalThis.document = { addEventListener: () => {} }
globalThis.addEventListener = (name, f) => { listeners[name] = f }
const hears = (...[, , , , bytes]) => {
    const r = new Reader(bytes), [plugin, event] = [r.text(), r.text()]
    r.flag()
    heard.push(event === 'opened' ? `${plugin} ${event} ${r.text()}` : `${plugin} ${event}`)
    return true
}
const native = new Native({ config: {}, send: hears }, {})
rewrite('/notes')
native.start()
assert.deepEqual(heard.splice(0), ['@app started', '@app opened myapp://notes/1'])
// A later one, in an address the app has already written over when the browser tells of it.
listeners.hashchange({ newURL: 'https://example.com/notes#link=' + encodeURIComponent('myapp://notes/2') })
assert.deepEqual(heard, ['@app opened myapp://notes/2'])

// A plugin is told once when the page is left for good, and nothing is answered after.
let told = 0, stopped = 0, open
const torch = (m) => { m.gone = () => told++; m.on('wait', (call) => { open = call; call.onStop = () => stopped++ }) }
const left = new Native({ config: {}, send: hears }, { torch })
left.start()
await left.run(1n, 'torch.wait', new Uint8Array(0))
heard.length = 0
listeners.pagehide({ persisted: true })
assert.deepEqual([told, stopped], [0, 0], 'a page kept for Back has not gone')
open.reply('back')
assert.equal(heard.length, 1, 'what was watching still answers when the page comes back')
heard.length = 0
listeners.pagehide({ persisted: false })
listeners.pagehide({ persisted: false })
open.reply('late')
left.plugin('torch').emit('late')
assert.deepEqual([told, stopped, heard], [1, 1, []])

// The inputs under the fields of a form, with a browser made up here.
class Element {
    constructor(tag) { Object.assign(this, { tag, value: '', style: {}, children: [], heard: {}, form: null, parent: null }) }
    addEventListener(name, f) { this.heard[name] = f }
    append(...all) { for (const e of all) { e.remove?.(); e.parent = this; e.form = this.tag === 'form' ? this : null; this.children.push(e) } }
    insertBefore(e) { this.append(e) }
    remove() { if (this.parent) this.parent.children.splice(this.parent.children.indexOf(this), 1); this.parent = this.form = null }
    get firstChild() { return this.children[0] ?? null }
    get nextSibling() { return this.parent?.children[this.parent.children.indexOf(this) + 1] ?? null }
    setAttribute() {}
    removeAttribute() {}
    focus() { document.activeElement = this }
    setSelectionRange() {}
}
globalThis.document = { activeElement: null, createElement: (tag) => new Element(tag) }
globalThis.OffscreenCanvasRenderingContext2D = class {}
globalThis.matchMedia = () => ({ matches: false })
const { BloodView } = await import('../../pkg/ui/ext/web/host.js')
const { Fields } = await import('../../pkg/ui/ext/web/fields.js')
const node = (id, focused, content = 0) => ({ id, focused, content, returns: 1, label: '', value: '', x: 0, y: 0, w: 10, h: 10 })
/** A view with a form of two fields, and what it sends. */
function view(content = 0) {
    const sent = [], v = Object.assign(Object.create(BloodView.prototype), { selection: null, composing: false, mirrored: 0n, height: 800, sent })
    v.touch = new Element('textarea')
    v.fields = new Fields(new Element('div'), { key() {}, left() {}, edited() {}, fill() {}, touched() {} })
    v.fill = (id, text) => sent.push([id, text])
    v.types = (id) => { Object.assign(v, { field: id, fieldText: '', editing: [node(1n, id === 1n, content), node(2n, id === 2n, content)] }); v.type(false); return v.fields.active }
    return v
}
{
    const v = view(), first = v.types(1n)
    v.composing = true
    first.value = 'hel'
    const second = v.types(2n)
    await null
    assert.deepEqual(v.sent, [[1n, 'hel']], 'a word half put together goes to the field it was typed in')
    second.value = 'hello'
    v.types(2n)
    assert.equal(second.value, '', 'what the app cleared is cleared, though a word was being put together elsewhere')
}
{
    // The keyboard is put away: the focus has left the inputs before Blood says that nothing is typed in.
    const v = view(6)
    v.types(1n).value = 'hunter22'
    Object.assign(v, { handle: 1, width: 1, shows: 0, stamp: 0, code: { blood_ios_event: () => 0n }, free() {}, native: { flush() {} } })
    document.activeElement = null
    v.send(1, 0, 0, 0)
    clearTimeout(v.due)
    assert.equal(v.fields.form.children.filter((e) => e.value).length, 0, 'no password stays in the page')
}
{
    // The last thing Blood was sent drew nothing, so it said nothing of the field.
    const v = view(), put = []
    v.types(1n)
    Object.assign(v, { fieldText: null, send: (...event) => put.push(event) })
    document.activeElement = null
    v.left()
    await new Promise((done) => setTimeout(done, 1))
    assert.ok(put.some(([kind, mods]) => kind === 7 && mods === 64), 'a keyboard that is put away is noticed')
}
{
    // An arrow key moves the cursor in the input after a tick has said nothing of the field.
    const v = view(), put = []
    const input = v.types(1n)
    Object.assign(v, { field: 0n, fieldText: null, selection: [3, 3], send: (...event) => put.push(event) })
    Object.assign(input, { selectionStart: 1, selectionEnd: 1 })
    v.selected()
    assert.deepEqual(put, [[256, 0, 1, 1]], 'Blood hears where the cursor went')
}
{
    // A browser that names no language, or one `Intl` cannot read, still starts an app, in English.
    const { localeLines } = await import('../../pkg/ui/ext/web/locale.js')
    for (const odd of ['undefined', 'en-US@posix', '', undefined]) assert.equal(localeLines([], odd), localeLines([], 'en-US'), `the language ${odd}`)
}
{
    // An event stamped on another clock than the page's is given the page's time.
    const v = view(), times = []
    Object.assign(v, { handle: 1, width: 1, shows: 0, stamp: 0, code: { blood_ios_event: (...a) => { times.push(Number(a[5]) / 1e6); return 0n } }, free() {}, native: { flush() {} } })
    const now = performance.now()
    for (const at of [now - 5, 817945759577]) { v.send(3, 0, 0, 0, undefined, at); clearTimeout(v.due) }
    assert.ok(Math.abs(times[0] - (now - 5)) < 0.01, 'its own time is taken')
    assert.ok(Math.abs(times[1] - now) < 1000, `not one decades ahead: ${times[1]}`)
}
console.log('ok: codes are read from drawn pictures, a reader that fails is tried again, the import map comes first, an opened link reaches the app, words are found in a page given as HTML, a plugin is told once that the page has gone, a payment is never told as cancelled while it may be taken, a form leaves nothing behind in the page, and a script\'s long answer comes whole or says how long it was')
