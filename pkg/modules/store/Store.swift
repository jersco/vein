import StoreKit
import UIKit

final class StoreModule: Module {
    private var products: [String: Product] = [:]

    override func setup() {
        // Purchases made on another device, approved later, refunded or renewed.
        Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await self?.owned { fill in self?.emit("owned", fill) }
            }
        }
        on("products", waiting: { [unowned self] call in
            let ids = call.args.list { call.args.text() }
            var all: [String: Offer] = [:]
            for id in ids { if let p = Practice.all[id] { all[id] = p.offer } }
            for p in try await find(ids.filter { all[$0] == nil }) { all[p.id] = await offer(p) }
            call.reply("products") {
                $0.list(ids.compactMap { all[$0] }) {
                    $0.text($1.id); $0.text($1.name); $0.text($1.about); $0.text($1.price); $0.text($1.period); $0.text($1.monthly); $0.int($1.trial.count); $0.text($1.trial.unit)
                }
            }
        })
        on("buy", waiting: { [unowned self] call in
            let id = call.args.text()
            if let p = Practice.all[id] {
                try await p.buy(over: screen)
                call.reply("bought") { $0.text(id) }
                return
            }
            var product = products[id]
            if product == nil { product = try await find([id]).first }
            guard let product else { throw Failure(.missing, "The App Store has no product \(id).") }
            switch try await product.purchase() {
            case .success(.verified(let t)):
                await t.finish()
                call.reply("bought") { $0.text(id) }
            case .success(.unverified): throw Failure(.failed, "The App Store's receipt is not valid.")
            case .pending: call.reply("pending") { $0.text(id) }
            default: throw Failure(.cancelled, "Cancelled.")
            }
        })
        on("owned", waiting: { [unowned self] call in await owned { call.reply("owned", $0) } })
        on("restore", waiting: { [unowned self] call in
            // Practice products need no account, and asking for one would only be in the way.
            if Practice.all.isEmpty { try await AppStore.sync() }
            await owned { call.reply("owned", $0) }
        })
    }
    private func find(_ ids: [String]) async throws -> [Product] {
        if ids.isEmpty { return [] }
        let found = try await Product.products(for: ids)
        for p in found { products[p.id] = p }
        return ids.compactMap { products[$0] }
    }
    private func owned(_ send: (@escaping (inout PacketWriter) -> Void) -> Void) async {
        var ids = Practice.owned
        for await result in Transaction.currentEntitlements { if case .verified(let t) = result { ids.append(t.productID) } }
        send { $0.list(ids) { $0.text($1) } }
    }
    private func offer(_ p: Product) async -> Offer {
        var o = Offer(id: p.id, name: p.displayName, about: p.description, price: p.displayPrice)
        guard let s = p.subscription else { return o }
        o.period = word(s.subscriptionPeriod).unit
        if s.subscriptionPeriod.unit == .year { o.monthly = (p.price / Decimal(12 * s.subscriptionPeriod.value)).formatted(p.priceFormatStyle.rounded(rule: .down)) }
        if let first = s.introductoryOffer, first.paymentMode == .freeTrial, await s.isEligibleForIntroOffer { o.trial = word(first.period) }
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

/// What the app is told about a product.
private struct Offer { var id, name, about, price: String; var period = "", monthly = ""; var trial: (count: Int, unit: String) = (0, "") }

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

    var offer: Offer {
        let style = Decimal.FormatStyle.Currency(code: currency ?? "USD")
        var o = Offer(id: id, name: name ?? id, about: about ?? "", price: price.formatted(style), period: period ?? "")
        if period == "year" { o.monthly = (price / 12).formatted(style.rounded(rule: .down)) }
        // "3 days", for whoever has not had it.
        let words = (trial ?? "").split(separator: " ")
        if words.count == 2, let n = Int(words[0]), !Self.owned.contains(id) { o.trial = (n, words[1].hasSuffix("s") ? String(words[1].dropLast()) : String(words[1])) }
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
