import Foundation
#if !targetEnvironment(macCatalyst)
import ActivityKit
#endif

/// What the app and its widgets both see. It lives in their App Group. Without that entitlement each side
/// keeps its own copy, so widgets still run but do not hear from the app.
enum BloodShared {
    static let group = Bundle.main.object(forInfoDictionaryKey: "BloodAppGroup") as? String ?? ""
    static let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    private static let store = folder == nil ? .standard : UserDefaults(suiteName: group) ?? .standard

    static func data(_ kind: String) -> String { store.string(forKey: "data.\(kind)") ?? "" }
    /// `byWidget` marks a change the app has not heard about yet.
    static func set(_ kind: String, _ data: String, byWidget: Bool) {
        store.set(data, forKey: "data.\(kind)")
        var news = Set(store.stringArray(forKey: "news") ?? [])
        if byWidget { news.insert(kind) } else { news.remove(kind) }
        store.set(Array(news), forKey: "news")
    }
    static func takeNews() -> [String] {
        store.synchronize()
        let news = store.stringArray(forKey: "news") ?? []
        if !news.isEmpty { store.set([String](), forKey: "news") }
        return news
    }
    static func picture(_ name: String) -> URL? { folder?.appending(path: "picture-\(name)") }
}

#if !targetEnvironment(macCatalyst) // A Mac has no Live Activities of its own.
/// A Live Activity. Its look is drawn by Blood in the app and travels as packed trees, by place: "lock",
/// "leading", "trailing", "center", "bottom", "compact_leading", "compact_trailing", "minimal".
/// `later` is what it shows once the activity is stale, which it is from the moment `at`.
struct BloodActivity: ActivityAttributes {
    struct Later: Codable, Hashable { var at: Double, parts: [String: Data] }
    struct ContentState: Codable, Hashable { var parts: [String: Data], later: Later? = nil }
    var name: String
}
#endif
