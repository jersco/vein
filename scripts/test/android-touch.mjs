// Touches the Gallery with a finger on an Android phone or emulator, as the fast tests cannot: they do not run Android's
// own part of Vein. The finger is played inside the app, by the door `vein dev` uses, so the app must run from
// `vein dev android gallery`. Start on the Gallery's first tab, scrolled to the top, as it opens.
// `bash scripts/test/android-touch.sh` does all of this, as the check of every push does. By hand:
//   adb forward tcp:8717 localabstract:vein.com.example.bloodgallery
//   node scripts/test/android-touch.mjs 8717
// A flicked page must follow the finger, go on by itself and come to rest. A slider must go with a finger and leave the
// page alone. A held row must lift and be carried.
import { connect } from 'node:net'

const socket = connect(Number(process.argv[2] ?? 8717), '127.0.0.1')
let text = '', waiting = []
socket.setEncoding('utf8')
socket.on('data', (d) => {
    text += d
    for (let at; (at = text.indexOf('\n')) >= 0;) { waiting.shift()?.(text.slice(0, at)); text = text.slice(at + 1) }
})
socket.on('error', (e) => { console.log(`✗ no door to the app: ${e.message}`); process.exit(1) })
socket.on('close', () => { if (waiting.length) { console.log('✗ the app closed the door: is it running from `vein dev android`?'); process.exit(1) } })
const line = () => new Promise((done) => waiting.push(done))
const ask = (kind, body = '') => { const answer = line(); socket.write(`0 ${kind} ${Buffer.byteLength(body)}\n${body}`); return answer }
const sleep = (ms) => new Promise((done) => setTimeout(done, ms))

const nodes = async () => JSON.parse(await ask('nodes')).nodes
const finger = (...events) => ask('finger', events.join('\n'))
/** The finger goes in a line, a place every 10 ms. */
const path = (from, to, steps) => Array.from({ length: steps }, (_, i) => {
    const at = (n) => from.map((v, axis) => (v + (to[axis] - v) * n / steps).toFixed(1)).join(' ')
    return `10 move ${at(i + 0.5)} ${at(i + 1)}`
})
/** How far what stayed the same size has moved, in the middle of them all. */
const moved = (before, after) => {
    const by = after.flatMap((n) => { const old = before.find((o) => o.id === n.id); return old && old.w === n.w && old.h === n.h ? [n.y - old.y] : [] })
    return by.sort((a, b) => a - b)[by.length >> 1] ?? 0
}
const checks = []
const report = () => { for (const [what, ok] of checks) console.log(`${ok ? '✓' : '✗'} ${what}`) }
const button = async (label) => (await nodes()).find((n) => n.label === label && n.role === 7)
/** Stops with a sentence: the Gallery is not the one this script was written for. */
const missing = (what) => {
    report()
    console.log(`✗ ${what}. Was it renamed or moved in the Gallery? Change it in scripts/test/android-touch.mjs too.`)
    process.exit(1)
}
/** Presses the button called `label`, scrolling down as far as the page goes to find it. */
const press = async (label, page) => {
    let node = await button(label)
    for (let tries = 0; !node && tries < 20; tries++) {
        const before = await nodes()
        await finger('0 down 200 600', ...path([200, 600], [200, 350], 25), '100 up 200 350')
        await sleep(1500)
        node = await button(label)
        if (!node && Math.abs(moved(before, await nodes())) < 0.5) break
    }
    if (!node) missing(`${page} has no "${label}" to press, down to the end of it`)
    await ask('press', node.id)
    await sleep(1500)
}
/** At rest is when nothing has moved for a second. A slow emulator takes a while to get there. */
const rest = async () => {
    for (let before = await nodes(), tries = 0; tries < 30; tries++) {
        await sleep(1000)
        const now = await nodes()
        if (Math.abs(moved(before, now)) < 0.5) return now
        before = now
    }
}

socket.write('vein\n')
await line()
// From wherever the last run left it, to the first tab.
if (await button('Back')) await press('Back', 'the screen it was left on')
if (!await button('Controls')) missing('the Gallery shows no "Controls" tab')
await press('Controls', 'the tab bar')
// A drag, and then a flick. From high enough to be on the page: on a phone with three buttons the tab bar stands above
// them, and reaches to 690 of the 800.
{
    const start = await nodes()
    await finger('0 down 200 600', ...path([200, 600], [200, 500], 10))
    await sleep(500)
    const dragged = await nodes()
    await finger('0 up 200 500')
    await sleep(1000)
    const still = await nodes()
    await finger('0 down 200 600', ...path([200, 600], [200, 500], 10), '5 up 200 500')
    // An emulator can stop showing frames for a second or more, and the page stands where the last one had it. That is
    // not the rest a flick comes to, so the page gets some seconds to get going, and the check says when it needed them.
    const since = Date.now()
    while (-moved(still, await nodes()) <= 160 && Date.now() - since < 6000) await sleep(100)
    const late = Date.now() - since
    const flung = await rest()
    checks.push(
        [`a drag follows the finger (${(-moved(start, dragged)).toFixed(0)} points of 100)`, -moved(start, dragged) > 60],
        [`a finger that rested flicks nothing`, Math.abs(moved(dragged, still)) < 0.5],
        [`a flick goes on when the finger lets go and comes to rest (${flung ? (-moved(still, flung)).toFixed(0) : 'no rest'} points for 100 of the finger${late > 1500 ? `, after ${(late / 1000).toFixed(1)} s in which it hardly moved` : ''})`, !!flung && -moved(still, flung) > 160])
    // Back to the top, slowly enough that nothing flies.
    for (let i = 0; i < 4; i++) await finger('0 down 200 200', ...path([200, 200], [200, 700], 25), '100 up 200 700')
    await sleep(1500)
}
// A slider in a page that scrolls.
{
    const start = await nodes()
    const slider = start.find((n) => n.label === 'Volume')
    if (!slider) missing('the first screen of Controls has no slider called "Volume"')
    // Towards the end that is farther, so that the value changes wherever the last run left it.
    const [a, b] = parseFloat(slider.value) > 50 ? [0.7, 0.2] : [0.3, 0.8]
    const y = slider.y + slider.h / 2, from = [slider.x + slider.w * a, y], to = [slider.x + slider.w * b, y + 7]
    await finger(`0 down ${from.join(' ')}`, ...path(from, to, 15), `10 up ${to.join(' ')}`)
    await sleep(1500)
    const after = await nodes()
    const value = after.find((n) => n.label === 'Volume')?.value
    checks.push(
        [`a slider goes with the finger (${slider.value} to ${value})`, value !== slider.value],
        ['the page under it stays', Math.abs(moved(start, after)) < 0.5])
}
// Holding a row of a list that is put in order.
{
    await press('Lists', 'the tab bar')
    await press('Order', 'the Lists page')
    const start = await nodes()
    // The one on top of the list, wherever the last run put it.
    const items = ['Bread', 'Milk', 'Coffee', 'Apples', 'Rice', 'Salt']
    const [row] = start.filter((n) => items.includes(n.label)).sort((a, b) => a.y - b.y)
    if (!row) missing(`the Order page has no row called ${items.join(', ')}`)
    const y = row.y + row.h / 2
    await finger(`0 down 200 ${y}`)
    await sleep(800)
    await finger(...path([200, y], [200, y + 112], 14))
    // The finger stays where it is, so a row that is held gets there once the emulator shows frames again: see the flick.
    const far = async () => Math.max(0, ...(await nodes()).map((n) => Math.abs(n.y - (start.find((o) => o.id === n.id)?.y ?? n.y))))
    const since = Date.now()
    let carried = await far()
    while (carried <= 60 && Date.now() - since < 6000) { await sleep(100); carried = await far() }
    const late = Date.now() - since
    await finger(`10 up 200 ${y + 112}`)
    checks.push([`a held row is carried along (${carried.toFixed(0)} points${late > 1500 ? `, after ${(late / 1000).toFixed(1)} s` : ''})`, carried > 60])
}
report()
socket.end()
process.exit(checks.every(([, ok]) => ok) ? 0 : 1)
