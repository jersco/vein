package blood

import android.Manifest
import android.content.ContentUris
import android.content.ContentValues
import android.provider.CalendarContract
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZoneOffset
import java.util.TimeZone

/** The calendar. Android keeps no list of reminders that an app can reach. */
class CalendarPlugin : Plugin(), CalendarCalls {
    override suspend fun here() = CalendarEvent.Here(CalendarHere(NativeHere.Yes, NativeHere.NoneHere))
    override suspend fun access(): CalendarEvent = CalendarEvent.Access(when {
        has(Manifest.permission.READ_CALENDAR) && has(Manifest.permission.WRITE_CALENDAR) -> NativeAccess.Allowed
        has(Manifest.permission.WRITE_CALENDAR) || has(Manifest.permission.READ_CALENDAR) -> NativeAccess.Partly
        canAsk(Manifest.permission.READ_CALENDAR, Manifest.permission.WRITE_CALENDAR) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })
    override suspend fun ask(): CalendarEvent {
        allow(Manifest.permission.READ_CALENDAR, Manifest.permission.WRITE_CALENDAR)
        return access()
    }

    private suspend fun may(vararg names: String, not: String) {
        if (!allow(*names)) throw Failure("denied", not)
    }

    // A whole day is kept from midnight to midnight in UTC, whichever day that is where the person is.
    private fun day(seconds: Double) = Instant.ofEpochMilli((seconds * 1000).toLong()).atZone(ZoneId.systemDefault()).toLocalDate()
    private fun kept(day: LocalDate) = day.atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()
    private fun told(millis: Long) = Instant.ofEpochMilli(millis).atZone(ZoneOffset.UTC).toLocalDate().atStartOfDay(ZoneId.systemDefault()).toEpochSecond().toDouble()

    private fun values(a: CalendarAppointment) = ContentValues().apply {
        val from = (a.from * 1000).toLong(); val to = (a.to * 1000).toLong()
        put("title", a.title); put("allDay", if (a.allDay) 1 else 0)
        put("dtstart", if (a.allDay) kept(day(a.from)) else from)
        put("dtend", if (a.allDay) kept(day(maxOf(a.from, a.to - 1)).plusDays(1)) else to)
        put("eventTimezone", if (a.allDay) "UTC" else TimeZone.getDefault().id)
        put("eventLocation", a.place); put("description", a.notes); put("hasAlarm", if (a.alarms.isEmpty()) 0 else 1)
    }

    private fun ring(event: Long, alarms: List<Long>) = alarms.forEach { minutes ->
        context.contentResolver.insert(CalendarContract.Reminders.CONTENT_URI, ContentValues().apply {
            put("event_id", event); put("minutes", minutes); put("method", CalendarContract.Reminders.METHOD_ALERT)
        })
    }

    /** The alarms of each of these appointments. */
    private fun alarms(events: Collection<Long>): Map<Long, List<Long>> {
        val found = HashMap<Long, ArrayList<Long>>()
        if (events.isEmpty()) return found
        context.contentResolver.query(CalendarContract.Reminders.CONTENT_URI, arrayOf("event_id", "minutes"), "event_id IN (${events.joinToString(",")})", null, null)?.use {
            // -1 is the calendar's own usual time, which it does not say.
            while (it.moveToNext()) if (it.getLong(1) >= 0) found.getOrPut(it.getLong(0)) { ArrayList() }.add(it.getLong(1))
        }
        return found
    }

    /** The appointment `change` and `remove` are about, once it is seen that they may. */
    private suspend fun one(id: String): Long {
        may(Manifest.permission.READ_CALENDAR, Manifest.permission.WRITE_CALENDAR, not = "The app may not change your calendar.")
        val event = id.toLongOrNull() ?: throw Failure("missing", "There is no such appointment.")
        aside {
            context.contentResolver.query(ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, event), arrayOf("rrule", "rdate", "original_id", "calendar_access_level", "deleted"), null, null, null)?.use {
                if (!it.moveToFirst() || it.getInt(4) != 0) null
                else if (!it.isNull(0) || !it.isNull(1) || !it.isNull(2)) throw Failure("unavailable", "A repeating appointment cannot be changed or removed yet.")
                else if (it.getInt(3) < CalendarContract.Calendars.CAL_ACCESS_CONTRIBUTOR) throw Failure("denied", "That appointment is in a calendar that cannot be changed.")
                else event
            } ?: throw Failure("missing", "There is no such appointment.")
        }
        return event
    }

    override suspend fun add(appointment: CalendarAppointment): CalendarEvent {
        may(Manifest.permission.WRITE_CALENDAR, Manifest.permission.READ_CALENDAR, not = "The app may not add to your calendar.")
        return aside {
            val event = values(appointment)
            val calendar = context.contentResolver.query(CalendarContract.Calendars.CONTENT_URI, arrayOf("_id"), "calendar_access_level >= 500", null, "isPrimary DESC, _id")?.use { if (it.moveToFirst()) it.getLong(0) else null }
                ?: throw Failure("unavailable", "There is no calendar on this phone.")
            event.put("calendar_id", calendar)
            val made = context.contentResolver.insert(CalendarContract.Events.CONTENT_URI, event) ?: throw Failure("failed", "The event was not saved.")
            ring(ContentUris.parseId(made), appointment.alarms)
            CalendarEvent.Added(made.lastPathSegment ?: "")
        }
    }

    override suspend fun agenda(from: Double, to: Double): CalendarEvent {
        may(Manifest.permission.READ_CALENDAR, not = "The app may not read your calendar.")
        return aside {
            val at = CalendarContract.Instances.CONTENT_URI.buildUpon().also { ContentUris.appendId(it, (from * 1000).toLong()); ContentUris.appendId(it, (to * 1000).toLong()) }.build()
            // Each appointment is made once its alarms are known, which one question asks for all of them.
            val found = ArrayList<Pair<Long, (List<Long>) -> CalendarAppointment>>()
            context.contentResolver.query(at, arrayOf("title", "begin", "end", "eventLocation", "description", "allDay", "event_id"), null, null, "begin")?.use {
                while (it.moveToNext()) {
                    val whole = it.getInt(5) != 0
                    fun moment(column: Int) = if (whole) told(it.getLong(column)) else it.getLong(column) / 1000.0
                    val title = it.getString(0) ?: ""; val from = moment(1); val to = moment(2); val place = it.getString(3) ?: ""; val notes = it.getString(4) ?: ""; val event = it.getLong(6)
                    found.add(event to { rings -> CalendarAppointment(title, from, to, place, notes, whole, rings, event.toString()) })
                }
            }
            val rings = alarms(found.mapTo(HashSet()) { it.first })
            CalendarEvent.Agenda(found.map { (event, make) -> make(rings[event] ?: emptyList()) })
        }
    }

    override suspend fun change(appointment: CalendarAppointment): CalendarEvent {
        val event = one(appointment.id)
        return aside {
            context.contentResolver.update(ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, event), values(appointment), null, null)
            context.contentResolver.delete(CalendarContract.Reminders.CONTENT_URI, "event_id = ?", arrayOf(event.toString()))
            ring(event, appointment.alarms)
            CalendarEvent.Changed(appointment.id)
        }
    }

    override suspend fun remove(id: String): CalendarEvent {
        val event = one(id)
        return aside {
            context.contentResolver.delete(ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, event), null, null)
            CalendarEvent.Removed(id)
        }
    }

    private fun noReminders(): Nothing = throw Failure("unavailable", "Android keeps no reminders an app can reach.")
    override suspend fun remind(reminder: CalendarReminder): CalendarEvent = noReminders()
    override suspend fun reminders(): CalendarEvent = noReminders()
    override suspend fun complete(id: String): CalendarEvent = noReminders()
}
