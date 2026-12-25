// What Vein's Android host has on disk when the app is killed. On a booted emulator with `adb root` (a google_apis
// image): `sh scripts/test/saving/run.sh android`. Only this app is installed, and it is removed after.
import { execFileSync } from 'node:child_process'
import { writeFileSync, mkdtempSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

const apk = process.argv[2], PKG = 'com.example.saving', DIR = `/data/data/${PKG}/files`
const adb = (...a) => execFileSync('adb', a, { encoding: 'utf8', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'pipe'] })
const sh = (c) => adb('shell', c)
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))
const work = mkdtempSync(join(tmpdir(), 'saving-'))
const failed = []
const check = (what, ok, but) => { if (!ok) failed.push(what); console.log(ok ? `✓ ${what}${but === undefined ? '' : ` (${but})`}` : `✗ ${what}: ${but}`) }

adb('root')
await sleep(3000)
adb('install', '-r', apk)
const uid = sh(`stat -c %u /data/data/${PKG}`).trim()
const kill = () => sh(`am force-stop ${PKG}`)

/** Puts `o` in the file the app is kept in, as if it had saved it, and starts the app. */
async function start(o, wait = 3000) {
    kill()
    writeFileSync(join(work, 'state'), JSON.stringify({ n: 0, until: 0, left: 0, filler: '', ...o }))
    adb('push', join(work, 'state'), '/data/local/tmp/saving-state')
    sh(`mkdir -p ${DIR} && rm -f ${DIR}/state* && cp /data/local/tmp/saving-state ${DIR}/state && chown -R ${uid}:${uid} ${DIR} && restorecon -R ${DIR}`)
    adb('logcat', '-c')
    sh(`monkey -p ${PKG} -c android.intent.category.LAUNCHER 1`)
    // Until it is in front and has drawn.
    for (let i = 0; i < 120; i++) { await sleep(500); if (adb('logcat', '-d', '-s', 'BloodStart').includes('frame')) break }
    await sleep(wait)
}
const kept = () => { const text = sh(`cat ${DIR}/state`); try { return JSON.parse(text) } catch { return { broken: text.length } } }

try {
    // An app that changes every 30 ms and is killed in front: a stopwatch, a timer, a game.
    await start({ until: 1_000_000 }, 5000)
    kill()
    const busy = kept()
    check('a busy app killed in front has what it counted a moment ago', busy.n > 60, `${busy.n} counted in the file after about 5 s`)

    // One write a second while it is busy, whatever it changes.
    await start({ until: 1_000_000 })
    const began = Date.now()
    const seen = sh(`i=0; while [ $i -lt 120 ]; do stat -c '%y' ${DIR}/state; sleep 0.05; i=$((i+1)); done`).split('\n').filter(Boolean)
    const seconds = (Date.now() - began) / 1000, writes = seen.filter((t, i) => i && t !== seen[i - 1]).length
    check('and writes once a second', writes >= seconds - 2 && writes <= seconds + 1, `${writes} writes in ${seconds.toFixed(1)} s`)

    // One tap, and killed in front right after.
    await start({})
    sh('input keyevent 66; sleep 0.4')
    kill()
    check('a tap is on disk at once', kept().n === 1, `n=${kept().n}`)

    // Two taps and home, faster than the second write would come. The app writes as it is left, and what it changes on
    // hearing that too.
    await start({})
    sh('input keyevent 66 66 3; sleep 0.5')
    kill()
    const home = kept()
    check('leaving the app writes what waits', home.n === 2, `n=${home.n}`)
    check('and what the app changes as it is left', home.left === 1, `left=${home.left}`)

    // A state that takes a while to write, killed at any moment: the file is always a whole one.
    const filler = 'x'.repeat(5_000_000)
    await start({ until: 1_000_000, filler })
    let last = 0, whole = true, grew = true
    for (let i = 0; i < 4; i++) {
        await sleep(2000 + Math.random() * 1500)
        kill()
        const s = kept()
        whole &&= !s.broken && s.filler?.length === filler.length
        grew &&= s.n > last
        last = s.n ?? last
        sh(`monkey -p ${PKG} -c android.intent.category.LAUNCHER 1`)
        await sleep(1500)
    }
    check('5 MB of state is whole after every kill', whole, `n=${last}`)
    check('and newer each time', grew, `n=${last}`)
} finally {
    kill()
    adb('uninstall', PKG)
}
if (failed.length) { console.log(`${failed.length} failed`); process.exit(1) }
console.log('all passed')
