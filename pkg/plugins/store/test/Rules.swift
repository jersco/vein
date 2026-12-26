// What a transaction is told as, one thing after another, as the App Store reports them:
// pkg/plugins/store/StoreRules.swift. Google Play's are in Rules.kt.

private func check(_ yes: Bool, _ what: String = "", line: Int = #line) { precondition(yes, "line \(line) \(what)") }
private func coins(_ payment: String, verified: Bool = true, revoked: Bool = false) -> StoreFound { StoreFound(product: "coins", payment: payment, consumable: true, verified: verified, revoked: revoked) }

@main struct StoreTest {
    static func main() {
        var rules = StoreRules(listed: ["coins"])
        // Told once, and again on each `consumables`.
        check(rules.see(coins("1")) == .tell)
        check(rules.see(coins("1")) == .leave)
        check(rules.see(coins("1"), again: true) == .tell)
        // The app is killed between Paid and finish, or between giving and finish: the next run is told the same payment.
        rules = StoreRules(listed: ["coins"])
        check(rules.see(coins("1")) == .tell)
        // Finished, and a new payment.
        rules.finished("1")
        check(rules.see(coins("2")) == .tell)
        // Unverified is never told and never finished.
        check(rules.see(coins("3", verified: false), again: true) == .leave)
        check(rules.see(StoreFound(product: "pro", payment: "4", verified: false)) == .leave)
        // Taken back: nothing is given.
        check(rules.see(coins("2", revoked: true), again: true) == .drop)
        // What is kept is finished at once, listed or not, and StoreKit's word on what is used up stands.
        check(rules.see(StoreFound(product: "pro", payment: "5")) == .keep)
        check(StoreRules().see_once(coins("6")) == .tell, "a payment is told even before the list is given")
        // A forgotten list stops before the sheet, in words that say what to call.
        check(StoreRules().refusal("coins", consumable: true)?.contains("store.consumables") == true)
        check(rules.refusal("coins", consumable: true) == nil)
        check(rules.refusal("coins", consumable: false) != nil)
        check(StoreRules().refusal("pro", consumable: false) == nil)
        print("✓ store rules, iPhone")
    }
}

extension StoreRules {
    func see_once(_ f: StoreFound) -> StoreStep { var copy = self; return copy.see(f) }
}
