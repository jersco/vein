import Foundation
import ImageIO
import Vision

/// Reads the words in a picture with Vision, whose models are the system's. The answers are those of Ocr.kt.
final class OcrPlugin: Plugin, OcrCalls {
    /// One read at a time, on a queue of its own. Vision waits inside for work it starts itself, and several reads
    /// waiting on the threads that Swift's tasks share leave none for that work: then not one of them ever finishes.
    private static let reading = DispatchQueue(label: "ocr", qos: .userInitiated)

    func here() async throws -> OcrEvent { .here(.yes) }

    func read(path: String, languages: [String]) async throws -> OcrEvent {
        let url = BloodFiles.url(path)
        guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
        return .read(try await withCheckedThrowingContinuation { done in
            OcrPlugin.reading.async { done.resume(with: Result { try OcrPlugin.page(url, languages) }) }
        })
    }

    private nonisolated static func page(_ url: URL, _ asked: [String]) throws -> OcrPage {
        // Upright, and no finer than the reading gains from: a photo's every pixel takes much memory.
        let how: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 4096]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let about = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let wide = about[kCGImagePropertyPixelWidth] as? Int, let high = about[kCGImagePropertyPixelHeight] as? Int,
              let picture = CGImageSourceCreateThumbnailAtIndex(source, 0, how as CFDictionary) else {
            throw Failure(.failed, "That picture can't be read.")
        }
        let turned = (about[kCGImagePropertyOrientation] as? Int ?? 1) >= 5
        let width = turned ? high : wide, height = turned ? wide : high
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        let languages = try chosen(asked, of: request.supportedRecognitionLanguages())
        request.recognitionLanguages = languages
        try VNImageRequestHandler(cgImage: picture).perform([request])
        // Vision counts from the bottom left, in parts of the picture.
        func point(_ p: CGPoint) -> OcrPoint { OcrPoint(x: p.x * Double(width), y: (1 - p.y) * Double(height)) }
        func corners(_ o: VNRectangleObservation) -> OcrCorners {
            OcrCorners(topLeft: point(o.topLeft), topRight: point(o.topRight), bottomRight: point(o.bottomRight), bottomLeft: point(o.bottomLeft))
        }
        let lines = (request.results ?? []).compactMap { found -> OcrLine? in
            guard let best = found.topCandidates(1).first else { return nil }
            let words = best.string.split(whereSeparator: \.isWhitespace).map { word in
                OcrWord(text: String(word), at: corners((try? best.boundingBox(for: word.startIndex..<word.endIndex)) ?? found))
            }
            return OcrLine(text: best.string, at: corners(found), words: words)
        }
        return OcrPage(width: width, height: height, languages: languages, lines: lines)
    }

    /// Vision's names for the languages asked for, or for the device's own where none are.
    private nonisolated static func chosen(_ asked: [String], of supported: [String]) throws -> [String] {
        func full(_ tag: String) -> Locale.Language { Locale.Language(identifier: Locale.Language(identifier: tag).maximalIdentifier) }
        func match(_ tag: String) -> String? {
            let want = full(tag)
            return supported.first { full($0).languageCode == want.languageCode && full($0).script == want.script }
        }
        if asked.isEmpty {
            var mine = Locale.preferredLanguages.compactMap(match)
            if !mine.contains(where: { $0.hasPrefix("en") }) { mine.append("en-US") }
            return mine.reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
        }
        return try asked.map { tag in
            guard let found = match(tag) else {
                throw Failure(.unavailable, "This device has nothing that reads \(Locale(identifier: "en").localizedString(forIdentifier: tag) ?? tag).")
            }
            return found
        }
    }
}
