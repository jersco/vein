package blood

import android.Manifest
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.provider.ContactsContract
import android.provider.ContactsContract.CommonDataKinds.Email
import android.provider.ContactsContract.CommonDataKinds.Phone
import android.provider.ContactsContract.CommonDataKinds.StructuredName

/** The columns of one thing known about a person: its kind and the three values it has. */
private val ROWS = arrayOf("mimetype", "data1", "data2", "data3")

class ContactsPlugin : Plugin(), ContactsCalls {
    override suspend fun here() = ContactsEvent.Here(NativeHere.Yes)
    override suspend fun access(): ContactsEvent = ContactsEvent.Access(when {
        has(Manifest.permission.READ_CONTACTS) -> NativeAccess.Allowed
        canAsk(Manifest.permission.READ_CONTACTS) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })
    override suspend fun ask(): ContactsEvent {
        allow(Manifest.permission.READ_CONTACTS)
        return access()
    }

    private suspend fun may() {
        if (!allow(Manifest.permission.READ_CONTACTS)) throw Failure("denied", "The app may not see your contacts.")
    }

    // One person needs no leave to read everybody: a picker lends the app what was picked.
    override suspend fun pick(): ContactsEvent {
        val whole = has(Manifest.permission.READ_CONTACTS)
        val picker = when {
            // Android 17's picker: the person taps somebody, and the app may read their numbers and addresses.
            Build.VERSION.SDK_INT >= 37 -> Intent("android.provider.action.PICK_CONTACTS")
                .putStringArrayListExtra("android.provider.extra.PICK_CONTACTS_REQUESTED_DATA_FIELDS", arrayListOf(StructuredName.CONTENT_ITEM_TYPE, Phone.CONTENT_ITEM_TYPE, Email.CONTENT_ITEM_TYPE))
                .putExtra("android.provider.extra.PICK_CONTACTS_MATCH_ALL_DATA_FIELDS", false)
            whole -> Intent(Intent.ACTION_PICK, ContactsContract.Contacts.CONTENT_URI)
            // Without leave, what an older Android lends is the one number tapped.
            else -> Intent(Intent.ACTION_PICK, Phone.CONTENT_URI)
        }
        val picked = visit(picker)?.data ?: throw Failure("cancelled", "Nobody was picked.")
        return aside { ContactsEvent.Picked(if (Build.VERSION.SDK_INT < 37 && whole) everything(picked) else lent(picked)) }
    }

    /** What the rows about one person add up to. Two accounts that know them say the same number twice. */
    private class Known {
        var given = ""; var family = ""
        val phones = ArrayList<ContactsPhone>(); val mails = ArrayList<ContactsEmail>()
        /** A row read with `ROWS`, from the column `at`. */
        fun take(row: Cursor, at: Int) {
            val one = row.getString(at + 1); val two = row.getString(at + 2); val three = row.getString(at + 3) ?: ""
            // For a name, the second and third values are its parts. For the others they are the kind, and the person's
            // own word for it where the kind is 0.
            fun label(vararg ours: Pair<Int, String>) = when (val kind = two?.toIntOrNull()) {
                null -> ""; 0 -> three; else -> ours.firstOrNull { it.first == kind }?.second ?: "other"
            }
            when (row.getString(at)) {
                StructuredName.CONTENT_ITEM_TYPE -> { if (given == "") given = two ?: ""; if (family == "") family = three }
                Phone.CONTENT_ITEM_TYPE -> if (one != null && phones.none { it.number == one })
                    phones.add(ContactsPhone(one, label(Phone.TYPE_MOBILE to "mobile", Phone.TYPE_HOME to "home", Phone.TYPE_WORK to "work", Phone.TYPE_WORK_MOBILE to "work")))
                Email.CONTENT_ITEM_TYPE -> if (one != null && mails.none { it.address == one })
                    mails.add(ContactsEmail(one, label(Email.TYPE_MOBILE to "mobile", Email.TYPE_HOME to "home", Email.TYPE_WORK to "work")))
            }
        }
        fun named(name: String) = ContactsContact(name, given, family, phones, mails)
    }

    /** The name, and the numbers and addresses among the rows a picker lent. */
    private fun lent(what: Uri): ContactsContact {
        var name: String? = null
        val known = Known()
        context.contentResolver.query(what, arrayOf("display_name", *ROWS), null, null, null)?.use {
            while (it.moveToNext()) { name = it.getString(0) ?: ""; known.take(it, 1) }
        }
        return known.named(name ?: throw Failure("missing", "The contact is gone."))
    }

    /** All the numbers and addresses of the contact picked, for an app that may read contacts. */
    private fun everything(who: Uri): ContactsContact {
        val (id, name) = context.contentResolver.query(who, arrayOf("_id", "display_name"), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) to (it.getString(1) ?: "") else null }
            ?: throw Failure("missing", "The contact is gone.")
        return (reached("contact_id = ?", arrayOf(id))[id] ?: Known()).named(name)
    }

    /** Name parts, numbers and addresses by contact. */
    private fun reached(where: String?, args: Array<String>?): Map<String, Known> {
        val all = HashMap<String, Known>()
        val kinds = "mimetype IN ('${StructuredName.CONTENT_ITEM_TYPE}', '${Phone.CONTENT_ITEM_TYPE}', '${Email.CONTENT_ITEM_TYPE}')"
        context.contentResolver.query(ContactsContract.Data.CONTENT_URI, arrayOf("contact_id", *ROWS), if (where == null) kinds else "$where AND $kinds", args, null)?.use {
            while (it.moveToNext()) all.getOrPut(it.getString(0) ?: continue) { Known() }.take(it, 1)
        }
        return all
    }

    override suspend fun all(): ContactsEvent {
        may()
        return aside {
            val reached = reached(null, null)
            val found = ArrayList<ContactsContact>()
            context.contentResolver.query(ContactsContract.Contacts.CONTENT_URI, arrayOf("_id", "display_name"), null, null, "sort_key")?.use {
                while (it.moveToNext()) {
                    found.add((reached[it.getString(0)] ?: Known()).named(it.getString(1) ?: ""))
                }
            }
            ContactsEvent.All(found)
        }
    }
}
