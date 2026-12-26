import CoreSpotlight
import UniformTypeIdentifiers

/// The app's things in Spotlight. Each is known by the address of its place, which a tap brings back to the app: see
/// `main.m`.
final class SearchPlugin: Plugin, SearchCalls {
    // A closed project's things would stay in Spotlight and open Vein Go.
    override func end() { CSSearchableIndex.default().deleteAllSearchableItems(completionHandler: nil) }
    func here() async throws -> SearchEvent { .here(CSSearchableIndex.isIndexingAvailable() ? .yes : .noneHere) }
    func add(items: [SearchItem]) async throws {
        try await CSSearchableIndex.default().indexSearchableItems(items.map { item in
            let about = CSSearchableItemAttributeSet(contentType: .content)
            about.title = item.title
            about.contentDescription = item.text
            about.keywords = item.words
            let hit = CSSearchableItem(uniqueIdentifier: item.at, domainIdentifier: "vein", attributeSet: about)
            // A month, unless it says otherwise.
            hit.expirationDate = .distantFuture
            return hit
        })
    }
    func remove(at: [String]) async throws { try await CSSearchableIndex.default().deleteSearchableItems(withIdentifiers: at) }
    func clear() async throws { try await CSSearchableIndex.default().deleteAllSearchableItems() }
}
