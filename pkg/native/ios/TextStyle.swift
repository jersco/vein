import UIKit

// The app's words and edits are changes to the words it had. A host that has typed since carries them past what was
// typed; where both changed one place, what was typed stays. Places are UTF-16 units.

/// The one stretch of `was`, from `a` to before `b`, that `now` has `words` in place of.
private func hunk(_ was: [UInt16], _ now: [UInt16]) -> (a: Int, b: Int, words: [UInt16]) {
    var head = 0, tail = 0
    let least = min(was.count, now.count)
    while head < least, was[head] == now[head] { head += 1 }
    while tail < least - head, was[was.count - 1 - tail] == now[now.count - 1 - tail] { tail += 1 }
    return (head, was.count - tail, Array(now[head..<now.count - tail]))
}

/// Where the place `at` in `was` is in `now`: after what was put in at it, unless the place `stays`.
func moved(_ at: Int, from was: String, to now: String, stays: Bool = false) -> Int {
    let old = Array(was.utf16), new = Array(now.utf16), h = hunk(old, new)
    if stays, at <= h.a { return at }
    return at >= h.b ? at + new.count - old.count : at <= h.a ? at : min(at, h.a + h.words.count)
}

/// The app's words, `theirs`, made of `base`, with what `mine` made of it too; nil where both changed one place.
func carried(_ base: String, _ theirs: String, _ mine: String) -> String? {
    let was = Array(base.utf16), t = hunk(was, Array(theirs.utf16)), m = hunk(was, Array(mine.utf16))
    let out: [UInt16]
    func kept(_ from: Int, _ to: Int) -> [UInt16] { Array(was[from..<to]) }
    // Both put words in at one place: what was typed comes first.
    if m.b <= t.a { out = kept(0, m.a) + m.words + kept(m.b, t.a) + t.words + kept(t.b, was.count) }
    else if t.b <= m.a { out = kept(0, t.a) + t.words + kept(t.b, m.a) + m.words + kept(m.b, was.count) }
    else { return nil }
    return String(decoding: out, as: UTF16.self)
}

/// The looks `native.view` gives an editor's words, an edit of the app's that the editor types, and what is selected:
/// see pkg/ui/ext/styled.blood. Only attributes change: the words are never put in again, so undo, autocorrect, dictation,
/// the input method and the selection stay as they were.
@MainActor final class EditorLooks {
    struct Run { var from, to: Int; let face: UInt8; let size: Double; let marks: UInt8; let ink: UIColor? }
    struct Edit { let serial, from, to: Int; let words: String; let start, end: Int; let undo: Bool }
    struct Looks { let gen, base: Int; var from, to: Int; var runs: [Run]; let edit: Edit?; let selects: Bool; let heard: Int }

    /// The app's edit `x` of `base` as one of `mine`, where `at` is selected; nil when it has to be dropped.
    static func edited(_ x: Edit, of base: String, into mine: String, at: NSRange) -> Edit? {
        let was = Array(base.utf16), now = Array(mine.utf16)
        if was == now { return x }
        if x.undo { return nil }
        let m = hunk(was, now)
        if x.to > m.a && x.from < m.b { return nil }
        let by = x.to <= m.a ? 0 : now.count - was.count, from = x.from + by, to = x.to + by, length = x.words.utf16.count
        // The person has gone on: the caret stays theirs.
        func after(_ c: Int) -> Int { c >= to ? c + length - (to - from) : c <= from ? c : from + length }
        return Edit(serial: x.serial, from: from, to: to, words: x.words, start: after(at.location), end: after(at.location + at.length), undo: false)
    }

    private var gen = 0, serial = 0, told = ""
    /// Looks that came while an input method composed, in order, each with the words the app had for it.
    private var held: [(looks: Looks, words: String)] = []
    /// How many times the editor has said its words. An app that has heard fewer sends words older than these.
    var said = 0
    /// Whether this editor has looks at all.
    private(set) var on = false
    private var selects = false

    /// What follows an editor's other arguments; nil when the app gave it none.
    static func read(_ r: PacketReader) -> Looks? {
        guard r.flag() else { return nil }
        let gen = r.int(), base = r.int(), from = r.int(), to = r.int()
        let runs: [Run] = r.list {
            let from = r.int(), to = r.int(), face = r.byte(), size = r.num(), marks = r.byte()
            let ink: UIColor? = r.flag() ? r.color() : nil
            return Run(from: from, to: to, face: face, size: size, marks: marks, ink: ink)
        }
        let edit: Edit? = r.flag() ? Edit(serial: r.int(), from: r.int(), to: r.int(), words: r.text(), start: r.int(), end: r.int(), undo: r.flag()) : nil
        let selects = r.flag()
        return Looks(gen: gen, base: base, from: from, to: to, runs: runs, edit: edit, selects: selects, heard: r.int())
    }

    /// The words lost their looks, as when the app put others in.
    func forget() { gen = 0; held = [] }

    /// Puts `looks`, which came with `words` as the app had them, on the words the view has now. `type` types an edit of
    /// the app's the way the person's own typing goes in.
    func take(_ looks: Looks, words: String, in view: UITextView, font: UIFont, color: UIColor, say: (String, (inout PacketWriter) -> Void) -> Void, type: (Edit, String) -> Void) {
        on = true
        selects = looks.selects
        // While an input method composes, the words are its own.
        if view.markedTextRange != nil {
            if looks.base == 0 { held = [] }
            held.append((looks, words))
            if held.count > 48 { held = []; gen = 0 }
            return
        }
        put(looks, words: words, in: view, font: font, color: color, say: say, type: type)
    }

    private func put(_ looks: Looks, words: String, in view: UITextView, font: UIFont, color: UIColor, say: (String, (inout PacketWriter) -> Void) -> Void, type: (Edit, String) -> Void) {
        if looks.gen != gen {
            if looks.base == 0 || looks.base == gen {
                paint(looks, words: words, in: view, font: font, color: color)
                gen = looks.gen
            } else {
                gen = 0
                say("restyle") { _ in }
            }
        }
        if let edit = looks.edit, edit.serial != serial {
            serial = edit.serial
            if view.isEditable, edit.undo || edit.from <= edit.to { type(edit, words) }
        }
    }

    /// What was held while the input method composed, once it is done.
    func settle(in view: UITextView, font: UIFont, color: UIColor, say: (String, (inout PacketWriter) -> Void) -> Void, type: (Edit, String) -> Void) {
        guard !held.isEmpty, view.markedTextRange == nil else { return }
        let now = held
        held = []
        for (looks, words) in now { put(looks, words: words, in: view, font: font, color: color, say: say, type: type) }
    }

    /// Says what is selected, to an app that asks and when it is news.
    func tell(_ view: UITextView, say: (String, (inout PacketWriter) -> Void) -> Void) {
        guard on, selects, view.markedTextRange == nil, view.isFirstResponder else { return }
        let at = view.selectedRange, now = "\(at.location) \(at.length) \(view.text ?? "")"
        if now == told { return }
        told = now
        say("select") { $0.text(view.text); $0.int(at.location); $0.int(at.location + at.length) }
    }

    private func paint(_ looks: Looks, words: String, in view: UITextView, font: UIFont, color: UIColor) {
        let storage = view.textStorage
        // The person may have typed on since the app saw these words: places after the change move with it.
        let was = Array(words.utf16), now = Array(storage.string.utf16)
        var head = 0, tail = 0
        while head < min(was.count, now.count), was[head] == now[head] { head += 1 }
        while tail < min(was.count, now.count) - head, was[was.count - 1 - tail] == now[now.count - 1 - tail] { tail += 1 }
        let end = was.count - tail, delta = now.count - was.count
        func moved(_ x: Int) -> Int { min(max(x <= head ? x : x >= end ? x + delta : head, 0), storage.length) }
        let from = looks.base == 0 ? 0 : moved(looks.from), to = looks.base == 0 ? storage.length : moved(looks.to)
        let plain: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        storage.beginEditing()
        if to > from { storage.setAttributes(plain, range: NSRange(location: from, length: to - from)) }
        for run in looks.runs {
            let a = moved(run.from), b = moved(run.to)
            guard b > a else { continue }
            var set: [NSAttributedString.Key: Any] = [.font: face(run, of: font)]
            if let ink = run.ink { set[.foregroundColor] = ink }
            if run.marks & 1 != 0 { set[.strikethroughStyle] = NSUnderlineStyle.single.rawValue }
            if run.marks & 2 != 0 { set[.underlineStyle] = NSUnderlineStyle.single.rawValue }
            if run.marks & 4 != 0 { set[.backgroundColor] = color.withAlphaComponent(0.08) }
            storage.addAttributes(set, range: NSRange(location: a, length: b - a))
        }
        storage.endEditing()
        view.typingAttributes = plain
    }

    private func face(_ run: Run, of font: UIFont) -> UIFont {
        let size = font.pointSize * CGFloat(run.size)
        if run.face == 4 { return .monospacedSystemFont(ofSize: size, weight: .regular) }
        let base = UIFont.systemFont(ofSize: size, weight: run.face == 1 || run.face == 3 ? .bold : .regular)
        if run.face < 2 { return base }
        let traits = base.fontDescriptor.symbolicTraits.union(.traitItalic)
        return base.fontDescriptor.withSymbolicTraits(traits).map { UIFont(descriptor: $0, size: size) } ?? base
    }
}
