// The docs say what the code has, and nothing that it has not:
//   1. every public function of the components and the plugins is named in the docs,
//   2. what the docs call in `vein`, in a plugin or in the `vein` tool exists,
//   3. every link inside the docs leads somewhere,
//   4. every public function has a comment, which docs/api is made from,
//   5. a block of code that says where it is compiled, with `<!-- in: PATH -->` before it, is there line for line.
// What had no docs when this began is in docs-exceptions.txt. That list only gets shorter.
//
//   node scripts/check/docs.mjs            check
//   node scripts/check/docs.mjs --update   take off the list what has docs now
import { existsSync, readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { dirname, join, relative, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'
import { offered } from './api.mjs'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../..')
const list = join(root, 'scripts/check/docs-exceptions.txt')
const read = f => readFileSync(f, 'utf8')
const under = (dir, end) => readdirSync(dir, { withFileTypes: true }).flatMap(f => {
  const at = join(dir, f.name)
  if (f.isDirectory()) return f.name.startsWith('.') || f.name === 'build' ? [] : under(at, end)
  return f.name.endsWith(end) ? [at] : []
})
const wrong = []

// What there is.
const spaces = new Map() // namespace -> every public name in it
const functions = [] // [namespace, name, file]
const bare = [] // those without a comment
const packages = [['vein', join(root, 'pkg/vein')], ['markdown', join(root, 'pkg/markdown')], ['chart', join(root, 'pkg/chart')], ['chat', join(root, 'pkg/chat')], ['board', join(root, 'pkg/board')], ...readdirSync(join(root, 'pkg/plugins')).map(m => [m, join(root, 'pkg/plugins', m)])]
for (const [space, dir] of packages) {
  const names = new Set()
  for (const file of under(dir, '.blood')) {
    if (file.endsWith('_tests.blood')) continue
    const code = read(file)
    // A namespace within one, such as `vein.bare`, is a name of it.
    for (const m of code.matchAll(new RegExp(`^namespace ${space}\\.(\\w+)`, 'gm'))) names.add(m[1])
    for (const m of code.matchAll(/^pub (?:fn|struct|enum|const|type|trait|let|interface|class) ([A-Za-z_]\w*)/gm)) names.add(m[1])
    for (const m of code.matchAll(/^pub fn ([a-z_]\w*)/gm)) functions.push([space, m[1], relative(root, file)])
    for (const o of offered(file)) if (o.kind === 'fn' && !o.name.includes('.') && !o.comment && !['heard', 'said'].includes(o.name)) bare.push(`${space}.${o.name} has no comment`)
  }
  if (names.size) spaces.set(space, names)
}
const commands = new Set([...read(join(root, 'cli/main.blood')).matchAll(/^ {8}((?:"[a-z-]+"(?: \| )?)+) => /gm)].flatMap(m => [...m[1].matchAll(/"([a-z-]+)"/g)].map(x => x[1])))
for (const m of read(join(root, 'vein')).matchAll(/^\s*(?:if \[ "\$\{1:-\}" = )?"?(get-[a-z]+)"?/gm)) commands.add(m[1])

commands.add('help')

// What is said.
const pages = [join(root, 'README.md'), join(root, 'CONTRIBUTING.md'), join(root, 'GLOSSARY.md'), ...under(join(root, 'docs'), '.md')]
// The reference names everything, and a plan in docs/design explains nothing that is there: here it is about the pages that do.
const plan = p => p.includes('/docs/design/')
const said = pages.filter(p => !p.includes('/docs/api/') && !plan(p)).map(read).join('\n')
const words = new Set(said.match(/\w+/g))

const missing = [...new Set(functions.filter(([, name]) => !words.has(name)).map(([space, name]) => `${space}.${name}`)), ...bare].sort()
const may = new Set(existsSync(list) ? read(list).split('\n').filter(l => l && !l.startsWith('#')) : [])
if (process.argv.includes('--update')) {
  const kept = existsSync(list) ? missing.filter(m => may.has(m)) : missing
  writeFileSync(list, `# Public functions that had no docs yet when scripts/check/docs.mjs began. Only gets shorter: docs.mjs --update.\n${kept.join('\n')}\n`)
  console.log(`${kept.length} without docs`)
  process.exit(0)
}
for (const m of missing) if (!may.has(m)) wrong.push(m.includes(' ') ? `${m}: write a /// line above it, for docs/api.` : `${m} (${functions.find(([s, n]) => `${s}.${n}` === m)[2]}) is in no page of docs/. Say in one line what it does and show its use.`)
for (const m of may) if (!missing.includes(m)) wrong.push(`${m} is no longer so: node scripts/check/docs.mjs --update`)

const anchors = new Map()
const anchorsOf = file => {
  if (!anchors.has(file)) {
    const seen = new Map()
    anchors.set(file, new Set(read(file).replace(/^```[\s\S]*?^```/gm, '').split('\n').filter(l => /^#+ /.test(l)).map(l => {
      // As GitHub makes them.
      const a = l.replace(/^#+ /, '').trim().toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, '').replace(/\s/g, '-')
      const n = seen.get(a) ?? 0
      seen.set(a, n + 1)
      return n ? `${a}-${n}` : a
    })))
  }
  return anchors.get(file)
}
for (const page of pages) {
  const name = relative(root, page)
  const text = read(page)
  const line = at => text.slice(0, at).split('\n').length
  for (const m of text.matchAll(/\]\(([^)\s]+)\)/g)) {
    if (/^[a-z]+:/.test(m[1])) continue
    const [path, anchor] = m[1].split('#')
    const to = path ? resolve(dirname(page), path) : page
    if (!existsSync(to)) wrong.push(`${name}:${line(m.index)} links to ${path}, which is not there.`)
    else if (anchor && to.endsWith('.md') && !anchorsOf(to).has(anchor)) wrong.push(`${name}:${line(m.index)} links to #${anchor}, and ${relative(root, to)} has no such heading.`)
  }
  // Only code: in a sentence, "home.start" can be the end of one and the start of another.
  for (const c of text.matchAll(/^```[\s\S]*?^```|`[^`\n]+`/gm)) {
    for (const m of c[0].matchAll(/(?<![\w./@$-])([a-z]\w*)\.([A-Za-z_]\w*)(\()?/g)) {
      const names = spaces.get(m[1])
      // A plugin's name can be a value's too, "store.items": only what is called, or a type, is looked up there.
      if (!names || names.has(m[2]) || (m[1] !== 'vein' && !m[3] && !/^[A-Z]/.test(m[2])) || /^(blood|swift|kt|js|json|md|lock|clone)$/.test(m[2]) || (m[1] !== 'vein' && /[a-z][A-Z]/.test(m[2]))) continue
      wrong.push(`${name}:${line(c.index + m.index)} uses ${m[1]}.${m[2]}, which does not exist.`)
    }
    for (const m of c[0].matchAll(/(?:^|[`\n]|&& |\$ )(?:\.\/)?vein ([a-z][a-z-]+)/g)) {
      if (!commands.has(m[1]) && !plan(page)) wrong.push(`${name}:${line(c.index + m.index)} says "vein ${m[1]}", which is not a command.`)
    }
  }
}
const trimmed = t => `\n${t.split('\n').map(l => l.trim()).filter(Boolean).join('\n')}\n`
for (const page of pages) {
  for (const m of read(page).matchAll(/^<!-- in: (\S+) -->\n```blood\n([\s\S]*?)^```/gm)) {
    const at = join(root, m[1])
    if (!existsSync(at) || !trimmed(read(at)).includes(trimmed(m[2]))) wrong.push(`${relative(root, page)} shows code that is not in ${m[1]}, starting "${m[2].split('\n')[0]}". Change both, so that it stays compiled.`)
  }
}
// Of Coming from Expo every block is such a one, so that none goes stale.
for (const m of read(join(root, 'docs/coming-from-expo.md')).matchAll(/(^<!-- in: \S+ -->\n)?^```blood\n(.*)/gm)) {
  if (!m[1]) wrong.push(`docs/coming-from-expo.md has code that nothing compiles, starting "${m[2]}": put it in a file and name the file with <!-- in: PATH -->.`)
}
if (wrong.length) { console.error(wrong.join('\n')); process.exit(1) }
console.log(`ok: ${functions.length - missing.filter(m => !m.includes(' ')).length} of ${functions.length} public functions are in the docs, and every link and name in them is right`)
