// A page has no scheduler of its own: a note arrives while the app is open in a tab or window, also in the background.
// What was planned is kept, and what came due while the app was closed is shown when it opens. A push server could do better.
import { Failure } from 'blood'
export default (m) => {
    const kept = `blood:${m.config.bundle}:notes`, timers = new Map()
    let notes = {}
    try { notes = JSON.parse(localStorage.getItem(kept)) ?? {} } catch { /* Start over. */ }
    const keep = () => localStorage.setItem(kept, JSON.stringify(notes))
    const next = (n) => { const d = new Date(); d.setHours(n.hour, n.minute, 0, 0); if (d <= Date.now()) d.setDate(d.getDate() + 1); return d.getTime() }
    const tapped = (id, button, data) => { focus(); m.emit('tapped', (w) => w.text(id).text(button).text(data)) }
    const show = async (n) => {
        const { id, title, body, data, sound, badge, buttons } = n, options = { body, tag: id, silent: !sound, icon: m.config.icon, data: { id, data } }
        if (badge >= 0) navigator.setAppBadge?.(badge)
        // Buttons need a service worker, which passes the answer on. So does any note on Android.
        const worker = await navigator.serviceWorker?.getRegistration()
        if (worker?.active) await worker.showNotification(title, { ...options, actions: buttons.map((b) => ({ action: b.id, title: b.words })) })
        else new Notification(title, options).onclick = () => tapped(id, '', data)
        m.emit('arrived', (w) => w.text(id))
    }
    const due = (n) => {
        delete notes[n.id]
        if (n.daily) plan({ ...n, time: next(n) })
        keep()
        if (globalThis.Notification?.permission === 'granted') show(n).catch(console.warn)
    }
    const plan = (n) => {
        clearTimeout(timers.get(n.id))
        notes[n.id] = n
        // A timer holds at most 24 days, and one that slept through its time is late, not lost.
        const wait = () => { const left = n.time - Date.now(); timers.set(n.id, left > 0 ? setTimeout(wait, Math.min(left, 6e5)) : (due(n), 0)) }
        wait()
    }
    const read = (a) => ({ id: a.text(), title: a.text(), body: a.text(), data: a.text(), sound: a.flag(), badge: a.int(), buttons: a.list(() => ({ id: a.text(), words: a.text(), destructive: a.flag() })), channel: a.text() })
    const add = (call, n) => {
        if (globalThis.Notification?.permission !== 'granted') throw new Failure('denied', 'Notifications are not allowed. Call notify.ask first.')
        plan(n)
        keep()
        call.reply('scheduled', (w) => w.text(n.id))
    }
    const cancel = (id) => { clearTimeout(timers.get(id)); timers.delete(id); delete notes[id] }
    const clear = async (id) => { for (const n of await (await navigator.serviceWorker?.getRegistration())?.getNotifications(id ? { tag: id } : {}) ?? []) n.close() }

    for (const n of Object.values(notes)) setTimeout(plan, 0, n)
    navigator.serviceWorker?.addEventListener('message', ({ data }) => { if (data?.blood === 'tapped') tapped(data.id, data.button, data.data) })
    // Opened by a tap on a note.
    const from = new URLSearchParams(location.hash.slice(1)).get('note')
    if (from) { history.replaceState(null, '', location.pathname + location.search); try { const n = JSON.parse(from); setTimeout(() => tapped(n.id, n.button, n.data), 0) } catch { /* Not ours. */ } }

    m.on('ask', async (call) => { const yes = globalThis.Notification ? await Notification.requestPermission() === 'granted' : false; call.reply('allowed', (w) => w.flag(yes)) })
    m.on('after', (call) => { const n = read(call.args); add(call, { ...n, time: Date.now() + call.args.num() * 1000 }) })
    m.on('at', (call) => { const n = read(call.args); add(call, { ...n, time: call.args.num() * 1000 }) })
    m.on('daily', (call) => { const n = { ...read(call.args), daily: true, hour: call.args.int(), minute: call.args.int() }; add(call, { ...n, time: next(n) }) })
    m.on('cancel', (call) => { const id = call.args.text(); cancel(id); keep(); return clear(id) })
    m.on('cancel_all', () => { Object.keys(notes).forEach(cancel); keep(); return clear() })
    m.on('waiting', (call) => call.reply('waiting', (w) => w.list(Object.keys(notes), (w, id) => w.text(id))))
    // Kinds of notifications, and channels, are things of phones. A push to a browser names its own buttons.
    m.on('category', () => {})
    m.on('channel', () => {})
    m.on('badge', async (call) => { const n = call.args.int(); await (n > 0 ? navigator.setAppBadge?.(n) : navigator.clearAppBadge?.()) })
}
