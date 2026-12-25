// Every package of pkg/plugins says the same things in the same words: "The same words everywhere" of
// docs/design/packages.md. This reads what each declares, its `enum Call` and `enum Event`, and fails on other words for
// those questions. It reads a package of its own with every mistake first, so that it cannot pass by reading nothing.
//   node scripts/words.mjs              check
//   node scripts/words.mjs FOLDER       the same for another checkout of BloodApp
import { readFileSync, readdirSync, statSync } from 'node:fs'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'

// Not yet in these words. One that passes has to leave this list.
const HELD = []
// What is found and meant: review.ask asks the person for a review, which is no leave and has no `access`.
const MEANT = { review: ['Call.Request', 'fn request'] }

// Calls that would be another word for one the table has.
const INSTEAD = {
    ask: ['Request', 'RequestAccess', 'RequestPermission', 'RequestPermissions', 'Authorize'],
    access: ['Permission', 'Permissions', 'Authorization', 'AccessStatus'],
    here: ['Available', 'IsAvailable', 'Availability', 'Supported', 'IsSupported', 'Can'],
    'finish, cancel or unwatch': ['Stop', 'End', 'Close', 'Release', 'Abort', 'Follow', 'Unfollow', 'Subscribe', 'Unsubscribe', 'Observe', 'Unobserve', 'Unlisten'],
}
// The same, for what a package says back.
const SAID = {
    Failed: ['Error', 'Failure'],
    Here: ['Available', 'Availability', 'Unavailable', 'Supported', 'Unsupported', 'Can'],
    Access: ['Allowed', 'Denied', 'Granted', 'Permission', 'Authorized'],
}
const snake = (name) => name.replace(/(?<!^)[A-Z]/g, '_$&').toLowerCase()

/** What stands between `open` and the bracket that closes it, cut at the commas and line ends that are inside no other. */
function parts(code, open) {
    const all = []
    let depth = 0, part = ''
    for (let at = open; at < code.length; at++) {
        const c = code[at]
        if ('({[<'.includes(c)) { if (depth++ === 0) continue }
        else if (')}]>'.includes(c) && code[at - 1] !== '-') { if (--depth === 0) break }
        if (depth === 1 && (c === ',' || c === '\n')) { all.push(part); part = '' }
        else part += c
    }
    return [...all, part].map((p) => p.trim()).filter(Boolean)
}

/** The structs and enums of one package: a name and its variants or fields. */
function declared(code, what) {
    const all = {}
    for (const m of code.matchAll(new RegExp(`\\b${what}\\s+(\\w+)\\s*(?=\\{)`, 'g'))) {
        all[m[1]] = parts(code, m.index + m[0].length).map((p) => {
            const [, name, rest] = /^(?:pub\s+)?(\w+)\s*([\s\S]*)$/.exec(p) ?? [, p, '']
            return { name, holds: rest.trim() }
        })
    }
    return all
}

/** What is wrong with the words of one package, whose Blood files are `sources`. */
function wrong(sources) {
    // Comments and what variants are marked with say nothing of the words.
    const code = sources.join('\n').replace(/\/\/[^\n]*/g, '').replace(/@[\w.]+(\([^)]*\))?/g, '')
    const found = []
    const structs = declared(code, 'struct'), enums = declared(code, 'enum')
    const calls = (enums.Call ?? []).map((c) => c.name), events = Object.fromEntries((enums.Event ?? []).map((e) => [e.name, e.holds]))
    const here = (holds) => holds === '(native.Here)' || (structs[/^\((\w+)\)$/.exec(holds)?.[1]]?.every((f) => /^:\s*native\.Here\b/.test(f.holds)) ?? false)
    if ('Here' in events && !here(events.Here)) found.push(`Event.Here carries ${events.Here || 'nothing'}: it carries native.Here, or a struct of nothing else`)
    if ('Access' in events && events.Access !== '(native.Access)') found.push(`Event.Access carries ${events.Access || 'nothing'}: it carries native.Access`)
    if ('Failed' in events && events.Failed !== '(native.Error)') found.push(`Event.Failed carries ${events.Failed || 'nothing'}: it carries native.Error`)
    for (const [word, others] of Object.entries(SAID)) for (const other of others) if (other in events) found.push(`Event.${other} is ${word} in every package`)
    for (const [word, others] of Object.entries(INSTEAD)) {
        for (const other of others) {
            if (calls.includes(other)) found.push(`Call.${other} is ${word} in every package`)
            if (new RegExp(`\\bpub fn ${snake(other)}\\b`).test(code)) found.push(`fn ${snake(other)} is ${word} in every package`)
        }
    }
    for (const asked of ['Here', 'Access']) if (calls.includes(asked) && !(asked in events)) found.push(`Call.${asked} is answered with Event.${asked}`)
    // A system that only says it has asked, as Health does, has `Asked` and no `access`.
    if (calls.includes('Ask') && !('Asked' in events) && !(calls.includes('Access') && 'Access' in events)) found.push('Call.Ask stands beside Call.Access, and both answer with Event.Access')
    if (calls.some((c) => c.startsWith('Watch')) && !/\bpub fn unwatch/.test(code) && !calls.includes('Unwatch')) found.push('Call.Watch is ended by unwatch')
    for (const [, field] of code.matchAll(/\b(latitude|longitude|lng)\s*:/g)) found.push(`"${field}": a place is lat and lon`)
    return found
}

const planted = `
    pub struct Spot { pub latitude: f64 }
    pub struct Here { pub one: native.Here, pub two: bool }
    pub enum Call { Here, Access, Request, Stop, WatchIt, Ask }
    @derive(native.Events)
    pub enum Event {
        Here(Here)
        Failed(str)
        Denied, Error(str)
    }
    pub fn unfollow() {}`
const caught = wrong([planted])
const MISTAKES = ['Event.Here', 'Event.Failed', 'Event.Denied', 'Event.Error', 'Call.Request', 'Call.Stop', 'fn unfollow', 'Call.Access is', 'Call.Ask', 'Call.Watch', '"latitude"']
const missed = MISTAKES.filter((m) => !caught.some((c) => c.startsWith(m)))
if (missed.length || caught.length !== MISTAKES.length) {
    console.error(`words.mjs no longer reads a declaration right. Missed: ${missed.join(', ') || 'none'}. Found:\n  ${caught.join('\n  ')}`)
    process.exit(1)
}

const root = process.argv[2] ?? fileURLToPath(new URL('..', import.meta.url))
const plugins = join(root, 'pkg/plugins')
const names = readdirSync(plugins).filter((n) => statSync(join(plugins, n)).isDirectory())
let bad = 0
for (const name of names) {
    const sources = readdirSync(join(plugins, name)).filter((f) => f.endsWith('.blood') && f !== 'package.blood' && !f.endsWith('_tests.blood'))
    const found = wrong(sources.map((f) => readFileSync(join(plugins, name, f), 'utf8')))
    if (HELD.includes(name)) {
        if (!found.length) { console.error(`${name} passes now: take it off HELD in scripts/words.mjs`); bad++ }
        continue
    }
    for (const what of found) if (!MEANT[name]?.some((m) => what.startsWith(m))) { console.error(`pkg/plugins/${name}: ${what}`); bad++ }
}
for (const name of HELD) if (!names.includes(name)) { console.error(`${name} is gone: take it off HELD in scripts/words.mjs`); bad++ }
if (bad) process.exit(1)
console.log(`ok: ${names.length - HELD.length} packages answer in the same words${HELD.length ? `; not yet: ${HELD.join(', ')}` : ''}`)
