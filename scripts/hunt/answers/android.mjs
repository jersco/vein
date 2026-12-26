// The same bench app on an Android emulator that is already booted, with `adb root` (a google_apis image).
//   node scripts/hunt/answers/android.mjs app.apk     (run.sh builds first)
// The app's own Blood code is arm64 and runs translated on an x86_64 emulator: Kotlin and SQLite do not.
import { execFileSync } from 'node:child_process'
import { writeFileSync, mkdirSync } from 'node:fs'
import { join } from 'node:path'

const apk = process.argv[2]
const out = process.env.OUT ?? '.run/out', runs = Number(process.env.RUNS ?? 3)
mkdirSync(out, { recursive: true })
const PKG = 'com.example.answers', DIR = `/data/data/${PKG}/files`
const adb = (...a) => execFileSync('adb', a, { encoding: 'utf8', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'pipe'] })
const sh = (c) => adb('shell', c)
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))
const results = []
const say = (r) => { results.push(r); console.log(JSON.stringify(r)) }

adb('root')
await sleep(3000)
adb('install', '-r', apk)
const uid = sh(`stat -c %u /data/data/${PKG}`).trim()

/** Puts `o` in the file `App.save` writes, as if the app had saved it, starts the app and waits for its report. */
async function report(o, limit = 600) {
    sh(`am force-stop ${PKG}`)
    writeFileSync('/tmp/answers-state', JSON.stringify({ mode: '', n: 0, shown: 0, tasks: [], report: [], pokes: 0, ...o }))
    adb('push', '/tmp/answers-state', '/data/local/tmp/state')
    sh(`rm -f ${DIR}/app.sqlite* ; mkdir -p ${DIR} && cp /data/local/tmp/state ${DIR}/state && chown -R ${uid}:${uid} ${DIR} && restorecon -R ${DIR}`)
    adb('logcat', '-c')
    sh(`monkey -p ${PKG} -c android.intent.category.LAUNCHER 1`)
    for (let i = 0; i < limit * 2; i++) {
        await sleep(500)
        let s
        try { s = JSON.parse(sh(`cat ${DIR}/state`)) } catch { continue }
        if (s.report.length) return s.report[0]
    }
    return `no report: ${adb('logcat', '-d', '-s', 'Blood:*', 'AndroidRuntime:*').split('\n').slice(-5).join(' | ')}`
}

const cases = (process.env.CASES ?? 'insert:1000,insert:1000:100,insert:1000:1000,insert:10000:100,chain:1000:100').split(',').map((c) => c.split(':').map((x, i) => i ? Number(x) : x))
const middle = (x) => { const s = [...x].sort((a, b) => a - b); return { median: s[s.length >> 1], min: s[0], max: s.at(-1) } }
for (const [mode, n, shown = 0] of cases) {
    const ms = [], beats = []
    let said = ''
    const tasks = Array.from({ length: shown }, (_, i) => ({ id: i + 1, text: `a note about something, number ${i}`, done: i % 3 === 0 }))
    for (let i = 0; i < runs; i++) {
        said = await report({ mode, n, shown, tasks })
        ms.push(Number(/ms=(\d+)/.exec(said)?.[1] ?? NaN))
        beats.push(Number(/beats=(\d+)/.exec(said)?.[1] ?? NaN))
    }
    say({ part: 'sqlite', mode, rows: n, shownOnScreen: shown, msHandled: middle(ms), timerBeatsMeanwhile: middle(beats), said })
}
writeFileSync(join(out, 'android.json'), JSON.stringify(results, null, 1))
