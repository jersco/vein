import Photos
import PhotosUI
import UIKit

final class LivephotoModule: Module, PHPickerViewControllerDelegate {
    private var waiting: Call?

    override func view(_ kind: String) -> NativeView? { kind == "photo" ? MovingPicture() : nil }

    override func setup() {
        on("here") { call in call.reply("here") { $0.flag(true) } }
        on("pick") { [unowned self] call in
            guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
            waiting?.fail(.cancelled, "Another pick began.")
            waiting = call
            var setup = PHPickerConfiguration()
            setup.filter = .livePhotos
            setup.preferredAssetRepresentationMode = .current
            let picker = PHPickerViewController(configuration: setup)
            picker.delegate = self
            screen.present(picker, animated: true)
        }
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let call = waiting else { return }
        waiting = nil
        guard let item = results.first?.itemProvider, item.canLoadObject(ofClass: PHLivePhoto.self) else { return call.fail(.cancelled, "Nothing was picked.") }
        _ = item.loadObject(ofClass: PHLivePhoto.self) { object, _ in
            guard let live = object as? PHLivePhoto else { DispatchQueue.main.async { call.fail(.failed, "That Live Photo could not be read.") }; return }
            let resources = PHAssetResource.assetResources(for: live)
            DispatchQueue.main.async { Self.keep(resources, for: call) }
        }
    }

    /// Writes the picture and the video where the app can use them.
    private static func keep(_ resources: [PHAssetResource], for call: Call) {
        guard let still = resources.first(where: { $0.type == .photo }), let video = resources.first(where: { $0.type == .pairedVideo }) else {
            return call.fail(.failed, "That Live Photo could not be read.")
        }
        let name = "tmp:live-\(UUID().uuidString)"
        let paths = (name + "." + (still.originalFilename as NSString).pathExtension.lowercased(), name + ".mov")
        let files = (BloodFiles.url(paths.0), BloodFiles.url(paths.1))
        try? FileManager.default.createDirectory(at: files.0.deletingLastPathComponent(), withIntermediateDirectories: true)
        Task { @MainActor in
            do {
                try await PHAssetResourceManager.default().writeData(for: still, toFile: files.0, options: nil)
                try await PHAssetResourceManager.default().writeData(for: video, toFile: files.1, options: nil)
                call.reply("picked") { $0.text(paths.0); $0.text(paths.1) }
            } catch { call.fail(error) }
        }
    }
}

private final class MovingPicture: NativeView {
    private let picture = PHLivePhotoView()
    private var still = "", video = ""

    override init(frame: CGRect) {
        super.init(frame: frame)
        picture.contentMode = .scaleAspectFill
        picture.clipsToBounds = true
        addSubview(picture)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); picture.frame = bounds }

    override func update(_ r: PacketReader) {
        let next = r.text(), moving = r.text()
        if next == still && moving == video { return }
        still = next
        video = moving
        picture.livePhoto = nil
        if next.isEmpty || moving.isEmpty { return }
        PHLivePhoto.request(withResourceFileURLs: [BloodFiles.url(next), BloodFiles.url(moving)], placeholderImage: nil, targetSize: .zero, contentMode: .aspectFill) { [weak self] live, _ in
            MainActor.assumeIsolated { if self?.still == next { self?.picture.livePhoto = live } }
        }
    }
}
