package blood

import java.util.Calendar
import java.util.TimeZone

/**
 * When a repeating note comes next after `now`: every day at this time, or every week on `weekday` (1 is Sunday), or
 * every month on `day`. Where a month has no such day it comes on the 1st of the month after, as an iPhone brings it.
 * Each day is set anew, so a change of the clocks moves only the one note that falls into it.
 */
fun nextNote(now: Long, hour: Int, minute: Int, weekday: Int = 0, day: Int = 0, zone: TimeZone = TimeZone.getDefault()): Long {
    // From noon, which every day has: adding days to it never lands on another date.
    val noon = Calendar.getInstance(zone).apply { timeInMillis = now; set(Calendar.HOUR_OF_DAY, 12) }
    // Two months at most lie between one 31st and the next.
    for (ahead in 0..70) {
        val c = (noon.clone() as Calendar).apply { add(Calendar.DATE, ahead) }
        if (weekday != 0 && c.get(Calendar.DAY_OF_WEEK) != weekday) continue
        if (day != 0 && c.get(Calendar.DAY_OF_MONTH) != day) {
            val before = (c.clone() as Calendar).apply { add(Calendar.DATE, -1) }
            if (c.get(Calendar.DAY_OF_MONTH) != 1 || before.get(Calendar.DAY_OF_MONTH) >= day) continue
        }
        c.set(Calendar.HOUR_OF_DAY, hour); c.set(Calendar.MINUTE, minute); c.set(Calendar.SECOND, 0); c.set(Calendar.MILLISECOND, 0)
        if (c.timeInMillis > now) return c.timeInMillis
    }
    error("no day matches")
}

/** The next of a note that comes every `step` milliseconds from `at`: the ones missed are not made up. */
fun nextStep(now: Long, at: Long, step: Long): Long = if (at > now) at else at + ((now - at) / step + 1) * step
