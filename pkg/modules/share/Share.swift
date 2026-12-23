import UIKit

final class ShareModule: Module {
    override func setup() {
        on("text") { [unowned self] call in try share(call.args.text(), call) }
        on("link") { [unowned self] call in
            guard let url = URL(string: call.args.text()) else { throw Failure(.failed, "That is not a link.") }
            try share(url, call)
        }
        on("file") { [unowned self] call in
            let url = BloodFiles.url(call.args.text())
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file at \(url.lastPathComponent).") }
            try share(url, call)
        }
    }
    private func share(_ item: Any, _ call: Call) throws {
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let sheet = UIActivityViewController(activityItems: [item], applicationActivities: nil)
        sheet.completionWithItemsHandler = { kind, sent, _, error in
            if let error { call.fail(error) } else { call.reply("done") { $0.flag(sent); $0.text(kind?.rawValue ?? "") } }
        }
        // Where the arrow points on iPad.
        sheet.popoverPresentationController?.sourceView = screen.view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: screen.view.bounds.midX, y: screen.view.bounds.midY, width: 1, height: 1)
        screen.present(sheet, animated: true)
    }
}
