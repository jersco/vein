package blood

import android.Manifest
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.provider.ContactsContract.CommonDataKinds.Email
import android.provider.ContactsContract.CommonDataKinds.Phone
import java.util.TimeZone
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/** Contacts and the calendar. Android keeps no list of reminders that an app can reach. */
class PeoplePlugin : Plugin(), PeopleCalls {
    override suspend fun here() = PeopleEvent.Here(contacts = true, reminders = false)

    private suspend fun may(vararg names: String, not: String) {
        if (!suspendCoroutine { c -> ask(*names) { c.resume(it) } }) throw Failure("denied", not)
    }

    // Reading the numbers of a contact the person picked needs no permission. Reading all that is known about them does.
    override suspend fun pick(): PeopleEvent {
        may(Manifest.permission.READ_CONTACTS, not = "The app may not see your contacts.")
        val who = suspendCoroutine { c ->
            try {
                visit(Intent(Intent.ACTION_PICK, ContactsContract.Contacts.CONTENT_URI)) { answer ->
                    answer?.data?.let { c.resume(it) } ?: c.resumeWithException(Failure("cancelled", "Nobody was picked."))
                }
            } catch (e: Exception) { c.resumeWithException(e) }
        }
        return aside {
            val (id, name) = context.contentResolver.query(who, arrayOf("_id", "display_name"), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) to (it.getString(1) ?: "") else null }
                ?: throw Failure("missing", "The contact is gone.")
            val found = reached("contact_id = ?", arrayOf(id))[id]
            PeopleEvent.Picked(PeopleContact(name, found?.first.orEmpty(), found?.second.orEmpty()))
        }
    }

    /** Numbers and addresses by contact. */
    private fun reached(where: String?, args: Array<String>?): Map<String, Pair<List<String>, List<String>>> {
        val all = HashMap<String, Pair<ArrayList<String>, ArrayList<String>>>()
        val kinds = "mimetype IN ('${Phone.CONTENT_ITEM_TYPE}', '${Email.CONTENT_ITEM_TYPE}')"
        context.contentResolver.query(ContactsContract.Data.CONTENT_URI, arrayOf("contact_id", "mimetype", "data1"), if (where == null) kinds else "$where AND $kinds", args, null)?.use {
            while (it.moveToNext()) {
                val said = it.getString(2) ?: continue
                val (phones, mails) = all.getOrPut(it.getString(0) ?: continue) { ArrayList<String>() to ArrayList<String>() }
                val list = if (it.getString(1) == Phone.CONTENT_ITEM_TYPE) phones else mails
                // Two accounts that know the same person say the same number twice.
                if (said !in list) list.add(said)
            }
        }
        return all
    }

    override suspend fun all(): PeopleEvent {
        may(Manifest.permission.READ_CONTACTS, not = "The app may not see your contacts.")
        return aside {
            val reached = reached(null, null)
            val found = ArrayList<PeopleContact>()
            context.contentResolver.query(ContactsContract.Contacts.CONTENT_URI, arrayOf("_id", "display_name"), null, null, "sort_key")?.use {
                while (it.moveToNext()) {
                    val of = reached[it.getString(0)]
                    found.add(PeopleContact(it.getString(1) ?: "", of?.first.orEmpty(), of?.second.orEmpty()))
                }
            }
            PeopleEvent.All(found)
        }
    }

    override suspend fun add(appointment: PeopleAppointment): PeopleEvent {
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
            PeopleEvent.Added(made.lastPathSegment ?: "")
        }
    }

    override suspend fun agenda(from: Double, to: Double): PeopleEvent {
        may(Manifest.permission.READ_CALENDAR, not = "The app may not read your calendar.")
        return aside {
            val at = CalendarContract.Instances.CONTENT_URI.buildUpon().also { ContentUris.appendId(it, (from * 1000).toLong()); ContentUris.appendId(it, (to * 1000).toLong()) }.build()
            val found = ArrayList<PeopleAppointment>()
            context.contentResolver.query(at, arrayOf("title", "begin", "end", "eventLocation", "description"), null, null, "begin")?.use {
                while (it.moveToNext()) found.add(PeopleAppointment(it.getString(0) ?: "", it.getLong(1) / 1000.0, it.getLong(2) / 1000.0, it.getString(3) ?: "", it.getString(4) ?: ""))
            }
            PeopleEvent.Agenda(found)
        }
    }

    private fun noReminders(): Nothing = throw Failure("unavailable", "Android keeps no reminders an app can reach.")
    override suspend fun remind(reminder: PeopleReminder): PeopleEvent = noReminders()
    override suspend fun reminders(): PeopleEvent = noReminders()
    override suspend fun finish(id: String): PeopleEvent = noReminders()
}
