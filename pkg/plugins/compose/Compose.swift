import MessageUI
import UniformTypeIdentifiers

final class ComposePlugin: Plugin, ComposeCalls, MFMailComposeViewControllerDelegate, MFMessageComposeViewControllerDelegate {
    private var waiting: CheckedContinuation<ComposeEvent, Error>?

    func here() async throws -> ComposeEvent {
        .here(ComposeHere(mail: MFMailComposeViewController.canSendMail() ? .yes : .turnedOff,
                          message: MFMessageComposeViewController.canSendText() ? .yes : .noneHere))
    }
    func mail(mail: ComposeMail) async throws -> ComposeEvent {
        guard MFMailComposeViewController.canSendMail() else { throw Failure(.unavailable, "No account to send email from is set up.") }
        let sheet = MFMailComposeViewController()
        sheet.setToRecipients(mail.to)
        sheet.setCcRecipients(mail.cc)
        sheet.setBccRecipients(mail.bcc)
        sheet.setSubject(mail.subject)
        sheet.setMessageBody(mail.body, isHTML: mail.html)
        for path in mail.files {
            let url = BloodFiles.url(path)
            guard let data = try? Data(contentsOf: url) else { throw Failure(.missing, "There is no file \(path).") }
            sheet.addAttachmentData(data, mimeType: UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream", fileName: url.lastPathComponent)
        }
        sheet.mailComposeDelegate = self
        return try await show(sheet)
    }
    func message(message: ComposeMessage) async throws -> ComposeEvent {
        guard MFMessageComposeViewController.canSendText() else { throw Failure(.unavailable, "This device cannot send messages.") }
        let sheet = MFMessageComposeViewController()
        sheet.recipients = message.to
        sheet.body = message.body
        for path in message.files {
            let url = BloodFiles.url(path)
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
            guard MFMessageComposeViewController.canSendAttachments(), sheet.addAttachmentURL(url, withAlternateFilename: nil) else { throw Failure(.unavailable, "This device cannot send that file in a message.") }
        }
        sheet.messageComposeDelegate = self
        return try await show(sheet)
    }

    private func show(_ sheet: UIViewController) async throws -> ComposeEvent {
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        waiting?.resume(returning: .done(.cancelled))
        return try await withCheckedThrowingContinuation {
            waiting = $0
            screen.present(sheet, animated: true)
        }
    }
    private func done(_ sheet: UIViewController, _ outcome: ComposeOutcome) {
        sheet.dismiss(animated: true)
        waiting?.resume(returning: .done(outcome))
        waiting = nil
    }

    func mailComposeController(_ sheet: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
        if let error {
            waiting?.resume(throwing: Failure(.failed, error.localizedDescription))
            waiting = nil
        }
        done(sheet, result == .sent ? .sent : result == .saved ? .saved : .cancelled)
    }
    func messageComposeViewController(_ sheet: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
        done(sheet, result == .sent ? .sent : .cancelled)
    }
}
