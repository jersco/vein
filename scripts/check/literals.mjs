// The literals `vein dev` tells ahead (docs/design/literal-reload.md), checked against every app of this checkout: the
// copy it would compile must compile, and pass the app's own tests as the original does.
//
//   node scripts/check/literals.mjs [folder…]          on the check machine: ../vps-test.sh node scripts/check/literals.mjs
import { execFileSync } from 'node:child_process'
import { existsSync, readdirSync, readFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = join(dirname(fileURLToPath(import.meta.url)), '../..')
const tools = join(root, '.toolchain')
const blood = join(tools, readdirSync(tools).filter((n) => n.startsWith('blood-')).sort().pop(), 'blood')
const asked = process.argv.slice(2)
// Every app of the workspace: a member with an `app.json` of its own, which is what makes it an app `vein test` and
// `live-copy` know (`docs/samples` has an `app.blood` but no `app.json`, so it is a package, not an app named "samples").
const members = readFileSync(join(root, 'workspace.blood'), 'utf8').match(/members: \[([^\]]*)\]/)[1]
const apps = [...members.matchAll(/"([^"]+)"/g)].map((m) => m[1]).filter((m) => existsSync(join(root, m, 'app.json')) && existsSync(join(root, m, 'app.blood')))
const folders = asked.length ? asked : apps
const quiet = (command, args, cwd) => execFileSync(command, args, { cwd, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 1 << 28 })

let failed = 0
for (const folder of folders) {
    const app = readFileSync(join(root, folder, 'package.blood'), 'utf8').match(/name: "([^"]+)"/)[1]
    const tests = readdirSync(join(root, folder)).filter((f) => f.endsWith('_tests.blood') && !f.endsWith('_slow_tests.blood')).map((f) => `${folder}/${f}`)
    // Writes the words the tests read, which the copy takes. It then fails, as no test has that name.
    try { quiet(join(root, 'vein'), ['test', app, '-k', 'no test is called this'], root) } catch {}
    const copy = quiet(join(root, 'vein'), ['live-copy', app], root).trim().split('\n').pop()
    const count = readdirSync(join(copy, folder)).filter((f) => f.endsWith('.blood')).reduce((n, f) => n + (readFileSync(join(copy, folder, f), 'utf8').match(/\.(said|num)\(\d+, /g)?.length ?? 0), 0)
    try {
        // A few files at a time: the Gallery's all at once takes more memory than a small machine has.
        for (let i = 0; i < tests.length; i += 8) quiet(blood, ['test', ...tests.slice(i, i + 8)], copy)
        console.log(`${folder}: ${count} literals told ahead, its ${tests.length} test files pass on the copy`)
    } catch (e) {
        failed++
        console.log(`${folder}: FAILS on the copy\n${`${e.stdout ?? ''}${e.stderr ?? ''}`.split('\n').slice(-60).join('\n')}`)
    }
}
process.exit(failed ? 1 : 0)
