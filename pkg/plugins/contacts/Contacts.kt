package blood

import android.Manifest
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.ContactsContract
import android.provider.ContactsContract.CommonDataKinds.Email
import android.provider.ContactsContract.CommonDataKinds.Phone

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
                .putStringArrayListExtra("android.provider.extra.PICK_CONTACTS_REQUESTED_DATA_FIELDS", arrayListOf(Phone.CONTENT_ITEM_TYPE, Email.CONTENT_ITEM_TYPE))
                .putExtra("android.provider.extra.PICK_CONTACTS_MATCH_ALL_DATA_FIELDS", false)
            whole -> Intent(Intent.ACTION_PICK, ContactsContract.Contacts.CONTENT_URI)
            // Without leave, what an older Android lends is the one number tapped.
            else -> Intent(Intent.ACTION_PICK, Phone.CONTENT_URI)
        }
        val picked = visit(picker)?.data ?: throw Failure("cancelled", "Nobody was picked.")
        return aside { ContactsEvent.Picked(if (Build.VERSION.SDK_INT < 37 && whole) everything(picked) else lent(picked)) }
    }

    /** The name, and the numbers and addresses among the rows a picker lent. */
    private fun lent(what: Uri): ContactsContact {
        var name: String? = null
        val phones = ArrayList<String>()
        val mails = ArrayList<String>()
        context.contentResolver.query(what, arrayOf("display_name", "mimetype", "data1"), null, null, null)?.use {
            while (it.moveToNext()) {
                name = it.getString(0) ?: ""
                val said = it.getString(2) ?: continue
                val list = when (it.getString(1)) { Phone.CONTENT_ITEM_TYPE -> phones; Email.CONTENT_ITEM_TYPE -> mails; else -> continue }
                if (said !in list) list.add(said)
            }
        }
        return ContactsContact(name ?: throw Failure("missing", "The contact is gone."), phones, mails)
    }

    /** All the numbers and addresses of the contact picked, for an app that may read contacts. */
    private fun everything(who: Uri): ContactsContact {
        val (id, name) = context.contentResolver.query(who, arrayOf("_id", "display_name"), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) to (it.getString(1) ?: "") else null }
            ?: throw Failure("missing", "The contact is gone.")
        val found = reached("contact_id = ?", arrayOf(id))[id]
        return ContactsContact(name, found?.first.orEmpty(), found?.second.orEmpty())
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

    override suspend fun all(): ContactsEvent {
        may()
        return aside {
            val reached = reached(null, null)
            val found = ArrayList<ContactsContact>()
            context.contentResolver.query(ContactsContract.Contacts.CONTENT_URI, arrayOf("_id", "display_name"), null, null, "sort_key")?.use {
                while (it.moveToNext()) {
                    val of = reached[it.getString(0)]
                    found.add(ContactsContact(it.getString(1) ?: "", of?.first.orEmpty(), of?.second.orEmpty()))
                }
            }
            ContactsEvent.All(found)
        }
    }
}
