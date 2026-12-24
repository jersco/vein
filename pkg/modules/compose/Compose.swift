import MessageUI
import UniformTypeIdentifiers

final class ComposeModule: Module, MFMailComposeViewControllerDelegate, MFMessageComposeViewControllerDelegate {
    private var waiting: Call?

    override func setup() {
        on("here") { $0.reply("can") { $0.flag(MFMailComposeViewController.canSendMail()); $0.flag(MFMessageComposeViewController.canSendText()) } }
        on("mail") { [unowned self] call in
            let a = call.args, to = a.list { a.text() }, cc = a.list { a.text() }, bcc = a.list { a.text() }
            let subject = a.text(), body = a.text(), html = a.flag(), files = a.list { a.text() }
            guard MFMailComposeViewController.canSendMail() else { throw Failure(.unavailable, "No account to send email from is set up.") }
            let sheet = MFMailComposeViewController()
            sheet.setToRecipients(to)
            sheet.setCcRecipients(cc)
            sheet.setBccRecipients(bcc)
            sheet.setSubject(subject)
            sheet.setMessageBody(body, isHTML: html)
            for path in files {
                let url = BloodFiles.url(path)
                guard let data = try? Data(contentsOf: url) else { throw Failure(.missing, "There is no file \(path).") }
                sheet.addAttachmentData(data, mimeType: UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream", fileName: url.lastPathComponent)
            }
            sheet.mailComposeDelegate = self
            try show(sheet, call)
        }
        on("message") { [unowned self] call in
            let a = call.args, to = a.list { a.text() }, body = a.text(), files = a.list { a.text() }
            guard MFMessageComposeViewController.canSendText() else { throw Failure(.unavailable, "This device cannot send messages.") }
            let sheet = MFMessageComposeViewController()
            sheet.recipients = to
            sheet.body = body
            for path in files {
                let url = BloodFiles.url(path)
                guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
                guard MFMessageComposeViewController.canSendAttachments(), sheet.addAttachmentURL(url, withAlternateFilename: nil) else { throw Failure(.unavailable, "This device cannot send that file in a message.") }
            }
            sheet.messageComposeDelegate = self
            try show(sheet, call)
        }
    }

    private func show(_ sheet: UIViewController, _ call: Call) throws {
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        waiting = call
        screen.present(sheet, animated: true)
    }
    private func done(_ sheet: UIViewController, _ outcome: Int) {
        sheet.dismiss(animated: true)
        waiting?.reply("done") { $0.int(outcome) }
        waiting = nil
    }

    func mailComposeController(_ sheet: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
        if let error { waiting?.fail(.failed, error.localizedDescription) }
        done(sheet, result == .sent ? 0 : result == .saved ? 1 : 2)
    }
    func messageComposeViewController(_ sheet: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
        done(sheet, result == .sent ? 0 : 2)
    }
}
