import Photos
import UniformTypeIdentifiers

final class LibraryModule: Module {
    override func setup() {
        on("save", waiting: { call in
            let path = call.args.text(), album = call.args.text(), url = BloodFiles.url(path)
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
            let allowed = await PHPhotoLibrary.requestAuthorization(for: album.isEmpty ? .addOnly : .readWrite)
            guard allowed == .authorized || allowed == .limited else { throw Failure(.denied, "The app may not use your photos.") }
            let movie = UTType(filenameExtension: url.pathExtension)?.conforms(to: .movie) == true
            let found = album.isEmpty ? nil : LibraryModule.album(named: album)
            do {
                try await PHPhotoLibrary.shared().performChanges {
                    let made = PHAssetCreationRequest.forAsset()
                    made.addResource(with: movie ? .video : .photo, fileURL: url, options: nil)
                    guard !album.isEmpty, let asset = made.placeholderForCreatedAsset else { return }
                    let into = found.flatMap { PHAssetCollectionChangeRequest(for: $0) } ?? PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: album)
                    into.addAssets([asset] as NSArray)
                }
            } catch { throw Failure(.failed, "The library did not take \(path): \(error.localizedDescription)") }
            call.reply("saved") { $0.text(path) }
        })
    }

    private static func album(named name: String) -> PHAssetCollection? {
        let ask = PHFetchOptions()
        ask.predicate = NSPredicate(format: "title = %@", name)
        return PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: ask).firstObject
    }
}
