package blood

import android.Manifest
import android.content.ContentUris
import android.content.ContentValues
import android.provider.CalendarContract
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

    override suspend fun add(appointment: CalendarAppointment): CalendarEvent {
        may(Manifest.permission.WRITE_CALENDAR, Manifest.permission.READ_CALENDAR, not = "The app may not add to your calendar.")
        return aside {
            val event = ContentValues().apply {
                put("title", appointment.title); put("dtstart", (appointment.from * 1000).toLong()); put("dtend", (appointment.to * 1000).toLong())
                put("eventLocation", appointment.place); put("description", appointment.notes); put("eventTimezone", TimeZone.getDefault().id)
            }
            val calendar = context.contentResolver.query(CalendarContract.Calendars.CONTENT_URI, arrayOf("_id"), "calendar_access_level >= 500", null, "isPrimary DESC, _id")?.use { if (it.moveToFirst()) it.getLong(0) else null }
                ?: throw Failure("unavailable", "There is no calendar on this phone.")
            event.put("calendar_id", calendar)
            val made = context.contentResolver.insert(CalendarContract.Events.CONTENT_URI, event) ?: throw Failure("failed", "The event was not saved.")
            CalendarEvent.Added(made.lastPathSegment ?: "")
        }
    }

    override suspend fun agenda(from: Double, to: Double): CalendarEvent {
        may(Manifest.permission.READ_CALENDAR, not = "The app may not read your calendar.")
        return aside {
            val at = CalendarContract.Instances.CONTENT_URI.buildUpon().also { ContentUris.appendId(it, (from * 1000).toLong()); ContentUris.appendId(it, (to * 1000).toLong()) }.build()
            val found = ArrayList<CalendarAppointment>()
            context.contentResolver.query(at, arrayOf("title", "begin", "end", "eventLocation", "description"), null, null, "begin")?.use {
                while (it.moveToNext()) found.add(CalendarAppointment(it.getString(0) ?: "", it.getLong(1) / 1000.0, it.getLong(2) / 1000.0, it.getString(3) ?: "", it.getString(4) ?: ""))
            }
            CalendarEvent.Agenda(found)
        }
    }

    private fun noReminders(): Nothing = throw Failure("unavailable", "Android keeps no reminders an app can reach.")
    override suspend fun remind(reminder: CalendarReminder): CalendarEvent = noReminders()
    override suspend fun reminders(): CalendarEvent = noReminders()
    override suspend fun complete(id: String): CalendarEvent = noReminders()
}
