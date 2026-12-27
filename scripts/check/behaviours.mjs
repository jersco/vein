// Behaviour is written once, in `vein.bare`, and every part of Vein says where it gets it: the table in
// docs/design/bare.md gives each public part that draws one mark. a: made of a behaviour. b: to be made of one. c: only a
// look, nothing to press, drag, type or announce. d: not made of one and not to be, since an app that draws its own has
// the blocks its line names. This fails for a part without a mark, for a line about a part that is gone, and for a part
// marked a or c that presses, listens or speaks by itself, in its own body or in a private function of its file.
//   node scripts/check/behaviours.mjs           check
//   node scripts/check/behaviours.mjs FOLDER    the same for another checkout of BloodApp
import { readFileSync, readdirSync, statSync } from 'node:fs'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'

const PACKAGES = ['vein', 'board', 'chart', 'chat']
const TABLE = 'docs/design/bare.md'
// What a behaviour is for. A heading or a greyed field says only what it is, and asks nothing of a hand.
// The view's own pressables are `v.button` and its kind: asked for by that name, since `vein.button` is made of press.
// A field is `v.field`: `bare.field(..)` is the behaviour, and `f.field()` says which field it is.
// `tap_cell`, the whole row that a plain button is in a section, is made of `vein.bare.press_row`.
const ITSELF = /\b(press_box)\(|\bv\.(button|action|toggle|toggle_on|item|name_field|text_field|drag|field)(?:_styled)?\(|\.(on_click|on_drag|on_input|on_drop|on_key|pan|finger|key|adjusts|takes_focus|present|open_layer|button_box|button_held|button_styled|claim|claim_keys|zoom_by_fingers|describe|describe_switch|describe_choice|describe_open)\(/g

const bare = source => source.replace(/\/\/[^\n]*/g, '')

/** Every function of a file: its name, whether it is public, whether it draws, and its text. */
function functions(source) {
    const code = bare(source)
    const at = [...code.matchAll(/^(pub |priv )?(?:unsafe )?fn ([A-Za-z_][\w.]*)/gm)]
    return at.map((m, i) => {
        const body = code.slice(m.index, at[i + 1]?.index ?? code.length)
        const open = body.indexOf('(')
        let depth = 0, end = open
        for (; end < body.length; end++) {
            if (body[end] === '(') depth++
            else if (body[end] === ')' && --depth === 0) break
        }
        return { name: m[2], pub: m[1] === 'pub ', draws: body.slice(open, end).includes('ui.View<'), body }
    })
}

/** The public parts of `files`, name to source, each with what it does by itself. `vein.bare` is the behaviour. */
function parts(files) {
    const found = new Map()
    for (const [file, source] of Object.entries(files)) {
        const space = /^namespace (\S+)/m.exec(source)?.[1]
        if (!space || space.startsWith('vein.bare')) continue
        const all = functions(source)
        for (const part of all.filter(f => f.pub && f.draws)) {
            const seen = new Set([part]), todo = [part], does = new Set()
            while (todo.length) {
                const f = todo.pop()
                for (const m of f.body.matchAll(ITSELF)) does.add(m[1] ?? m[2] ?? m[3])
                for (const other of all) {
                    if (other.pub || seen.has(other)) continue
                    if (new RegExp(`(?<![\\w.])${other.name.replace('.', '\\.')}(<[^<>()]*>)?\\(`).test(f.body)) { seen.add(other); todo.push(other) }
                }
            }
            found.set(`${space}.${part.name}`, { file, does: [...does].sort() })
        }
    }
    return found
}

/** The marks of the table: every name in backticks in the first column, with the mark in the second. */
function marks(text) {
    const from = text.indexOf('## Which component needs which behaviour')
    const to = text.indexOf('### Who builds what')
    if (from < 0 || to < from) throw new Error(`${TABLE} has no table of components`)
    const found = []
    for (const line of text.slice(from, to).split('\n')) {
        const cells = line.split('|').map(c => c.trim())
        if (!cells[1]?.startsWith('`')) continue
        for (const m of cells[1].matchAll(/`([^`]+)`/g)) found.push([m[1], cells[2]])
    }
    return found
}

function wrong(files, table) {
    const have = parts(files), said = new Map(), out = []
    for (const [name, mark] of marks(table)) {
        if (said.has(name)) out.push(`${name} has two lines`)
        if (!['a', 'b', 'c', 'd'].includes(mark)) out.push(`${name} is marked "${mark}": a, b, c or d`)
        if (!have.has(name)) out.push(`${name} has a line and is no public part that draws: take it out`)
        said.set(name, mark)
    }
    for (const [name, part] of have) {
        const mark = said.get(name)
        if (mark === undefined) out.push(`${name} (${part.file}) has no line: say which behaviour it is made of, or that it needs none`)
        else if ((mark === 'a' || mark === 'c') && part.does.length) out.push(`${name} is marked ${mark} and calls ${part.does.join(', ')} by itself (${part.file})`)
    }
    const of = mark => [...have.keys()].filter(name => said.get(name) === mark).length
    return { out, count: have.size, made: of('a'), toMake: of('a') + of('b') }
}

// It reads made-up files with every mistake first, so that it cannot pass by reading nothing.
const made = {
    'a.blood': 'namespace vein\npub fn good<Msg>(mut v: ui.View<Msg>) { vein.bare.press(mut v); bare.field(mut v); f.field() }\npub fn sly<Msg>(mut v: ui.View<Msg>) { helper(mut v) }\npriv fn helper<Msg>(mut v: ui.View<Msg>) { v.on_click(.A) }\npub fn lost<Msg>(mut v: ui.View<Msg>) {}\npub fn own<Msg>(mut v: ui.View<Msg>) { v.pan(.Any) }\n/// `v.pan(` is how\npub fn quiet<Msg>(mut v: ui.View<Msg>) {}\n',
    'b.blood': 'namespace vein.bare\npub fn press<Msg>(mut v: ui.View<Msg>) { v.pan(.Any) }\n',
}
const list = '## Which component needs which behaviour\n| `vein.good`, `vein.quiet` | a |\n| `vein.sly` | c |\n| `vein.gone` | b |\n| `vein.own` | d |\n### Who builds what\n'
const found = wrong(made, list).out.map(l => l.split(' ')[0]).sort().join()
if (found !== 'vein.gone,vein.lost,vein.sly') { console.error(`behaviours.mjs does not check what it says: it found ${found}`); process.exit(2) }

const root = process.argv[2] ?? join(fileURLToPath(import.meta.url), '../../..')
const files = {}
const read = folder => {
    for (const name of readdirSync(join(root, folder)).sort()) {
        const path = `${folder}/${name}`
        if (statSync(join(root, path)).isDirectory()) read(path)
        else if (name.endsWith('.blood') && !name.endsWith('_tests.blood')) files[path] = readFileSync(join(root, path), 'utf8')
    }
}
for (const p of PACKAGES) read(`pkg/${p}`)
const { out, count, made: done, toMake } = wrong(files, readFileSync(join(root, TABLE), 'utf8'))
if (out.length) { console.error(out.join('\n')); console.error(`FAILED: ${out.length} of the parts and lines of ${TABLE} do not fit`); process.exit(1) }
console.log(`ok: ${count} parts, each with its behaviour in ${TABLE}`)
console.log(`${done} of ${toMake} made`)
