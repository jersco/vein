package blood

import android.Manifest
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.provider.CalendarContract
import android.provider.ContactsContract
import java.util.TimeZone

class PeopleModule : Module() {
    override fun setup() {
        // Reading the numbers of a contact the person picked needs no permission. Reading all that is known about them does.
        on("pick") { call -> ask(Manifest.permission.READ_CONTACTS) { yes ->
            try {
                if (!yes) throw Failure("denied", "The app may not see your contacts.")
                visit(Intent(Intent.ACTION_PICK, ContactsContract.Contacts.CONTENT_URI)) { answer ->
                    val who = answer?.data ?: return@visit call.fail("cancelled", "Nobody was picked.")
                    work(call) {
                        val (id, name) = activity.contentResolver.query(who, arrayOf("_id", "display_name"), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) to (it.getString(1) ?: "") else null } ?: throw Failure("missing", "The contact is gone.")
                        fun all(kind: String) = activity.contentResolver.query(ContactsContract.Data.CONTENT_URI, arrayOf("data1"), "contact_id = ? AND mimetype = ?", arrayOf(id, kind), null)?.use { c -> generateSequence { if (c.moveToNext()) c.getString(0) ?: "" else null }.toList() } ?: emptyList()
                        val phones = all(ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE); val mails = all(ContactsContract.CommonDataKinds.Email.CONTENT_ITEM_TYPE)
                        call.reply("picked") { text(name); list(phones) { text(it) }; list(mails) { text(it) } }
                    }
                }
            } catch (e: Exception) { call.fail(e) }
        } }
        on("add") { call -> ask(Manifest.permission.WRITE_CALENDAR, Manifest.permission.READ_CALENDAR) { yes ->
            if (!yes) return@ask call.fail("denied", "The app may not add to your calendar.")
            val a = call.args
            val event = ContentValues().apply { put("title", a.text()); put("dtstart", a.date()); put("dtend", a.date()); put("eventLocation", a.text()); put("description", a.text()); put("eventTimezone", TimeZone.getDefault().id) }
            work(call) {
                val calendar = activity.contentResolver.query(CalendarContract.Calendars.CONTENT_URI, arrayOf("_id"), "calendar_access_level >= 500", null, "isPrimary DESC, _id")?.use { if (it.moveToFirst()) it.getLong(0) else null } ?: throw Failure("unavailable", "There is no calendar on this phone.")
                event.put("calendar_id", calendar)
                val made = activity.contentResolver.insert(CalendarContract.Events.CONTENT_URI, event) ?: throw Failure("failed", "The event was not saved.")
                call.reply("added") { text(made.lastPathSegment ?: "") }
            }
        } }
        on("agenda") { call -> ask(Manifest.permission.READ_CALENDAR) { yes ->
            if (!yes) return@ask call.fail("denied", "The app may not read your calendar.")
            val from = call.args.date(); val to = call.args.date()
            work(call) {
                val at = CalendarContract.Instances.CONTENT_URI.buildUpon().also { ContentUris.appendId(it, from); ContentUris.appendId(it, to) }.build(); val found = Writes(); var n = 0
                activity.contentResolver.query(at, arrayOf("title", "begin", "end", "eventLocation", "description"), null, null, "begin")?.use { while (it.moveToNext()) { n++; found.text(it.getString(0) ?: "").date(it.getLong(1)).date(it.getLong(2)).text(it.getString(3) ?: "").text(it.getString(4) ?: "") } }
                call.reply("agenda") { int(n); raw(found.bytes) }
            }
        } }
    }
}
