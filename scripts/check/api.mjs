// Writes docs/api: every public function and type of the components and the plugins, from the comments in the code. The
// comment is the documentation, so the pages are never behind the code.
//
//   node scripts/check/api.mjs           write the pages
//   node scripts/check/api.mjs --check   say whether they are up to date
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { basename, dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../..')
const under = dir => readdirSync(dir, { withFileTypes: true }).sort((a, b) => (a.name < b.name ? -1 : 1)).flatMap(f =>
  f.isDirectory() ? under(join(dir, f.name)) : f.name.endsWith('.blood') && !f.name.endsWith('_tests.blood') && f.name !== 'package.blood' ? [join(dir, f.name)] : [])

/** A type without the fields that are its package's own. */
const open = (text) => {
  const kept = []
  let comment = []
  for (const line of text.split('\n')) {
    if (/^\s+\/\//.test(line)) { comment.push(line); continue }
    if (!/^\s+priv /.test(line)) kept.push(...comment, line)
    comment = []
  }
  return [...kept, ...comment].join('\n')
}

/** What a file offers: its public functions and types, each with its comment and how it is written. */
export function offered(file) {
  const lines = readFileSync(file, 'utf8').split('\n')
  const found = []
  let comment = []
  for (let i = 0; i < lines.length; i++) {
    const l = lines[i]
    if (l.startsWith('///')) { comment.push(l.slice(3).replace(/^ /, '')); continue }
    if (l.startsWith('@')) continue
    const m = l.match(/^pub (fn|struct|enum) ([A-Za-z_][\w.]*)/)
    if (m) {
      let text = l
      if (m[1] === 'fn') {
        while (!/\{/.test(text) && i + 1 < lines.length) text += '\n' + lines[++i]
        // The body begins at the last brace that is not closed again on the line, or at the one of a body in one line.
        let depth = 0, end = text.length
        for (let k = 0; k < text.length; k++) {
          if (text[k] === '(' || text[k] === '[') depth++
          else if (text[k] === ')' || text[k] === ']') depth--
          else if (text[k] === '{' && depth === 0 && !/needs\s*$/.test(text.slice(0, k)) && !/fails\s*$/.test(text.slice(0, k))) { end = k; break }
          else if (text[k] === '{' && depth === 0) { k = text.indexOf('}', k); if (k < 0) break }
        }
        text = text.slice(0, end).trimEnd()
      } else if (!/\}\s*$/.test(l) || (l.match(/\{/g) ?? []).length !== (l.match(/\}/g) ?? []).length) {
        while (i + 1 < lines.length && !/^\}/.test(lines[i + 1])) text += '\n' + lines[++i]
        text = open(text) + '\n}'
        i++
      }
      found.push({ kind: m[1], name: m[2], text, comment: comment.join('\n').trim() })
    }
    comment = []
  }
  return found
}

const entry = (space, o) => `### ${o.kind === 'fn' ? `${space}.${o.name}` : o.name}\n\n${o.comment ? o.comment + '\n\n' : ''}\`\`\`blood\n${o.text}\n\`\`\`\n`
const head = (title, words) => `# ${title}\n\n<!-- Written by scripts/check/api.mjs from the comments in the code. Change those, not this page. -->\n\n${words}\n`
const spoken = file => { const w = basename(file, '.blood').replaceAll('_', ' '); return w[0].toUpperCase() + w.slice(1) }
const index = parts => parts.map(([title, all]) => `- [${title}](#${title.toLowerCase().replaceAll(' ', '-')}): ${all.map(o => `\`${o.name}\``).join(', ')}`).join('\n') + '\n'

export function pages() {
  const out = new Map()
  const byPart = new Map()
  for (const file of under(join(root, 'pkg/vein'))) {
    // What is in a namespace of its own, such as `vein.bare`, is called by that, and stands in a part of its own.
    const space = readFileSync(file, 'utf8').match(/^namespace (\S+)/m)?.[1] ?? 'vein'
    const all = offered(file).map(o => ({ ...o, space }))
    const part = space === 'vein' ? spoken(file) : 'Behaviour alone'
    if (all.length) byPart.set(part, [...(byPart.get(part) ?? []), ...all])
  }
  const parts = [...byPart].sort(([a], [b]) => (a < b ? -1 : 1))
  out.set('components.md', head('Every component', 'What `vein` offers, by part. [Components](../components.md) shows how they are used together.')
    + '\n' + index(parts) + '\n' + parts.map(([title, all]) => `## ${title}\n\n${all.map(o => entry(o.space, o)).join('\n')}`).join('\n'))
  const plugins = readdirSync(join(root, 'pkg/plugins')).sort().map(m => [m, under(join(root, 'pkg/plugins', m)).flatMap(offered).filter(o => o.name !== 'Call' && o.name !== 'heard')]).filter(([, all]) => all.length)
  out.set('plugins.md', head('Every plugin', 'What each plugin offers. Every one also has `heard`, which turns a reply into its `Event`. [The phone](../device.md) shows how they are used, and [Plugins](../plugins.md) how to write one.')
    + '\n' + index(plugins) + '\n' + plugins.map(([title, all]) => `## ${title}\n\n${all.map(o => entry(title, o)).join('\n')}`).join('\n'))
  const parser = under(join(root, 'pkg/markdown')).filter(f => !f.endsWith('_tests.blood')).flatMap(offered)
  out.set('markdown.md', head('The Markdown parser', 'What `markdown` offers without anything to draw. [Components](../components.md) shows `vein.markdown`, which draws it.')
    + '\n' + parser.map(o => entry('markdown', o)).join('\n'))
  // Components that are added with `vein add`, each with a page of its own.
  for (const [name, what, at] of [['chart', 'Every chart', '#charts'], ['chat', 'A conversation', ''], ['board', 'Cards a person rearranges', '']]) {
    const all = under(join(root, 'pkg', name)).filter(f => !f.endsWith('_tests.blood')).flatMap(offered)
    out.set(`${name}.md`, head(what, `What \`${name}\` offers, added with \`vein add ${name}\`. [Components](../components.md${at}) shows how it is used.`)
      + '\n' + index([[what, all]]) + `\n## ${what}\n\n` + all.map(o => entry(name, o)).join('\n'))
  }
  return out
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const check = process.argv.includes('--check')
  let behind = false
  mkdirSync(join(root, 'docs/api'), { recursive: true })
  for (const [name, text] of pages()) {
    const at = join(root, 'docs/api', name)
    const same = existsSync(at) && readFileSync(at, 'utf8') === text
    if (check && !same) { behind = true; console.error(`docs/api/${name} is behind the code: node scripts/check/api.mjs`) }
    if (!check && !same) { writeFileSync(at, text); console.log(`wrote docs/api/${name}, ${text.split('\n').length} lines`) }
  }
  if (behind) process.exit(1)
  if (check) console.log('ok: docs/api is what the code says')
}
