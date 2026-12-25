package blood

import android.Manifest
import android.content.Intent
import android.provider.ContactsContract
import android.provider.ContactsContract.CommonDataKinds.Email
import android.provider.ContactsContract.CommonDataKinds.Phone
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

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

    // Reading the numbers of a contact the person picked needs no permission. Reading all that is known about them does.
    override suspend fun pick(): ContactsEvent {
        may()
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
            ContactsEvent.Picked(ContactsContact(name, found?.first.orEmpty(), found?.second.orEmpty()))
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
