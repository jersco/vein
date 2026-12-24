import { Failure } from 'blood'

const no = (words) => () => { throw new Failure('unavailable', words) }
const reminders = no('A browser keeps no reminders a page can reach.')

export default {
    here() { return { here: { contacts: false, reminders: false } } },
    async pick() {
        if (!navigator.contacts) throw new Failure('unavailable', 'This browser does not show contacts.')
        const [c] = await navigator.contacts.select(['name', 'tel', 'email'])
        if (!c) throw new Failure('cancelled', 'Nothing was picked.')
        return { picked: { name: c.name?.[0] ?? '', phones: c.tel ?? [], emails: c.email ?? [] } }
    },
    all: no('A browser lets a page have only the contacts the person picks.'),
    // A calendar file, which every calendar opens.
    add({ appointment: a }) {
        const id = crypto.randomUUID()
        const time = (s) => new Date(s * 1000).toISOString().replace(/[-:]|\.\d+/g, ''), words = (s) => s.replace(/[\\;,]/g, '\\$&').replace(/\r?\n/g, '\\n')
        const file = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//Blood//EN', 'BEGIN:VEVENT', `UID:${id}`, `DTSTAMP:${time(Date.now() / 1000)}`, `DTSTART:${time(a.from)}`, `DTEND:${time(a.to)}`, `SUMMARY:${words(a.title)}`, `LOCATION:${words(a.place)}`, `DESCRIPTION:${words(a.notes)}`, 'END:VEVENT', 'END:VCALENDAR', ''].join('\r\n')
        const url = URL.createObjectURL(new Blob([file], { type: 'text/calendar' }))
        Object.assign(document.createElement('a'), { href: url, download: `${a.title.replace(/[^\p{L}\p{N} _-]/gu, '') || 'event'}.ics` }).click()
        setTimeout(() => URL.revokeObjectURL(url), 60000)
        return { added: id }
    },
    agenda: no('A browser cannot read your calendar.'),
    remind: reminders, reminders, finish: reminders,
}
