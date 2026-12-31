import StoreKit
import UIKit

final class StorePlugin: Plugin, StoreCalls {
    private var found: [String: Product] = [:]
    private static let listed = "vein.store.consumables"
    private var rules = StoreRules(listed: Set(UserDefaults.standard.stringArray(forKey: StorePlugin.listed) ?? []))

    override func setup() {
        // Purchases made on another device, approved later, refunded or renewed. As the app starts, the App Store also
        // sends what was not finished, which is why this plugin is made then.
        Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if await self.take(result) { await self.emit(StoreEvent.owned(self.mine())) }
            }
        }
    }
    /// Does with a transaction what the rules say. True where what the person keeps may have changed.
    private func take(_ result: VerificationResult<Transaction>, again: Bool = false) async -> Bool {
        let t = result.unsafePayloadValue
        var about = StoreFound(product: t.productID, payment: String(t.id), consumable: t.productType == .consumable, revoked: t.revocationDate != nil)
        if case .unverified = result { about.verified = false }
        switch rules.see(about, again: again) {
        case .leave: return false
        case .tell:
            emit(StoreEvent.paid(purchase(t, proof: result.jwsRepresentation)))
            return false
        case .keep, .drop:
            await t.finish()
            return true
        }
    }
    private func purchase(_ t: Transaction, proof: String) -> StorePurchase {
        StorePurchase(product: t.productID, payment: String(t.id), proof: proof, count: t.purchasedQuantity)
    }
    func products(ids: [String]) async throws -> StoreEvent {
        var all: [String: StoreProduct] = [:]
        for id in ids { if let p = Practice.all[id] { all[id] = p.offer } }
        for p in try await find(ids.filter { all[$0] == nil }) { all[p.id] = await offer(p) }
        return .products(ids.compactMap { all[$0] })
    }
    func buy(id: String) async throws -> StoreEvent {
        try needsWindow()
        if let p = Practice.all[id] {
            if let why = rules.refusal(id, consumable: p.used) { throw Failure(.failed, why) }
            // As at the App Store: a payment that was never finished is what there is to have.
            if let owed = Practice.owed.first(where: { $0.product == id }) { return .paid(owed) }
            if let paid = try await p.buy(over: screen) { return .paid(paid) }
            return .bought(id)
        }
        var product = found[id]
        if product == nil { product = try await find([id]).first }
        guard let product else { throw Failure(.missing, "The App Store has no product \(id).") }
        // Before the payment sheet: a list that was forgotten costs nobody anything.
        if let why = rules.refusal(id, consumable: product.type == .consumable) { throw Failure(.failed, why) }
        switch try await product.purchase() {
        case .success(let result):
            guard case .verified(let t) = result else { throw Failure(.failed, "The App Store's receipt is not valid.") }
            if product.type != .consumable {
                await t.finish()
                return .bought(id)
            }
            // The answer to this call tells it, so nothing else needs to.
            _ = rules.see(StoreFound(product: id, payment: String(t.id), consumable: true), again: true)
            return .paid(purchase(t, proof: result.jwsRepresentation))
        case .pending: return .pending(id)
        default: throw Failure(.cancelled, "Cancelled.")
        }
    }
    func owned() async throws -> StoreEvent { .owned(await mine()) }
    func restore() async throws -> StoreEvent {
        try needsWindow()
        // Practice products need no account, and asking for one would only be in the way.
        if Practice.all.isEmpty { try await AppStore.sync() }
        return .owned(await mine())
    }
    func consumables(ids: [String]) async throws -> StoreEvent {
        rules.listed = Set(ids)
        UserDefaults.standard.set(ids, forKey: Self.listed)
        for await result in Transaction.unfinished { _ = await take(result, again: true) }
        for owed in Practice.owed where rules.listed.contains(owed.product) { emit(StoreEvent.paid(owed)) }
        return .owned(await mine())
    }
    func finish(payment: String) async throws -> StoreEvent {
        if !Practice.finish(payment) {
            for await result in Transaction.unfinished {
                if case .verified(let t) = result, String(t.id) == payment { await t.finish() }
            }
        }
        rules.finished(payment)
        return .finished(payment)
    }
    private func find(_ ids: [String]) async throws -> [Product] {
        if ids.isEmpty { return [] }
        let all = try await Product.products(for: ids)
        for p in all { found[p.id] = p }
        return ids.compactMap { found[$0] }
    }
    private func mine() async -> [String] {
        var ids = Practice.owned
        for await result in Transaction.currentEntitlements { if case .verified(let t) = result { ids.append(t.productID) } }
        return ids
    }
    private func offer(_ p: Product) async -> StoreProduct {
        var o = StoreProduct(id: p.id, name: p.displayName, about: p.description, price: p.displayPrice, period: "", monthly: "")
        guard let s = p.subscription else { return o }
        o.period = word(s.subscriptionPeriod).unit
        if s.subscriptionPeriod.unit == .year { o.monthly = (p.price / Decimal(12 * s.subscriptionPeriod.value)).formatted(p.priceFormatStyle.rounded(rule: .down)) }
        if let first = s.introductoryOffer, first.paymentMode == .freeTrial, await s.isEligibleForIntroOffer { let free = word(first.period); o.trial = StoreTrial(count: free.count, unit: free.unit) }
        return o
    }
    /// The App Store writes a week as 7 days.
    private func word(_ p: Product.SubscriptionPeriod) -> (count: Int, unit: String) {
        switch p.unit {
        case .day: p.value % 7 == 0 ? (Int(p.value / 7), "week") : (Int(p.value), "day")
        case .week: (Int(p.value), "week")
        case .month: (Int(p.value), "month")
        case .year: (Int(p.value), "year")
        @unknown default: (Int(p.value), "period")
        }
    }
}

/// A product from `"store"` in app.json. Only a build made for development has any.
@MainActor private struct Practice: Decodable {
    let id: String, name: String?, about: String?, price: Decimal, currency: String?, period: String?, trial: String?, consumable: Bool?
    var used: Bool { consumable ?? false }

    static let all: [String: Practice] = {
        #if DEBUG
        guard let words = Bundle.main.object(forInfoDictionaryKey: "VeinPracticeStore") as? String, let data = Data(base64Encoded: words), !data.isEmpty else { return [:] }
        do { return Dictionary(try JSONDecoder().decode([Practice].self, from: data).map { ($0.id, $0) }) { a, _ in a } }
        catch { print("The products under \"store\" in app.json cannot be read: \(error)") }
        #endif
        return [:]
    }()
    private static let key = "vein.practice.owned"
    static var owned: [String] { (UserDefaults.standard.stringArray(forKey: key) ?? []).filter { all[$0]?.used == false } }
    /// Payments that are not finished, each written "payment|product".
    private static let owedKey = "vein.practice.owed"
    private static var lines: [String] { UserDefaults.standard.stringArray(forKey: owedKey) ?? [] }
    static var owed: [StorePurchase] {
        lines.compactMap { line in
            let parts = line.split(separator: "|", maxSplits: 1).map(String.init)
            guard parts.count == 2, all[parts[1]]?.used == true else { return nil }
            return StorePurchase(product: parts[1], payment: parts[0], proof: parts[0], count: 1)
        }
    }
    /// True for a practice payment, which is gone after this.
    static func finish(_ payment: String) -> Bool {
        if !payment.hasPrefix("practice-") { return false }
        UserDefaults.standard.set(lines.filter { !$0.hasPrefix("\(payment)|") }, forKey: owedKey)
        return true
    }

    var offer: StoreProduct {
        let style = Decimal.FormatStyle.Currency(code: currency ?? "USD")
        var o = StoreProduct(id: id, name: name ?? id, about: about ?? "", price: price.formatted(style), period: period ?? "", monthly: "")
        if period == "year" { o.monthly = (price / 12).formatted(style.rounded(rule: .down)) }
        // "3 days", for whoever has not had it.
        let words = (trial ?? "").split(separator: " ")
        if words.count == 2, let n = Int(words[0]), !Self.owned.contains(id) { o.trial = StoreTrial(count: n, unit: words[1].hasSuffix("s") ? String(words[1].dropLast()) : String(words[1])) }
        return o
    }

    /// Asks as the App Store would, and lets you see what the app does when it goes wrong. The payment, for what is used up.
    func buy(over screen: UIViewController?) async throws -> StorePurchase? {
        guard let screen else { throw Failure(.unavailable, "The app has no window.") }
        let o = offer
        let answer: Int = await withCheckedContinuation { done in
            let ask = UIAlertController(title: "Practice purchase", message: "\(o.name), \(o.price)\(o.period.isEmpty ? "" : " a \(o.period)").\nThis is a development build, so no money moves.", preferredStyle: .alert)
            ask.addAction(UIAlertAction(title: "Buy", style: .default) { _ in done.resume(returning: 0) })
            ask.addAction(UIAlertAction(title: "Fail", style: .default) { _ in done.resume(returning: 1) })
            ask.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in done.resume(returning: 2) })
            screen.present(ask, animated: true)
        }
        if answer == 1 { throw Failure(.failed, "The practice purchase failed, as you asked.") }
        if answer == 2 { throw Failure(.cancelled, "Cancelled.") }
        if used {
            let payment = "practice-\(UUID().uuidString)"
            UserDefaults.standard.set(Self.lines + ["\(payment)|\(id)"], forKey: Self.owedKey)
            return StorePurchase(product: id, payment: payment, proof: payment, count: 1)
        }
        if !Self.owned.contains(id) { UserDefaults.standard.set(Self.owned + [id], forKey: Self.key) }
        return nil
    }
}
