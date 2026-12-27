// Whatever vein opens over a page stays in the window: pkg/testing/inside_tests.blood opens each such part at the
// smallest sizes. A part new to it would be left out without a word, so this fails for a file of pkg/vein that opens a
// layer (`View.present`, `View.open_layer`, `vein.bare.layer`, `layer_own`) and is not named there.
//   node scripts/check/overlays.mjs           check
//   node scripts/check/overlays.mjs FOLDER    the same for another checkout of BloodApp
import { readFileSync, readdirSync, statSync } from 'node:fs'
import { join, relative } from 'node:path'
import { fileURLToPath } from 'node:url'

// What opens a layer and is no panel over the page, and why.
const APART = {
    'bare/layer.blood': 'what the parts are made of: each of them is tried by its own file, and bare_layer_tests tries it bare',
    'shell/bottom_accessory.blood': 'the bar over the foot of a page is part of the page, and laid out with it',
    'bare/tree.blood': 'a row being carried goes where the finger goes, out of the window too',
    'bare/liftable.blood': 'the copy in the hand goes where the finger goes, out of the window too',
}
const TEST = 'pkg/testing/inside_tests.blood'

const opens = source => /\.(present|open_layer)\(|\bbare\.layer(_own)?\(/.test(source.replace(/\/\/[^\n]*/g, ''))
/** The files of `files`, name to source, that open a layer and are neither named in `test` nor apart. */
function unnamed(files, test) {
    return Object.keys(files).filter(f => opens(files[f]) && !APART[f] && !test.includes(` ${f}"`)).sort()
}

// It reads made-up files with the mistake first, so that it cannot pass by reading nothing.
const made = { 'overlays/new.blood': 'v.present("x", layer) { }', 'overlays/old.blood': 'v.open_layer(key, layer)', 'overlays/said.blood': '/// `v.present(` is how\n', 'overlays/made.blood': 'vein.bare.layer_own(mut v, e)' }
const found = unnamed(made, 'const PARTS = ["old overlays/old.blood"]')
if (found.join() !== 'overlays/made.blood,overlays/new.blood') { console.error(`overlays.mjs does not check what it says: it found ${JSON.stringify(found)}`); process.exit(2) }

const root = process.argv[2] ?? join(fileURLToPath(import.meta.url), '../../..')
const vein = join(root, 'pkg/vein')
const files = {}
for (const name of readdirSync(vein, { recursive: true })) {
    const path = join(vein, name)
    if (name.endsWith('.blood') && !name.endsWith('_tests.blood') && statSync(path).isFile()) files[relative(vein, path)] = readFileSync(path, 'utf8')
}
const missing = unnamed(files, readFileSync(join(root, TEST), 'utf8'))
const gone = Object.keys(APART).filter(f => !files[f] || !opens(files[f]))
for (const f of missing) console.error(`pkg/vein/${f} opens a layer and ${TEST} does not try it: add it to PARTS with a test, or say in scripts/check/overlays.mjs why it is no panel over the page`)
for (const f of gone) console.error(`scripts/check/overlays.mjs sets pkg/vein/${f} apart, which opens no layer now: take it off the list`)
if (missing.length || gone.length) process.exit(1)
console.log(`overlays: ${Object.keys(files).filter(f => opens(files[f])).length} files open a layer, ${Object.keys(APART).length} of them no panel, the rest tried in ${TEST}`)
