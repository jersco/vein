import RevenueCat
import UIKit

/// RevenueCat's own kit. What it throws goes on with its error number, which `revenuecat.heard` reads.
final class RevenuecatPlugin: Plugin, RevenuecatCalls {
    private var listening: Task<Void, Never>?
    private var found: Offerings?

    override func end() { listening?.cancel() }

    private func kit() throws -> Purchases {
        guard Purchases.isConfigured else { throw Failure(.failed, "Call revenuecat.configure first.") }
        return Purchases.shared
    }
    private func asked<T>(_ work: (Purchases) async throws -> T) async throws -> T {
        let kit = try kit()
        do { return try await work(kit) } catch { throw revenuecatFailure(error) }
    }

    func configure(configuration: RevenuecatConfiguration) async throws {
        guard !configuration.apple.isEmpty else { throw Failure(.unavailable, "revenuecat.configure has no apple key.") }
        var making = Configuration.builder(withAPIKey: configuration.apple)
        if !configuration.appUserId.isEmpty { making = making.with(appUserID: configuration.appUserId) }
        Purchases.configure(with: making.build())
        listening?.cancel()
        // Says what there is at once, when something is kept, and then each change.
        listening = Task { [weak self] in
            for await info in Purchases.shared.customerInfoStream {
                guard let self else { return }
                self.emit(RevenuecatEvent.customerInfo(revenuecatRead(info)))
            }
        }
    }
    func refused(words: String) async throws -> RevenuecatEvent { throw Failure(.failed, words) }

    private func fetch() async throws -> Offerings {
        let all = try await asked { try await $0.offerings() }
        found = all
        return all
    }
    func offerings() async throws -> RevenuecatEvent {
        let all = try await fetch()
        let products = Set(all.all.values.flatMap { $0.availablePackages.map(\.storeProduct.productIdentifier) })
        let eligible = try await kit().checkTrialOrIntroDiscountEligibility(productIdentifiers: Array(products))
        let offering = { (o: Offering) in
            RevenuecatOffering(id: o.identifier, about: o.serverDescription, availablePackages: o.availablePackages.map { self.read($0, in: o, eligible[$0.storeProduct.productIdentifier]?.status == .eligible) })
        }
        return .offerings(RevenuecatOfferings(current: all.current.map(offering), all: all.all.values.sorted { $0.identifier < $1.identifier }.map(offering)))
    }
    func purchase(offering: String, package: String) async throws -> RevenuecatEvent {
        var all = found
        if all == nil { all = try await fetch() }
        guard let one = all?.all[offering]?.package(identifier: package) else { throw Failure(.missing, "RevenueCat offers no package \(package) in \(offering).") }
        let done = try await asked { try await $0.purchase(package: one) }
        if done.userCancelled { return .cancelled }
        return .purchased(one.storeProduct.productIdentifier, revenuecatRead(done.customerInfo))
    }
    func restore() async throws -> RevenuecatEvent { .customerInfo(revenuecatRead(try await asked { try await $0.restorePurchases() })) }
    func customerInfo() async throws -> RevenuecatEvent { .customerInfo(revenuecatRead(try await asked { try await $0.customerInfo() })) }
    func logIn(appUserId: String) async throws -> RevenuecatEvent { .customerInfo(revenuecatRead(try await asked { try await $0.logIn(appUserId).customerInfo })) }
    func logOut() async throws -> RevenuecatEvent { .customerInfo(revenuecatRead(try await asked { try await $0.logOut() })) }
    func setAttributes(attributes: [RevenuecatAttribute]) async throws {
        try kit().attribution.setAttributes(Dictionary(attributes.map { ($0.key, $0.value) }) { _, last in last })
    }
    func manageSubscriptions() async throws { try await asked { try await $0.showManageSubscriptions() } }

    private func read(_ package: Package, in offering: Offering, _ eligible: Bool) -> RevenuecatPackage {
        let store = package.storeProduct
        var product = RevenuecatProduct(id: store.productIdentifier, name: store.localizedTitle, about: store.localizedDescription, price: store.localizedPriceString, period: nil, monthly: "", trial: nil)
        if let every = store.subscriptionPeriod {
            product.period = read(every, times: 1)
            if every.unit == .year || (every.unit == .month && every.value > 1) { product.monthly = store.localizedPricePerMonth ?? "" }
        }
        if eligible, let first = store.introductoryDiscount, first.paymentMode == .freeTrial { product.trial = read(first.subscriptionPeriod, times: first.numberOfPeriods) }
        return RevenuecatPackage(id: package.identifier, offering: offering.identifier, product: product)
    }
    private func read(_ period: SubscriptionPeriod, times: Int) -> RevenuecatPeriod {
        let count = period.value * max(times, 1)
        switch period.unit {
        // The App Store writes a week as 7 days.
        case .day: return count % 7 == 0 ? RevenuecatPeriod(count: count / 7, unit: "week") : RevenuecatPeriod(count: count, unit: "day")
        case .week: return RevenuecatPeriod(count: count, unit: "week")
        case .month: return RevenuecatPeriod(count: count, unit: "month")
        case .year: return RevenuecatPeriod(count: count, unit: "year")
        @unknown default: return RevenuecatPeriod(count: count, unit: "period")
        }
    }
}

// `revenuecat_ui` tells of the same things, so these two are the module's.

/// What their kit threw, with its error number.
func revenuecatFailure(_ error: Error) -> Failure {
    if let ours = error as? Failure { return ours }
    let theirs = error as NSError
    let number = theirs.domain == (ErrorCode.unknownError as NSError).domain ? String(theirs.code) : ""
    return Failure(.failed, theirs.localizedDescription, theirCode: number)
}
func revenuecatRead(_ info: CustomerInfo) -> RevenuecatCustomerInfo {
    let seconds = { (date: Date?) in date.map { Int($0.timeIntervalSince1970) } ?? 0 }
    let active = info.entitlements.active.values.sorted { $0.identifier < $1.identifier }.map { e in
        RevenuecatEntitlement(id: e.identifier, product: e.productIdentifier, expirationDate: seconds(e.expirationDate), willRenew: e.willRenew,
            trial: e.periodType == .trial, billingIssue: e.billingIssueDetectedAt != nil, sandbox: e.isSandbox)
    }
    return RevenuecatCustomerInfo(originalAppUserId: info.originalAppUserId, activeEntitlements: active, activeSubscriptions: info.activeSubscriptions.sorted(),
        allPurchasedProductIds: info.allPurchasedProductIdentifiers.sorted(), latestExpirationDate: seconds(info.latestExpirationDate), managementUrl: info.managementURL?.absoluteString ?? "")
}
