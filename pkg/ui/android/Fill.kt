package blood

import android.graphics.Rect
import android.text.InputType
import android.util.SparseArray
import android.view.View
import android.view.ViewStructure
import android.view.autofill.AutofillManager
import android.view.autofill.AutofillValue
import android.view.inputmethod.EditorInfo

/** A field of the form being typed in, as Blood's input nodes tell of it: its place in points, and its `keys`. */
internal class Asked(val id: Long, val x: Float, val y: Float, val w: Float, val h: Float, val label: String, val value: String, val keys: Int) {
    val content = keys and 31
    private val returns = keys shr 5 and 7
    val focused = keys and 32768 != 0

    /** The word on the keyboard's Return key. */
    val action get() = intArrayOf(EditorInfo.IME_ACTION_DONE, EditorInfo.IME_ACTION_NEXT, EditorInfo.IME_ACTION_GO, EditorInfo.IME_ACTION_SEND, EditorInfo.IME_ACTION_SEARCH).getOrElse(returns) { EditorInfo.IME_ACTION_DONE }
    val secret get() = content == Password || content == NewPassword || content == CardCode

    /** Which keys the keyboard shows, and whether it may learn from what is typed. */
    val input: Int get() = when (content) {
        0 -> words or InputType.TYPE_TEXT_FLAG_AUTO_CORRECT or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
        1, 2, 3, 16 -> words or InputType.TYPE_TEXT_VARIATION_PERSON_NAME or InputType.TYPE_TEXT_FLAG_CAP_WORDS
        4 -> words or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS
        5 -> words or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
        Password, NewPassword -> words or InputType.TYPE_TEXT_VARIATION_PASSWORD or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
        8, 17, 20 -> InputType.TYPE_CLASS_NUMBER
        9 -> InputType.TYPE_CLASS_PHONE
        10, 11, 12, 13 -> words or InputType.TYPE_TEXT_VARIATION_POSTAL_ADDRESS or InputType.TYPE_TEXT_FLAG_CAP_WORDS
        14 -> words or InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
        15 -> words or InputType.TYPE_TEXT_FLAG_CAP_WORDS
        18 -> InputType.TYPE_CLASS_DATETIME or InputType.TYPE_DATETIME_VARIATION_DATE
        CardCode -> InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD
        21 -> InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
        22 -> words or InputType.TYPE_TEXT_VARIATION_URI
        24 -> InputType.TYPE_CLASS_DATETIME
        else -> words
    }

    /** What password managers and Android's own fill-in go by. */
    fun hints(account: Boolean): Array<String> = when (content) {
        1 -> arrayOf("personName", View.AUTOFILL_HINT_NAME)
        2 -> arrayOf("personGivenName")
        3 -> arrayOf("personFamilyName")
        // Beside a password, the address is what the account goes by.
        4 -> if (account) arrayOf(View.AUTOFILL_HINT_USERNAME, View.AUTOFILL_HINT_EMAIL_ADDRESS) else arrayOf(View.AUTOFILL_HINT_EMAIL_ADDRESS)
        5 -> arrayOf(View.AUTOFILL_HINT_USERNAME)
        Password -> arrayOf(View.AUTOFILL_HINT_PASSWORD)
        NewPassword -> arrayOf("newPassword")
        8 -> arrayOf("smsOTPCode")
        9 -> arrayOf("phoneNumber", View.AUTOFILL_HINT_PHONE)
        10 -> arrayOf("streetAddress", View.AUTOFILL_HINT_POSTAL_ADDRESS)
        11 -> arrayOf("extendedAddress")
        12 -> arrayOf("addressLocality")
        13 -> arrayOf("addressRegion")
        14 -> arrayOf(View.AUTOFILL_HINT_POSTAL_CODE)
        15 -> arrayOf("addressCountry")
        17 -> arrayOf(View.AUTOFILL_HINT_CREDIT_CARD_NUMBER)
        18 -> arrayOf(View.AUTOFILL_HINT_CREDIT_CARD_EXPIRATION_DATE)
        CardCode -> arrayOf(View.AUTOFILL_HINT_CREDIT_CARD_SECURITY_CODE)
        else -> emptyArray()
    }

    private companion object {
        const val Password = 6; const val NewPassword = 7; const val CardCode = 19
        const val words = InputType.TYPE_CLASS_TEXT
    }
}

/**
 * Android's fill-in. Blood paints every field, so the system is told of the form's fields as the parts of one view,
 * and what it fills in comes back through `filled`. [scale] is pixels to the point.
 */
internal class Fill(private val view: View, private val scale: () -> Float, private val put: (Long, String) -> Unit) {
    private val manager = view.context.getSystemService(AutofillManager::class.java)
    private var fields: List<Asked> = emptyList()
    /** The number each field has towards the system, which stays while the form does. */
    private val numbers = HashMap<Long, Int>()
    private var entered = 0
    /** What the event now being handled says is typed in. */
    private var told: List<Asked>? = null

    private fun number(id: Long) = numbers.getOrPut(id) { numbers.size + 1 }
    private fun bounds(f: Asked): Rect {
        val at = IntArray(2); view.getLocationOnScreen(at)
        val s = scale()
        return Rect(at[0] + (f.x * s).toInt(), at[1] + (f.y * s).toInt(), at[0] + ((f.x + f.w) * s).toInt(), at[1] + ((f.y + f.h) * s).toInt())
    }

    /** The fields of the form, as they are now. */
    fun tell(next: List<Asked>) { told = next }

    /**
     * An event has been handled. [gone]: a form that was sent has left the screen, so the system may offer to keep what
     * was typed. That comes first: the next screen may take the keyboard by itself, and its form would call it off.
     */
    fun settle(gone: Boolean) {
        if (gone) { manager?.commit(); fields = emptyList(); numbers.clear(); entered = 0 }
        val next = told ?: return
        told = null
        val before = fields
        // Another form: what was offered for the last one is off.
        if (before.isNotEmpty() && next.none { n -> before.any { it.id == n.id } }) { manager?.cancel(); numbers.clear(); entered = 0 }
        fields = next
        val focused = next.firstOrNull { it.focused } ?: return
        val vid = number(focused.id)
        if (vid != entered) { entered = vid; manager?.notifyViewEntered(view, vid, bounds(focused)) }
        for (f in next) if (before.firstOrNull { it.id == f.id }?.value.let { it != null && it != f.value }) manager?.notifyValueChanged(view, number(f.id), AutofillValue.forText(f.value))
    }

    /** The keyboard has left the form. */
    fun left() {
        if (entered != 0) manager?.notifyViewExited(view, entered)
        entered = 0
    }

    fun provide(structure: ViewStructure) {
        if (fields.isEmpty()) return
        val account = fields.any { it.content == 6 || it.content == 7 }
        val first = structure.addChildCount(fields.size)
        val s = scale()
        for ((i, f) in fields.withIndex()) {
            val child = structure.newChild(first + i)
            val vid = number(f.id)
            child.setAutofillId(structure.autofillId!!, vid)
            child.setId(vid, view.context.packageName, "id", f.label)
            child.setAutofillType(View.AUTOFILL_TYPE_TEXT)
            child.setAutofillHints(f.hints(account))
            child.setInputType(f.input)
            child.setAutofillValue(AutofillValue.forText(f.value))
            child.setDimens((f.x * s).toInt(), (f.y * s).toInt(), 0, 0, (f.w * s).toInt(), (f.h * s).toInt())
            child.setVisibility(View.VISIBLE)
            child.setHint(f.label)
            child.setFocused(f.focused)
            if (f.secret) child.setDataIsSensitive(true)
        }
    }

    fun filled(values: SparseArray<AutofillValue>) {
        for ((id, vid) in numbers.entries.toList()) {
            val value = values.get(vid) ?: continue
            if (value.isText) put(id, value.textValue.toString())
        }
    }
}
