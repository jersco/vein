import Foundation

/// What a person is told when something could not be written for lack of room.
let bloodNoRoom = "The phone has no room left. Free some space and try again."

/// Whether a write failed for lack of room, which the system says in several ways, sometimes inside another error.
func bloodFull(_ error: Error) -> Bool {
    var next: NSError? = error as NSError
    for _ in 0..<8 {
        guard let e = next else { break }
        if e.domain == NSCocoaErrorDomain && e.code == NSFileWriteOutOfSpaceError { return true }
        if e.domain == NSPOSIXErrorDomain && (e.code == Int(ENOSPC) || e.code == Int(EDQUOT)) { return true }
        next = e.userInfo[NSUnderlyingErrorKey] as? NSError
    }
    return false
}

/// What a person is told when something did not get through, or nil when the connection is not to blame.
func bloodLost(_ error: Error) -> String? {
    let e = error as NSError
    // A socket that breaks under an app says so in the system's own numbers: "Socket is not connected". A full phone
    // does too, and is not the connection's fault.
    if e.domain == NSPOSIXErrorDomain { return bloodFull(error) ? nil : "The connection was lost. Try again." }
    switch (error as? URLError)?.code {
    case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .timedOut, .dnsLookupFailed, .dataNotAllowed,
         .internationalRoamingOff, .callIsActive: return error.localizedDescription
    default: return nil
    }
}

/// How plugins name files. A path is relative to the app's Documents, `tmp:` paths are temporary, and
/// `asset:` paths are files in the app's `assets` folder.
enum BloodFiles {
    #if DEBUG && targetEnvironment(macCatalyst)
    /// Files of `assets` that were changed since the app was built, by name: `vein dev` has them read where they are written.
    static var fresh: [String: URL] = [:]
    #endif
    #if BLOOD_GUEST
    /// Vein Go: the folder of the project on screen. What it keeps is in there, apart from Go's own and other projects'.
    static var guest: URL?
    /// The identifier a project's web pages keep their cookies and storage under, from its folder's name.
    static func webStore(_ project: String) -> UUID? {
        var hex = Array(project.prefix(32))
        guard hex.count == 32 else { return nil }
        for at in [20, 16, 12, 8] { hex.insert("-", at: at) }
        return UUID(uuidString: String(hex))
    }
    /// Where a project's `tmp:` paths are.
    static func temporary(of project: String) -> URL { temporary.appending(path: "projects/\(project)", directoryHint: .isDirectory) }
    #endif
    /// The app's bundle id, also in its share screen, which is a program of its own inside the app.
    static let appBundle = Bundle.main.object(forInfoDictionaryKey: "BloodAppBundle") as? String ?? Bundle.main.bundleIdentifier ?? "blood"
    static func url(_ path: String) -> URL {
        #if BLOOD_GUEST
        if let guest {
            if path.hasPrefix("tmp:") { return inside(made(temporary(of: guest.lastPathComponent)), String(path.dropFirst(4))) }
            if path.hasPrefix("asset:") { return inside(guest.appending(path: "app/assets"), String(path.dropFirst(6))) }
            return inside(guest.appending(path: "data"), path)
        }
        #endif
        if path.hasPrefix("tmp:") { return inside(temporary, String(path.dropFirst(4))) }
        #if DEBUG && targetEnvironment(macCatalyst)
        if path.hasPrefix("asset:"), let now = fresh[String(path.dropFirst(6))] { return now }
        #endif
        if path.hasPrefix("asset:") { return inside(BloodResources().appending(path: "assets"), String(path.dropFirst(6))) }
        return inside(documents, path)
    }
    /// A path stays in the folder it names, as on Android (which refuses it): `../` out of it, and a link out of it,
    /// must not reach another project's data or the person's own files. Most callers cannot throw (a view's update, a
    /// picker callback), so a path that leads out names a fresh file inside the root, which is surely not there: reads
    /// find nothing and writes land nowhere that is ever read back. Both sides are resolved the same way, so /var and
    /// /private/var, and a link inside the root, are told apart from a way out of it.
    private static func inside(_ root: URL, _ relative: String) -> URL {
        let candidate = root.appending(path: relative)
        let folder = real(root)
        let place = real(candidate)
        if place == folder || place.hasPrefix(folder + "/") { return candidate }
        return root.appending(path: ".blood-outside-\(UUID().uuidString)")
    }
    /// Where it is with every link followed, also for a file that is not there yet: Apple follows links, and takes
    /// `/private` off, only for what exists. An iPhone keeps `tmp` in `/private/var/…`.
    private static func real(_ url: URL) -> String {
        var there = url.standardized, rest: [String] = []
        while there.pathComponents.count > 1, !FileManager.default.fileExists(atPath: there.path) {
            rest.insert(there.lastPathComponent, at: 0)
            there.deleteLastPathComponent()
        }
        let path = rest.reduce(there.resolvingSymlinksInPath().path) { $0 + "/" + $1 }
        return path.hasPrefix("/private/") ? String(path.dropFirst(8)) : path
    }
    /// For what the app keeps and nobody opens, such as its database.
    static var support: URL {
        #if BLOOD_GUEST
        if let guest { return made(guest.appending(path: "support", directoryHint: .isDirectory)) }
        #endif
        return home
    }
    private static func made(_ dir: URL) -> URL {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
    #if targetEnvironment(macCatalyst)
    // On a Mac these folders are shared by every app, and Documents is the person's own. The app keeps to a folder of its own.
    /// The app's own `support`, also while Vein Go shows a project.
    static let home = blood_unseen() ? made(BloodStateURL().deletingLastPathComponent()) : own(URL.applicationSupportDirectory)
    private static let documents = own(home, "Documents")
    private static let temporary = own(FileManager.default.temporaryDirectory)
    private static func own(_ parent: URL, _ name: String = Bundle.main.bundleIdentifier ?? "blood") -> URL {
        made(parent.appending(path: name, directoryHint: .isDirectory))
    }
    #else
    /// The app's own `support`, also while Vein Go shows a project.
    static let home = URL.applicationSupportDirectory
    private static let documents = URL.documentsDirectory
    private static let temporary = FileManager.default.temporaryDirectory
    #endif
}
