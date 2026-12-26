import Foundation

/// The web data stores of forgotten projects that are not gone yet. WebKit and the list itself are handed in, so that
/// `scripts/test/go-stores-test.sh` can stand in for them.
@MainActor final class OwedStores {
    private let kept: () -> [String]
    private let keep: ([String]) -> Void
    /// Takes one away, and throws while WebKit still holds it.
    private let remove: (UUID) async throws -> Void
    private let there: () async -> [UUID]
    private let wait: (Int) async -> Void
    private var clearing: Task<Void, Never>?

    init(kept: @escaping () -> [String], keep: @escaping ([String]) -> Void, remove: @escaping (UUID) async throws -> Void,
         there: @escaping () async -> [UUID], wait: @escaping (Int) async -> Void) {
        (self.kept, self.keep, self.remove, self.there, self.wait) = (kept, keep, remove, there, wait)
    }

    func owe(_ ids: [UUID]) { keep(Array(Set(kept() + ids.map(\.uuidString)))) }

    private func gone(_ id: String) { keep(kept().filter { $0 != id }) }

    /// Before a project is shown. One forgotten and trusted again before its web storage was gone has that store once
    /// more: it is taken away now if WebKit lets it go, and is struck off the list either way, so that no later try takes
    /// away what the project on screen keeps.
    func opening(_ store: UUID?) async {
        guard let store, kept().contains(store.uuidString) else { return }
        try? await remove(store)
        gone(store.uuidString)
    }

    /// Takes away what is owed. WebKit refuses a store for some seconds after its view is gone, so it is asked a few
    /// times, and what is still there is tried again when Vein Go next starts.
    func clear() {
        guard !kept().isEmpty else { return }
        let before = clearing
        clearing = Task { @MainActor in
            await before?.value
            var why = ""
            for seconds in [0, 2, 5, 15] where !kept().isEmpty {
                await wait(seconds)
                for id in kept() where kept().contains(id) {
                    guard let store = UUID(uuidString: id) else { gone(id); continue }
                    do {
                        try await remove(store)
                        gone(id)
                    } catch {
                        why = error.localizedDescription
                        // A project that had no web view has nothing to remove.
                        if !(await there()).contains(store) { gone(id) }
                    }
                }
            }
            if !kept().isEmpty { NSLog("Vein Go: web storage of %d forgotten projects is still on this phone (%@). It is tried again when Vein Go next starts.", kept().count, why) }
        }
    }

    func finished() async { await clearing?.value }
}
