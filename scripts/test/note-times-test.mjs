// The dates the web gives a repeating note: scripts/test/note-times-test.sh, which hands the cases as arguments and sets
// the zone they are in.
import { nextNote, nextStep } from '../../pkg/plugins/notify/times.js'

let failed = false
const check = (name, good, got) => { console.log(good ? 'ok ' : 'NOT', name, good ? '' : `-> ${got}`); failed ||= !good }
const two = (n) => String(n).padStart(2, '0')
const words = (d) => `${two(d.getMonth() + 1)}-${two(d.getDate())} ${two(d.getHours())}:${two(d.getMinutes())}`
for (const line of process.argv.slice(2)) {
    const [name, time, from, dates] = line.split('|').map((s) => s.trim())
    const [hour, minute, weekday, day] = time.split(' ').map(Number), [month, date] = from.split('-').map(Number)
    let at = new Date(2027, month - 1, date, 12).getTime()
    const got = dates.split(',').map(() => words(new Date(at = nextNote(at, { hour, minute, weekday, day })))).join(', ')
    check(name, got === dates, got)
}
check('a missed repeat is not made up', nextStep(1_000_500, 1_000_000, 100) === 1_000_600 && nextStep(999, 1_000, 100) === 1_000 && nextStep(1_000, 1_000, 100) === 1_100, '')
process.exit(failed ? 1 : 0)
