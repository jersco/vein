import UIKit

/// Text input that needs UIKit: many lines with selection, spelling and dictation, and passwords with AutoFill.
final class TextPlugin: Plugin {
    override func view(_ kind: String) -> NativeView? {
        switch kind {
        case "editor": TextEditor()
        case "secure": SecureField()
        default: nil
        }
    }
}

/// Keeps the app's text and the view's in step. The app hears every change and answers with the text it kept, by
/// which time the person may have typed on: an answer to an older change must not undo that.
private struct Echo {
    private var said: [String] = []
    mutating func say(_ text: String) { said.append(text); if said.count > 64 { said.removeFirst() } }
    /// Whether the app chose this text itself.
    mutating func isNew(_ text: String) -> Bool {
        guard let i = said.firstIndex(of: text) else { said = []; return true }
        said.removeFirst(i + 1)
        return false
    }
}

/// The editor's own view. While a list is open at the caret, a hardware keyboard's keys go to the list first.
private final class Typed: UITextView {
    var listed: ((Int) -> Void)?
    /// A styled editor's keys: Tab, Shift+Tab, Command+B, I and K, numbered as `vein.EditorKey` is.
    var commanded: ((Int) -> Void)?
    /// Escape lets the next Tab leave the editor.
    private var escaped = false
    private static let commands: [(String, UIKeyModifierFlags)] = [("\t", []), ("\t", .shift), ("b", .command), ("i", .command), ("k", .command)]
    override var keyCommands: [UIKeyCommand]? {
        // While an input method composes, every key is its own.
        guard markedTextRange == nil else { return super.keyCommands }
        var all = super.keyCommands ?? []
        func add(_ input: String, _ flags: UIKeyModifierFlags, _ action: Selector) {
            let command = UIKeyCommand(input: input, modifierFlags: flags, action: action)
            command.wantsPriorityOverSystemBehavior = true
            all.append(command)
        }
        if commanded != nil {
            for (input, flags) in Self.commands where input != "\t" || (!escaped && listed == nil) { add(input, flags, #selector(command(_:))) }
            add(UIKeyCommand.inputEscape, [], #selector(leave))
        }
        if listed != nil {
            for key in [UIKeyCommand.inputUpArrow, UIKeyCommand.inputDownArrow, "\r", UIKeyCommand.inputEscape, "\t"] { add(key, [], #selector(take(_:))) }
        }
        return all
    }
    @objc private func leave() { escaped = true }
    @objc private func command(_ command: UIKeyCommand) {
        if let which = Self.commands.firstIndex(where: { $0.0 == command.input && $0.1 == command.modifierFlags }) { commanded?(which) }
    }
    override func insertText(_ text: String) { escaped = false; super.insertText(text) }
    @objc private func take(_ command: UIKeyCommand) {
        let keys = [UIKeyCommand.inputUpArrow, UIKeyCommand.inputDownArrow, "\r", UIKeyCommand.inputEscape, "\t"]
        if let which = keys.firstIndex(of: command.input ?? "") { listed?(which) }
    }
}

private final class TextEditor: NativeView, UITextViewDelegate {
    private let input = Typed(), hint = UILabel()
    private var echo = Echo(), begins = false, behind = UIColor.clear
    /// Whether the app asks where the caret is, what it was last told, and the number of the last caret it set.
    private var asked = false, told: Data?, serial = 0
    private let looks = EditorLooks()
    /// A Return, or words going over a selection: said once they are in.
    private var entering: (from: Int, count: Int, under: String)?
    /// The words as they were when nothing was composed last, and what the app chose while something is.
    private var settled = ""
    private var waiting: [(base: String, theirs: String, heard: Int)] = []
    /// The words' own font and colour: set again, they would wipe every look.
    private var font = UIFont.systemFont(ofSize: 17), color = UIColor.label
    override var passesScroll: Bool { true }

    override init(frame: CGRect) {
        super.init(frame: frame)
        input.delegate = self
        input.backgroundColor = .clear
        input.adjustsFontForContentSizeCategory = false
        input.textContainer.lineFragmentPadding = 0
        hint.numberOfLines = 0
        addSubview(input)
        addSubview(hint)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func update(_ r: PacketReader) {
        let text = r.text()
        hint.text = r.text()
        input.accessibilityLabel = hint.text
        let wanted = UIFont.systemFont(ofSize: r.num()), ink = r.color()
        if wanted != font || ink != color || hint.font != font {
            font = wanted
            color = ink
            input.font = font
            input.textColor = color
            hint.font = font
            looks.forget()
        }
        hint.textColor = r.color()
        input.tintColor = r.color()
        behind = r.color()
        overChanged()
        let side = r.num()
        input.textContainerInset = UIEdgeInsets(top: 12, left: side, bottom: 12, right: side)
        input.isEditable = !r.flag()
        let begin = r.flag()
        if begin != begins { begins = begin; takeKeyboard() }
        let key: UIReturnKeyType = r.flag() ? .send : .default
        if input.returnKeyType != key { input.returnKeyType = key; input.reloadInputViews() }
        let asks = r.flag(), claimed = r.flag(), number = r.int(), units = r.int()
        let styled = EditorLooks.read(r)
        // A new caret to set means the app chose these words, whatever was typed before.
        let chosen = number != 0 && number != serial
        if chosen { input.unmarkText() }
        // A styled editor counts instead: its app is sent the same words again whenever only their looks change.
        let takes = if let styled { chosen || styled.heard >= looks.said } else { echo.isNew(text) || chosen }
        // Undo is of what the person did: in words the app chose, the old steps would put back other words.
        if takes {
            if input.markedTextRange == nil { if text != input.text { put(text, keeping: styled != nil) } }
            // Put in now, the app's words would move what is being composed.
            else if let styled { hold(text, heard: styled.heard) }
        }
        input.listed = claimed ? { [weak self] which in self?.say("key") { $0.int(which) } } : nil
        // The words of this frame are in: the caret the app sets goes in with them.
        if chosen {
            serial = number
            input.selectedRange = NSRange(location: min(units, input.text.utf16.count), length: 0)
            input.scrollRangeToVisible(input.selectedRange)
        }
        if asks != asked { asked = asks; told = nil }
        hint.isHidden = !input.text.isEmpty
        if let styled {
            input.commanded = { [weak self] which in self?.say("command") { $0.int(which) } }
            looks.take(styled, words: text, in: input, font: font, color: color, say: { self.say($0, $1) }, type: type)
            looks.tell(input, say: { self.say($0, $1) })
        }
        setNeedsLayout()
        tellCaret()
    }
    /// Types an edit of the app's as the keyboard would, so that the editor's undo holds it.
    private func type(_ edit: EditorLooks.Edit, of words: String) {
        // Once the update is over: typed now, the app would answer while the update is still going on.
        DispatchQueue.main.async { [weak self] in self?.typeNow(edit, of: words) }
    }
    private func typeNow(_ edit: EditorLooks.Edit, of words: String) {
        // The edit is of the words that came with it: typed on since, it moves past that, or gives way.
        guard let edit = EditorLooks.edited(edit, of: words, into: input.text, at: input.selectedRange) else { return }
        if edit.undo { input.undoManager?.undo(); textViewDidChange(input); return }
        guard edit.to <= input.textStorage.length else { return }
        // `replace`, not `insertText`: typed text joins the typing before it in one undo step, and this is a step of its own.
        guard let from = input.position(from: input.beginningOfDocument, offset: edit.from),
              let to = input.position(from: from, offset: edit.to - edit.from),
              let range = input.textRange(from: from, to: to) else { return }
        input.replace(range, withText: edit.words)
        let length = input.textStorage.length
        input.selectedRange = NSRange(location: min(edit.start, length), length: max(0, min(edit.end, length) - min(edit.start, length)))
        textViewDidChange(input)
    }
    /// Puts the app's words in. Undo is of what the person did: in words the app chose, the old steps would put back
    /// other words. A styled editor's caret stays by the words it was at.
    private func put(_ text: String, keeping: Bool, stays: Bool = false) {
        let was: String = input.text, at = input.selectedRange
        input.text = text
        input.undoManager?.removeAllActions()
        looks.forget()
        settled = text
        guard keeping else { return }
        let from = moved(at.location, from: was, to: text, stays: stays), to = moved(at.location + at.length, from: was, to: text, stays: stays)
        input.selectedRange = NSRange(location: from, length: to - from)
    }
    /// Keeps the app's words for after composing. A frame made of the same report as the last takes its place: it
    /// holds what that one did. A later one leaves out what collides with what was typed since.
    private func hold(_ text: String, heard: Int) {
        let now: String = input.text
        waiting.removeAll { carried($0.base, $0.theirs, now) == nil }
        if let last = waiting.indices.last, waiting[last].heard == heard { waiting[last].theirs = text }
        else { waiting.append((now, text, heard)) }
    }
    /// Once nothing is composed: the app's words that came meanwhile go in around what was.
    private func carry() {
        guard input.markedTextRange == nil else { return }
        defer { settled = input.text }
        guard !waiting.isEmpty else { return }
        let came = waiting
        waiting = []
        var now: String = input.text
        for (base, theirs, _) in came { now = carried(base, theirs, now) ?? carried(settled, theirs, now) ?? now }
        if now != input.text { put(now, keeping: true, stays: true) }
    }
    /// Says where the caret is, once what is changing it is over, to an app that asks and when it is news.
    private func tellCaret() {
        guard asked else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.asked else { return }
            var line = CGRect.zero
            var has = self.input.isFirstResponder && self.input.selectedRange.length == 0
            if has, let at = self.input.selectedTextRange?.start {
                line = self.input.convert(self.input.caretRect(for: at), to: self)
            } else { has = false }
            var out = PacketWriter()
            out.flag(has)
            out.text(has ? self.input.text : "")
            out.int(has ? self.input.selectedRange.location : 0)
            out.num(line.minX)
            out.num(line.minY)
            out.num(line.height)
            if out.bytes == self.told { return }
            self.told = out.bytes
            self.say("caret") { $0.raw(out.bytes) }
        }
    }
    override func drive(_ what: String, _ words: String) {
        if !input.isFirstResponder { input.becomeFirstResponder() }
        guard what != "focus", input.isEditable else { return }
        let typed = what == "enter" ? "\n" : words
        let at = what == "type" ? NSRange(location: 0, length: input.textStorage.length) : input.selectedRange
        // As the keyboard does: Return may send, or choose from an open list.
        guard textView(input, shouldChangeTextIn: at, replacementText: typed) else { return }
        guard let from = input.position(from: input.beginningOfDocument, offset: at.location),
              let to = input.position(from: from, offset: at.length), let range = input.textRange(from: from, to: to) else { return }
        // All of it anew is not words going over a selection, and what of it stays the same has lost its looks.
        if what == "type" { entering = nil; looks.forget() }
        // The text view may tell its delegate of this by itself. Told a second time, the app would take it that the person
        // had typed on, and drop the edit it was about to make, such as a list's next bullet.
        let told = looks.said
        input.replace(range, withText: typed)
        input.selectedRange = NSRange(location: at.location + typed.utf16.count, length: 0)
        if looks.said == told { textViewDidChange(input) }
    }
    /// On top, what Blood draws under the words shows. Behind, its color stands in for that.
    override func overChanged() { backgroundColor = isOver ? .clear : behind }
    override func layoutSubviews() {
        super.layoutSubviews()
        input.frame = bounds
        let pad = input.textContainerInset
        let size = hint.sizeThatFits(CGSize(width: bounds.width - pad.left - pad.right, height: .greatestFiniteMagnitude))
        hint.frame = CGRect(origin: CGPoint(x: pad.left, y: pad.top), size: size)
        // A text that fits leaves the drag to the page.
        input.isScrollEnabled = input.sizeThatFits(CGSize(width: bounds.width, height: .greatestFiniteMagnitude)).height > bounds.height + 1
        tellCaret()
    }
    override func didMoveToWindow() { super.didMoveToWindow(); takeKeyboard() }
    /// Once it is on screen: a view that is not cannot have the keyboard.
    private func takeKeyboard() {
        guard begins, window != nil else { return }
        DispatchQueue.main.async { [weak self] in self?.input.becomeFirstResponder() }
    }
    func textViewDidBeginEditing(_ view: UITextView) { say("focus"); tellCaret() }
    func textViewDidEndEditing(_ view: UITextView) { say("blur"); tellCaret() }
    func textViewDidChangeSelection(_ view: UITextView) {
        // A composition can end with no change of the words.
        if !waiting.isEmpty, view.markedTextRange == nil { textViewDidChange(view) }
        tellCaret()
        looks.tell(input, say: { self.say($0, $1) })
    }
    func scrollViewDidScroll(_ scroll: UIScrollView) { tellCaret() }
    /// Where Return sends, the line break typed by itself is the app's news and never the field's text: with nothing
    /// to send, the app's words would not change and the break would stay.
    func textView(_ view: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        entering = nil
        // The on-screen keyboard's Return goes to an open list, before it sends or breaks the line.
        if let listed = input.listed, view.markedTextRange == nil, text == "\n" || text == "\t" {
            listed(text == "\n" ? 2 : 4)
            return false
        }
        if input.commanded != nil, view.markedTextRange == nil, text == "\n" || (range.length > 0 && text.utf16.count > 1) {
            entering = (range.location, text.utf16.count, (view.text as NSString).substring(with: range))
        }
        guard view.returnKeyType == .send, text == "\n" else { return true }
        let typed = (view.text as NSString).replacingCharacters(in: range, with: text)
        say("text") { $0.text(typed) }
        return false
    }
    func textViewDidChange(_ view: UITextView) {
        carry()
        hint.isHidden = !view.text.isEmpty
        setNeedsLayout()
        echo.say(view.text)
        looks.said += 1
        say("text") { $0.text(view.text) }
        if let entered = entering {
            entering = nil
            say("entered") { $0.text(view.text); $0.int(entered.from); $0.int(entered.from + entered.count); $0.text(entered.under) }
        }
        looks.settle(in: input, font: font, color: color, say: { self.say($0, $1) }, type: type)
    }
}

private final class SecureField: NativeView, UITextFieldDelegate {
    private let input = UITextField()
    private var echo = Echo(), pad: CGFloat = 0
    override var passesScroll: Bool { true }

    override init(frame: CGRect) {
        super.init(frame: frame)
        input.isSecureTextEntry = true
        input.autocorrectionType = .no
        input.autocapitalizationType = .none
        input.returnKeyType = .done
        input.delegate = self
        input.addAction(UIAction { [unowned self] _ in changed() }, for: .editingChanged)
        addSubview(input)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func update(_ r: PacketReader) {
        let text = r.text(), words = r.text()
        input.font = .systemFont(ofSize: r.num())
        input.textColor = r.color()
        input.attributedPlaceholder = NSAttributedString(string: words, attributes: [.foregroundColor: r.color()])
        input.tintColor = r.color()
        backgroundColor = r.color()
        pad = r.num()
        input.textContentType = r.flag() ? .newPassword : .password
        if echo.isNew(text), text != input.text { input.text = text }
        setNeedsLayout()
    }
    override func layoutSubviews() { super.layoutSubviews(); input.frame = bounds.insetBy(dx: pad, dy: 0) }
    private func changed() { echo.say(input.text ?? ""); say("text") { $0.text(input.text ?? "") } }
    override func drive(_ what: String, _ words: String) {
        if !input.isFirstResponder { input.becomeFirstResponder() }
        if what == "enter" { _ = textFieldShouldReturn(input) }
        if what == "type" { input.text = words; changed() }
        if what == "write" { input.text = (input.text ?? "") + words; changed() }
    }
    func textFieldDidBeginEditing(_ field: UITextField) { say("focus") }
    func textFieldDidEndEditing(_ field: UITextField) { say("blur") }
    func textFieldShouldReturn(_ field: UITextField) -> Bool { field.resignFirstResponder(); say("done"); return false }
}
