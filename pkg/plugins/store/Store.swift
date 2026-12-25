import StoreKit
import UIKit

final class StorePlugin: Plugin, StoreCalls {
    private var found: [String: Product] = [:]

    override func setup() {
        // Purchases made on another device, approved later, refunded or renewed.
        Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                guard let self else { return }
                await self.emit(StoreEvent.owned(self.mine()))
            }
        }
    }
    func products(ids: [String]) async throws -> StoreEvent {
        var all: [String: StoreProduct] = [:]
        for id in ids { if let p = Practice.all[id] { all[id] = p.offer } }
        for p in try await find(ids.filter { all[$0] == nil }) { all[p.id] = await offer(p) }
        return .products(ids.compactMap { all[$0] })
    }
    func buy(id: String) async throws -> StoreEvent {
        if let p = Practice.all[id] {
            try await p.buy(over: screen)
            return .bought(id)
        }
        var product = found[id]
        if product == nil { product = try await find([id]).first }
        guard let product else { throw Failure(.missing, "The App Store has no product \(id).") }
        switch try await product.purchase() {
        case .success(.verified(let t)):
            await t.finish()
            return .bought(id)
        case .success(.unverified): throw Failure(.failed, "The App Store's receipt is not valid.")
        case .pending: return .pending(id)
        default: throw Failure(.cancelled, "Cancelled.")
        }
    }
    func owned() async throws -> StoreEvent { .owned(await mine()) }
    func restore() async throws -> StoreEvent {
        // Practice products need no account, and asking for one would only be in the way.
        if Practice.all.isEmpty { try await AppStore.sync() }
        return .owned(await mine())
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
    let id: String, name: String?, about: String?, price: Decimal, currency: String?, period: String?, trial: String?

    static let all: [String: Practice] = {
        #if DEBUG
        guard let words = Bundle.main.object(forInfoDictionaryKey: "VeinPracticeStore") as? String, let data = Data(base64Encoded: words), !data.isEmpty else { return [:] }
        do { return Dictionary(try JSONDecoder().decode([Practice].self, from: data).map { ($0.id, $0) }) { a, _ in a } }
        catch { print("The products under \"store\" in app.json cannot be read: \(error)") }
        #endif
        return [:]
    }()
    private static let key = "vein.practice.owned"
    static var owned: [String] { (UserDefaults.standard.stringArray(forKey: key) ?? []).filter { all[$0] != nil } }

    var offer: StoreProduct {
        let style = Decimal.FormatStyle.Currency(code: currency ?? "USD")
        var o = StoreProduct(id: id, name: name ?? id, about: about ?? "", price: price.formatted(style), period: period ?? "", monthly: "")
        if period == "year" { o.monthly = (price / 12).formatted(style.rounded(rule: .down)) }
        // "3 days", for whoever has not had it.
        let words = (trial ?? "").split(separator: " ")
        if words.count == 2, let n = Int(words[0]), !Self.owned.contains(id) { o.trial = StoreTrial(count: n, unit: words[1].hasSuffix("s") ? String(words[1].dropLast()) : String(words[1])) }
        return o
    }

    /// Asks as the App Store would, and lets you see what the app does when it goes wrong.
    func buy(over screen: UIViewController?) async throws {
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
        if !Self.owned.contains(id) { UserDefaults.standard.set(Self.owned + [id], forKey: Self.key) }
    }
}
