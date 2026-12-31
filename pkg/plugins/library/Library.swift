import Photos
import PhotosUI
import UniformTypeIdentifiers

final class LibraryPlugin: Plugin, LibraryCalls {
    func save(path: String, album: String) async throws -> LibraryEvent {
        guard !album.isEmpty else { throw Failure(.failed, "library.save needs the name of an album: photos.save adds one without.") }
        let url = BloodFiles.url(path)
        guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
        try await read()
        let movie = UTType(filenameExtension: url.pathExtension)?.conforms(to: .movie) == true
        let found = LibraryPlugin.album(named: album)
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let made = PHAssetCreationRequest.forAsset()
                made.addResource(with: movie ? .video : .photo, fileURL: url, options: nil)
                guard let asset = made.placeholderForCreatedAsset else { return }
                let into = found.flatMap { PHAssetCollectionChangeRequest(for: $0) } ?? PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: album)
                into.addAssets([asset] as NSArray)
            }
        } catch { throw Failure(.failed, "The library did not take \(path): \(error.localizedDescription)") }
        return .saved(path)
    }

    private static func album(named name: String) -> PHAssetCollection? {
        let ask = PHFetchOptions()
        ask.predicate = NSPredicate(format: "title = %@", name)
        return PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: ask).firstObject
    }

    // Reading

    private var may: NativeAccess {
        switch PHPhotoLibrary.authorizationStatus(for: .readWrite) {
        case .notDetermined: .canAsk
        case .authorized: .allowed
        case .limited: .partly
        case .restricted: .forbidden
        default: .settingsOnly
        }
    }
    private func read() async throws {
        let now = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        guard now == .authorized || now == .limited else { throw Failure(.denied, "The app may not see your photos.") }
    }

    func here() async throws -> LibraryEvent { .here(.yes) }
    func access() async throws -> LibraryEvent { .access(may) }
    func ask() async throws -> LibraryEvent {
        _ = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return .access(may)
    }
    func choose() async throws -> LibraryEvent {
        try await read()
        guard may == .partly else { return .access(may) }
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        #if targetEnvironment(macCatalyst)
        throw Failure(.unavailable, "On a Mac this is chosen in System Settings.")
        #else
        _ = await PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: screen)
        return .access(may)
        #endif
    }

    /// Photos and videos, newest first.
    private static var newest: PHFetchOptions {
        let how = PHFetchOptions()
        how.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        how.predicate = NSPredicate(format: "mediaType = %d OR mediaType = %d", PHAssetMediaType.image.rawValue, PHAssetMediaType.video.rawValue)
        return how
    }

    func albums() async throws -> LibraryEvent {
        try await read()
        var all: [LibraryAlbum] = []
        let own = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil)
        let made: [PHFetchResult<PHAssetCollection>] = [.smartAlbumFavorites, .smartAlbumVideos, .smartAlbumScreenshots].map {
            PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: $0, options: nil)
        } + [own]
        for found in made {
            found.enumerateObjects { album, _, _ in
                let inside = PHAsset.fetchAssets(in: album, options: LibraryPlugin.newest)
                guard let first = inside.firstObject else { return }
                all.append(LibraryAlbum(id: album.localIdentifier, title: album.localizedTitle ?? "", count: inside.count, cover: first.localIdentifier))
            }
        }
        return .albums(all)
    }

    func page(album: String, from: Int, count: Int) async throws -> LibraryEvent {
        try await read()
        let found: PHFetchResult<PHAsset>
        if album.isEmpty { found = PHAsset.fetchAssets(with: LibraryPlugin.newest) }
        else {
            guard let one = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [album], options: nil).firstObject else { throw Failure(.missing, "There is no such album.") }
            found = PHAsset.fetchAssets(in: one, options: LibraryPlugin.newest)
        }
        let start = max(0, min(from, found.count)), end = min(found.count, start + max(0, count))
        let items = (start..<end).map { i in
            let a = found.object(at: i)
            return LibraryItem(id: a.localIdentifier, video: a.mediaType == .video, width: a.pixelWidth, height: a.pixelHeight,
                taken: Int(a.creationDate?.timeIntervalSince1970 ?? 0), seconds: a.duration, favorite: a.isFavorite)
        }
        return .page(album: album, from: start, items: items, more: end < found.count)
    }

    private static func asset(_ id: String) -> PHAsset? { PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject }

    func copy(id: String) async throws -> LibraryEvent {
        try await read()
        guard let asset = LibraryPlugin.asset(id) else { throw Failure(.missing, "There is no such item.") }
        let parts = PHAssetResource.assetResources(for: asset)
        // The edited one where there is one.
        let wanted: [PHAssetResourceType] = asset.mediaType == .video ? [.fullSizeVideo, .video] : [.fullSizePhoto, .photo]
        guard let part = wanted.lazy.compactMap({ kind in parts.first { $0.type == kind } }).first else { throw Failure(.failed, "That item has no file.") }
        let ending = (part.originalFilename as NSString).pathExtension.lowercased()
        let path = "tmp:library/\(UUID().uuidString).\(ending.isEmpty ? "img" : ending)", to = BloodFiles.url(path)
        try FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        let how = PHAssetResourceRequestOptions()
        how.isNetworkAccessAllowed = true
        do { try await PHAssetResourceManager.default().writeData(for: part, toFile: to, options: how) }
        catch { throw Failure(.failed, "The library did not give the file: \(error.localizedDescription)") }
        return .copied(id: id, path: path)
    }

    // Changing

    /// One change to the library. The system asks the person where it has to.
    private func change(_ what: String, _ make: @escaping @Sendable () -> Void) async throws {
        do { try await PHPhotoLibrary.shared().performChanges(make) }
        catch let error as PHPhotosError where error.code == .userCancelled { throw Failure(.cancelled, "The person said no.") }
        catch { throw Failure(.failed, "The library did not \(what): \(error.localizedDescription)") }
    }
    private func found(_ ids: [String]) throws -> PHFetchResult<PHAsset> {
        let all = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
        guard all.count > 0 else { throw Failure(.missing, "There is no such item.") }
        return all
    }

    func delete(ids: [String]) async throws -> LibraryEvent {
        try await read()
        let all = try found(ids)
        var gone: [String] = []
        all.enumerateObjects { asset, _, _ in gone.append(asset.localIdentifier) }
        try await change("delete them") { PHAssetChangeRequest.deleteAssets(all) }
        return .deleted(gone)
    }
    func favorite(id: String, on: Bool) async throws -> LibraryEvent {
        try await read()
        guard let asset = LibraryPlugin.asset(id) else { throw Failure(.missing, "There is no such item.") }
        guard asset.canPerform(.properties) else { throw Failure(.failed, "That item cannot be changed.") }
        try await change("mark it") { PHAssetChangeRequest(for: asset).isFavorite = on }
        return .changed
    }
    func addTo(album: String, ids: [String]) async throws -> LibraryEvent {
        try await read()
        guard let into = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [album], options: nil).firstObject else { throw Failure(.missing, "There is no such album.") }
        guard into.canPerform(.addContent) else { throw Failure(.failed, "Nothing can be added to that album.") }
        let all = try found(ids)
        try await change("take them") { PHAssetCollectionChangeRequest(for: into)?.addAssets(all) }
        return .changed
    }

    private let small = PHCachingImageManager()
    override func picture(_ key: String, covering size: CGSize) async -> Data? {
        // Never asks: a picture that is drawn is no moment to ask.
        guard may == .allowed || may == .partly, let asset = LibraryPlugin.asset(key) else { return nil }
        let how = PHImageRequestOptions()
        how.deliveryMode = .highQualityFormat
        how.resizeMode = .fast
        how.isNetworkAccessAllowed = true
        let image: UIImage? = await withCheckedContinuation { done in
            small.requestImage(for: asset, targetSize: size, contentMode: .aspectFill, options: how) { image, _ in done.resume(returning: image) }
        }
        guard let image else { return nil }
        return await Task.detached(priority: .userInitiated) { image.jpegData(compressionQuality: 0.85) }.value
    }
}
