// No host, tool or test phone knows a package of pkg/plugins by name: what one needs, it says in its plugin.json, so
// that anybody's plugin can do what ours do (docs/design/packages.md, rule 4). This reads their code without comments and
// fails on a package's name in a string, in the address of one of its calls or files, or on one of its native types.
//   node scripts/check/package-names.mjs              check
//   node scripts/check/package-names.mjs FOLDER       the same for another checkout of BloodApp
import { readFileSync, readdirSync, statSync } from 'node:fs'
import { join, relative } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = process.argv[2] ?? fileURLToPath(new URL('../..', import.meta.url))
// The hosts and what runs in them, the test phone, the tool.
const WATCHED = ['pkg/native', 'pkg/ui', 'pkg/widget', 'pkg/app_loop', 'pkg/drive', 'pkg/testing', 'cli']
const CODE = /\.(blood|swift|kt|js|mjs|m|h|cpp|inc|txt)$/
// Two packages are named after a platform and a device, which the tool says everywhere. Their addresses and types count.
const PLACES = ['web', 'phone']

const names = readdirSync(join(root, 'pkg/plugins')).filter((n) => statSync(join(root, 'pkg/plugins', n)).isDirectory())

const walk = (folder) => readdirSync(folder, { withFileTypes: true }).flatMap((f) =>
    f.name.startsWith('.') || f.name === 'build' ? [] : f.isDirectory() ? walk(join(folder, f.name)) : [join(folder, f.name)])

/** The code without its comments, and apart from it what its strings say. A quote inside a regular expression or a
 * character such as '"' opens no string: one ends on its own line. */
function read(source) {
    const strings = []
    let code = ''
    const token = /\/\/[^\n]*|\/\*[\s\S]*?\*\/|"""[\s\S]*?"""|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|`(?:\\.|[^`\\])*`/g
    let at = 0
    for (const m of source.matchAll(token)) {
        const [whole] = m
        code += source.slice(at, m.index)
        at = m.index + whole.length
        const line = source.slice(0, m.index).split('\n').length
        if (whole.startsWith('/')) code += whole.replace(/[^\n]/g, ' ')
        else {
            strings.push({ text: whole.replace(/^("""|.)|("""|.)$/g, ''), line })
            code += whole.replace(/[^\n]/g, ' ')
        }
    }
    return { code: code + source.slice(at), strings }
}

// The types a package's Swift and Kotlin declare, which no host may reach for.
const types = new Map()
for (const name of names) {
    for (const file of walk(join(root, 'pkg/plugins', name))) {
        if (!/\.(swift|kt)$/.test(file)) continue
        const { code } = read(readFileSync(file, 'utf8'))
        for (const [, type] of code.matchAll(/^(?:(?:public|final|internal|data|sealed|abstract|open|@\w+(?:\([^)]*\))?)\s+)*(?:class|object|enum|struct|protocol|interface)\s+([A-Z]\w+)/gm)) types.set(type, name)
    }
}

// A word that is also something else where it stands: `file word # why`.
const allowed = new Set(readFileSync(join(root, 'scripts/check/package-names-exceptions.txt'), 'utf8').split('\n')
    .map((l) => l.replace(/#.*/, '').trim()).filter(Boolean))
const used = new Set()
const wrong = []

for (const file of WATCHED.flatMap((f) => walk(join(root, f)))) {
    const at = relative(root, file)
    if (!CODE.test(at) || /_tests\.blood$/.test(at)) continue
    const { code, strings } = read(readFileSync(file, 'utf8'))
    const say = (word, line) => {
        if (allowed.has(`${at} ${word}`)) used.add(`${at} ${word}`)
        else wrong.push(`${at}:${line}: names the package ${word}`)
    }
    for (const { text, line } of strings) {
        for (const name of names) {
            if (text === name && !PLACES.includes(name) || new RegExp(`^${name}\\.[a-z_]+$`).test(text) && !/\.(js|json|swift|kt|blood|txt|css|html|png|svg|zip|xml|h|m)$/.test(text) || text.includes(`plugins/${name}/`)) say(name, line)
        }
    }
    code.split('\n').forEach((line, i) => {
        for (const [word] of line.matchAll(/\b[A-Z]\w+\b/g)) if (types.has(word)) say(word, i + 1)
    })
}

for (const one of allowed) if (!used.has(one)) wrong.push(`scripts/check/package-names-exceptions.txt: "${one}" is not needed any more`)

if (wrong.length) {
    console.error(wrong.join('\n'))
    console.error('\nWhat a package needs from a host or the tool, it says in its plugin.json (docs/plugins.md). A word that only looks like one goes in scripts/check/package-names-exceptions.txt, with why.')
    process.exit(1)
}
console.log(`ok: no host, tool or test phone names one of the ${names.length} packages`)
