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
/// A Live Activity. Its look is drawn by Blood in the app and travels packed: `z` is raw DEFLATE of the trees of eight
/// places, each with its length before it, then of eight more when there is a later drawing, which shows once the
/// activity is stale, from the moment `at`. `widgets.show_activity` packs it.
struct BloodActivity: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var z: Data, at: Double? = nil

        /// The trees by place, of the later drawing if `later` and there is one. Empty ones are left out.
        func parts(later: Bool) -> [String: Data] {
            guard let data = try? (z as NSData).decompressed(using: .zlib) as Data else { return [:] }
            var all: [String: Data] = [:]
            var at = 0
            let places = ["lock", "compact_leading", "compact_trailing", "minimal", "leading", "trailing", "center", "bottom"]
            for drawing in 0..<(later && self.at != nil ? 2 : 1) {
                for place in places {
                    guard at + 4 <= data.count else { return all }
                    let size = (0..<4).reduce(0) { $0 | Int(data[at + $1]) << ($1 * 8) }
                    at += 4
                    if drawing == (later && self.at != nil ? 1 : 0), size > 0 { all[place] = data.subdata(in: at..<min(at + size, data.count)) }
                    at += size
                }
            }
            return all
        }
    }
    var name: String
}
#endif
