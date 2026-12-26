/// One transaction as the App Store reports it, with nothing of the phone in it.
struct StoreFound: Equatable {
    var product: String, payment: String
    var consumable = false, verified = true, revoked = false
}

/// What is done with one.
enum StoreStep: Equatable {
    /// Unverified, or told already: nothing, and it is never finished.
    case leave
    /// Paid and not used up: told, and left unfinished until the app finishes it.
    case tell
    /// Kept: finished at once, and what the person owns is told.
    case keep
    /// Taken back by the App Store: finished, and nothing is given.
    case drop
}

/// Decides what each transaction is told as. StoreKit itself says which products are used up.
struct StoreRules {
    /// What the app has said is used up.
    var listed: Set<String> = []
    /// The payments the app has heard of in this run and not finished.
    private var told: Set<String> = []

    init(listed: Set<String> = []) { self.listed = listed }

    /// `again` is the app asking: every payment that is not finished is told.
    mutating func see(_ f: StoreFound, again: Bool = false) -> StoreStep {
        if !f.verified { return .leave }
        if f.revoked { told.remove(f.payment); return .drop }
        if !f.consumable { return .keep }
        return told.insert(f.payment).inserted || again ? .tell : .leave
    }

    mutating func finished(_ payment: String) { told.remove(payment) }

    /// Why `buy` must not open the payment sheet, or nil. A forgotten list costs nobody anything this way.
    func refusal(_ product: String, consumable: Bool) -> String? {
        if consumable && !listed.contains(product) { return "\"\(product)\" is used up: name it with `store.consumables` before buying it." }
        if !consumable && listed.contains(product) { return "\"\(product)\" is kept, not used up: take it out of `store.consumables`." }
        return nil
    }
}
