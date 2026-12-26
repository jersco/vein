// The browser without a window that draws pictures and replays tests: Playwright's, wherever it is. VEIN_BROWSER says
// which: `chromium`, `webkit` (the engine of Safari) or `firefox`.
import { execSync } from 'node:child_process'
import { existsSync, readdirSync } from 'node:fs'
import { createRequire } from 'node:module'
import { homedir } from 'node:os'
import { join } from 'node:path'

/** Says why nothing can be done on this computer, and ends with 3, which `vein` knows. */
export const cannot = (why) => { console.log(why); process.exit(3) }

export function playwright() {
    const require = createRequire(join(process.cwd(), 'x.js'))
    let global = ''
    try { global = execSync('npm root -g', { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim() } catch {}
    for (const from of ['playwright', 'playwright-core', ...(global ? ['playwright', 'playwright-core', '@playwright/cli/node_modules/playwright', '@playwright/test/node_modules/playwright'].map((m) => join(global, m)) : [])]) {
        try { return require(from) } catch {}
    }
    cannot('This needs a browser without a window, which is not on this computer. Get it with: npm i -g playwright && npx playwright install chromium')
}

/** The browser the tests run in. Pictures are always drawn in Chromium, so that they stay the same. */
export const kind = process.env.VEIN_BROWSER || 'chromium'

/** What to start `name` with. */
export function options(name = kind) {
    // Firefox on Linux draws only in a window: give it one there with `xvfb-run -a`.
    if (name === 'firefox') return { headless: !(process.platform === 'linux' && process.env.DISPLAY), firefoxUserPrefs: { 'webgl.force-enabled': true } }
    if (name !== 'chromium') return {}
    // One computer draws the same pixels each time either way. A Mac's graphics chip is thirty times faster than
    // drawing on the processor, which is what a machine without one does.
    const chip = process.platform === 'darwin' ? ['--use-angle=metal'] : ['--use-angle=swiftshader', '--enable-unsafe-swiftshader']
    return { args: [...chip, '--force-color-profile=srgb', '--font-render-hinting=none'] }
}

export async function browser(name = kind) {
    const engine = playwright()[name]
    if (!engine) cannot(`VEIN_BROWSER is chromium, webkit or firefox, not "${name}".`)
    const how = options(name)
    try { return await engine.launch(how) } catch (first) {
        // A Chromium from another version of Playwright does as well.
        const caches = name !== 'chromium' ? [] : [process.env.PLAYWRIGHT_BROWSERS_PATH, join(homedir(), 'Library/Caches/ms-playwright'), join(homedir(), '.cache/ms-playwright'), join(homedir(), 'AppData/Local/ms-playwright')]
        for (const cache of caches.filter((c) => c && existsSync(c))) {
            for (const one of readdirSync(cache).filter((d) => d.startsWith('chromium_headless_shell-')).sort().reverse()) {
                for (const system of readdirSync(join(cache, one))) {
                    for (const exe of ['chrome-headless-shell', 'headless_shell', 'chrome-headless-shell.exe']) {
                        const executablePath = join(cache, one, system, exe)
                        if (existsSync(executablePath)) try { return await engine.launch({ ...how, executablePath }) } catch {}
                    }
                }
            }
        }
        cannot(`The browser did not start. Get it with: npx playwright install ${name}\n${first.message.split('\n')[0]}`)
    }
}

/** Waits until everything on a page of Vein's stands still. On a slow computer a refresh can take longer than the time
 *  between two looks, so a page counts as still once it asks for no more refreshes, or three went by without moving it:
 *  something else may be turning for as long as it is there. */
export async function stands(page) {
    let before = '', drawn = 0, same = 0
    for (const end = Date.now() + 40000; Date.now() < end; await page.waitForTimeout(120)) {
        const { now, moving, at } = await page.evaluate(() => {
            const v = globalThis.blood
            return { now: v.nodes.map((n) => `${n.x.toFixed(1)} ${n.y.toFixed(1)}`).join(), moving: !!v.waiting, at: v.refreshed }
        })
        if (now !== before) same = 0; else if (!moving || (at !== drawn && ++same >= 3)) return
        before = now
        drawn = at
    }
}
