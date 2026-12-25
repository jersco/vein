import { Failure } from 'blood'

// RevenueCat's own library for the web, purchases-js, which sells through RevenueCat's web billing. It comes with the app
// and is loaded when `configure` runs, not with the page. web/purchases/LICENSE.txt says which version it is.
let ready, told

export const why = (e) => e instanceof Failure ? e : new Failure('failed', [e?.message, e?.underlyingErrorMessage].filter(Boolean).join(' '), String(e?.errorCode ?? ''))
export const asked = async (work) => {
    if (!ready) throw new Failure('failed', 'Call revenuecat.configure first.')
    try { return await work(await ready) } catch (e) { throw why(e) }
}
// The id RevenueCat made up for this browser, kept so that the person is the same one next time.
const place = (config) => `blood:${config.bundle}:revenuecat`
const anonymous = (Purchases, config) => {
    const id = localStorage.getItem(place(config)) ?? Purchases.generateRevenueCatAnonymousAppUserId()
    localStorage.setItem(place(config), id)
    return id
}

const seconds = (date) => date ? Math.floor(date.getTime() / 1000) : 0
export const readInfo = (info) => ({
    originalAppUserId: info.originalAppUserId,
    activeEntitlements: Object.values(info.entitlements.active).sort((a, b) => a.identifier.localeCompare(b.identifier)).map((e) => ({
        id: e.identifier, product: e.productIdentifier, expirationDate: seconds(e.expirationDate), willRenew: e.willRenew,
        trial: e.periodType === 'trial', billingIssue: !!e.billingIssueDetectedAt, sandbox: e.isSandbox,
    })),
    activeSubscriptions: [...info.activeSubscriptions].sort(),
    allPurchasedProductIds: Object.keys(info.allPurchaseDatesByProduct).sort(),
    latestExpirationDate: Math.max(0, ...Object.values(info.allExpirationDatesByProduct).map(seconds)),
    managementUrl: info.managementURL ?? '',
})
const period = (p, times = 1) => p ? { count: p.number * times, unit: p.unit } : null
const readPackage = (offering, one) => {
    const product = one.webBillingProduct ?? one.product, plan = product.defaultSubscriptionOption, every = period(plan?.base.period)
    const long = every && (every.unit === 'year' || (every.unit === 'month' && every.count > 1))
    return {
        id: one.identifier, offering: offering.identifier,
        product: {
            id: product.identifier, name: product.title, about: product.description ?? '', price: product.currentPrice.formattedPrice,
            period: every, monthly: long ? plan.base.pricePerMonth?.formattedPrice ?? '' : '',
            trial: period(plan?.trial?.period, plan?.trial?.cycleCount || 1),
        },
    }
}
const readOffering = (o) => ({ id: o.identifier, about: o.serverDescription, availablePackages: o.availablePackages.map((one) => readPackage(o, one)) })
// Keeps what was last said, so that coming back to the page says only what changed.
const said = (info) => {
    const read = readInfo(info)
    told = JSON.stringify(read)
    return { customerInfo: read }
}

export default {
    async configure({ configuration }) {
        const config = this.config, key = configuration.web
        if (!key) throw new Failure('unavailable', 'revenuecat.configure has no web key. On the web RevenueCat sells only through its own web billing.')
        // RevenueCat's kits for phones stop a release build that has a Test Store key. Their web library does not.
        if (key.startsWith('test_') && !config.dev) throw new Failure('failed', 'This release has a Test Store key (test_…), with which no money moves. Give the web billing key (rcb_…).')
        ready = (async () => {
            const { Purchases } = await import('./web/purchases/purchases.es.js')
            return Purchases.configure({ apiKey: key, appUserId: configuration.appUserId || anonymous(Purchases, config) })
        })()
        // The library tells of no changes by itself, so it is asked again when the person comes back to the page.
        document.addEventListener('visibilitychange', async () => {
            if (document.visibilityState !== 'visible') return
            const before = told
            try { const now = said(await (await ready).getCustomerInfo()); if (before !== told) this.emit(now) } catch { /* the next look tries again */ }
        })
        try { await ready } catch (e) { throw why(e) }
        // As on a phone, a key that RevenueCat does not know is told at the first call that needs it.
        ready.then((kit) => kit.getCustomerInfo()).then((info) => this.emit(said(info))).catch(() => {})
    },
    refused({ words }) { throw new Failure('failed', words) },
    offerings() {
        return asked(async (kit) => {
            const all = await kit.getOfferings()
            return { offerings: { current: all.current ? readOffering(all.current) : null, all: Object.values(all.all).sort((a, b) => a.identifier.localeCompare(b.identifier)).map(readOffering) } }
        })
    },
    purchase({ offering, package: id }) {
        return asked(async (kit) => {
            const one = (await kit.getOfferings()).all[offering]?.packagesById[id]
            if (!one) throw new Failure('missing', `RevenueCat offers no package ${id} in ${offering}.`)
            const done = await kit.purchase({ rcPackage: one })
            return { purchased: [(one.webBillingProduct ?? one.product).identifier, said(done.customerInfo).customerInfo] }
        })
    },
    // A browser has no store that keeps purchases: what the person has is what RevenueCat knows of them.
    restore() { return asked(async (kit) => said(await kit.getCustomerInfo())) },
    customerInfo() { return asked(async (kit) => said(await kit.getCustomerInfo())) },
    logIn({ appUserId }) { return asked(async (kit) => said((await kit.identifyUser(appUserId)).customerInfo)) },
    logOut() {
        const config = this.config
        return asked(async (kit) => {
            localStorage.removeItem(place(config))
            return said(await kit.changeUser(anonymous(kit.constructor, config)))
        })
    },
    setAttributes({ attributes }) { return asked((kit) => kit.setAttributes(Object.fromEntries(attributes.map((a) => [a.key, a.value || null])))) },
    manageSubscriptions() {
        return asked(async (kit) => {
            const page = (told && JSON.parse(told).managementUrl) || (await kit.getCustomerInfo()).managementURL
            if (!page) throw new Failure('missing', 'There is no subscription to manage.')
            window.open(page, '_blank', 'noopener')
        })
    },
}
