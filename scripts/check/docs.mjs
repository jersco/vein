// The docs say what the code has, and nothing that it has not:
//   1. every public function of the components and the plugins is named in the docs,
//   2. what the docs call in `vein`, in a plugin or in the `vein` tool exists,
//   3. every link inside the docs leads somewhere,
//   4. every public function has a comment, which docs/api is made from,
//   5. a block of code that says where it is compiled, with `<!-- in: PATH -->` before it, is there line for line.
//   6. every sample of components, behaviour, styling, lists and device stands line for line in docs/samples.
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

// Rule 6: every sample of the user guide is in docs/samples, where it is compiled. A sample is matched by its
// non-empty lines, trimmed, in order; code around it in the sample file does not count.
const sampleRoot = join(root, 'docs/samples')
const sampleFiles = existsSync(sampleRoot) ? under(sampleRoot, '.blood') : []
const samplePages = ['components.md', 'behaviour.md', 'styling.md', 'lists.md', 'device.md'].map(n => join(root, 'docs', n))
const trimmedLines = t => t.split('\n').map((l, i) => ({ text: l.trim(), line: i + 1 })).filter(l => l.text)
const chunksOf = file => {
  const ls = trimmedLines(read(file))
  const cuts = ls.filter(l => /^namespace\s/.test(l.text))
  if (cuts.length < 2) return [{ file, lines: ls }]
  const chunks = []
  for (let i = 0; i < cuts.length; i++) {
    const from = cuts[i].line, to = i + 1 < cuts.length ? cuts[i + 1].line : Infinity
    chunks.push({ file, lines: ls.filter(l => l.line >= from && l.line < to) })
  }
  return chunks
}
const sampleChunks = sampleFiles.flatMap(chunksOf)
const holds = (block, lines) => {
  let i = 0
  for (const l of lines) if (i < block.length && l.text === block[i].text) i++
  return i === block.length
}
// How many lines of the block appear, in order, in a chunk; and the first block line not matched.
const alignment = (block, lines) => {
  const n = block.length, m = lines.length
  const dp = Array.from({ length: n + 1 }, () => new Uint16Array(m + 1))
  for (let i = n - 1; i >= 0; i--) for (let j = m - 1; j >= 0; j--) {
    dp[i][j] = block[i].text === lines[j].text ? dp[i + 1][j + 1] + 1 : Math.max(dp[i + 1][j], dp[i][j + 1])
  }
  let i = 0, j = 0
  while (i < n && j < m) {
    if (block[i].text === lines[j].text) { i++; j++ }
    else if (dp[i][j + 1] >= dp[i + 1][j]) j++
    else break
  }
  if (i >= n) return null
  // Find what the sample has where this line should be: the most similar line before the next line that matches.
  const next = block[i + 1]?.text
  let stop = lines.length
  if (next) for (let k = j; k < lines.length; k++) if (lines[k].text === next) { stop = k; break }
  let from = 0
  if (i > 0) for (let k = Math.min(j, lines.length - 1); k >= 0; k--) if (lines[k].text === block[i - 1].text) { from = k + 1; break }
  const similar = t => {
    let a = 0, b = 0
    while (a < t.length && a < block[i].text.length && t[a] === block[i].text[a]) a++
    while (b < t.length - a && b < block[i].text.length - a && t[t.length - 1 - b] === block[i].text[block[i].text.length - 1 - b]) b++
    return a + b
  }
  let got = null, best = -1
  const to = Math.min(lines.length, Math.max(stop, j + 1) + 1)
  for (let k = from; k < to; k++) {
    const sc = similar(lines[k].text)
    if (sc > best) { best = sc; got = lines[k] }
  }
  if (!got && j < lines.length) got = lines[j]
  return { at: i, got, score: dp[0][0] }
}
for (const page of samplePages) {
  const text = read(page)
  const name = relative(root, page)
  for (const m of text.matchAll(/^(?:<!-- in: (\S+) -->\n)?```blood\n([\s\S]*?)^```/gm)) {
    const raw = m[2]
    if (raw.includes('...') || /^\s*Package\s*\{/m.test(raw)) continue
    const block = trimmedLines(raw)
    if (!block.length) continue
    const before = text.slice(0, m.index).split('\n').length
    const fenceLine = before + (m[1] ? 1 : 0)
    const rawStart = fenceLine + 1
    const targets = m[1] ? [join(root, m[1])].filter(existsSync).flatMap(chunksOf) : sampleChunks
    if (targets.some(c => holds(block, c.lines))) continue
    let near = null
    for (const c of targets) {
      const d = alignment(block, c.lines)
      if (d && (!near || d.score > near.d.score || (d.score === near.d.score && d.at < near.d.at))) near = { d, c }
    }
    let hint = ''
    if (near && near.d.score > 0) {
      const b = block[near.d.at], got = near.d.got
      hint = ` First line that differs: ${name}:${rawStart + b.line - 1} has "${b.text}"` +
        (got ? `, ${relative(root, near.c.file)}:${got.line} has "${got.text}".` : '.')
    }
    wrong.push(`${name}:${fenceLine}: this sample is not in docs/samples/, where samples are compiled. Put it there too, or correct the one that differs.${hint}`)
  }
}
if (wrong.length) { console.error(wrong.join('\n')); process.exit(1) }
console.log(`ok: ${functions.length - missing.filter(m => !m.includes(' ')).length} of ${functions.length} public functions are in the docs, and every link and name in them is right`)
