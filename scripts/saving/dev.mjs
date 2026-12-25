// `vein dev web` putting new code into an open page: what the app holds is still there, also when its fields change shape
// and it starts again from what it saved. From BloodApp, with the app of this folder copied to ./savingapp (run.sh does).
import { execSync, spawn } from 'node:child_process'
import { readFileSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join } from 'node:path'

const require = createRequire(join(process.cwd(), 'x.js'))
let playwright
try { playwright = require(process.env.PLAYWRIGHT ?? 'playwright') } catch { playwright = require(join(execSync('npm root -g', { encoding: 'utf8' }).trim(), 'playwright')) }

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
const browser = await playwright.chromium.launch()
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

    change('"Count", "${s.kept.n}"', '"Counted", "${s.kept.n}"')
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
} catch (error) {
    check('ran to the end', false, `${error.message.split('\n')[0]}\n${said.slice(-2000)}`)
} finally {
    await browser.close()
    try { process.kill(-dev.pid, 'SIGKILL') } catch { /* It ended by itself. */ }
}
if (failed.length) { console.log(`${failed.length} failed`); process.exit(1) }
console.log('all passed')
