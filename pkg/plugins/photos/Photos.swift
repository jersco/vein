import AVFoundation
import ImageIO
import Photos
import PhotosUI

final class PhotosPlugin: Plugin, PhotosCalls, PHPickerViewControllerDelegate {
    private var waiting: CheckedContinuation<PhotosEvent, any Error>?

    func pick(limit: Int, what: PhotosMedia) async throws -> PhotosEvent {
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        var setup = PHPickerConfiguration()
        // 0 is as many as the person likes.
        setup.selectionLimit = limit == 0 ? 0 : max(1, limit)
        setup.filter = switch what {
        case .pictures: .images
        case .videos: .videos
        case .both: .any(of: [.images, .videos])
        }
        let picker = PHPickerViewController(configuration: setup)
        picker.delegate = self
        return try await shown(picker, on: screen)
    }
    func save(path: String) async throws -> PhotosEvent {
        let url = BloodFiles.url(path)
        guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
        let allowed = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard allowed == .authorized || allowed == .limited else { throw Failure(.denied, "The app may not add to your photos.") }
        let movie = UTType(filenameExtension: url.pathExtension)?.conforms(to: .movie) == true
        do {
            // A photo goes in as its bytes: a picked one is "….img", and by that name the library refuses the file.
            let bytes = movie ? nil : try Data(contentsOf: url, options: .mappedIfSafe)
            try await PHPhotoLibrary.shared().performChanges {
                let asset = PHAssetCreationRequest.forAsset()
                if let bytes { asset.addResource(with: .photo, data: bytes, options: nil) }
                else { asset.addResource(with: .video, fileURL: url, options: nil) }
            }
        } catch { throw Failure(.failed, "The library did not take \(path): \(error.localizedDescription)") }
        return .saved(path)
    }

    func jpeg(path: String, longest: Int) async throws -> PhotosEvent {
        let from = BloodFiles.url(path), longest = max(1, longest)
        let made = Self.path("jpg"), to = BloodFiles.url(made)
        let size = try await Task.detached { try PhotosPlugin.copy(from, to: to, longest: longest) }.value
        return Self.picked([Self.described(made, size)])
    }

    func frame(path: String, seconds: Double, longest: Int) async throws -> PhotosEvent {
        let from = BloodFiles.url(path)
        guard FileManager.default.fileExists(atPath: from.path) else { throw Failure(.missing, "There is no such video.") }
        let made = Self.path("jpg"), to = BloodFiles.url(made)
        let maker = AVAssetImageGenerator(asset: AVURLAsset(url: from))
        maker.appliesPreferredTrackTransform = true
        maker.requestedTimeToleranceBefore = CMTime(value: 1, timescale: 30)
        maker.requestedTimeToleranceAfter = CMTime(value: 1, timescale: 30)
        if longest > 0 { maker.maximumSize = CGSize(width: longest, height: longest) }
        let still: CGImage
        do { still = try await maker.image(at: CMTime(seconds: max(0, seconds), preferredTimescale: 600)).image }
        catch { throw Failure(.failed, "That video can't be read there.") }
        try Self.write(still, to: to, png: false, quality: 0.85)
        return Self.picked([Self.described(made, (still.width, still.height))])
    }

    func edit(path: String, change: PhotosEdit) async throws -> PhotosEvent {
        let from = BloodFiles.url(path)
        let made = Self.path(change.png ? "png" : "jpg"), to = BloodFiles.url(made)
        let crop = change.crop.map { CGRect(x: $0.x, y: $0.y, width: $0.width, height: $0.height) } ?? .zero
        let how = Change(turn: change.turn, mirror: change.mirror, crop: crop, longest: change.longest, width: change.width,
            height: change.height, png: change.png, quality: change.quality)
        let size = try await Task.detached { try PhotosPlugin.changed(from, to: to, how) }.value
        return Self.picked([Self.described(made, size)])
    }

    private struct Change: Sendable {
        let turn: Double, mirror: Bool, crop: CGRect, longest: Int, width: Int, height: Int, png: Bool, quality: Double
    }

    private nonisolated static func changed(_ from: URL, to: URL, _ change: Change) throws -> (Int, Int) {
        guard let source = CGImageSourceCreateWithURL(from as CFURL, nil), let about = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let wide = about[kCGImagePropertyPixelWidth] as? Int, let high = about[kCGImagePropertyPixelHeight] as? Int else {
            throw Failure(.failed, "That picture can't be read.")
        }
        // A thumbnail as large as the picture is the picture, upright.
        let how: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: max(wide, high)]
        guard var image = CGImageSourceCreateThumbnailAtIndex(source, 0, how as CFDictionary) else { throw Failure(.failed, "That picture can't be read.") }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = !change.png
        func draw(_ size: CGSize, _ body: (CGContext) -> Void) throws -> CGImage {
            let made = UIGraphicsImageRenderer(size: size, format: format).image { context in
                if !change.png { UIColor.black.setFill(); context.fill(CGRect(origin: .zero, size: size)) }
                context.cgContext.interpolationQuality = .high
                body(context.cgContext)
            }
            guard let image = made.cgImage else { throw Failure(.failed, "The picture could not be made.") }
            return image
        }
        if change.turn.truncatingRemainder(dividingBy: 360) != 0 || change.mirror {
            let angle = CGFloat(change.turn) * .pi / 180, w = CGFloat(image.width), h = CGFloat(image.height)
            // Typed and in steps: a slow Mac gives up on it as one expression.
            let across: CGFloat = abs(cos(angle)), up: CGFloat = abs(sin(angle))
            let wide: CGFloat = w * across + h * up, tall: CGFloat = w * up + h * across
            let size = CGSize(width: wide.rounded(), height: tall.rounded())
            let was = image
            image = try draw(size) { c in
                c.translateBy(x: size.width / 2, y: size.height / 2)
                if change.mirror { c.scaleBy(x: -1, y: 1) }
                c.rotate(by: change.mirror ? -angle : angle)
                UIImage(cgImage: was).draw(in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
            }
        }
        if change.crop.width > 0 && change.crop.height > 0 {
            let inside = change.crop.intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height))
            guard !inside.isEmpty, let cut = image.cropping(to: inside) else { throw Failure(.failed, "Nothing of the picture is in that crop.") }
            image = cut
        }
        var size = CGSize(width: image.width, height: image.height)
        if change.width > 0 || change.height > 0 {
            size = CGSize(width: change.width > 0 ? CGFloat(change.width) : (size.width * CGFloat(change.height) / size.height).rounded(),
                          height: change.height > 0 ? CGFloat(change.height) : (size.height * CGFloat(change.width) / size.width).rounded())
        } else if change.longest > 0 && max(size.width, size.height) > CGFloat(change.longest) {
            let scale = CGFloat(change.longest) / max(size.width, size.height)
            size = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        }
        if Int(size.width) != image.width || Int(size.height) != image.height {
            let was = image
            image = try draw(size) { _ in UIImage(cgImage: was).draw(in: CGRect(origin: .zero, size: size)) }
        }
        try write(image, to: to, png: change.png, quality: change.quality)
        return (image.width, image.height)
    }

    private nonisolated static func write(_ image: CGImage, to: URL, png: Bool, quality: Double) throws {
        try FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let made = CGImageDestinationCreateWithURL(to as CFURL, (png ? UTType.png : UTType.jpeg).identifier as CFString, 1, nil) else { throw Failure(.failed, "The picture could not be saved.") }
        CGImageDestinationAddImage(made, image, [kCGImageDestinationLossyCompressionQuality: min(1, max(0, quality))] as CFDictionary)
        guard CGImageDestinationFinalize(made) else { throw Failure(.failed, "The picture could not be saved.") }
    }

    private static func picked(_ found: [PhotosPhoto]) -> PhotosEvent { .picked(found) }

    /// What the app is told of a file: its size in bytes and what is in it, which a picture says itself.
    private static func described(_ path: String, _ dots: (Int, Int), length: Double = 0) -> PhotosPhoto {
        let url = BloodFiles.url(path)
        let bytes = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
        let said = CGImageSourceCreateWithURL(url as CFURL, nil).flatMap { CGImageSourceGetType($0) } as String?
        let kind = said.flatMap { UTType($0) } ?? UTType(filenameExtension: url.pathExtension)
        return PhotosPhoto(path: path, width: dots.0, height: dots.1, length: length, size: bytes, mime: kind?.preferredMIMEType ?? "")
    }

    /// One picker at a time: whoever still waited for one hears that nothing came of it.
    private func shown(_ picker: UIViewController, on screen: UIViewController) async throws -> PhotosEvent {
        finish([])
        return try await withCheckedThrowingContinuation { done in
            waiting = done
            screen.present(picker, animated: true)
        }
    }

    private nonisolated static func copy(_ from: URL, to: URL, longest: Int) throws -> (Int, Int) {
        let how: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: longest]
        guard let source = CGImageSourceCreateWithURL(from as CFURL, nil), let image = CGImageSourceCreateThumbnailAtIndex(source, 0, how as CFDictionary) else { throw Failure(.failed, "That picture can't be read.") }
        try FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let made = CGImageDestinationCreateWithURL(to as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else { throw Failure(.failed, "The picture could not be saved.") }
        CGImageDestinationAddImage(made, image, [kCGImageDestinationLossyCompressionQuality: 0.82] as CFDictionary)
        guard CGImageDestinationFinalize(made) else { throw Failure(.failed, "The picture could not be saved.") }
        return (image.width, image.height)
    }

    private static func path(_ kind: String) -> String { "tmp:photos/\(UUID().uuidString).\(kind)" }
    private nonisolated static func size(_ url: URL) -> (Int, Int) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let about = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else { return (0, 0) }
        let w = about[kCGImagePropertyPixelWidth] as? Int ?? 0, h = about[kCGImagePropertyPixelHeight] as? Int ?? 0
        return (about[kCGImagePropertyOrientation] as? Int ?? 1) >= 5 ? (h, w) : (w, h)
    }
    /// A video's size the way up it is shown, and how long it runs.
    private nonisolated static func film(_ url: URL) async -> ((Int, Int), Double) {
        let asset = AVURLAsset(url: url)
        let length = (try? await asset.load(.duration).seconds) ?? 0
        guard let track = try? await asset.loadTracks(withMediaType: .video).first,
              let (natural, turned) = try? await track.load(.naturalSize, .preferredTransform) else { return ((0, 0), length.isFinite ? length : 0) }
        let size = natural.applying(turned)
        return ((Int(abs(size.width)), Int(abs(size.height))), length.isFinite ? length : 0)
    }
    private func finish(_ found: [PhotosPhoto]) {
        if found.isEmpty { waiting?.resume(throwing: Failure(.cancelled, "Nothing was picked.")) }
        else { waiting?.resume(returning: Self.picked(found)) }
        waiting = nil
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        Task { @MainActor in
            var found: [PhotosPhoto] = []
            for result in results {
                let videos = !result.itemProvider.hasItemConformingToTypeIdentifier(UTType.image.identifier)
                let kind = videos ? UTType.movie : UTType.image
                // The library says what a video is called, so that players know its kind.
                let end = result.itemProvider.registeredContentTypes.first(where: { $0.conforms(to: kind) })?.preferredFilenameExtension
                let path = PhotosPlugin.path(videos ? end ?? "mov" : "img"), to = BloodFiles.url(path)
                let copied: Bool = await withCheckedContinuation { done in
                    result.itemProvider.loadFileRepresentation(forTypeIdentifier: kind.identifier) { url, _ in
                        try? FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
                        guard let url else { return done.resume(returning: false) }
                        done.resume(returning: (try? FileManager.default.copyItem(at: url, to: to)) != nil)
                    }
                }
                guard copied else { continue }
                if videos {
                    let (dots, length) = await PhotosPlugin.film(to)
                    found.append(PhotosPlugin.described(path, dots, length: length))
                } else { found.append(PhotosPlugin.described(path, PhotosPlugin.size(to))) }
            }
            finish(found)
        }
    }
}
