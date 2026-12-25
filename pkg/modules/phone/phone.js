import { Failure } from 'blood'

let lock = null, awake = false
const hold = async () => { if (awake && !document.hidden) lock = await navigator.wakeLock?.request('screen').catch(() => null) }

export default {
    start() {
        let away = document.hidden || !document.hasFocus()
        const look = () => { const now = document.hidden || !document.hasFocus(); if (now !== away) { away = now; this.emit(now ? 'inactive' : 'active') } }
        for (const [on, name] of [[document, 'visibilitychange'], [window, 'focus'], [window, 'blur']]) on.addEventListener(name, () => setTimeout(look, 0))
        // A page is opened with `#link=myapp://…` where a phone would open the link itself.
        const opened = () => { const link = new URLSearchParams(location.hash.slice(1)).get('link'); if (link) { history.replaceState(history.state, '', location.pathname + location.search); this.emit({ opened: link }) } }
        addEventListener('hashchange', opened)
        setTimeout(opened, 0)
        document.addEventListener('visibilitychange', hold)
    },

    async about() {
        const more = await navigator.userAgentData?.getHighEntropyValues?.(['model', 'platformVersion']).catch(() => null), agent = navigator.userAgent
        const browser = agent.match(/(Edg|OPR|Firefox|Chrome|Version)\/([\d.]+)/), locale = new Intl.Locale(navigator.language).maximize()
        const name = { Edg: 'Edge', OPR: 'Opera', Version: 'Safari' }[browser?.[1]] ?? browser?.[1] ?? 'Browser'
        const system = navigator.userAgentData?.platform || (/iPhone|iPad/.test(agent) ? 'iOS' : /Android/.test(agent) ? 'Android' : /Mac/.test(agent) ? 'macOS' : /Win/.test(agent) ? 'Windows' : 'Linux')
        return { about: {
            model: more?.model || system, system: `${name} ${parseInt(browser?.[2]) || ''} on ${system}`, version: this.config.version, build: String(this.config.build),
            language: locale.language, country: new Intl.Locale(navigator.language).region ?? locale.region ?? '', timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone,
        } }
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

    async device() {
        const more = await navigator.userAgentData?.getHighEntropyValues?.(['model']).catch(() => null)
        const tablet = matchMedia('(pointer: coarse)').matches && Math.min(screen.width, screen.height) >= 600
        return { device: {
            maker: '', model: more?.model ?? '', tablet, simulator: false, memory: (navigator.deviceMemory ?? 0) * 2 ** 30,
            cores: navigator.hardwareConcurrency ?? 0, app: document.title, id: location.hostname, installed: 0, source: '',
        } }
    },

    cellular() {
        const link = navigator.connection
        return { cellular: { generation: link?.type === 'cellular' ? (link.effectiveType ?? '').replace('slow-', '').toUpperCase() : '', carrier: '' } }
    },

    address() { throw new Failure('unavailable', 'A browser does not tell a page its address.') },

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

    async battery(_, answers) {
        const b = await navigator.getBattery?.()
        const send = () => answers.send({ battery: { level: b ? b.level : -1, charging: !!b?.charging, lowPower: false } }), names = ['levelchange', 'chargingchange']
        answers.onStop(() => names.forEach((n) => b?.removeEventListener(n, send)))
        names.forEach((n) => b?.addEventListener(n, send))
        send()
    },

    network(_, answers) {
        const link = navigator.connection
        const send = () => { const online = navigator.onLine; answers.send({ network: { online, kind: !online ? 'none' : { wifi: 'wifi', cellular: 'cellular', ethernet: 'wired' }[link?.type] ?? 'other', expensive: !!link?.saveData } }) }
        const all = [[window, 'online'], [window, 'offline'], ...(link ? [[link, 'change']] : [])]
        answers.onStop(() => all.forEach(([on, n]) => on.removeEventListener?.(n, send)))
        all.forEach(([on, n]) => on.addEventListener?.(n, send))
        send()
    },

    open({ link }) {
        const scheme = link.match(/^([a-z][a-z0-9+.-]*):/i)?.[1].toLowerCase()
        if (!scheme || ['javascript', 'data', 'blob', 'file'].includes(scheme)) throw new Failure('unavailable', `Nothing here opens ${link}.`)
        // With noopener a browser never says whether it worked.
        if (scheme === 'http' || scheme === 'https') window.open(link, '_blank', 'noopener')
        else location.href = scheme === 'maps' ? link.replace(/^maps:/i, 'https://maps.apple.com/') : link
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

    // A finger cannot be dragged over a browser's page into its keyboard.
    dragHidesKeyboard() {},

    review() {},
}
