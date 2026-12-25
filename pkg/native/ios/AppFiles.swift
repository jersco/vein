import Foundation

/// How modules name files. A path is relative to the app's Documents, `tmp:` paths are temporary, and
/// `asset:` paths are files in the app's `assets` folder.
enum BloodFiles {
    #if BLOOD_GUEST
    /// Vein Go: the folder of the project on screen. Its files and its assets are in there, apart from Go's own.
    static var guest: URL?
    #endif
    static func url(_ path: String) -> URL {
        #if BLOOD_GUEST
        if let guest, !path.hasPrefix("tmp:") {
            if path.hasPrefix("asset:") { return guest.appending(path: "app/assets").appending(path: path.dropFirst(6)) }
            return guest.appending(path: "data").appending(path: path)
        }
        #endif
        if path.hasPrefix("tmp:") { return temporary.appending(path: path.dropFirst(4)) }
        if path.hasPrefix("asset:") { return (Bundle.main.resourceURL ?? URL(filePath: "/")).appending(path: "assets").appending(path: path.dropFirst(6)) }
        return documents.appending(path: path)
    }
    #if targetEnvironment(macCatalyst)
    // On a Mac these folders are shared by every app, and Documents is the person's own. The app keeps to a folder of its own.
    /// For what the app keeps and nobody opens, such as its database.
    static let support = own(URL.applicationSupportDirectory)
    private static let documents = own(support, "Documents")
    private static let temporary = own(FileManager.default.temporaryDirectory)
    private static func own(_ parent: URL, _ name: String = Bundle.main.bundleIdentifier ?? "blood") -> URL {
        let dir = parent.appending(path: name, directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
    #else
    /// For what the app keeps and nobody opens, such as its database.
    static let support = URL.applicationSupportDirectory
    private static let documents = URL.documentsDirectory
    private static let temporary = FileManager.default.temporaryDirectory
    #endif
}
