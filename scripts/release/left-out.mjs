// What of a release of Blood did not arrive and that no conflict says. Run it once a merge is resolved, with a clone
// of Blood that has both releases, and read each line: some of it we leave out on purpose.
//
//   node scripts/release/left-out.mjs CLONE v0.0.23 v0.0.24
//
// 1. Their definitions that changed and that a file of ours in ext/ has too: code of theirs that stands on our side.
// 2. Lines they added to a file we carry that are not in it.
import { execFileSync } from 'node:child_process'
import { existsSync, readdirSync, readFileSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../..')
const [clone, was, now] = process.argv.slice(2)
if (!now) { console.error('As in: node scripts/release/left-out.mjs CLONE v0.0.23 v0.0.24'); process.exit(2) }
const git = (...a) => execFileSync('git', ['-C', clone, ...a], { encoding: 'utf8', maxBuffer: 1 << 28 })
const lines = (tag, file) => git('show', `${tag}:${file}`).split('\n')
const tight = l => l.replace(/\s+/g, '')
const code = text => text.map(l => l.replace(/\/\/.*/, ''))

// The definitions of a file by name, each as its text without comments, spaces and commas.
function defined(text) {
    const out = new Map(), src = code(text)
    for (let i = 0; i < src.length; i++) {
        const m = src[i].match(/^(?:pub )?(?:priv )?(fn|struct|enum|const) ([A-Za-z_][\w.]*)/)
        if (!m) continue
        let j = i, depth = 0, braced = false
        for (; j < src.length; j++) {
            const l = src[j].replace(/"(\\.|[^"\\])*"/g, '""')
            depth += (l.match(/[{([]/g) ?? []).length - (l.match(/[})\]]/g) ?? []).length
            braced ||= l.includes('{')
            if (depth <= 0 && (braced || m[1] === 'const' || /[)\]]\s*$/.test(l))) break
        }
        out.set(m[2], src.slice(i, j + 1).join('').replace(/[\s,]+/g, ''))
        i = j
    }
    return out
}

const theirs = tag => new Map(git('ls-tree', '-r', '--name-only', tag, 'pkg/ui').split('\n')
    .filter(f => f.endsWith('.blood') && !f.includes('_test'))
    .flatMap(f => [...defined(lines(tag, f))].map(([name, text]) => [name, { file: f, text }])))
const before = theirs(was), after = theirs(now)

console.log('Their changed definitions that a file of ours has too:')
for (const f of readdirSync(join(root, 'pkg/ui/ext'), { recursive: true }).sort()) {
    if (!f.endsWith('.blood') || f.includes('_test')) continue
    for (const [name, text] of defined(readFileSync(join(root, 'pkg/ui/ext', f), 'utf8').split('\n'))) {
        const a = before.get(name), b = after.get(name)
        if (a && b && a.text !== b.text && text !== b.text) console.log(`  pkg/ui/ext/${f}: ${name} (theirs in ${b.file})`)
    }
}

console.log('Lines they added that are not in our file:')
const carried = ['pkg/ui', 'pkg/abi', 'pkg/motion', 'pkg/color', 'pkg/gpu']
for (const file of git('diff', '--name-only', '--diff-filter=M', was, now, '--', ...carried).split('\n').filter(Boolean)) {
    if (!existsSync(join(root, file)) || file.includes('_test') || file.endsWith('.md')) continue
    const have = new Set(readFileSync(join(root, file), 'utf8').split('\n').map(tight))
    const added = git('diff', '-U0', was, now, '--', file).split('\n')
        .filter(l => l.startsWith('+') && !l.startsWith('+++')).map(l => l.slice(1))
        .filter(l => tight(l).length > 12 && !/^\s*(\/\/|\*|\/\*)/.test(l))
    const gone = added.filter(l => !have.has(tight(l)))
    if (gone.length) console.log(`  ${file}: ${gone.length} of ${added.length}, the first: ${gone[0].trim().slice(0, 70)}`)
}
