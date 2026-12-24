package blood

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Rect
import android.text.Editable
import android.text.InputType
import android.text.TextWatcher
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputConnection
import android.view.inputmethod.InputConnectionWrapper
import android.view.inputmethod.InputMethodManager
import android.widget.EditText

/** Text input that needs Android's own: many lines with selection and spelling, and passwords with autofill. */
class TextModule : Module() {
    override fun view(kind: String) = when (kind) { "editor" -> TextInput(this, false); "secure" -> TextInput(this, true); else -> null }
}

/**
 * Keeps the app's text and the view's in step. The app hears every change and answers with the text it kept, by which time
 * the person may have typed on: an answer to an older change must not undo that.
 */
private class Echo {
    private val said = ArrayDeque<String>()
    fun say(text: String) { said.addLast(text); if (said.size > 64) said.removeFirst() }
    /** Whether the app chose this text itself. */
    fun isNew(text: String): Boolean {
        val i = said.indexOf(text)
        if (i < 0) said.clear() else repeat(i + 1) { said.removeFirst() }
        return i < 0
    }
}

@SuppressLint("ViewConstructor")
class TextInput(module: Module, private val secret: Boolean) : NativeView(module), TextWatcher {
    private val input = Typed(context)
    private val echo = Echo()
    private var putting = false
    private var begins = false
    /** Whether the app asks where the caret is, what it was last told, and the number of the last caret it set. */
    private var asked = false
    private var told: String? = null
    private var serial = 0
    override val passesScroll get() = true

    init {
        input.background = null
        input.includeFontPadding = false
        input.inputType = if (secret) InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            else InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES or InputType.TYPE_TEXT_FLAG_AUTO_CORRECT
        input.gravity = if (secret) Gravity.CENTER_VERTICAL or Gravity.START else Gravity.TOP or Gravity.START
        input.imeOptions = EditorInfo.IME_FLAG_NO_FULLSCREEN or (if (secret) EditorInfo.IME_ACTION_DONE else 0)
        input.addTextChangedListener(this)
        input.setOnFocusChangeListener { _, on ->
            if (on) { say("focus"); module.native.view.later.postDelayed({ module.native.views.reveal() }, 350) }
            // The keyboard goes when no other field takes over, however the focus was lost.
            else module.native.view.later.post { if (module.native.view.activity.currentFocus?.onCheckIsTextEditor() != true) context.getSystemService(InputMethodManager::class.java).hideSoftInputFromWindow(module.native.view.windowToken, 0) }
        }
        input.setOnEditorActionListener { _, action, _ ->
            if (!secret || action != EditorInfo.IME_ACTION_DONE) return@setOnEditorActionListener false
            context.getSystemService(InputMethodManager::class.java).hideSoftInputFromWindow(windowToken, 0)
            module.native.view.requestFocus()
            say("done")
            true
        }
        addView(input, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }
    override fun update(r: Reads) {
        val text = r.text()
        input.hint = r.text()
        input.setTextSize(TypedValue.COMPLEX_UNIT_PX, (r.num() * scale).toFloat())
        input.setTextColor(r.color())
        input.setHintTextColor(r.color())
        val tint = r.color()
        input.highlightColor = tint and 0xFFFFFF or (0x40 shl 24)
        input.textCursorDrawable?.setTint(tint)
        input.textSelectHandle?.setTint(tint)
        input.textSelectHandleLeft?.setTint(tint)
        input.textSelectHandleRight?.setTint(tint)
        val behind = r.color()
        setBackgroundColor(if (over) 0 else behind)
        val side = (r.num() * scale).toInt(); val top = if (secret) 0 else (12 * scale).toInt()
        input.setPadding(side, top, side, top)
        val flag = r.flag()
        if (secret) input.setAutofillHints(if (flag) "newPassword" else "password") else { input.isFocusable = !flag; input.isFocusableInTouchMode = !flag }
        val begin = r.flag()
        if (begin && !begins) post { if (isAttachedToWindow && input.requestFocus()) context.getSystemService(InputMethodManager::class.java).showSoftInput(input, 0) }
        begins = begin
        r.flag() // Android's keyboards show Return in a field of many lines, whatever it does.
        val asks = r.flag(); val claimed = r.flag(); val number = r.int(); val units = r.int()
        // A new caret to set means the app chose these words, whatever was typed before.
        val chosen = number != 0 && number != serial
        if ((echo.isNew(text) || chosen) && text != input.text.toString()) { putting = true; input.setText(text); input.setSelection(text.length); putting = false }
        input.listed = if (claimed) { which -> say("key") { int(which) } } else null
        if (chosen) { serial = number; input.setSelection(units.coerceIn(0, input.length())) }
        if (asks != asked) { asked = asks; told = null }
        tellCaret()
    }
    /** Says where the caret is, once what is changing it is over, to an app that asks and when it is news. */
    private fun tellCaret() {
        if (!asked) return
        input.post {
            if (!asked) return@post
            val at = input.selectionStart
            val layout = input.layout
            val has = input.isFocused && at >= 0 && at == input.selectionEnd && layout != null
            var x = 0f; var y = 0f; var h = 0f
            if (has) {
                val line = layout!!.getLineForOffset(at)
                x = layout.getPrimaryHorizontal(at) + input.totalPaddingLeft - input.scrollX
                y = (layout.getLineTop(line) + input.totalPaddingTop - input.scrollY).toFloat()
                h = (layout.getLineBottom(line) - layout.getLineTop(line)).toFloat()
            }
            val words = if (has) input.text.toString() else ""
            val now = "$has $at $x $y $h $words"
            if (now == told) return@post
            told = now
            say("caret") { flag(has); text(words); int(if (has) at else 0); num(x / scale); num(y / scale); num(h / scale) }
        }
    }

    /** The editor's own view. While a list is open at the caret, the list's keys do not reach the words. */
    private inner class Typed(context: Context) : EditText(context) {
        var listed: ((Int) -> Unit)? = null
        override fun onSelectionChanged(from: Int, to: Int) { super.onSelectionChanged(from, to); if (isAttachedToWindow) tellCaret() }
        override fun onFocusChanged(on: Boolean, direction: Int, from: Rect?) { super.onFocusChanged(on, direction, from); tellCaret() }
        override fun onScrollChanged(x: Int, y: Int, oldX: Int, oldY: Int) { super.onScrollChanged(x, y, oldX, oldY); tellCaret() }
        /** A hardware keyboard's keys, after the input method had its turn with them. */
        override fun onKeyDown(code: Int, event: KeyEvent): Boolean {
            val which = when (code) {
                KeyEvent.KEYCODE_DPAD_UP -> 0; KeyEvent.KEYCODE_DPAD_DOWN -> 1; KeyEvent.KEYCODE_ENTER, KeyEvent.KEYCODE_NUMPAD_ENTER -> 2
                KeyEvent.KEYCODE_ESCAPE -> 3; KeyEvent.KEYCODE_TAB -> 4; else -> -1
            }
            val take = listed
            if (take == null || which < 0 || !event.hasNoModifiers()) return super.onKeyDown(code, event)
            take(which)
            return true
        }
        /** The on-screen keyboard types its Return as a line break. One that only ends a word being composed is not typed. */
        override fun onCreateInputConnection(info: EditorInfo): InputConnection? {
            val under = super.onCreateInputConnection(info) ?: return null
            return object : InputConnectionWrapper(under, false) {
                override fun commitText(typed: CharSequence, cursor: Int): Boolean {
                    val take = listed
                    if (take != null && (typed.toString() == "\n" || typed.toString() == "\t")) { take(if (typed[0] == '\n') 2 else 4); return true }
                    return super.commitText(typed, cursor)
                }
            }
        }
    }
    override fun beforeTextChanged(s: CharSequence, a: Int, b: Int, c: Int) {}
    override fun onTextChanged(s: CharSequence, a: Int, b: Int, c: Int) {}
    override fun afterTextChanged(s: Editable) { if (!putting) { val text = s.toString(); echo.say(text); say("text") { text(text) } } }
}
