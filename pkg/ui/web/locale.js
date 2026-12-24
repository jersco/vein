// How the owner writes numbers and dates, for `ui.Locale.read` (pkg/ui/locale.blood): a few fixed values as the
// browser's formatters write them, then the names in the app's language.

export function localeLines(language = navigator.language || 'en-US') {
    // Blood reads figures from 0 to 9, and counts years the Gregorian way.
    const owner = new Intl.Locale(language, { numberingSystem: 'latn', calendar: 'gregory' })
    const number = (value, options) => new Intl.NumberFormat(owner, options).format(value)
    const dated = (hour, options) => new Intl.DateTimeFormat(owner, options).format(new Date(2026, 0, 5, hour, 5))
    const day = { year: 'numeric', month: 'numeric', day: 'numeric' }, time = { hour: 'numeric', minute: '2-digit' }
    // Monday is 1 and Sunday 7. A browser that cannot say gets the usual week of the language.
    const week = owner.getWeekInfo?.() ?? owner.weekInfo
    const lines = [
        week ? week.firstDay % 7 : language === 'en-US' ? 0 : 1,
        number(-1234567.8, { minimumFractionDigits: 1, maximumFractionDigits: 1 }),
        number(1234, {}),
        number(0.25, { style: 'percent' }),
        dated(13, day), dated(13, time), dated(9, time),
    ]
    // The app has no translations yet, so its words are English. 4 January 2026 is a Sunday.
    const names = (count, options, at) => Array.from({ length: count }, (_, i) => new Intl.DateTimeFormat('en', { ...options, timeZone: 'UTC' }).format(at(i)))
    const month = (i) => Date.UTC(2026, i, 1), weekday = (i) => Date.UTC(2026, 0, 4 + i)
    lines.push(...names(12, { month: 'long' }, month), ...names(12, { month: 'short' }, month))
    lines.push(...names(7, { weekday: 'long' }, weekday), ...names(7, { weekday: 'short' }, weekday))
    return lines.join('\n')
}
