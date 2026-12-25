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
import android.view.inputmethod.BaseInputConnection
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputConnection
import android.view.inputmethod.InputConnectionWrapper
import android.view.inputmethod.InputMethodManager
import android.widget.EditText

/** Text input that needs Android's own: many lines with selection and spelling, and passwords with autofill. */
class TextPlugin : Plugin() {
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
class TextInput(plugin: Plugin, private val secret: Boolean) : NativeView(plugin), TextWatcher {
    private val input = Typed(context)
    private val echo = Echo()
    private var putting = false
    private var begins = false
    /** Whether the app asks where the caret is, what it was last told, and the number of the last caret it set. */
    private var asked = false
    private var told: String? = null
    private var serial = 0
    private val looks = EditorLooks(input)
    /** A Return, or words going over a selection: said once they are in. */
    private class Entering(val from: Int, val length: Int, val under: String)
    private var entering: Entering? = null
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
            if (on) say("focus")
            // The keyboard goes when no other field takes over, however the focus was lost.
            else { say("blur"); plugin.native.view.later.post { if (plugin.native.view.activity.currentFocus?.onCheckIsTextEditor() != true) context.getSystemService(InputMethodManager::class.java).hideSoftInputFromWindow(plugin.native.view.windowToken, 0) } }
        }
        input.setOnEditorActionListener { _, action, _ ->
            if (!secret || action != EditorInfo.IME_ACTION_DONE) return@setOnEditorActionListener false
            context.getSystemService(InputMethodManager::class.java).hideSoftInputFromWindow(windowToken, 0)
            plugin.native.view.requestFocus()
            say("done")
            true
        }
        addView(input, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }
    override fun drive(what: String, words: String) {
        if (!input.isFocused && input.requestFocus()) context.getSystemService(InputMethodManager::class.java).showSoftInput(input, 0)
        if (what == "focus") return
        if (secret && what == "enter") { input.onEditorAction(EditorInfo.IME_ACTION_DONE); return }
        // One that only shows its words cannot have the keyboard.
        if (!input.isFocusable) return
        val typed = if (what == "enter") "\n" else words
        val take = input.listed
        if (take != null && typed == "\n") { take(2); return }
        // What of the words stays the same has lost its looks with the rest.
        if (what == "type") { looks.forget(); input.setText(typed); input.setSelection(input.length()) }
        else input.noting(what == "enter") { input.text.replace(minOf(input.selectionStart, input.selectionEnd).coerceAtLeast(0), maxOf(input.selectionStart, input.selectionEnd).coerceAtLeast(0), typed) }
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
        val styled = if (secret) null else EditorLooks.read(r)
        // A new caret to set means the app chose these words, whatever was typed before.
        val chosen = number != 0 && number != serial
        // A styled editor counts instead: its app is sent the same words again whenever only their looks change.
        val takes = if (styled != null) chosen || styled.heard >= looks.said else echo.isNew(text) || chosen
        if (takes && text != input.text.toString()) {
            // A styled editor's caret stays by the words it was at.
            val was = input.text.toString()
            // What the app puts after the word being composed leaves the caret with the word.
            val stays = looks.composing
            val from = if (styled != null) moved(input.selectionStart.coerceAtLeast(0), was, text, stays) else text.length
            val to = if (styled != null) moved(input.selectionEnd.coerceAtLeast(0), was, text, stays) else text.length
            putting = true; input.setText(text); input.setSelection(from, to); putting = false; looks.forget()
        }
        input.listed = if (claimed) { which -> say("key") { int(which) } } else null
        if (chosen) { serial = number; input.setSelection(units.coerceIn(0, input.length())) }
        if (asks != asked) { asked = asks; told = null }
        if (styled != null) {
            input.commanded = { which -> say("command") { int(which) } }
            // A tap on a button of the app's ends what the keyboard was composing, as a tap elsewhere would.
            if (looks.composing && looks.waiting(styled)) {
                BaseInputConnection.removeComposingSpans(input.text)
                context.getSystemService(InputMethodManager::class.java).restartInput(input)
            }
            looks.take(styled, text, ::say, ::type)
            looks.tell(::say)
        }
        tellCaret()
    }
    /** Types an edit of the app's as the keyboard would, so that the editor's undo holds it. */
    /** Once the update is over: typed during it, the app would answer while it is still going on. */
    private fun type(edit: EditorLooks.Edit, words: String) { input.post { typeNow(edit, words) } }
    private fun typeNow(x: EditorLooks.Edit, words: String) {
        // The edit is of the words that came with it: typed on since, it moves past that, or gives way.
        val edit = looks.edited(x, words) ?: return
        if (!edit.undo && edit.to > input.length()) return
        if (edit.undo) { input.onTextContextMenuItem(android.R.id.undo); return }
        input.text.replace(edit.from, edit.to, edit.words)
        val length = input.length()
        input.setSelection(edit.start.coerceIn(0, length), edit.end.coerceIn(0, length))
    }
    private fun settle() { if (looks.on) input.post { looks.settle(::say, ::type); looks.tell(::say) } }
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
        /** A styled editor's keys: Tab, Shift+Tab, Ctrl+B, I and K, numbered as `vein.EditorKey` is. */
        var commanded: ((Int) -> Unit)? = null
        /** Escape lets the next Tab leave the editor. */
        private var escaped = false
        // The selection is first set while the field is being made, before the outer class's own values are.
        override fun onSelectionChanged(from: Int, to: Int) { super.onSelectionChanged(from, to); if (isAttachedToWindow) { tellCaret(); looks.tell(::say); settle() } }
        /** A styled editor takes pasted words without their looks: the app gives words theirs. */
        override fun onTextContextMenuItem(id: Int): Boolean {
            if (commanded == null || id != android.R.id.paste) return super.onTextContextMenuItem(id)
            return noting(false) { super.onTextContextMenuItem(android.R.id.pasteAsPlainText) }
        }
        /** Runs `type`, and notes what it replaces when the app is to hear of it: a Return, or words over a selection. */
        fun <T> noting(breaks: Boolean, type: () -> T): T {
            val from = minOf(selectionStart, selectionEnd); val to = maxOf(selectionStart, selectionEnd)
            if (commanded != null && from >= 0 && (breaks || to > from)) entering = Entering(from, length(), text.substring(from, to))
            return type().also { entering = null }
        }
        override fun onFocusChanged(on: Boolean, direction: Int, from: Rect?) { super.onFocusChanged(on, direction, from); tellCaret() }
        override fun onScrollChanged(x: Int, y: Int, oldX: Int, oldY: Int) { super.onScrollChanged(x, y, oldX, oldY); tellCaret() }
        /** A hardware keyboard's keys, after the input method had its turn with them. */
        override fun onKeyDown(code: Int, event: KeyEvent): Boolean {
            val which = when (code) {
                KeyEvent.KEYCODE_DPAD_UP -> 0; KeyEvent.KEYCODE_DPAD_DOWN -> 1; KeyEvent.KEYCODE_ENTER, KeyEvent.KEYCODE_NUMPAD_ENTER -> 2
                KeyEvent.KEYCODE_ESCAPE -> 3; KeyEvent.KEYCODE_TAB -> 4; else -> -1
            }
            val take = listed
            if (take != null && which >= 0 && event.hasNoModifiers()) { take(which); return true }
            val command = commanded
            if (command != null) {
                val named = when {
                    code == KeyEvent.KEYCODE_TAB && !escaped && event.hasNoModifiers() -> 0
                    code == KeyEvent.KEYCODE_TAB && !escaped && event.hasModifiers(KeyEvent.META_SHIFT_ON) -> 1
                    !event.hasModifiers(KeyEvent.META_CTRL_ON) && !event.hasModifiers(KeyEvent.META_META_ON) -> -1
                    code == KeyEvent.KEYCODE_B -> 2
                    code == KeyEvent.KEYCODE_I -> 3
                    code == KeyEvent.KEYCODE_K -> 4
                    else -> -1
                }
                if (named >= 0) { command(named); return true }
                escaped = code == KeyEvent.KEYCODE_ESCAPE
            }
            if (code == KeyEvent.KEYCODE_ENTER || code == KeyEvent.KEYCODE_NUMPAD_ENTER) return noting(true) { super.onKeyDown(code, event) }
            return super.onKeyDown(code, event)
        }
        /** The on-screen keyboard types its Return as a line break. One that only ends a word being composed is not typed. */
        override fun onCreateInputConnection(info: EditorInfo): InputConnection? {
            val under = super.onCreateInputConnection(info) ?: return null
            return object : InputConnectionWrapper(under, false) {
                override fun commitText(typed: CharSequence, cursor: Int): Boolean {
                    val take = listed
                    if (take != null && (typed.toString() == "\n" || typed.toString() == "\t")) { take(if (typed[0] == '\n') 2 else 4); return true }
                    escaped = false
                    val breaks = typed.toString() == "\n"
                    val under = if (breaks || typed.length > 1) noting(breaks) { super.commitText(typed, cursor) } else super.commitText(typed, cursor)
                    return under.also { settle() }
                }
                override fun finishComposingText(): Boolean = super.finishComposingText().also { settle() }
            }
        }
    }
    override fun beforeTextChanged(s: CharSequence, a: Int, b: Int, c: Int) {}
    override fun onTextChanged(s: CharSequence, a: Int, b: Int, c: Int) {}
    override fun afterTextChanged(s: Editable) {
        if (putting) return
        val text = s.toString()
        echo.say(text)
        looks.said++
        say("text") { text(text) }
        entering?.let { e ->
            entering = null
            // What was entered takes the place of what was under, so the change of length says where it ends.
            val to = e.from + text.length - (e.length - e.under.length)
            if (to > e.from) say("entered") { text(text); int(e.from); int(to); text(e.under) }
        }
        settle()
    }
}
