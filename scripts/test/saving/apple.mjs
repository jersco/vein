// What Vein's Apple host has on disk, and what the app hears, when it is left, quit and killed.
//   sh scripts/test/saving/run.sh ios    a booted simulator: another app comes in front, and it is killed while away
//   sh scripts/test/saving/run.sh mac    a Mac with a screen: another window comes in front, and it is quit
// On a Mac it takes the front of the screen for about a minute and presses Return and Shift in the app, so nothing
// should be typed meanwhile. No other app is closed. Only this app is written to, and on a simulator it is removed after.
import { execFileSync } from 'node:child_process'
import { existsSync, mkdirSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { join, resolve } from 'node:path'

const [, , where, path] = process.argv, app = resolve(path), ID = 'com.example.saving'
const run = (cmd, ...a) => execFileSync(cmd, a, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] })
const simctl = (...a) => run('xcrun', 'simctl', ...a)
const quietly = (f) => { try { return f() } catch { return undefined } }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))
const failed = []
const check = (what, ok, but) => { if (!ok) failed.push(what); console.log(ok ? `✓ ${what}${but === undefined ? '' : ` (${but})`}` : `✗ ${what}: ${but}`) }

let file
const kept = () => { try { return JSON.parse(readFileSync(file, 'utf8')) } catch { return {} } }
const changed = () => { try { return statSync(file).mtimeMs } catch { return 0 } }
/** Waits until what is kept passes `ok`, for at most so many seconds. */
async function until(ok, seconds = 40) {
    for (const end = Date.now() + seconds * 1000; Date.now() < end; await sleep(100)) if (ok(kept())) return true
    return false
}
/** How often the file is written in about so many seconds, and how long that was. */
async function writes(seconds) {
    const began = Date.now()
    let n = 0, last = changed()
    while (Date.now() - began < seconds * 1000) { await sleep(20); const now = changed(); if (now !== last) n++, last = now }
    return [n, (Date.now() - began) / 1000]
}
const seed = (o) => { rmSync(file, { force: true }); writeFileSync(file, JSON.stringify({ n: 0, until: 1_000_000, left: 0, filler: '', ...o })) }

/** Leaves the app, while it counts, and says what is on disk once it has had time to hear of it. */
async function leave(how, away) {
    // Just after a write, so that what is written next is not the once-a-second one.
    const was = changed()
    await until(() => changed() !== was, 5)
    const before = kept()
    await away()
    await sleep(600)
    const at = kept()
    check(`${how}: what waits is written at once`, at.n > before.n, `${before.n} counted before, ${at.n} after`)
    check(`${how}: and what the app changes as it is left`, at.left === before.left + 1, `left ${before.left} → ${at.left}`)
}

async function ios() {
    const other = () => simctl('launch', 'booted', 'com.apple.Preferences')
    const open = () => simctl('launch', 'booted', ID)
    const kill = () => quietly(() => simctl('terminate', 'booted', ID))
    const alive = () => simctl('spawn', 'booted', 'launchctl', 'list').includes(`UIKitApplication:${ID}`)
    simctl('install', 'booted', app)
    try {
        const dir = join(simctl('get_app_container', 'booted', ID, 'data').trim(), 'Library/Application Support')
        mkdirSync(dir, { recursive: true })
        file = join(dir, 'state.txt')

        seed({})
        open()
        check('the app starts and counts', await until((s) => s.n > 20, 90), `n=${kept().n}`)
        const [n, seconds] = await writes(8)
        check('and writes once a second', n >= seconds - 2 && n <= seconds + 1, `${n} writes in ${seconds.toFixed(1)} s`)

        await leave('left for another app', other)
        const away = kept()
        await sleep(3000)
        check('away, it draws and counts no more', kept().n === away.n && alive(), `n ${away.n} → ${kept().n}, running: ${alive()}`)
        kill()
        check('killed while away, it has it', kept().left === 1 && kept().n === away.n, `left=${kept().left} n=${kept().n}`)
        open()
        check('and starts from it', await until((s) => s.n > away.n + 10 && s.left === 1), JSON.stringify(kept()))

        await leave('left again', other)
        const before = kept()
        open()
        check('back, it goes on', await until((s) => s.n > before.n + 20), `n ${before.n} → ${kept().n}`)
        check('and was told once', kept().left === before.left, `left=${kept().left}`)

        // Killed as soon as the other app is up.
        const had = kept()
        other()
        await sleep(200)
        kill()
        check('left and killed at once, it has what it changed on hearing it', kept().left === had.left + 1, `left ${had.left} → ${kept().left}`)
    } finally {
        kill()
        quietly(() => simctl('uninstall', 'booted', ID))
    }
}

async function mac() {
    const dir = join(homedir(), 'Library/Application Support', ID)
    mkdirSync(dir, { recursive: true })
    file = join(dir, 'state.txt')
    const running = () => quietly(() => run('pgrep', '-f', `${app}/Contents/MacOS/`)) !== undefined
    const kill = () => quietly(() => run('pkill', '-9', '-f', `${app}/Contents/MacOS/`))
    const front = () => run('open', app)
    const inFront = () => quietly(() => run('sh', '-c', 'lsappinfo info -only name "$(lsappinfo front)"')) ?? ''
    // The Finder is always there, and nothing of it has to be closed afterwards.
    const other = async () => {
        run('open', '-a', 'Finder')
        for (let i = 0; i < 200 && !inFront().includes('Finder'); i++) await sleep(25)
    }
    // A key as a finger does it: down and up apart. Never into anybody else's window but for letting go.
    const RETURN = 36, SHIFT = 56, held = new Set()
    const post = (down, code) => {
        run('osascript', '-l', 'JavaScript', '-e', `ObjC.import('CoreGraphics'); $.CGEventPost(0, $.CGEventCreateKeyboardEvent(null, ${code}, ${down})); delay(0.2)`)
        if (down) held.add(code)
        else held.delete(code)
    }
    const press = async (down, code = RETURN) => {
        if (down && !inFront().includes('Saving')) throw new Error(`no key is pressed, the app is not in front: ${inFront()}`)
        post(down, code)
        await sleep(300)
    }
    kill()
    try {
        seed({})
        front()
        check('the app starts and counts', await until((s) => s.n > 20, 90), `n=${kept().n}`)
        const [n, seconds] = await writes(8)
        check('and writes once a second', n >= seconds - 2 && n <= seconds + 1, `${n} writes in ${seconds.toFixed(1)} s`)

        await leave('another window in front', other)
        const behind = kept()
        check('behind it, a Mac window goes on', await until((s) => s.n > behind.n + 20), `n ${behind.n} → ${kept().n}`)
        front()
        await sleep(1500)

        const was = changed()
        await until(() => changed() !== was, 5)
        const before = kept()
        run('osascript', '-e', `tell application id "${ID}" to quit`)
        for (let i = 0; i < 100 && running(); i++) await sleep(100)
        check('quit', !running())
        check('quit, it keeps what it counted since the last write', kept().n > before.n, `n ${before.n} → ${kept().n}`)
        const after = kept()
        front()
        check('and starts from it', await until((s) => s.n > after.n + 10), JSON.stringify(kept()))

        // A key held as another app comes in front is not still down on the way back, though that app hears it come up.
        // UIKit cancels the press and the view hears that the app is left, and either lets the key go.
        kill()
        await sleep(500)
        seed({ until: 0 })
        front()
        await sleep(3000)
        await press(true)
        await press(false)
        if (!await until((s) => s.n === 1, 5)) return console.log('skip  a key held: this Mac lets no script press keys')
        await press(true)
        check('Return goes down, and is heard', await until((s) => s.n === 2, 5), `n=${kept().n}`)
        await other()
        await press(false)
        front()
        await sleep(1500)
        await press(true)
        await press(false)
        // A key still down would take this press for the same one going on, which does nothing.
        check('a key held as the app was left is not still down', await until((s) => s.n === 3, 5), `n=${kept().n}`)

        // Shift held is what a click goes by (Shift+click in a table), so it stays held until it comes up.
        kill()
        await sleep(500)
        seed({})
        front()
        await until((s) => s.n > 20, 30)
        await press(true, SHIFT)
        await sleep(2500)
        const counted = kept().shift ?? 0
        check('Shift is held for as long as it is down', counted > 30, `${counted} counts with it held`)
        await press(false, SHIFT)
        await sleep(1500)
        const up = kept().shift
        await sleep(1500)
        check('and no longer once it comes up', kept().shift === up, `${up} → ${kept().shift}`)
    } finally {
        for (const code of held) post(false, code)
        kill()
        rmSync(dir, { recursive: true, force: true })
    }
}

if (!existsSync(app)) throw new Error(`no app at ${app}`)
await (where === 'mac' ? mac() : ios())
if (failed.length) { console.log(`${failed.length} failed`); process.exit(1) }
console.log('all passed')
