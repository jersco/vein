// Stripe.js and its Payment Element, in a sheet of the app's own. Stripe asks that its script be loaded from
// js.stripe.com and never carried along, so it is fetched when the first sheet opens.
import { Failure } from 'blood'

const SCRIPT = 'https://js.stripe.com/endive/stripe.js'
// Kept while the person is at their bank, so that the page they come back to can ask how it went.
const KEPT = 'vein:stripe'
const PAID = ['succeeded', 'processing', 'requires_capture']

let loading
const load = () => loading ??= new Promise((done, fail) => {
    if (globalThis.Stripe) return done(globalThis.Stripe)
    const script = document.createElement('script')
    script.src = SCRIPT
    script.onload = () => done(globalThis.Stripe)
    script.onerror = () => { script.remove(); loading = undefined; fail(new Failure('unavailable', 'Stripe could not be reached. Check the connection.')) }
    document.head.append(script)
})

/** A no, or what kept Stripe from answering, with Stripe's own words. The third is `their_code`: the bank's reason where
 * it gave one, else Stripe's code, else its type. */
const failed = (error) => ({ failed: new Failure(error.type === 'api_connection_error' ? 'unavailable' : 'failed', error.message ?? 'The payment could not be made.', error.decline_code || error.code || error.type || '') })
const retrieve = (stripe, secret) => secret.startsWith('seti_') ? stripe.retrieveSetupIntent(secret) : stripe.retrievePaymentIntent(secret)
/** Whether the intent was paid or saved: what a confirm that went wrong leaves open. */
const paid = async (stripe, secret) => {
    try {
        const got = await retrieve(stripe, secret)
        return PAID.includes((got.paymentIntent ?? got.setupIntent)?.status)
    } catch { return false }
}
const solid = (v) => `#${(v & 0xffffff).toString(16).padStart(6, '0')}`
const shade = (v) => `rgba(${v >>> 16 & 255},${v >>> 8 & 255},${v & 255},${(v >>> 24) / 255})`

/** The family of the page's fonts that the theme names by `ui.ios.family_key`, or the app's own for 1. */
function family(key, own) {
    if (!key) return ''
    const names = [...document.fonts].map((f) => f.family.replace(/^["']|["']$/g, ''))
    if (key === 1) return own ?? names[0] ?? ''
    return names.find((name) => {
        let h = 0x811c9dc5
        for (const byte of new TextEncoder().encode(name)) h = Math.imul(h ^ byte, 0x01000193) >>> 0
        return (h & 0x7fffffff) === key
    }) ?? ''
}

/** The page's own @font-face rules for `name`: Stripe's frame has to load the files itself. */
function faces(name) {
    const found = []
    for (const sheet of document.styleSheets) {
        let rules
        try { rules = sheet.cssRules } catch { continue }
        for (const rule of rules) {
            if (!(rule instanceof CSSFontFaceRule) || rule.style.getPropertyValue('font-family').replace(/^["']|["']$/g, '') !== name) continue
            const src = rule.style.getPropertyValue('src').replace(/url\(["']?([^"')]+)["']?\)/g, (_, at) => `url(${new URL(at, sheet.href ?? location.href)})`)
            found.push({ family: name, src, weight: rule.style.getPropertyValue('font-weight') || '400' })
        }
    }
    return found
}

function appearance(look, paint, font) {
    const line = `${look.border}px solid ${shade(paint.border)}`
    return {
        theme: matchMedia('(prefers-color-scheme: dark)').matches ? 'night' : 'stripe',
        variables: {
            colorPrimary: solid(paint.tint), colorBackground: solid(paint.surface), colorText: solid(paint.text), colorTextSecondary: solid(paint.secondary),
            colorTextPlaceholder: solid(paint.placeholder), colorDanger: solid(paint.danger), borderRadius: `${look.fieldRadius}px`,
            ...(font ? { fontFamily: `'${font}', system-ui` } : {}),
        },
        rules: { '.Input': { border: line }, '.Tab': { border: line }, '.Block': { border: line } },
    }
}

const money = (amount, currency) => {
    const format = new Intl.NumberFormat(undefined, { style: 'currency', currency })
    return format.format(amount / 10 ** format.resolvedOptions().maximumFractionDigits)
}

export default {
    start() { this.back() },

    /** The page was left for a bank's and has come back: say how that went, once. */
    async back() {
        const at = new URL(location.href)
        const secret = at.searchParams.get('payment_intent_client_secret') ?? at.searchParams.get('setup_intent_client_secret')
        const key = sessionStorage.getItem(KEPT)
        if (!secret || !key) return
        sessionStorage.removeItem(KEPT)
        for (const name of ['payment_intent', 'payment_intent_client_secret', 'setup_intent', 'setup_intent_client_secret', 'redirect_status']) at.searchParams.delete(name)
        history.replaceState(history.state, '', at)
        try {
            const stripe = (await load())(key)
            const { error, paymentIntent, setupIntent } = await retrieve(stripe, secret)
            const intent = paymentIntent ?? setupIntent
            const last = intent?.last_payment_error ?? intent?.last_setup_error
            this.emit(error ? failed(error) : PAID.includes(intent.status) ? 'completed' : last ? failed(last) : 'cancelled')
        } catch (error) {
            this.emit({ failed: error instanceof Failure ? error : new Failure('failed', error.message) })
        }
    },

    async paymentSheet(args) {
        if (args.refused) throw new Failure('failed', args.refused)
        if (this.open) throw new Failure('failed', 'A payment sheet is already open.')
        this.open = true
        try { return await this.show(args) } finally { this.open = false }
    },

    async show({ publishableKey, merchantDisplayName, intent, customerSessionClientSecret, applePay, googlePay, look }) {
        const Stripe = await load()
        const setup = 'setup' in intent, secret = setup ? intent.setup : intent.payment
        let stripe, found
        try {
            stripe = Stripe(publishableKey)
            found = await retrieve(stripe, secret)
        } catch (error) {
            return failed(error)
        }
        if (found.error) return failed(found.error)
        const dark = matchMedia('(prefers-color-scheme: dark)').matches
        const paint = dark ? look.dark : look.light
        const font = family(look.font, this.config.font)
        const elements = stripe.elements({
            clientSecret: secret, appearance: appearance(look, paint, font), fonts: font ? faces(font) : [],
            ...(customerSessionClientSecret ? { customerSessionClientSecret } : {}),
        })

        const sheet = this.sheet(merchantDisplayName)
        sheet.element.style.cssText += `width:min(30rem,100vw);box-sizing:border-box;padding:20px;background:${solid(paint.background)};color:${solid(paint.text)};color-scheme:${dark ? 'dark' : 'light'};`
        const head = document.createElement('div'), title = document.createElement('strong'), close = document.createElement('button')
        head.style.cssText = 'display:flex;justify-content:space-between;align-items:center;margin-bottom:16px'
        title.textContent = merchantDisplayName
        close.textContent = '✕'
        close.setAttribute('aria-label', 'Close')
        close.style.cssText = `border:0;background:none;color:${shade(paint.secondary)};font-size:18px;cursor:pointer;padding:4px 8px`
        head.append(title, close)
        const fields = document.createElement('div'), words = document.createElement('p'), pay = document.createElement('button')
        words.setAttribute('role', 'alert')
        words.style.cssText = `color:${solid(paint.danger)};font-size:14px;margin:12px 0 0`
        pay.textContent = setup ? 'Set up' : `Pay ${money(found.paymentIntent.amount, found.paymentIntent.currency)}`
        pay.style.cssText = `width:100%;margin-top:16px;padding:14px;border:0;border-radius:${look.buttonRadius}px;background:${solid(paint.tint)};color:${solid(paint.onTint)};font:600 17px ${font ? `'${font}',` : ''}system-ui;cursor:pointer`
        pay.disabled = true
        sheet.element.append(head, fields, words, pay)

        let ended = 'cancelled'
        const end = (how) => { ended = how; sheet.close() }
        close.onclick = () => sheet.close()
        // From the press on Pay to Stripe's answer nothing closes the sheet, as on a phone: "cancelled" then could be money
        // taken. `closedby` is for the browser that lets a second Escape through a refused first.
        let paying
        const hold = (on) => {
            close.disabled = on
            if (on) sheet.element.setAttribute('closedby', 'none')
            else sheet.element.removeAttribute('closedby')
        }
        sheet.element.addEventListener('cancel', (e) => { if (close.disabled) e.preventDefault() })
        const element = elements.create('payment', { business: { name: merchantDisplayName }, wallets: { applePay: applePay ? 'auto' : 'never', googlePay: googlePay ? 'auto' : 'never' } })
        element.on('ready', () => { pay.disabled = false })
        element.on('loaderror', ({ error }) => end(failed(error)))
        element.mount(fields)
        const confirm = async () => {
            pay.disabled = true
            hold(true)
            words.textContent = ''
            sessionStorage.setItem(KEPT, publishableKey)
            let error, intent
            try {
                const got = await (setup ? stripe.confirmSetup : stripe.confirmPayment).call(stripe, { elements, confirmParams: { return_url: location.href }, redirect: 'if_required' })
                error = got.error
                intent = got.paymentIntent ?? got.setupIntent
            } catch (thrown) {
                error = thrown
            }
            sessionStorage.removeItem(KEPT)
            // What the person can put right stays on the sheet, as on a phone.
            if (error?.type === 'card_error' || error?.type === 'validation_error') words.textContent = error.message
            // Anything else that went wrong may have paid all the same: the intent says.
            else if (error) return end(await paid(stripe, secret) ? 'completed' : failed(error))
            else if (PAID.includes(intent.status)) return end('completed')
            else words.textContent = 'That did not go through. Try another way to pay.'
            paying = undefined
            hold(false)
            pay.disabled = false
        }
        pay.onclick = () => { paying = confirm() }
        // Come back from the bank's page with the browser's own button, the page is as it was left and Stripe answers no
        // more: a sheet held shut would stay for good.
        const returned = async (e) => {
            if (!e.persisted || !paying) return
            paying = undefined
            sessionStorage.removeItem(KEPT)
            end(await paid(stripe, secret) ? 'completed' : 'cancelled')
        }
        addEventListener('pageshow', returned)
        await sheet.done
        // Closed all the same, by the page's own code or a browser that would not be held: Stripe's answer is still told.
        await paying
        removeEventListener('pageshow', returned)
        element.destroy()
        return ended
    },
}
