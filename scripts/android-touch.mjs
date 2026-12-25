// Touches the Gallery with a finger on an Android phone or emulator, as the fast tests cannot: they do not run Android's
// own part of Vein. The finger is played inside the app, by the door `vein dev` uses, so the app must run from
// `vein dev android gallery`. Start on the Gallery's first tab, scrolled to the top, as it opens.
//   adb forward tcp:8717 localabstract:vein.com.example.bloodgallery
//   node scripts/android-touch.mjs 8717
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
const press = async (label) => {
    const node = (await nodes()).find((n) => n.label === label && n.role === 7)
    if (!node) throw new Error(`nothing to press is called ${label}`)
    await ask('press', node.id)
    await sleep(1500)
}
/** How far what stayed the same size has moved, in the middle of them all. */
const moved = (before, after) => {
    const by = after.flatMap((n) => { const old = before.find((o) => o.id === n.id); return old && old.w === n.w && old.h === n.h ? [n.y - old.y] : [] })
    return by.sort((a, b) => a - b)[by.length >> 1] ?? 0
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
const checks = []
// From wherever the last run left it, to the first tab.
for (const label of ['Back', 'Controls']) if ((await nodes()).some((n) => n.label === label && n.role === 7)) await press(label)
// A drag, and then a flick.
{
    const start = await nodes()
    await finger('0 down 200 700', ...path([200, 700], [200, 600], 10))
    await sleep(500)
    const dragged = await nodes()
    await finger('0 up 200 600')
    await sleep(1000)
    const still = await nodes()
    await finger('0 down 200 700', ...path([200, 700], [200, 600], 10), '5 up 200 600')
    const flung = await rest()
    checks.push(
        [`a drag follows the finger (${(-moved(start, dragged)).toFixed(0)} points of 100)`, -moved(start, dragged) > 60],
        [`a finger that rested flicks nothing`, Math.abs(moved(dragged, still)) < 0.5],
        [`a flick goes on when the finger lets go and comes to rest (${flung ? (-moved(still, flung)).toFixed(0) : 'no rest'} points for 100 of the finger)`, !!flung && -moved(still, flung) > 160])
    // Back to the top, slowly enough that nothing flies.
    for (let i = 0; i < 4; i++) await finger('0 down 200 200', ...path([200, 200], [200, 700], 25), '100 up 200 700')
    await sleep(1500)
}
// A slider in a page that scrolls.
{
    const start = await nodes()
    const slider = start.find((n) => n.label === 'Volume')
    if (!slider) checks.push(['there is a slider called Volume', false])
    else {
        const y = slider.y + slider.h / 2, from = [slider.x + slider.w * 0.3, y], to = [slider.x + slider.w * 0.8, y + 7]
        await finger(`0 down ${from.join(' ')}`, ...path(from, to, 15), `10 up ${to.join(' ')}`)
        await sleep(1500)
        const after = await nodes()
        const value = after.find((n) => n.label === 'Volume')?.value
        checks.push(
            [`a slider goes with the finger (${slider.value} to ${value})`, value !== slider.value],
            ['the page under it stays', Math.abs(moved(start, after)) < 0.5])
    }
}
// Holding a row of a list that is put in order.
{
    await press('Lists')
    await press('Order')
    const start = await nodes()
    await finger('0 down 200 160')
    await sleep(800)
    await finger(...path([200, 160], [200, 272], 14))
    await sleep(400)
    const carried = Math.max(0, ...(await nodes()).map((n) => Math.abs(n.y - (start.find((o) => o.id === n.id)?.y ?? n.y))))
    await finger('10 up 200 272')
    checks.push([`a held row is carried along (${carried.toFixed(0)} points)`, carried > 60])
}
for (const [what, ok] of checks) console.log(`${ok ? '✓' : '✗'} ${what}`)
socket.end()
process.exit(checks.every(([, ok]) => ok) ? 0 : 1)
