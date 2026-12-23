import UIKit

final class ClipboardModule: Module {
    override func setup() {
        on("copy") { UIPasteboard.general.string = $0.args.text() }
        on("paste") { call in
            guard let words = UIPasteboard.general.string else { throw Failure(.missing, "There is no text on the clipboard.") }
            call.reply("text") { $0.text(words) }
        }
    }
}
