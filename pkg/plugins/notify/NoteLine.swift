/// One thing after another with the phone's notification service, off the main thread. The service can take as long as it
/// likes to answer, and some calls wait for it, so none of that may hold the screen up. What is asked first is done
/// first: a note taken away and then planned again under its id is there in the end. Tested by
/// scripts/test/note-line-test.sh.
@MainActor final class NoteLine {
    private var last: Task<Void, Never>?

    /// Runs `work` once all that was asked before is done.
    func take<T: Sendable>(_ work: @escaping @Sendable () async throws -> T) async throws -> T {
        // Nothing here waits before `last` is moved on, so the line is in the order of the calls.
        let before = last
        let mine = Task.detached(priority: .userInitiated) {
            await before?.value
            return try await work()
        }
        last = Task.detached { _ = await mine.result }
        return try await mine.value
    }
}
