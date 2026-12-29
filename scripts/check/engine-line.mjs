// The line between Blood's engine and ours (docs/design/engine-layer.md): outside pkg/ui/ext every file is one Blood's
// ui has, and the lines of ours inside each of them are counted. That number only goes down; raising one is done by
// hand, with why, in engine-lines.txt. What Blood's files hold is recorded as a hash per line in engine-base.txt, so
// nothing is fetched.
//
//   node scripts/check/engine-line.mjs                      check
//   node scripts/check/engine-line.mjs --list FILE          show the lines of ours in one of their files
//   node scripts/check/engine-line.mjs --update             write the list again after lines are gone; more still fails
//   node scripts/check/engine-line.mjs --record CLONE TAG [TO]   record the files of another release of Blood, from a
//                                                           clone of it. update-blood.sh does this as it merges.
import { execFileSync } from 'node:child_process'
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = join(dirname(fileURLToPath(import.meta.url)), '../..')
const base = 'scripts/check/engine-base.txt', list = 'scripts/check/engine-lines.txt'
const read = (path) => readFileSync(join(root, path), 'utf8')
const EXT = 'pkg/ui/ext/'
// The packages of Blood's with a line between theirs and ours. All but the first are theirs as they are.
const THEIRS = ['pkg/ui', 'pkg/motion', 'pkg/color', 'pkg/gpu']
// Not code whose lines could be merged.
const binary = /\.(metallib|png|jpg|ttf)$/

/** A line as three bytes: enough to tell the lines of one file apart. */
function hash(line) {
    let h = 0x811c9dc5
    for (const byte of Buffer.from(line)) h = Math.imul(h ^ byte, 0x01000193) >>> 0
    return (h ^ (h >>> 24)) & 0xffffff
}
const lines = (text) => { const all = text.split('\n'); if (all.at(-1) === '') all.pop(); return all }
const packed = (text) => Buffer.from(lines(text).flatMap((l) => { const h = hash(l); return [h >> 16, (h >> 8) & 255, h & 255] })).toString('base64')
const unpacked = (word) => { const b = Buffer.from(word, 'base64'); return Array.from({ length: b.length / 3 }, (_, i) => (b[i * 3] << 16) | (b[i * 3 + 1] << 8) | b[i * 3 + 2]) }

/** Which lines of `ours` are not in `theirs`, by the longest run of lines the two keep in common (Myers). */
function added(theirs, ours) {
    let start = 0, endA = theirs.length, endB = ours.length
    while (start < endA && start < endB && theirs[start] === ours[start]) start++
    while (endA > start && endB > start && theirs[endA - 1] === ours[endB - 1]) { endA--; endB-- }
    const a = theirs.slice(start, endA), b = ours.slice(start, endB)
    const max = a.length + b.length, mid = max + 1, far = new Int32Array(2 * max + 3), trace = []
    let found = max === 0 ? 0 : -1
    for (let d = 0; found < 0; d++) {
        trace.push(far.slice(mid - d - 1, mid + d + 2))
        for (let k = -d; k <= d; k += 2) {
            let x = k === -d || (k !== d && far[mid + k - 1] < far[mid + k + 1]) ? far[mid + k + 1] : far[mid + k - 1] + 1
            let y = x - k
            while (x < a.length && y < b.length && a[x] === b[y]) { x++; y++ }
            far[mid + k] = x
            if (x >= a.length && y >= b.length) { found = d; break }
        }
    }
    const new_ = []
    for (let d = found, x = a.length, y = b.length; d > 0; d--) {
        const was = trace[d], at = (k) => was[k + d + 1], k = x - y
        const down = k === -d || (k !== d && at(k - 1) < at(k + 1))
        const px = at(down ? k + 1 : k - 1), py = px - (down ? k + 1 : k - 1)
        if (down) new_.push(start + py)
        x = px; y = py
    }
    // Before the first step all of `b` that is left is in common with `a`.
    return new_.reverse()
}

/** Every file below `folder`, as paths from the project, sorted. */
const under = (folder) => readdirSync(join(root, folder), { withFileTypes: true })
    .flatMap((f) => (f.isDirectory() ? under(`${folder}/${f.name}`) : [`${folder}/${f.name}`])).filter((p) => !/\/\./.test(p)).sort()

function record(clone, tag, to = base) {
    const git = (...args) => execFileSync('git', ['-C', clone, ...args], { encoding: 'utf8', maxBuffer: 1 << 28 })
    const at = git('rev-parse', '--short=8', `${tag}^{commit}`).trim()
    const out = [`# What Blood's ${THEIRS.join(', ')} hold, a file a line with three bytes for each of its lines, for the files we have; "-" for the rest.`,
        `# Made by scripts/check/engine-line.mjs --record.`, `${tag} ${at}`]
    for (const path of git('ls-tree', '-r', '--name-only', tag, '--', ...THEIRS).split('\n').filter(Boolean))
        out.push(`${path} ${existsSync(join(root, path)) && !binary.test(path) ? packed(git('show', `${tag}:${path}`)) : '-'}`)
    writeFileSync(join(root, to), out.join('\n') + '\n')
    console.log(`${to}: ${out.length - 3} files of Blood ${tag}`)
}

function recorded() {
    const all = lines(read(base)).filter((l) => !l.startsWith('#'))
    const release = all.shift()
    return { release, files: new Map(all.map((l) => { const [path, word] = l.split(' '); return [path, word] })) }
}

/** The files of theirs that no merge touches, as pkg/ui/BASE says. */
const ours_now = () => new Set(lines(read('pkg/ui/BASE')).filter((l) => l.startsWith('ours ')).map((l) => l.slice(5)))

/** Each of their files that we have and follow, with the lines of ours in it, and what stands on the wrong side. */
function measured() {
    const { release, files } = recorded(), own = ours_now(), bad = [], counts = new Map()
    const named = lines(read('pkg/ui/BASE')).find((l) => /^v\d/.test(l))
    if (named !== release) bad.push(`${base} holds ${release}, pkg/ui/BASE names ${named}: run engine-line.mjs --record.`)
    for (const path of THEIRS.flatMap(under)) {
        if (path === 'pkg/ui/BASE') continue
        if (path.startsWith(EXT)) {
            const theirs = 'pkg/ui/' + path.slice(EXT.length)
            if (files.has(theirs) && !own.has(theirs)) bad.push(`${path} is a file Blood has too: it belongs at ${theirs}.`)
            continue
        }
        // A package of theirs may not reach into `ui`, so what is ours of `ui.authority` stands with it.
        if (path === 'pkg/ui/authority/turned_picks.blood') continue
        if (own.has(path) || binary.test(path)) continue
        if (!files.has(path)) bad.push(`${path} is not a file of Blood's ${release.split(' ')[0]}: ours stand in ${EXT}, or in a package of our own.`)
        else if (files.get(path) === '-') bad.push(`${path} has no lines recorded: run engine-line.mjs --record.`)
        else {
            const at = added(unpacked(files.get(path)), lines(read(path)).map(hash))
            counts.set(path, at)
        }
    }
    return { bad, counts }
}

function allowed() {
    const out = new Map()
    if (existsSync(join(root, list))) for (const l of lines(read(list))) {
        const m = l.match(/^(\S+) (\d+)(?: # (.*))?$/)
        if (m && !l.startsWith('#')) out.set(m[1], { most: Number(m[2]), why: m[3] ?? '' })
    }
    return out
}

const [how, ...rest] = process.argv.slice(2)
if (how === '--record') record(...rest)
else {
    const { bad, counts } = measured()
    if (how === '--list') {
        const path = rest[0], text = lines(read(path))
        for (const i of counts.get(path) ?? []) console.log(`${i + 1}: ${text[i]}`)
        process.exit(0)
    }
    const may = allowed()
    for (const [path, at] of counts) {
        const most = may.get(path)?.most ?? 0
        if (at.length > most) bad.push(`${path} holds ${at.length} lines of ours, ${most} allowed. Put what is new into ${EXT} and call it from here, or raise the number in ${list} and say why.`)
        else if (at.length && !may.get(path)?.why) bad.push(`${path} holds lines of ours and ${list} does not say why.`)
    }
    const fewer = [...may].filter(([path, { most }]) => (counts.get(path)?.length ?? 0) < most).length
    if (how === '--update') {
        const rows = [...counts].filter(([, at]) => at.length).map(([path, at]) => [path, Math.min(at.length, may.get(path)?.most ?? at.length), may.get(path)?.why ?? ''])
        writeFileSync(join(root, list), ['# Lines of ours inside the files of Blood\'s engine, the most each may have, and why they stand there.',
            '# scripts/check/engine-line.mjs --update lowers the numbers; a higher one is written by hand, with its reason.',
            ...rows.sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1)).map(([path, n, why]) => `${path} ${n}${why ? ` # ${why}` : ''}`)].join('\n') + '\n')
    }
    if (bad.length) { console.error(bad.join('\n')); process.exit(1) }
    const all = [...counts.values()]
    console.log(`ok: ${all.reduce((n, at) => n + at.length, 0)} lines of ours in ${all.filter((at) => at.length).length} of Blood's ${counts.size} files, none more than before` +
        (fewer && how !== '--update' ? ` (${fewer} files hold fewer than listed: --update)` : ''))
}
