import HealthKit

/// `health.wake_on`: Health says when a kind has changed, and starts the app for it when it is closed. How far each
/// kind has been read is kept only once the app has handled the news, so what it did not finish with is told again.
extension HealthPlugin {
    private static let followed = "blood.health.wake"
    private static let place = "blood.health.seen."

    var waking: [HealthKind] {
        let names = UserDefaults.standard.stringArray(forKey: Self.followed) ?? []
        return HealthKind.allCases.filter { names.contains("\($0)") }
    }

    func wakeOn(kinds: [HealthKind]) async throws {
        try await health {
            let old = waking
            for kind in old where !kinds.contains(kind) {
                try? await store.disableBackgroundDelivery(for: Kind(kind).type)
                forget(kind)
            }
            for kind in kinds {
                // Only what comes from here on is news.
                if !old.contains(kind) { reached([kind: try await changes(kind, since: nil).anchor]) }
                do { try await store.enableBackgroundDelivery(for: Kind(kind).type, frequency: .immediate) } catch let error as HKError where error.code == .errorAuthorizationDenied {
                    // The same code stands for a build without the right to be woken.
                    throw Failure(.unavailable, "Health will not wake this app: add \"com.apple.developer.healthkit.background-delivery\": true under \"entitlements\" in app.json. (\(error.localizedDescription))")
                }
            }
            UserDefaults.standard.set(kinds.map { "\($0)" }, forKey: Self.followed)
            observe()
        }
    }

    /// The query that hears of it, made again each time the app starts.
    func observe() {
        if let observing { store.stop(observing) }
        observing = nil
        let kinds = waking
        guard !kinds.isEmpty, HKHealthStore.isHealthDataAvailable() else { return }
        let query = HKObserverQuery(queryDescriptors: kinds.map { HKQueryDescriptor(sampleType: Kind($0).type, predicate: nil) }) { [weak self] _, _, done, error in
            let answer = Answer(done)
            Task { @MainActor in
                guard let self, error == nil else { return answer.give() }
                self.look(answer)
            }
        }
        observing = query
        store.execute(query)
    }

    func stopWaking() {
        for kind in waking { forget(kind) }
        UserDefaults.standard.removeObject(forKey: Self.followed)
        observe()
        store.disableAllBackgroundDelivery { _, _ in }
    }

    /// Reads what changed, tells the app of it, and answers Health when the app has handled it.
    private func look(_ answer: Answer) {
        let before = looking
        looking = Task { @MainActor in
            await before?.value
            var news: [HealthKind] = [], to: [HealthKind: HKQueryAnchor] = [:]
            for kind in waking {
                // A locked phone reads nothing: it is read with the next change.
                guard let found = try? await changes(kind, since: seen[kind] ?? stored(kind)) else { continue }
                if found.news { news.append(kind) }
                to[kind] = found.anchor
                seen[kind] = found.anchor
            }
            if news.isEmpty { reached(to); return answer.give() }
            wake(done: { [weak self] handled in
                // Not finished with in time: told again the next time.
                if handled { self?.reached(to) } else { for kind in news { self?.seen[kind] = nil } }
                answer.give()
            }) { HealthEvent.news(kinds: news, job: $0) }
        }
    }

    /// Whether others have written or removed something of a kind since `since`, and where that reading got to.
    private func changes(_ kind: HealthKind, since: HKQueryAnchor?) async throws -> (news: Bool, anchor: HKQueryAnchor) {
        // The first reading only asks where Health is now.
        let recent = since == nil ? HKQuery.predicateForSamples(withStart: Date.now.addingTimeInterval(-60), end: nil) : nil
        let found = try await HKAnchoredObjectQueryDescriptor(predicates: [.quantitySample(type: Kind(kind).type, predicate: recent)], anchor: since).result(for: store)
        let added = found.addedSamples.contains { $0.sourceRevision.source != HKSource.default() }
        // What `sync` took out itself is no news.
        let removed = found.deletedObjects.contains { !(($0.metadata?[HKMetadataKeySyncIdentifier] as? String)?.hasPrefix(Self.ours) ?? false) }
        return (since != nil && (added || removed), found.newAnchor)
    }

    private func stored(_ kind: HealthKind) -> HKQueryAnchor? {
        UserDefaults.standard.data(forKey: Self.place + "\(kind)").flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: $0) }
    }

    private func reached(_ all: [HealthKind: HKQueryAnchor]) {
        for (kind, anchor) in all { UserDefaults.standard.set(try? NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true), forKey: Self.place + "\(kind)") }
    }

    private func forget(_ kind: HealthKind) {
        seen[kind] = nil
        UserDefaults.standard.removeObject(forKey: Self.place + "\(kind)")
    }
}

/// Health's completion handler, which it takes from any thread.
private final class Answer: @unchecked Sendable {
    private let done: () -> Void
    init(_ done: @escaping () -> Void) { self.done = done }
    func give() { done() }
}
