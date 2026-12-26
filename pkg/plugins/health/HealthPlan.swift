/// What `sync` does with what Health holds: which of it to take out, and which of the app's entries to write. Rules
/// with nothing of HealthKit in them, tested by scripts/test/health-test.sh. HealthPlan.kt has the same for Android.

/// Something Health holds: one food entry, or one sample.
struct HealthHeld<Kind: Hashable> {
    /// The entry it was written for, and "" where `sync` did not write it.
    var id: String
    /// What `sync` knew of it then.
    var mark: UInt32
    var kinds: Set<Kind>
    /// Written by this app.
    var mine = true
}

/// An entry the app has.
struct HealthWanted<Kind: Hashable> {
    var id: String
    var mark: UInt32
    var kinds: Set<Kind>
}

/// `may` are the kinds the app may write now. What is right is in neither list: the same mark, holding just those of its
/// kinds that may be written. A kind the person refused is neither written nor taken out, and nothing is written again
/// for it. What another app wrote is never named.
func healthPlan<Kind>(held: [HealthHeld<Kind>], wanted: [HealthWanted<Kind>], may: Set<Kind>) -> (remove: [Int], write: [Int]) {
    var byId: [String: HealthWanted<Kind>] = [:]
    for one in wanted { byId[one.id] = one }
    var right = Set<String>(), remove: [Int] = []
    for (at, one) in held.enumerated() {
        let kinds = one.kinds.intersection(may)
        if !one.mine || kinds.isEmpty { continue }
        // The first of two copies stays.
        if let want = byId[one.id], want.mark == one.mark, kinds == want.kinds.intersection(may), right.insert(one.id).inserted { continue }
        remove.append(at)
    }
    let write = wanted.indices.filter { !wanted[$0].kinds.isDisjoint(with: may) && !right.contains(wanted[$0].id) }
    return (remove, write)
}
