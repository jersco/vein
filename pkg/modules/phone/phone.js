export default (m) => {
    let away = document.hidden || !document.hasFocus()
    const look = () => { const now = document.hidden || !document.hasFocus(); if (now !== away) { away = now; m.emit(now ? 'inactive' : 'active') } }
    for (const [on, name] of [[document, 'visibilitychange'], [window, 'focus'], [window, 'blur']]) on.addEventListener(name, () => setTimeout(look, 0))
    // A page is opened with `#link=myapp://…` where a phone would open the link itself.
    const opened = () => { const link = new URLSearchParams(location.hash.slice(1)).get('link'); if (link) { history.replaceState(null, '', location.pathname + location.search); m.emit('opened', (w) => w.text(link)) } }
    addEventListener('hashchange', opened)
    setTimeout(opened, 0)

    m.on('about', async (call) => {
        const more = await navigator.userAgentData?.getHighEntropyValues?.(['model', 'platformVersion']).catch(() => null), agent = navigator.userAgent
        const browser = agent.match(/(Edg|OPR|Firefox|Chrome|Version)\/([\d.]+)/), locale = new Intl.Locale(navigator.language).maximize()
        const name = { Edg: 'Edge', OPR: 'Opera', Version: 'Safari' }[browser?.[1]] ?? browser?.[1] ?? 'Browser'
        const system = navigator.userAgentData?.platform || (/iPhone|iPad/.test(agent) ? 'iOS' : /Android/.test(agent) ? 'Android' : /Mac/.test(agent) ? 'macOS' : /Win/.test(agent) ? 'Windows' : 'Linux')
        call.reply('about', (w) => w.text(more?.model || system).text(`${name} ${parseInt(browser?.[2]) || ''} on ${system}`).text(m.config.version).text(String(m.config.build)).text(locale.language).text(new Intl.Locale(navigator.language).region ?? locale.region ?? '').text(Intl.DateTimeFormat().resolvedOptions().timeZone))
    })
    m.on('locale', (call) => {
        const tag = new Intl.Locale(navigator.language), here = tag.maximize()
        const parts = new Intl.NumberFormat().formatToParts(1234567.5), part = (type) => parts.find((p) => p.type === type)?.value ?? ''
        const clock = new Intl.DateTimeFormat(undefined, { hour: 'numeric' }).resolvedOptions()
        const direction = (tag.getTextInfo?.() ?? tag.textInfo)?.direction ?? (['ar', 'fa', 'he', 'ur'].includes(tag.language) ? 'rtl' : 'ltr')
        const calendar = Intl.DateTimeFormat().resolvedOptions().calendar
        call.reply('locale', (w) => w.list([...navigator.languages], (w, l) => w.text(l)).text(tag.region ?? here.region ?? '').text('')
            .text(part('decimal')).text(part('group')).flag(clock.hourCycle === 'h23' || clock.hourCycle === 'h24').flag(direction === 'rtl')
            .text(calendar.startsWith('islamic') ? 'islamic' : calendar))
    })
    m.on('device', async (call) => {
        const more = await navigator.userAgentData?.getHighEntropyValues?.(['model']).catch(() => null)
        const tablet = matchMedia('(pointer: coarse)').matches && Math.min(screen.width, screen.height) >= 600
        call.reply('device', (w) => w.text('').text(more?.model ?? '').flag(tablet).flag(false).int((navigator.deviceMemory ?? 0) * 2 ** 30)
            .int(navigator.hardwareConcurrency ?? 0).text(document.title).text(location.hostname).int(0).text(''))
    })
    m.on('cellular', (call) => {
        const link = navigator.connection
        call.reply('cellular', (w) => w.text(link?.type === 'cellular' ? (link.effectiveType ?? '').replace('slow-', '').toUpperCase() : '').text(''))
    })
    m.on('address', (call) => call.fail('unavailable', 'A browser does not tell a page its address.'))
    m.on('hideKeyboard', () => {
        const e = document.activeElement
        // Not the unseen input behind Blood's own fields: they let go by losing Blood's focus.
        if (e?.matches('textarea,input') && e.style.opacity !== '0') e.blur()
    })
    m.on('now', (call) => call.reply('now', (w) => w.int(Math.floor(Date.now() / 1000))))
    m.on('clock', (call) => {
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
            call.reply('time', (w) => w.int(Math.floor(now / 1000)).list(shifts, (w, [t, s]) => w.int(t / 1000).int(s))
                .text(Intl.DateTimeFormat().resolvedOptions().timeZone).int(week).flag(!['US', 'GB', 'LR', 'MM'].includes(here.region)).flag(dayFirst))
        }
        let timer
        const tick = () => { timer = setTimeout(() => { send(); tick() }, 60020 - Date.now() % 60000) }
        const back = () => { if (!document.hidden) send() }
        document.addEventListener('visibilitychange', back)
        call.onStop = () => { clearTimeout(timer); document.removeEventListener('visibilitychange', back) }
        send()
        tick()
    })
    m.on('battery', async (call) => {
        const b = await navigator.getBattery?.()
        const send = () => call.reply('battery', (w) => w.num(b ? b.level : -1).flag(b?.charging).flag(false)), names = ['levelchange', 'chargingchange']
        call.onStop = () => names.forEach((n) => b?.removeEventListener(n, send))
        names.forEach((n) => b?.addEventListener(n, send))
        send()
    })
    m.on('network', (call) => {
        const link = navigator.connection
        const send = () => { const on = navigator.onLine; call.reply('network', (w) => w.flag(on).text(!on ? 'none' : { wifi: 'wifi', cellular: 'cellular', ethernet: 'wired' }[link?.type] ?? 'other').flag(link?.saveData)) }
        const all = [[window, 'online'], [window, 'offline'], ...(link ? [[link, 'change']] : [])]
        call.onStop = () => all.forEach(([on, n]) => on.removeEventListener?.(n, send))
        all.forEach(([on, n]) => on.addEventListener?.(n, send))
        send()
    })
    m.on('open', (call) => {
        const link = call.args.text(), scheme = link.match(/^([a-z][a-z0-9+.-]*):/i)?.[1].toLowerCase()
        if (!scheme || ['javascript', 'data', 'blob', 'file'].includes(scheme)) return call.fail('unavailable', `Nothing here opens ${link}.`)
        if (scheme === 'http' || scheme === 'https') { if (!open(link, '_blank', 'noopener')) { /* With noopener a browser never says whether it worked. */ } } else location.href = scheme === 'maps' ? link.replace(/^maps:/i, 'https://maps.apple.com/') : link
    })
    m.on('settings', () => console.info('A web page cannot open the browser’s settings. The person finds permissions beside the address.'))
    let lock = null, awake = false
    const hold = async () => { if (awake && !document.hidden) lock = await navigator.wakeLock?.request('screen').catch(() => null) }
    document.addEventListener('visibilitychange', hold)
    m.on('awake', async (call) => { awake = call.args.flag(); if (awake) await hold(); else { await lock?.release(); lock = null } })
    // A finger cannot be dragged over a browser's page into its keyboard.
    m.on('dragHidesKeyboard', () => {})
    m.on('review', () => {})
}
