import AVFoundation
import ImageIO
import PhotosUI

final class PhotosModule: Module, PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    private var waiting: Call?

    override func setup() {
        on("pick") { [unowned self] call in
            guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
            var setup = PHPickerConfiguration()
            setup.selectionLimit = max(1, call.args.int())
            setup.filter = .images
            let picker = PHPickerViewController(configuration: setup)
            picker.delegate = self
            waiting = call
            screen.present(picker, animated: true)
        }
        on("take", waiting: { [unowned self] call in
            guard UIImagePickerController.isSourceTypeAvailable(.camera) else { throw Failure(.unavailable, "This device has no camera.") }
            guard await AVCaptureDevice.requestAccess(for: .video) else { throw Failure(.denied, "The app may not use the camera.") }
            let camera = UIImagePickerController()
            camera.sourceType = .camera
            camera.delegate = self
            waiting = call
            screen?.present(camera, animated: true)
        })
    }

    private static func path(_ kind: String) -> String { "tmp:photos/\(UUID().uuidString).\(kind)" }
    private nonisolated static func size(_ url: URL) -> (Int, Int) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let about = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else { return (0, 0) }
        let w = about[kCGImagePropertyPixelWidth] as? Int ?? 0, h = about[kCGImagePropertyPixelHeight] as? Int ?? 0
        return (about[kCGImagePropertyOrientation] as? Int ?? 1) >= 5 ? (h, w) : (w, h)
    }
    private func finish(_ found: [(String, (Int, Int))]) {
        if found.isEmpty { waiting?.fail(.cancelled, "Nothing was picked.") }
        else { waiting?.reply("picked") { $0.list(found) { $0.text($1.0); $0.int($1.1.0); $0.int($1.1.1) } } }
        waiting = nil
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        Task { @MainActor in
            var found: [(String, (Int, Int))] = []
            for result in results {
                let path = PhotosModule.path("img"), to = BloodFiles.url(path)
                let size: (Int, Int)? = await withCheckedContinuation { done in
                    result.itemProvider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _ in
                        try? FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
                        guard let url, (try? FileManager.default.copyItem(at: url, to: to)) != nil else { return done.resume(returning: nil) }
                        done.resume(returning: PhotosModule.size(to))
                    }
                }
                if let size { found.append((path, size)) }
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
