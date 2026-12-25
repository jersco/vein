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
    override var keyCommands: [UIKeyCommand]? {
        // While an input method composes, every key is its own.
        guard listed != nil, markedTextRange == nil else { return super.keyCommands }
        let keys = [UIKeyCommand.inputUpArrow, UIKeyCommand.inputDownArrow, "\r", UIKeyCommand.inputEscape, "\t"]
        return (super.keyCommands ?? []) + keys.map { key in
            let command = UIKeyCommand(input: key, modifierFlags: [], action: #selector(take(_:)))
            command.wantsPriorityOverSystemBehavior = true
            return command
        }
    }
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
        let font = UIFont.systemFont(ofSize: r.num())
        if input.font != font { input.font = font; hint.font = font }
        input.textColor = r.color()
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
        // A new caret to set means the app chose these words, whatever was typed before.
        let chosen = number != 0 && number != serial
        if chosen { input.unmarkText() }
        if echo.isNew(text) || chosen, text != input.text, input.markedTextRange == nil { input.text = text }
        input.listed = claimed ? { [weak self] which in self?.say("key") { $0.int(which) } } : nil
        // The words of this frame are in: the caret the app sets goes in with them.
        if chosen {
            serial = number
            input.selectedRange = NSRange(location: min(units, input.text.utf16.count), length: 0)
            input.scrollRangeToVisible(input.selectedRange)
        }
        if asks != asked { asked = asks; told = nil }
        hint.isHidden = !input.text.isEmpty
        setNeedsLayout()
        tellCaret()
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
    func textViewDidChangeSelection(_ view: UITextView) { tellCaret() }
    func scrollViewDidScroll(_ scroll: UIScrollView) { tellCaret() }
    /// Where Return sends, the line break typed by itself is the app's news and never the field's text: with nothing
    /// to send, the app's words would not change and the break would stay.
    func textView(_ view: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        // The on-screen keyboard's Return goes to an open list, before it sends or breaks the line.
        if let listed = input.listed, view.markedTextRange == nil, text == "\n" || text == "\t" {
            listed(text == "\n" ? 2 : 4)
            return false
        }
        guard view.returnKeyType == .send, text == "\n" else { return true }
        let typed = (view.text as NSString).replacingCharacters(in: range, with: text)
        say("text") { $0.text(typed) }
        return false
    }
    func textViewDidChange(_ view: UITextView) {
        hint.isHidden = !view.text.isEmpty
        setNeedsLayout()
        echo.say(view.text)
        say("text") { $0.text(view.text) }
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
    func textFieldDidBeginEditing(_ field: UITextField) { say("focus") }
    func textFieldDidEndEditing(_ field: UITextField) { say("blur") }
    func textFieldShouldReturn(_ field: UITextField) -> Bool { field.resignFirstResponder(); say("done"); return false }
}
