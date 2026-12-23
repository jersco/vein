// The browser without a window that draws pictures and replays tests: Playwright's Chromium, wherever it is.
import { execSync } from 'node:child_process'
import { existsSync, readdirSync } from 'node:fs'
import { createRequire } from 'node:module'
import { homedir } from 'node:os'
import { join } from 'node:path'

/** Says why nothing can be done on this computer, and ends with 3, which `vein` knows. */
export const cannot = (why) => { console.log(why); process.exit(3) }

function playwright() {
    const require = createRequire(join(process.cwd(), 'x.js'))
    let global = ''
    try { global = execSync('npm root -g', { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim() } catch {}
    for (const from of ['playwright', 'playwright-core', ...(global ? ['playwright', 'playwright-core', '@playwright/cli/node_modules/playwright', '@playwright/test/node_modules/playwright'].map((m) => join(global, m)) : [])]) {
        try { return require(from) } catch {}
    }
    cannot('This needs a browser without a window, which is not on this computer. Get it with: npm i -g playwright && npx playwright install chromium')
}

export async function browser() {
    const { chromium } = playwright()
    // One computer draws the same pixels each time either way. A Mac's graphics chip is thirty times faster than
    // drawing on the processor, which is what a machine without one does.
    const chip = process.platform === 'darwin' ? ['--use-angle=metal'] : ['--use-angle=swiftshader', '--enable-unsafe-swiftshader']
    const args = [...chip, '--force-color-profile=srgb', '--font-render-hinting=none']
    try { return await chromium.launch({ args }) } catch (first) {
        // A browser from another version of Playwright does as well.
        const caches = [process.env.PLAYWRIGHT_BROWSERS_PATH, join(homedir(), 'Library/Caches/ms-playwright'), join(homedir(), '.cache/ms-playwright'), join(homedir(), 'AppData/Local/ms-playwright')]
        for (const cache of caches.filter((c) => c && existsSync(c))) {
            for (const one of readdirSync(cache).filter((d) => d.startsWith('chromium_headless_shell-')).sort().reverse()) {
                for (const system of readdirSync(join(cache, one))) {
                    for (const exe of ['chrome-headless-shell', 'headless_shell', 'chrome-headless-shell.exe']) {
                        const executablePath = join(cache, one, system, exe)
                        if (existsSync(executablePath)) try { return await chromium.launch({ args, executablePath }) } catch {}
                    }
                }
            }
        }
        cannot(`The browser did not start. Get it with: npx playwright install chromium\n${first.message.split('\n')[0]}`)
    }
}
