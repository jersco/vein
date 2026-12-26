import { Failure } from 'blood'

const no = (words) => () => { throw new Failure('unavailable', words) }
const reminders = no('A browser keeps no reminders a page can reach.')

export default {
    here() { return { here: { agenda: 'noneHere', reminders: 'noneHere' } } },
    // A browser gives a page no leave to read the calendar.
    access: () => ({ access: 'forbidden' }),
    ask: () => ({ access: 'forbidden' }),
    // A calendar file, which every calendar opens.
    add({ appointment: a }) {
        const id = crypto.randomUUID()
        const time = (s) => new Date(s * 1000).toISOString().replace(/[-:]|\.\d+/g, ''), words = (s) => s.replace(/[\\;,]/g, '\\$&').replace(/\r?\n/g, '\\n')
        // A whole day is a date with no time, and it ends on the date after its last.
        const day = (s, after = 0) => { const d = new Date(s * 1000); d.setDate(d.getDate() + after); return `${d.getFullYear()}${String(d.getMonth() + 1).padStart(2, '0')}${String(d.getDate()).padStart(2, '0')}` }
        const when = a.allDay ? [`DTSTART;VALUE=DATE:${day(a.from)}`, `DTEND;VALUE=DATE:${day(Math.max(a.from, a.to - 1), 1)}`] : [`DTSTART:${time(a.from)}`, `DTEND:${time(a.to)}`]
        const alarms = a.alarms.flatMap((minutes) => ['BEGIN:VALARM', 'ACTION:DISPLAY', `DESCRIPTION:${words(a.title)}`, `TRIGGER:-PT${minutes}M`, 'END:VALARM'])
        const file = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//Blood//EN', 'BEGIN:VEVENT', `UID:${id}`, `DTSTAMP:${time(Date.now() / 1000)}`, ...when, `SUMMARY:${words(a.title)}`, `LOCATION:${words(a.place)}`, `DESCRIPTION:${words(a.notes)}`, ...alarms, 'END:VEVENT', 'END:VCALENDAR', ''].join('\r\n')
        const url = URL.createObjectURL(new Blob([file], { type: 'text/calendar' }))
        Object.assign(document.createElement('a'), { href: url, download: `${a.title.replace(/[^\p{L}\p{N} _-]/gu, '') || 'event'}.ics` }).click()
        setTimeout(() => URL.revokeObjectURL(url), 60000)
        return { added: id }
    },
    agenda: no('A browser cannot read your calendar.'),
    change: no('A browser cannot change your calendar.'),
    remove: no('A browser cannot change your calendar.'),
    remind: reminders, reminders, complete: reminders,
}
