package blood

import android.graphics.Typeface
import android.text.Editable
import android.text.Spanned
import android.text.style.AbsoluteSizeSpan
import android.text.style.BackgroundColorSpan
import android.text.style.ForegroundColorSpan
import android.text.style.StrikethroughSpan
import android.text.style.StyleSpan
import android.text.style.TypefaceSpan
import android.text.style.UnderlineSpan
import android.view.inputmethod.BaseInputConnection
import android.widget.EditText

// The app's words and edits are changes to the words it had. A host that has typed since carries them past what was
// typed; where both changed one place, what was typed stays. Places are UTF-16 units.

/** The one stretch of the words, from [a] to before [b], that the later ones have [length] units in place of. */
private class Hunk(val a: Int, val b: Int, val length: Int)

private fun hunk(was: CharSequence, now: CharSequence): Hunk {
    var head = 0
    var tail = 0
    val least = minOf(was.length, now.length)
    while (head < least && was[head] == now[head]) head++
    while (tail < least - head && was[was.length - 1 - tail] == now[now.length - 1 - tail]) tail++
    return Hunk(head, was.length - tail, now.length - tail - head)
}

/** Where the place [at] in [was] is in [now]: after what was put in at it, unless the place [stays]. */
fun moved(at: Int, was: CharSequence, now: CharSequence, stays: Boolean = false): Int {
    val h = hunk(was, now)
    if (stays && at <= h.a) return at
    return if (at >= h.b) at + now.length - was.length else if (at <= h.a) at else minOf(at, h.a + h.length)
}

/**
 * The looks `native.view` gives an editor's words, an edit of the app's that the editor types, and what is selected:
 * see pkg/ui/ext/styled.blood. Only spans change, and only the ones put here: the words are never put in again, so undo,
 * autocorrect, voice typing, the keyboard's own marks and the selection stay as they were.
 */
class EditorLooks(private val input: EditText) {
    class Run(val from: Int, val to: Int, val face: Int, val size: Double, val marks: Int, val ink: Int?)
    class Edit(val serial: Int, val from: Int, val to: Int, val words: String, val start: Int, val end: Int, val undo: Boolean)
    class Looks(val gen: Int, val base: Int, val from: Int, val to: Int, val runs: List<Run>, val edit: Edit?, val selects: Boolean, val heard: Int)

    /** What marks a span as one of these, so that no other is ever removed. */
    private interface Ours
    private class Size(px: Int) : AbsoluteSizeSpan(px), Ours
    private class Weight(style: Int) : StyleSpan(style), Ours
    private class Mono : TypefaceSpan("monospace"), Ours
    private class Ink(color: Int) : ForegroundColorSpan(color), Ours
    private class Plate(color: Int) : BackgroundColorSpan(color), Ours
    private class Struck : StrikethroughSpan(), Ours
    private class Under : UnderlineSpan(), Ours

    /** The app's edit [x] of [base] as one of the words now, or null when it has to be dropped. */
    fun edited(x: Edit, base: String): Edit? {
        val mine: CharSequence = input.text
        if (mine.toString() == base) return x
        if (x.undo) return null
        val m = hunk(base, mine)
        if (x.to > m.a && x.from < m.b) return null
        val by = if (x.to <= m.a) 0 else mine.length - base.length
        val from = x.from + by
        val to = x.to + by
        // The person has gone on: the caret stays theirs.
        fun after(c: Int) = if (c >= to) c + x.words.length - (to - from) else if (c <= from) c else from + x.words.length
        return Edit(x.serial, from, to, x.words, after(input.selectionStart), after(input.selectionEnd), false)
    }

    private var gen = 0
    private var serial = 0
    private var told = ""
    private var selects = false
    /** Looks that came while the keyboard composed, in order, each with the words the app had for it. */
    private val held = mutableListOf<Pair<Looks, String>>()
    /** How many times the field has said its words. An app that has heard fewer sends words older than these. */
    var said = 0
    /** Whether this editor has looks at all. */
    var on = false
        private set

    val composing: Boolean
        get() = BaseInputConnection.getComposingSpanStart(input.text).let { it >= 0 && it < BaseInputConnection.getComposingSpanEnd(input.text) }

    /** The words lost their looks, as when the app put others in. */
    fun forget() { gen = 0; held.clear() }

    /**
     * Puts [looks], which came with [words] as the app had them, on the words the field has now. [type] types an edit of
     * the app's the way the person's own typing goes in.
     */
    fun take(looks: Looks, words: String, say: (String, Writes.() -> Unit) -> Unit, type: (Edit, String) -> Unit) {
        on = true
        selects = looks.selects
        // While the keyboard composes, the words are its own.
        if (composing) {
            if (looks.base == 0) held.clear()
            held.add(looks to words)
            if (held.size > 48) { held.clear(); gen = 0 }
            return
        }
        put(looks, words, say, type)
    }

    /** What was held while the keyboard composed, once it is done. */
    fun settle(say: (String, Writes.() -> Unit) -> Unit, type: (Edit, String) -> Unit) {
        if (held.isEmpty() || composing) return
        val now = held.toList()
        held.clear()
        for ((looks, words) in now) put(looks, words, say, type)
    }

    /** The edit still to be typed, which a tap on a button asks for though the keyboard composes. */
    fun waiting(looks: Looks): Boolean = looks.edit != null && looks.edit.serial != serial

    private fun put(looks: Looks, words: String, say: (String, Writes.() -> Unit) -> Unit, type: (Edit, String) -> Unit) {
        if (looks.gen != gen) {
            if (looks.base == 0 || looks.base == gen) {
                paint(looks, words)
                gen = looks.gen
            } else {
                gen = 0
                say("restyle") {}
            }
        }
        val edit = looks.edit
        if (edit != null && edit.serial != serial) {
            serial = edit.serial
            if (input.isFocusable && (edit.undo || edit.from <= edit.to)) type(edit, words)
        }
    }

    /** Says what is selected, to an app that asks and when it is news. */
    fun tell(say: (String, Writes.() -> Unit) -> Unit) {
        val from = input.selectionStart
        val to = input.selectionEnd
        if (!on || !selects || !input.isFocused || from < 0 || to < 0) return
        val words = input.text.toString()
        val now = "$from $to $words"
        if (now == told) return
        told = now
        say("select") { text(words); int(minOf(from, to)); int(maxOf(from, to)) }
    }

    private fun paint(looks: Looks, was: String) {
        val text: Editable = input.text
        // The person may have typed on since the app saw these words: places after the change move with it.
        var head = 0
        var tail = 0
        val least = minOf(was.length, text.length)
        while (head < least && was[head] == text[head]) head++
        while (tail < least - head && was[was.length - 1 - tail] == text[text.length - 1 - tail]) tail++
        val end = was.length - tail
        val delta = text.length - was.length
        fun moved(x: Int) = (if (x <= head) x else if (x >= end) x + delta else head).coerceIn(0, text.length)
        val from = if (looks.base == 0) 0 else moved(looks.from)
        val to = if (looks.base == 0) text.length else moved(looks.to)
        for (span in text.getSpans(from, to, Ours::class.java)) {
            val a = text.getSpanStart(span)
            val b = text.getSpanEnd(span)
            // One that only touches the range stays.
            if (b > from && a < to || a == b) text.removeSpan(span)
        }
        val plate = input.currentTextColor and 0xFFFFFF or (0x14 shl 24)
        for (run in looks.runs) {
            val a = moved(run.from)
            val b = moved(run.to)
            if (b <= a) continue
            // A heading goes on growing as it is typed; words after bold or a mark are plain until the app says otherwise.
            val grows = if (run.size != 1.0) Spanned.SPAN_EXCLUSIVE_INCLUSIVE else Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
            fun put(span: Any) = text.setSpan(span, a, b, grows)
            if (run.size != 1.0) put(Size((input.textSize * run.size).toInt()))
            if (run.face == 1) put(Weight(Typeface.BOLD))
            if (run.face == 2) put(Weight(Typeface.ITALIC))
            if (run.face == 3) put(Weight(Typeface.BOLD_ITALIC))
            if (run.face == 4) put(Mono())
            if (run.ink != null) put(Ink(run.ink))
            if (run.marks and 1 != 0) put(Struck())
            if (run.marks and 2 != 0) put(Under())
            if (run.marks and 4 != 0) put(Plate(plate))
        }
    }

    companion object {
        /** What follows an editor's other arguments; null when the app gave it none. */
        fun read(r: Reads): Looks? {
            if (!r.flag()) return null
            val gen = r.int(); val base = r.int(); val from = r.int(); val to = r.int()
            val runs = r.list {
                val a = r.int(); val b = r.int(); val face = r.byte(); val size = r.num(); val marks = r.byte()
                Run(a, b, face, size, marks, if (r.flag()) r.color() else null)
            }
            val edit = if (r.flag()) Edit(r.int(), r.int(), r.int(), r.text(), r.int(), r.int(), r.flag()) else null
            return Looks(gen, base, from, to, runs, edit, r.flag(), r.int())
        }
    }
}
