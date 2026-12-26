import HealthKit

/// Keeping what the app has in step with Health. Each entry carries Health's own sync identifier, which keeps one copy
/// of what two of the person's devices write, and the mark `health.sync` made of it, which says what it holds.
extension HealthPlugin {
    /// Before the identifiers of what `sync` writes, which tells them from other ones.
    nonisolated static let ours = "vein:"
    private static let marked = "VeinMark"

    private func may(_ kind: HealthKind) -> Bool { store.authorizationStatus(for: Kind(kind).type) == .sharingAuthorized }

    func writable(kinds: [HealthKind]) async throws -> HealthEvent { try await health { .writable(kinds.filter(may)) } }

    func sync(from: Double, until: Double, named: [HealthKind], scope: [HealthKind], items: [HealthItem]) async throws -> HealthEvent {
        // One behind the other: two at once would both find an entry missing and both write it.
        let before = syncing
        let next = Task { @MainActor in
            _ = try? await before?.value
            return try await health { try await match(from: from, until: until, named: named, scope: scope, items: items) }
        }
        syncing = next
        return try await next.value
    }

    private func match(from: Double, until: Double, named: [HealthKind], scope: [HealthKind], items: [HealthItem]) async throws -> HealthEvent {
        let allowed = scope.filter(may)
        var name: [HKQuantityType: HealthKind] = [:]
        for kind in allowed { name[Kind(kind).type] = kind }
        let refused = named.filter { !may($0) }
        // An entry of its own for each value that is not of a meal.
        let key = { (item: HealthItem) in item.food ? item.id : "\(item.id)\u{1f}\(item.values[0].kind)" }
        if allowed.isEmpty { return .synced(written: 0, removed: 0, refused: refused) }

        let window = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForSamples(withStart: Date(timeIntervalSince1970: from), end: Date(timeIntervalSince1970: until), options: .strictStartDate),
            HKQuery.predicateForObjects(from: HKSource.default()),
        ])
        let meals = try await HKSampleQueryDescriptor(predicates: [.correlation(type: HKCorrelationType(.food), predicate: window)], sortDescriptors: []).result(for: store)
        let samples = try await HKSampleQueryDescriptor(predicates: name.keys.map { .quantitySample(type: $0, predicate: window) }, sortDescriptors: []).result(for: store)
        var inside = Set<UUID>()
        var held: [HealthHeld<HealthKind>] = [], objects: [[HKObject]] = []
        func hold(_ object: HKObject, _ kinds: Set<HealthKind>, _ all: [HKObject]) {
            let id = object.metadata?[HKMetadataKeySyncIdentifier] as? String ?? ""
            held.append(HealthHeld(id: id.hasPrefix(Self.ours) ? String(id.dropFirst(Self.ours.count)) : "",
                                   mark: (object.metadata?[Self.marked] as? NSNumber)?.uint32Value ?? 0, kinds: kinds))
            objects.append(all)
        }
        for meal in meals {
            let parts = meal.objects.compactMap { $0 as? HKQuantitySample }
            for part in parts { inside.insert(part.uuid) }
            let theirs = parts.filter { name[$0.quantityType] != nil }
            // What may not be written may not be taken out either: it stays.
            hold(meal, Set(theirs.compactMap { name[$0.quantityType] }), [meal] + theirs)
        }
        for sample in samples where !inside.contains(sample.uuid) { hold(sample, name[sample.quantityType].map { [$0] } ?? [], [sample]) }

        let wanted = items.map { HealthWanted(id: key($0), mark: UInt32(truncatingIfNeeded: $0.mark), kinds: Set($0.values.map(\.kind))) }
        let plan = healthPlan(held: held, wanted: wanted, may: Set(allowed))
        let gone = plan.remove.flatMap { objects[$0] }
        if !gone.isEmpty { try await store.delete(gone) }

        let version = NSNumber(value: Int64(Date.now.timeIntervalSince1970 * 1000))
        let new: [HKObject] = plan.write.map { index in
            let item = items[index], at = Date(timeIntervalSince1970: item.at), mark = NSNumber(value: item.mark)
            func metadata(_ id: String) -> [String: Any] {
                var all: [String: Any] = [HKMetadataKeySyncIdentifier: Self.ours + id, HKMetadataKeySyncVersion: version, Self.marked: mark]
                if !item.name.isEmpty { all[HKMetadataKeyFoodType] = item.name }
                return all
            }
            let parts = item.values.filter { may($0.kind) }.map { value in
                let kind = Kind(value.kind)
                return HKQuantitySample(type: kind.type, quantity: HKQuantity(unit: kind.unit, doubleValue: value.value / kind.scale), start: at, end: at,
                                        metadata: metadata(item.food ? "\(item.id)\u{1f}\(value.kind)" : key(item)))
            }
            return item.food ? HKCorrelation(type: HKCorrelationType(.food), start: at, end: at, objects: Set<HKSample>(parts), metadata: metadata(item.id)) : parts[0]
        }
        if !new.isEmpty { try await store.save(new) }
        return .synced(written: new.count, removed: plan.remove.count, refused: refused)
    }
}
