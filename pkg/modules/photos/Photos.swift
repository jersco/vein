import AVFoundation
import ImageIO
import PhotosUI

final class PhotosModule: Module, PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    private var waiting: Call?
    private var videos = false

    override func setup() {
        on("pick") { [unowned self] call in try choose(call, videos: false) }
        on("videos") { [unowned self] call in try choose(call, videos: true) }
        on("take", waiting: { [unowned self] call in
            guard UIImagePickerController.isSourceTypeAvailable(.camera) else { throw Failure(.unavailable, "This device has no camera.") }
            guard await AVCaptureDevice.requestAccess(for: .video) else { throw Failure(.denied, "The app may not use the camera.") }
            let camera = UIImagePickerController()
            camera.sourceType = .camera
            camera.delegate = self
            waiting = call
            screen?.present(camera, animated: true)
        })
        on("jpeg", waiting: { call in
            let from = BloodFiles.url(call.args.text()), longest = max(1, call.args.int())
            let path = PhotosModule.path("jpg"), to = BloodFiles.url(path)
            let size = try await Task.detached { try PhotosModule.copy(from, to: to, longest: longest) }.value
            call.reply("picked") { $0.list([(path, size)]) { $0.text($1.0); $0.int($1.1.0); $0.int($1.1.1) } }
        })
        on("frame", waiting: { call in
            let from = BloodFiles.url(call.args.text()), seconds = call.args.num(), longest = call.args.int()
            guard FileManager.default.fileExists(atPath: from.path) else { throw Failure(.missing, "There is no such video.") }
            let path = PhotosModule.path("jpg"), to = BloodFiles.url(path)
            let maker = AVAssetImageGenerator(asset: AVURLAsset(url: from))
            maker.appliesPreferredTrackTransform = true
            maker.requestedTimeToleranceBefore = CMTime(value: 1, timescale: 30)
            maker.requestedTimeToleranceAfter = CMTime(value: 1, timescale: 30)
            if longest > 0 { maker.maximumSize = CGSize(width: longest, height: longest) }
            let still: CGImage
            do { still = try await maker.image(at: CMTime(seconds: max(0, seconds), preferredTimescale: 600)).image }
            catch { throw Failure(.failed, "That video can't be read there.") }
            try PhotosModule.write(still, to: to, png: false, quality: 0.85)
            call.reply("picked") { $0.list([(path, (still.width, still.height))]) { $0.text($1.0); $0.int($1.1.0); $0.int($1.1.1) } }
        })
        on("edit", waiting: { call in
            let a = call.args
            let from = BloodFiles.url(a.text())
            let change = Change(turn: a.num(), mirror: a.flag(), crop: CGRect(x: a.int(), y: a.int(), width: a.int(), height: a.int()),
                longest: a.int(), width: a.int(), height: a.int(), png: a.flag(), quality: a.num())
            let path = PhotosModule.path(change.png ? "png" : "jpg"), to = BloodFiles.url(path)
            let size = try await Task.detached { try PhotosModule.edit(from, to: to, change) }.value
            call.reply("picked") { $0.list([(path, size)]) { $0.text($1.0); $0.int($1.1.0); $0.int($1.1.1) } }
        })
    }

    private struct Change: Sendable {
        let turn: Double, mirror: Bool, crop: CGRect, longest: Int, width: Int, height: Int, png: Bool, quality: Double
    }

    private nonisolated static func edit(_ from: URL, to: URL, _ change: Change) throws -> (Int, Int) {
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
            let angle = change.turn * .pi / 180, w = CGFloat(image.width), h = CGFloat(image.height)
            let size = CGSize(width: (abs(w * cos(angle)) + abs(h * sin(angle))).rounded(), height: (abs(w * sin(angle)) + abs(h * cos(angle))).rounded())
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

    private func choose(_ call: Call, videos: Bool) throws {
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        var setup = PHPickerConfiguration()
        setup.selectionLimit = max(1, call.args.int())
        setup.filter = videos ? .videos : .images
        let picker = PHPickerViewController(configuration: setup)
        picker.delegate = self
        waiting = call
        self.videos = videos
        screen.present(picker, animated: true)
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
        if found.isEmpty { waiting?.fail(.cancelled, "Nothing was picked.") }
        else { waiting?.reply("picked") { $0.list(found) { $0.text($1.0); $0.int($1.1.0); $0.int($1.1.1) } } }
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
                let path = PhotosModule.path(videos ? end ?? "mov" : "img"), to = BloodFiles.url(path)
                let copied: Bool = await withCheckedContinuation { done in
                    result.itemProvider.loadFileRepresentation(forTypeIdentifier: kind.identifier) { url, _ in
                        try? FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
                        guard let url else { return done.resume(returning: false) }
                        done.resume(returning: (try? FileManager.default.copyItem(at: url, to: to)) != nil)
                    }
                }
                if copied { found.append((path, videos ? await PhotosModule.videoSize(to) : PhotosModule.size(to))) }
            }
            finish(found)
        }
    }
    func imagePickerController(_ camera: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        camera.dismiss(animated: true)
        let path = PhotosModule.path("jpg"), to = BloodFiles.url(path)
        try? FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let data = (info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 0.9), (try? data.write(to: to)) != nil else { return finish([]) }
        finish([(path, PhotosModule.size(to))])
    }
    func imagePickerControllerDidCancel(_ camera: UIImagePickerController) {
        camera.dismiss(animated: true)
        finish([])
    }
}
