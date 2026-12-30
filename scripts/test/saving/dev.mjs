// `vein dev web` putting new code into an open page: what the app holds is still there, also when its fields change shape
// and it starts again from what it saved. From BloodApp, with the app of this folder copied to ./savingapp (run.sh does).
import { spawn } from 'node:child_process'
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { basename } from 'node:path'
import { browser as start } from '../../../pkg/testing/browser.mjs'

const source = 'savingapp/app.blood'
const failed = []
const check = (what, ok, but) => { if (!ok) failed.push(what); console.log(ok ? `✓ dev: ${what}` : `✗ dev: ${what}: ${but}`) }
const change = (from, to) => {
    const text = readFileSync(source, 'utf8')
    if (!text.includes(from)) throw new Error(`the line to change is gone: ${from}`)
    writeFileSync(source, text.replace(from, to))
}

// A group of its own, so that all of it can be ended.
const dev = spawn('./vein', ['dev', 'savingapp', 'web', '--quiet'], { detached: true, stdio: ['pipe', 'pipe', 'pipe'] })
let said = ''
for (const stream of [dev.stdout, dev.stderr]) stream.on('data', (d) => { said += d })
const browser = await start()
try {
    const address = await new Promise((ok, fail) => {
        const began = Date.now()
        const look = () => {
            const at = /http:\/\/localhost:\d+\//.exec(said)
            if (at) return ok(at[0])
            if (dev.exitCode !== null || Date.now() - began > 300_000) return fail(new Error(`vein dev gave no address: ${said.slice(-2000)}`))
            setTimeout(look, 200)
        }
        look()
    })
    const page = await browser.newPage()
    await page.goto(address)
    await page.waitForFunction(() => window.blood && performance.getEntriesByName('blood:frame').length, null, { timeout: 120_000 })
    const count = () => page.evaluate(() => window.blood?.handle ? JSON.parse(new TextDecoder().decode(window.blood.saved())).n : -1)
    const shows = (label) => page.waitForFunction((label) => window.blood?.nodes?.some((n) => n.label === label), label, { timeout: 180_000 })
    await page.waitForTimeout(500)
    await page.keyboard.press('Enter')
    await page.keyboard.press('Enter')

    change('title: "Count",', 'title: "Counted",')
    await shows('Counted')
    check('new code of the same shape keeps what the app holds', await count() === 2, `n=${await count()}`)

    // The fields change: the app starts again from what was written, and the change made last is in it.
    await page.keyboard.press('Enter')
    await page.evaluate(() => { window.before = true })
    change('dirty: bool = false\n', 'dirty: bool = false\n    spare: u64 = 0\n')
    await page.waitForFunction(() => !window.before && window.blood?.handle && performance.getEntriesByName('blood:frame').length, null, { timeout: 180_000 })
    check('and code whose fields changed shape starts from all of it', await count() === 3, `n=${await count()}`)
    await page.keyboard.press('Enter')
    await page.waitForTimeout(1500)
    await page.reload()
    await page.waitForFunction(() => window.blood?.handle && performance.getEntriesByName('blood:frame').length, null, { timeout: 120_000 })
    check('and goes on being saved', await count() === 4, `n=${await count()}`)

    // What the page tells the terminal once new code is on screen.
    let kept = 0
    page.on('request', (r) => { if (new URL(r.url()).pathname === '/blood/said' && r.postData()?.startsWith('state kept')) kept++ })
    const until = async (ok, what) => {
        const began = Date.now()
        while (!ok()) {
            if (Date.now() - began > 180_000) throw new Error(`${what} did not come`)
            await new Promise((r) => setTimeout(r, 200))
        }
    }
    // A covered tab that calls itself visible is given no frames: the next swap must not wait for one.
    await page.evaluate(() => { window.requestAnimationFrame = () => 0 })
    change('title: "Counted",', 'title: "Covered",')
    await until(() => kept === 1, 'the first swap with no frames')
    change('title: "Covered",', 'title: "Covered twice",')
    await until(() => kept === 2, 'the second swap with no frames')
    await shows('Covered twice')
    check('a page that is given no frames takes one swap after another', true)
    check('and with one page open no line names it', !/\d+×\d+/.test(said), said.slice(-600))

    // A second page that is slow to take new code: the terminal says which one lags, and when it has caught up.
    const slow = await browser.newPage({ viewport: { width: 390, height: 700 } })
    await slow.route('**/blood/link*', async (route) => { await new Promise((r) => setTimeout(r, 9000)); await route.continue() })
    await slow.goto(address)
    await slow.waitForFunction(() => window.blood?.handle && performance.getEntriesByName('blood:frame').length, null, { timeout: 120_000 })
    await page.waitForTimeout(1000)
    change('title: "Covered twice",', 'title: "Both",')
    await until(() => /390×700 has not taken the newest code\./.test(said), 'the line about the slow page')
    await until(() => /390×700 has it now\./.test(said), 'the line that it caught up')
    check('a page that lags is named, and so is its catching up', true)
    await slow.close()

    // Blood's cache is every checkout's, and their builds prune it: the list for the linker then names what is not there.
    // An object is taken only from a cache that nobody shares, as on the machines that check every change.
    if (process.env.CI || process.env.BLOOD_CACHE_DIR) {
        const object = () => readFileSync('.vein/dev/web-savingapp/objects', 'utf8').split(/\s+/).find(Boolean)
        const runs = () => page.waitForFunction(() => window.blood?.handle && performance.getEntriesByName('blood:frame').length, null, { timeout: 60_000 })
        let gone = object()
        rmSync(gone, { force: true })
        await page.reload()
        await runs()
        check('an object that is gone is made again, and the page loads', existsSync(gone))
        rmSync(object(), { force: true })
        change('title: "Both",', 'title: "Relinked",')
        await shows('Relinked')
        check('and a save after one has gone is on the page', true)

        // Anything else that keeps the code from linking is said where a mistake in it would be.
        gone = object()
        rmSync(gone, { force: true })
        writeFileSync(gone, 'not an object')
        const before = said.length
        await page.reload()
        await page.waitForFunction((name) => document.body.innerText.includes(name), basename(gone), { timeout: 60_000 })
        const since = said.slice(before)
        check('code that does not link is said on the page and in the terminal', since.includes(basename(gone)) && !/on screen|built|Running/.test(since), since.slice(-600))
        rmSync(gone, { force: true })
        change('title: "Relinked",', 'title: "Mended",')
        await shows('Mended')
        check('and the next save that links brings the page back', true)
    } else console.log('- dev: a gone object is not tried: Blood\'s cache is shared here (BLOOD_CACHE_DIR gives a run its own)')

    // A saved shader is translated and built in its place, and the line of the save says so.
    const probe = 'savingapp/shader/probe.blood'
    const shader = (colour) => `namespace savingapp.shader.probe

@derive(Copy)
pub struct Varying { @bgpu.builtin(position) pub position: simd<f32, 4> }

/// @vertex
pub fn vs(@bgpu.builtin(vertex_index) i: u32, @bgpu.group(0) @bgpu.binding(0) door: bgpu.Door) -> Varying {
    Varying { position: bgpu.door_place(door, bgpu.v2(i.to_f32(), 0.0)) }
}

/// @fragment
pub fn fs(_v: Varying) -> simd<f32, 4> { ${colour} }
`
    mkdirSync('savingapp/shader')
    writeFileSync(probe, shader('bgpu.v4s(1.0)'))
    await until(() => /probe\.blood \(translated in \d+ ms\)/.test(said), 'the line of a saved shader')
    check('a saved shader is translated and named in the line of its save', !/shaders\.gen\.blood/.test(said), said.slice(-600))
    writeFileSync(probe, shader('nothing'))
    await until(() => /probe\.blood:12:\d+: error: .*nothing/.test(said), 'the mistake in a shader, with its file and line')
    check('and a mistake in one names its file and line', true)
} catch (error) {
    check('ran to the end', false, `${error.message.split('\n')[0]}\n${said.slice(-2000)}`)
} finally {
    await browser.close()
    try { process.kill(-dev.pid, 'SIGKILL') } catch { /* It ended by itself. */ }
}
if (failed.length) { console.log(`${failed.length} failed`); process.exit(1) }
console.log('all passed')
