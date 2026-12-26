// When a repeating note comes next. As NoteTimes.kt: tested by scripts/test/note-times-test.sh.

/**
 * After `now`: every day at this time, or every week on `weekday` (1 is Sunday), or every month on `day`. Where a month
 * has no such day it comes on the 1st of the month after, as an iPhone brings it.
 */
export function nextNote(now, { hour, minute, weekday, day }) {
    const today = new Date(now)
    // Two months at most lie between one 31st and the next.
    for (let ahead = 0; ahead <= 70; ahead++) {
        const at = new Date(today.getFullYear(), today.getMonth(), today.getDate() + ahead, hour, minute)
        if (weekday && at.getDay() + 1 !== weekday) continue
        // Day 0 of a month is the last of the one before.
        if (day && at.getDate() !== day && !(at.getDate() === 1 && new Date(at.getFullYear(), at.getMonth(), 0).getDate() < day)) continue
        if (at.getTime() > now) return at.getTime()
    }
}

/** The next of a note that comes every `step` milliseconds from `at`: the ones missed are not made up. */
export const nextStep = (now, at, step) => at > now ? at : at + (Math.floor((now - at) / step) + 1) * step
