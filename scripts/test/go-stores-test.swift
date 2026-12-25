// What Vein Go does with the web storage of forgotten projects, with this file standing in for WebKit.
import Foundation

@MainActor final class WebKit {
    var stores: Set<UUID> = []
    var held: Set<UUID> = []
    var list: [String] = []
    var asked: [UUID] = []
    /// Run when the next wait between two tries begins.
    var meanwhile: (() async -> Void)?

    lazy var owed = OwedStores(
        kept: { self.list },
        keep: { self.list = $0 },
        remove: { id in
            self.asked.append(id)
            if self.held.contains(id) { throw CocoaError(.fileLocking) }
            self.stores.remove(id)
        },
        there: { Array(self.stores) },
        wait: { seconds in
            guard seconds > 0, let then = self.meanwhile else { return }
            self.meanwhile = nil
            await then()
        })
}

@MainActor func expect(_ what: Bool, _ words: String) {
    if !what { print("✗ \(words)"); exit(1) }
    print("✓ \(words)")
}

@main @MainActor struct Test {
    static func main() async {
        let (one, other) = (UUID(), UUID())

        let kit = WebKit()
        kit.stores = [one, other]
        kit.held = [one]
        kit.owed.owe([one, other])
        kit.meanwhile = { kit.held = [] }
        kit.owed.clear()
        await kit.owed.finished()
        expect(kit.stores.isEmpty && kit.list.isEmpty, "a store WebKit held for a while goes at a later try")

        // Forgotten, then trusted and opened again while WebKit still holds what it kept.
        let again = WebKit()
        again.stores = [one]
        again.held = [one]
        again.owed.owe([one])
        var before = 0
        again.meanwhile = {
            await again.owed.opening(one)
            before = again.asked.count
            again.held = []
        }
        again.owed.clear()
        await again.owed.finished()
        expect(again.asked.count == before && again.stores == [one], "what the project on screen keeps is not taken from under it")
        expect(again.list.isEmpty, "and it is not taken away when Vein Go next starts either")

        let none = WebKit()
        none.held = [one]
        none.owed.owe([one])
        none.owed.clear()
        await none.owed.finished()
        expect(none.list.isEmpty, "a project that had no web view is struck off")

        let stuck = WebKit()
        stuck.stores = [one]
        stuck.held = [one]
        stuck.owed.owe([one])
        stuck.owed.clear()
        await stuck.owed.finished()
        expect(stuck.list == [one.uuidString] && stuck.asked.count == 4, "one held all along is tried four times and kept for the next start")
    }
}
