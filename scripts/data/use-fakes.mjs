// Moves tests and docs from the fakes that stood in `testing` to each plugin's own, `pkg/plugins/<name>/fake`:
// `testing.place(59.3, 18.1)` becomes `location.fake.at(59.3, 18.1)`, and the package of a test that says so gets the
// fake beside `testing` in its deps. Running it again changes nothing.
//   node scripts/data/use-fakes.mjs [FILE or FOLDER ...]     all of BloodApp when nothing is named
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = fileURLToPath(new URL('../..', import.meta.url))
const FAKES = {
    http: 'http.got', offline: 'http.offline', place: 'location.at', notifications: 'notify.access',
    push_token: 'push.token', push_message: 'push.message', due: 'background.due', transferred: 'transfers.transferred',
    transfer_failed: 'transfers.transfer_failed', crossed: 'geofence.crossed', moved: 'trip.moved',
    apple_person: 'appleid.signed_in', passkey_made: 'passkeys.made', passkey_used: 'passkeys.signed_in', loud: 'dictation.level',
    spoken: 'dictation.words', silent: 'dictation.ended', picked: 'photos.picked', screen_can: 'screen.here',
    screenshot: 'screen.screenshot', recording: 'screen.recording', brightness: 'screen.brightness', saved: 'library.saved',
    motion_here: 'sensors.here', reading: 'sensors.reading', attitude: 'sensors.attitude', voices: 'sound.voices',
    locale: 'application.locale', device: 'device.about', cellular: 'cellular.about', address: 'device.network_address', track_at: 'player.at',
    track_finished: 'player.ended', next_track: 'player.next', previous_track: 'player.previous',
    scanner_here: 'scanner.here', scanned: 'scanner.pages', livephoto_here: 'livephoto.here', live_picked: 'livephoto.picked',
}
// A sensor was a number.
const SENSORS = ['.Accelerometer', '.Gyroscope', '.Magnetometer', '.Barometer', '.Light']

const walk = (path) => !statSync(path).isDirectory() ? [path] : readdirSync(path, { withFileTypes: true }).flatMap((f) =>
    f.name.startsWith('.') || f.name === 'build' || f.name === 'fake' ? [] : walk(join(path, f.name)))

/** The package.blood that the file at `path` belongs to. */
function packageOf(path) {
    for (let folder = dirname(path); folder !== dirname(folder); folder = dirname(folder)) {
        if (existsSync(join(folder, 'package.blood'))) return join(folder, 'package.blood')
    }
}

const needs = new Map() // package.blood -> plugins whose fakes its tests use
const left = []
let changed = 0

for (const path of (process.argv.length > 2 ? process.argv.slice(2) : [root]).flatMap((p) => walk(resolve(p)))) {
    if (!/\.(blood|md)$/.test(path) || /CHANGELOG\.md$/.test(path)) continue
    const before = readFileSync(path, 'utf8')
    const used = new Set()
    const after = before.replace(/\btesting\.([a-z_]+)\((\d(?=,))?/g, (all, name, first) => {
        const to = FAKES[name]
        if (!to) return all
        const [plugin, call] = to.split('.')
        used.add(plugin)
        return `${plugin}.fake.${call}(${first === undefined ? '' : name === 'reading' ? SENSORS[+first] : first}`
    })
    if (after !== before) {
        writeFileSync(path, after)
        changed++
    }
    // What a fake answers is an event now: what a test did to the answer itself has another way.
    after.split('\n').forEach((line, i) => {
        if (/\.fake\.\w+\(.*\)\.(slowly\(|packet\(|reply\()/.test(line)) left.push(`${path}:${i + 1}: an event has no such method. For slowly(2.0), write p.fake(name, event, holding, 2.0), with "" where there was no holding.`)
    })
    if (path.endsWith('.blood') && /_tests\.blood$/.test(path)) {
        for (const [, plugin] of after.matchAll(/\b([a-z]+)\.fake\./g)) {
            const pack = packageOf(path)
            if (pack) needs.set(pack, (needs.get(pack) ?? new Set()).add(plugin))
        }
    }
}

for (const [pack, plugins] of needs) {
    let text = readFileSync(pack, 'utf8')
    // A package that lists no `testing`, such as a plugin's own, is compiled with what its tests name.
    const testing = /Dep \{ name: "testing"[^}]*\}/.exec(text)
    if (!testing) continue
    const missing = [...plugins].sort().filter((m) => !text.includes(`name: "${m}.fake"`))
    if (!missing.length) continue
    const at = testing.index + testing[0].length
    text = text.slice(0, at) + missing.map((m) => `, Dep { name: "${m}.fake", allow_ffi: true }`).join('') + text.slice(at)
    writeFileSync(pack, text)
    changed++
}

console.log(`changed ${changed} files`)
if (left.length) console.log(`\nTo do by hand:\n${left.join('\n')}`)
