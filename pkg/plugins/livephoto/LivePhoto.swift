import Photos
import PhotosUI
import UIKit

final class LivephotoPlugin: Plugin, LivephotoCalls, LivephotoViews, PHPickerViewControllerDelegate {
    private var waiting: CheckedContinuation<LivephotoEvent, Error>?

    func photo() -> any LivephotoPhotoView { MovingPicture() }
    func here() async throws -> LivephotoEvent { .here(.yes) }
    func pick() async throws -> LivephotoEvent {
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        finish(.failure(Failure(.cancelled, "Another pick began.")))
        var setup = PHPickerConfiguration()
        setup.filter = .livePhotos
        setup.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: setup)
        picker.delegate = self
        return try await withCheckedThrowingContinuation { done in
            waiting = done
            screen.present(picker, animated: true)
        }
    }

    private func finish(_ result: Result<LivephotoEvent, Error>) {
        let done = waiting
        waiting = nil
        done?.resume(with: result)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let done = waiting else { return }
        waiting = nil
        guard let item = results.first?.itemProvider, item.canLoadObject(ofClass: PHLivePhoto.self) else { return done.resume(throwing: Failure(.cancelled, "Nothing was picked.")) }
        _ = item.loadObject(ofClass: PHLivePhoto.self) { object, _ in
            guard let live = object as? PHLivePhoto else { return done.resume(throwing: Failure(.failed, "That Live Photo could not be read.")) }
            let resources = PHAssetResource.assetResources(for: live)
            DispatchQueue.main.async { Self.keep(resources, done) }
        }
    }

    /// Writes the picture and the video where the app can use them.
    private static func keep(_ resources: [PHAssetResource], _ done: CheckedContinuation<LivephotoEvent, Error>) {
        guard let still = resources.first(where: { $0.type == .photo }), let video = resources.first(where: { $0.type == .pairedVideo }) else {
            return done.resume(throwing: Failure(.failed, "That Live Photo could not be read."))
        }
        let name = "tmp:live-\(UUID().uuidString)"
        let paths = (name + "." + (still.originalFilename as NSString).pathExtension.lowercased(), name + ".mov")
        let files = (BloodFiles.url(paths.0), BloodFiles.url(paths.1))
        try? FileManager.default.createDirectory(at: files.0.deletingLastPathComponent(), withIntermediateDirectories: true)
        Task { @MainActor in
            do {
                try await PHAssetResourceManager.default().writeData(for: still, toFile: files.0, options: nil)
                try await PHAssetResourceManager.default().writeData(for: video, toFile: files.1, options: nil)
                done.resume(returning: .picked(still: paths.0, video: paths.1))
            } catch { done.resume(throwing: error) }
        }
    }
}

private final class MovingPicture: NativeView, LivephotoPhotoView {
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

    func update(still next: String, video moving: String) {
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
