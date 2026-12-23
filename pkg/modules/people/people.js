import { Failure } from 'blood'
export default (m) => {
    m.on('pick', async (call) => {
        if (!navigator.contacts) throw new Failure('unavailable', 'This browser does not show contacts.')
        const [c] = await navigator.contacts.select(['name', 'tel', 'email'])
        if (!c) throw new Failure('cancelled', 'Nothing was picked.')
        call.reply('picked', (w) => w.text(c.name?.[0] ?? '').list(c.tel ?? [], (w, x) => w.text(x)).list(c.email ?? [], (w, x) => w.text(x)))
    })
    // A calendar file, which every calendar opens.
    m.on('add', (call) => {
        const a = call.args, title = a.text(), from = a.num(), to = a.num(), place = a.text(), notes = a.text(), id = crypto.randomUUID()
        const time = (s) => new Date(s * 1000).toISOString().replace(/[-:]|\.\d+/g, ''), words = (s) => s.replace(/[\\;,]/g, '\\$&').replace(/\r?\n/g, '\\n')
        const file = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//Blood//EN', 'BEGIN:VEVENT', `UID:${id}`, `DTSTAMP:${time(Date.now() / 1000)}`, `DTSTART:${time(from)}`, `DTEND:${time(to)}`, `SUMMARY:${words(title)}`, `LOCATION:${words(place)}`, `DESCRIPTION:${words(notes)}`, 'END:VEVENT', 'END:VCALENDAR', ''].join('\r\n')
        const url = URL.createObjectURL(new Blob([file], { type: 'text/calendar' }))
        Object.assign(document.createElement('a'), { href: url, download: `${title.replace(/[^\p{L}\p{N} _-]/gu, '') || 'event'}.ics` }).click()
        setTimeout(() => URL.revokeObjectURL(url), 60000)
        call.reply('added', (w) => w.text(id))
    })
    m.on('agenda', () => { throw new Failure('unavailable', 'A browser cannot read your calendar.') })
}
