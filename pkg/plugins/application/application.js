import { Failure } from 'blood'

let lock = null, awake = false, meter = null
const hold = async () => { if (awake && !document.hidden) lock = await navigator.wakeLock?.request('screen').catch(() => null) }

export default {
    start() {
        let away = document.hidden || !document.hasFocus()
        const look = () => { const now = document.hidden || !document.hasFocus(); if (now !== away) { away = now; this.emit(now ? 'inactive' : 'active') } }
        for (const [on, name] of [[document, 'visibilitychange'], [window, 'focus'], [window, 'blur']]) on.addEventListener(name, () => setTimeout(look, 0))
        document.addEventListener('visibilitychange', hold)
    },

    about() {
        return { about: { name: document.title, id: location.hostname, version: this.config.version, build: String(this.config.build), installed: 0, source: '', dev: !!this.config.dev, project: '' } }
    },

    locale() {
        const tag = new Intl.Locale(navigator.language), here = tag.maximize()
        const parts = new Intl.NumberFormat().formatToParts(1234567.5), part = (type) => parts.find((p) => p.type === type)?.value ?? ''
        const clock = new Intl.DateTimeFormat(undefined, { hour: 'numeric' }).resolvedOptions()
        const direction = (tag.getTextInfo?.() ?? tag.textInfo)?.direction ?? (['ar', 'fa', 'he', 'ur'].includes(tag.language) ? 'rtl' : 'ltr')
        const calendar = Intl.DateTimeFormat().resolvedOptions().calendar
        return { locale: {
            languages: [...navigator.languages], country: tag.region ?? here.region ?? '', currency: '', decimal: part('decimal'), grouping: part('group'),
            hours24: clock.hourCycle === 'h23' || clock.hourCycle === 'h24', rightToLeft: direction === 'rtl', calendar: calendar.startsWith('islamic') ? 'islamic' : calendar,
        } }
    },

    now() { return { now: Math.floor(Date.now() / 1000) } },

    clock(_, answers) {
        const here = new Intl.Locale(navigator.language).maximize()
        // 7 stands for Sunday. Firefox does not say.
        const week = ((here.getWeekInfo?.() ?? here.weekInfo)?.firstDay ?? 7) % 7
        const day = 86400e3, ahead = (t) => -new Date(t).getTimezoneOffset() * 60
        const order = new Intl.DateTimeFormat(undefined, { day: 'numeric', month: 'long' }).formatToParts().map((p) => p.type)
        const dayFirst = order.indexOf('day') < order.indexOf('month')
        const send = () => {
            const now = Date.now(), shifts = []
            let at = Math.floor(now / 1000) * 1000 - 5 * 366 * day
            shifts.push([at, ahead(at)])
            // A browser only says how far ahead one moment is, so each change is looked for: to the week, then to the second.
            for (const end = now + 2 * 366 * day; at < end; at += 7 * day) {
                let a = at, b = at + 7 * day
                if (ahead(a) === ahead(b)) continue
                while (b - a > 1000) { const m = Math.floor((a + b) / 2000) * 1000; if (ahead(m) === ahead(at)) a = m; else b = m }
                shifts.push([b, ahead(b)])
            }
            answers.send({ time: {
                now: Math.floor(now / 1000), zone: shifts.map(([t, s]) => ({ from: t / 1000, ahead: s })), place: Intl.DateTimeFormat().resolvedOptions().timeZone,
                weekStart: week, metric: !['US', 'GB', 'LR', 'MM'].includes(here.region), dayFirst,
            } })
        }
        let timer
        const tick = () => { timer = setTimeout(() => { send(); tick() }, 60020 - Date.now() % 60000) }
        const back = () => { if (!document.hidden) send() }
        document.addEventListener('visibilitychange', back)
        answers.onStop(() => { clearTimeout(timer); document.removeEventListener('visibilitychange', back) })
        send()
        tick()
    },

    open({ link }) {
        const scheme = link.split(':')[0].toLowerCase()
        // With noopener a browser never says whether it worked.
        if (scheme === 'http' || scheme === 'https') window.open(link, '_blank', 'noopener')
        else location.href = scheme === 'maps' ? link.replace(/^maps:/i, 'https://maps.apple.com/') : link
    },

    bare({ link }) {
        if (this.config.dev) console.warn(`Blood: application.open("${link}") opens nothing: an address starts with its scheme. For a web page, write "https://${link}".`)
    },

    // A page is never told what is installed: only the links every browser hands on are certain.
    canOpen({ link }) {
        if (!/^(https?|mailto|tel):/i.test(link)) throw new Failure('unavailable', 'A browser does not tell a page which apps are there.')
        return { canOpen: { link, can: true } }
    },

    settings() { console.info('A web page cannot open the browser’s settings. The person finds permissions beside the address.') },

    hideKeyboard() {
        const e = document.activeElement
        // Not the unseen input behind Blood's own fields: they let go by losing Blood's focus.
        if (e?.matches('textarea,input') && e.style.opacity !== '0') e.blur()
    },

    async awake({ on }) { awake = on; if (awake) await hold(); else { await lock?.release(); lock = null } },

    frameMeter({ on }) {
        meter?.remove()
        meter = null
        if (!on) return
        const box = meter = document.createElement('div')
        box.setAttribute('aria-hidden', 'true')
        box.style.cssText = 'position:fixed;left:8px;bottom:calc(env(safe-area-inset-bottom, 0px) + 104px);z-index:99;padding:4px 6px;border-radius:6px;pointer-events:none;background:#000a;color:#fff;font:500 11px/14px system-ui;font-variant-numeric:tabular-nums'
        document.body.append(box)
        let last = 0, from = 0, n = 0, longest = 0
        const look = (now) => {
            if (meter !== box) return
            requestAnimationFrame(look)
            if (last && now - last < 400) { n++; longest = Math.max(longest, now - last) } else { from = now; n = longest = 0 }
            last = now
            if (now - from < 500) return
            box.textContent = `${Math.round(n * 1000 / (now - from))} fps, slowest ${Math.round(longest)} ms`
            from = now
            n = longest = 0
        }
        requestAnimationFrame(look)
    },

    // A finger cannot be dragged over a browser's page into its keyboard.
    dragHidesKeyboard() {},

}
