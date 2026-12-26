// The order and the thread of what is asked of the notification service: scripts/test/note-line-test.sh. The service here
// is slow to take a note away, as the phone's can be, and waits while it is, as some of the phone's calls do.
import Foundation

final class Centre: @unchecked Sendable {
    private let lock = NSLock()
    private var ids: Set<String> = ["meal"]
    func add(_ id: String) { lock.withLock { _ = ids.insert(id) } }
    func remove(_ id: String) { Thread.sleep(forTimeInterval: 0.3); lock.withLock { _ = ids.remove(id) } }
    var waiting: Set<String> { lock.withLock { ids } }
}

struct Refused: Error {}

@main struct NoteLineTest {
    @MainActor static func main() async {
        let line = NoteLine(), centre = Centre()
        let began = Date()
        // As the app's calls come: each its own task on the main thread, in the order it asked.
        let cancel = Task { @MainActor in try await line.take { centre.remove("meal") } }
        let refused = Task { @MainActor in try await line.take { throw Refused() } }
        let plan = Task { @MainActor in try await line.take { centre.add("meal") } }
        await Task.yield()
        let held = Date().timeIntervalSince(began)
        _ = try? await cancel.value
        var said = false
        do { try await refused.value } catch is Refused { said = true } catch {}
        _ = try? await plan.value
        check(held < 0.2, "the main thread is free while the service is slow", "held for \(held) s")
        check(centre.waiting == ["meal"], "a note taken away and planned again is there", "waiting: \(centre.waiting)")
        check(said, "a refusal is told to the one who asked, and the next goes on", "not told")
        exit(failed ? 1 : 0)
    }
}

@MainActor var failed = false
@MainActor func check(_ ok: Bool, _ what: String, _ why: String) {
    print(ok ? "  ok  \(what)" : "  FAILED  \(what): \(why)")
    if !ok { failed = true }
}
