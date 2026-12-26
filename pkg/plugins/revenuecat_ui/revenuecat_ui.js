// RevenueCat's paywall for the web is part of their library, which `revenuecat` has loaded.
import { Failure } from 'blood'
import { asked, readInfo } from '../revenuecat/revenuecat.js'

const paywall = async (kit, offering) => {
    const chosen = offering ? (await kit.getOfferings()).all[offering] : undefined
    if (offering && !chosen) throw new Failure('missing', `RevenueCat has no offering ${offering}.`)
    try {
        return { purchased: readInfo((await kit.presentPaywall({ offering: chosen })).customerInfo) }
    } catch (e) {
        // Closing it is told as a cancelled purchase.
        if (e?.errorCode === 1) return 'cancelled'
        throw e
    }
}

export default {
    paywall({ offering }) { return asked((kit) => paywall(kit, offering)) },
    paywallIfNeeded({ entitlement, offering }) {
        return asked(async (kit) => (await kit.getCustomerInfo()).entitlements.active[entitlement] ? 'notPresented' : paywall(kit, offering))
    },
    customerCenter() { throw new Failure('unavailable', 'RevenueCat has no Customer Center on the web. Use revenuecat.manage_subscriptions.') },
}
