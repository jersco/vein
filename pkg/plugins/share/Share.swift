import UIKit

final class SharePlugin: Plugin, ShareCalls {
    func text(words: String) async throws -> ShareEvent { try await share([words]) }
    func link(url: String) async throws -> ShareEvent {
        guard let url = URL(string: url) else { throw Failure(.failed, "That is not a link.") }
        return try await share([url])
    }
    func file(path: String) async throws -> ShareEvent { try await share([at(path)]) }
    func files(paths: [String]) async throws -> ShareEvent { try await share(paths.map(at)) }

    private func at(_ path: String) throws -> URL {
        let url = BloodFiles.url(path)
        guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file at \(url.lastPathComponent).") }
        return url
    }
    private func share(_ items: [Any]) async throws -> ShareEvent {
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        // Where the arrow points on iPad.
        sheet.popoverPresentationController?.sourceView = screen.view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: screen.view.bounds.midX, y: screen.view.bounds.midY, width: 1, height: 1)
        return try await withCheckedThrowingContinuation { done in
            // Some choices tell twice. The first one counts.
            var told = false
            sheet.completionWithItemsHandler = { kind, sent, _, error in
                if told { return }
                told = true
                if let error { done.resume(throwing: error) } else { done.resume(returning: .done(sent: sent, with: kind?.rawValue ?? "")) }
            }
            screen.present(sheet, animated: true)
        }
    }
}
