// Uses the picture probe on a running Android emulator against a server of its own. See android.sh.
//   node android.mjs APK NAME SMALL.jpg THUMB.jpg BIG.jpg [RUNS] [COND,COND]
// `slow`: every picture takes 400 ms to come. `net`: and all of them share one pipe of 400 kbit/s. `hang`: and the
// server never answers every tenth. `screen`: twenty-four small pictures on screen at once. `grid`: twenty-four
// 12 megapixel photos, and the most memory the app held.
import { execFileSync } from 'node:child_process'
import { readFileSync } from 'node:fs'
import http from 'node:http'

const [apk, name, smallAt, thumbAt, bigAt, runsSaid, conds] = process.argv.slice(2)
const runs = Number(runsSaid ?? 5), P = 'com.example.memprobe'
const adb = (...words) => execFileSync(`${process.env.ANDROID_HOME}/platform-tools/adb`, words, { encoding: 'utf8', maxBuffer: 1 << 26, timeout: 90000 })
const sh = (words) => adb('shell', words)
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

const small = readFileSync(smallAt), thumb = readFileSync(thumbAt), big = readFileSync(bigAt)
let state = { delay: 0, rate: Infinity, picture: small, log: [], connections: 0 }
const sending = new Set()
let last = performance.now(), saved = 0, turn = 0
// The one pipe: what may pass is dealt out in turns, 2 KB at a time.
setInterval(() => {
    const now = performance.now()
    saved = Math.min(saved + state.rate * (now - last) / 1000, 4096)
    last = now
    const all = [...sending]
    while (all.length && saved >= 1) {
        const at = turn++ % all.length, s = all[at], n = Math.min(2048, s.body.length - s.at, Math.floor(saved))
        if (n <= 0) break
        s.res.write(s.body.subarray(s.at, s.at + n)); s.at += n; saved -= n; s.note.sent = s.at
        if (s.at >= s.body.length) { sending.delete(s); all.splice(at, 1); s.res.end(); s.note.done = Date.now() }
    }
}, 5)
const server = http.createServer((q, res) => {
    const n = Number(/\d+/.exec(q.url.slice(3))[0]), note = { n, came: Date.now(), done: 0, cut: 0, sent: 0 }
    state.log.push(note)
    const body = n >= 1000000 && state.big ? big : state.picture
    if (state.hang && n % 10 === 3) return void res.on('close', () => { note.cut = Date.now() })
    setTimeout(() => {
        if (res.destroyed) { note.cut = Date.now(); return }
        res.writeHead(200, { 'content-type': 'image/jpeg', 'content-length': body.length, 'cache-control': 'max-age=3600' })
        if (state.rate === Infinity) { res.end(body); note.done = Date.now(); note.sent = body.length; return }
        const s = { res, body, at: 0, note }
        sending.add(s)
        res.on('close', () => { if (s.at < body.length) note.cut = Date.now(); sending.delete(s) })
    }, state.delay)
})
server.on('connection', () => state.connections++)
await new Promise((r) => server.listen(8931, '0.0.0.0', r))
adb('install', '-r', apk)
try { adb('root'); adb('wait-for-device') } catch {}

/** Presses the button that says `label`, as the screen reader finds it. */
async function press(label) {
    for (let i = 0; i < 20; i++) {
        sh('uiautomator dump /sdcard/ui.xml')
        const xml = sh('cat /sdcard/ui.xml')
        const node = xml.split('<node').find((x) => x.includes(`text="${label}"`) || x.includes(`content-desc="${label}"`))
        const at = node && /bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"/.exec(node)
        if (at) return void sh(`input tap ${(+at[1] + +at[3]) >> 1} ${(+at[2] + +at[4]) >> 1}`)
        // A fresh emulator may put "isn't responding" over the app: its Wait button takes that away.
        const wait = /text="Wait"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"/.exec(xml)
        if (wait) sh(`input tap ${(+wait[1] + +wait[3]) >> 1} ${(+wait[2] + +wait[4]) >> 1}`)
        await sleep(1000)
    }
    sh(`screencap -p /sdcard/no-button.png`)
    adb('pull', '/sdcard/no-button.png', `.run/out/no-button-${name}.png`)
    throw new Error(`no button ${label}`)
}
const peak = () => Number(/VmHWM:\s+(\d+)/.exec(sh(`cat /proc/$(pidof ${P})/status`))[1]) / 1024
async function until(ok, ms) { for (const end = Date.now() + ms; Date.now() < end; await sleep(20)) { const got = ok(); if (got) return got } return null }

const results = {}
const note = (cond, k, v) => (results[`${cond} ${k}`] ??= []).push(Math.round(v))
for (const cond of conds ? conds.split(',') : ['slow', 'net', 'hang', 'screen', 'grid']) {
    for (let run = 0; run < runs; run++) {
        sh(`pm clear ${P}`)
        sh(`am start -W -n ${P}/blood.BloodActivity`)
        await sleep(3000)
        state = { delay: cond === 'grid' ? 0 : 400, rate: cond === 'net' ? 50000 : Infinity, picture: cond === 'net' ? thumb : small, hang: cond === 'hang', big: cond === 'grid', log: [], connections: 0 }
        sending.clear()
        if (cond === 'grid') {
            const before = peak()
            await press('Grid')
            const all = await until(() => state.log.filter((l) => l.done).length >= 24, 60000)
            await sleep(4000)
            note(cond, 'peak_MB', peak())
            note(cond, 'rise_MB', peak() - before)
            if (!all) note(cond, 'not_all', 1)
            continue
        }
        if (cond === 'screen') {
            await press('Grid')
            const done = await until(() => state.log.filter((l) => l.done).length >= 24 && Math.max(...state.log.map((l) => l.done)), 60000)
            note(cond, 'all24_ms', done ? done - Math.min(...state.log.map((l) => l.came)) : -1)
            sh(`am force-stop ${P}`)
            continue
        }
        const n = cond === 'net' ? 200 : 400
        await press(cond === 'net' ? 'Half' : 'Fling')
        const wanted = Array.from({ length: 12 }, (_, i) => n + i).filter((w) => !(state.hang && w % 10 === 3))
        const done = await until(() => {
            const got = wanted.map((w) => state.log.find((l) => l.n === w && l.done && !l.cut))
            return got.every(Boolean) && Math.max(...got.map((l) => l.done))
        }, cond === 'hang' ? 60000 : 240000)
        const first = Math.min(...state.log.filter((l) => l.n >= n).map((l) => l.came))
        note(cond, 'last12_ms', done ? done - first : -1)
        await sleep(1000)
        note(cond, 'asked', state.log.length)
        note(cond, 'cut', state.log.filter((l) => l.cut).length)
        note(cond, 'KB_sent', state.log.reduce((a, l) => a + l.sent, 0) / 1024)
        note(cond, 'connections', state.connections)
        sh(`am force-stop ${P}`)
    }
}
const middle = (v) => [...v].sort((a, b) => a - b)[v.length >> 1]
for (const [k, v] of Object.entries(results)) console.log(`ROW android ${name.padEnd(7)} ${k.padEnd(18)} median ${String(middle(v)).padStart(7)}  [${v.join(' ')}]`)
process.exit(0)
