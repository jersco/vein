import AVFoundation
import ImageIO
import PhotosUI

final class PhotosPlugin: Plugin, PhotosCalls, PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    private var waiting: CheckedContinuation<PhotosEvent, any Error>?
    private var videos = false

    func pick(limit: Int) async throws -> PhotosEvent { try await choose(limit, videos: false) }
    func videos(limit: Int) async throws -> PhotosEvent { try await choose(limit, videos: true) }
    func take() async throws -> PhotosEvent { try await camera { $0.cameraCaptureMode = .photo } }
    func record(seconds: Int) async throws -> PhotosEvent {
        try await camera { camera in
            camera.mediaTypes = [UTType.movie.identifier]
            camera.cameraCaptureMode = .video
            camera.videoQuality = .typeHigh
            if seconds > 0 { camera.videoMaximumDuration = TimeInterval(seconds) }
        }
    }

    func jpeg(path: String, longest: Int) async throws -> PhotosEvent {
        let from = BloodFiles.url(path), longest = max(1, longest)
        let made = Self.path("jpg"), to = BloodFiles.url(made)
        let size = try await Task.detached { try PhotosPlugin.copy(from, to: to, longest: longest) }.value
        return Self.picked([(made, size)])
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
        return Self.picked([(made, (still.width, still.height))])
    }

    func edit(path: String, change: PhotosEdit) async throws -> PhotosEvent {
        let from = BloodFiles.url(path)
        let made = Self.path(change.png ? "png" : "jpg"), to = BloodFiles.url(made)
        let crop = change.crop.map { CGRect(x: $0.x, y: $0.y, width: $0.width, height: $0.height) } ?? .zero
        let how = Change(turn: change.turn, mirror: change.mirror, crop: crop, longest: change.longest, width: change.width,
            height: change.height, png: change.png, quality: change.quality)
        let size = try await Task.detached { try PhotosPlugin.changed(from, to: to, how) }.value
        return Self.picked([(made, size)])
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

    private static func picked(_ found: [(String, (Int, Int))]) -> PhotosEvent {
        .picked(found.map { PhotosPhoto(path: $0.0, width: $0.1.0, height: $0.1.1) })
    }

    /// One picker at a time: whoever still waited for one hears that nothing came of it.
    private func shown(_ picker: UIViewController, on screen: UIViewController) async throws -> PhotosEvent {
        finish([])
        return try await withCheckedThrowingContinuation { done in
            waiting = done
            screen.present(picker, animated: true)
        }
    }

    private func choose(_ limit: Int, videos: Bool) async throws -> PhotosEvent {
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        var setup = PHPickerConfiguration()
        setup.selectionLimit = max(1, limit)
        setup.filter = videos ? .videos : .images
        let picker = PHPickerViewController(configuration: setup)
        picker.delegate = self
        self.videos = videos
        return try await shown(picker, on: screen)
    }

    private func camera(_ set: (UIImagePickerController) -> Void) async throws -> PhotosEvent {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { throw Failure(.unavailable, "This device has no camera.") }
        guard await AVCaptureDevice.requestAccess(for: .video) else { throw Failure(.denied, "The app may not use the camera.") }
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let camera = UIImagePickerController()
        camera.sourceType = .camera
        camera.delegate = self
        set(camera)
        return try await shown(camera, on: screen)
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
    private nonisolated static func videoSize(_ url: URL) async -> (Int, Int) {
        guard let track = try? await AVURLAsset(url: url).loadTracks(withMediaType: .video).first,
              let (natural, turned) = try? await track.load(.naturalSize, .preferredTransform) else { return (0, 0) }
        let size = natural.applying(turned)
        return (Int(abs(size.width)), Int(abs(size.height)))
    }
    private func finish(_ found: [(String, (Int, Int))]) {
        if found.isEmpty { waiting?.resume(throwing: Failure(.cancelled, "Nothing was picked.")) }
        else { waiting?.resume(returning: Self.picked(found)) }
        waiting = nil
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        let videos = self.videos
        Task { @MainActor in
            var found: [(String, (Int, Int))] = []
            for result in results {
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
                if copied { found.append((path, videos ? await PhotosPlugin.videoSize(to) : PhotosPlugin.size(to))) }
            }
            finish(found)
        }
    }
    func imagePickerController(_ camera: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        camera.dismiss(animated: true)
        if let film = info[.mediaURL] as? URL {
            let path = PhotosPlugin.path(film.pathExtension.isEmpty ? "mov" : film.pathExtension), to = BloodFiles.url(path)
            try? FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard (try? FileManager.default.moveItem(at: film, to: to)) != nil else { return finish([]) }
            Task { @MainActor in finish([(path, await PhotosPlugin.videoSize(to))]) }
            return
        }
        let path = PhotosPlugin.path("jpg"), to = BloodFiles.url(path)
        try? FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let data = (info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 0.9), (try? data.write(to: to)) != nil else { return finish([]) }
        finish([(path, PhotosPlugin.size(to))])
    }
    func imagePickerControllerDidCancel(_ camera: UIImagePickerController) {
        camera.dismiss(animated: true)
        finish([])
    }
}
