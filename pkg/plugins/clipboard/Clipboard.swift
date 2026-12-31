import UIKit

final class ClipboardPlugin: Plugin, ClipboardCalls {
    func copy(words: String) async throws { try needsWindow(); UIPasteboard.general.string = words }
    func paste() async throws -> ClipboardEvent {
        guard let words = UIPasteboard.general.string else { throw Failure(.missing, "There is no text on the clipboard.") }
        return .text(words)
    }
    func copyPicture(path: String) async throws {
        try needsWindow()
        guard let picture = UIImage(contentsOfFile: BloodFiles.url(path).path) else { throw Failure(.missing, "There is no picture at \(path).") }
        UIPasteboard.general.image = picture
    }
    func pastePicture() async throws -> ClipboardEvent {
        // `pngData` keeps no note of which way up a photo was, so it is drawn upright first.
        guard let picture = UIPasteboard.general.image, let data = UIGraphicsImageRenderer(size: picture.size, format: picture.imageRendererFormat).image(actions: { _ in picture.draw(at: .zero) }).pngData()
        else { throw Failure(.missing, "There is no picture on the clipboard.") }
        let path = "tmp:pasted/\(UUID().uuidString).png", to = BloodFiles.url(path)
        try FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: to)
        return .picture(path)
    }
}
