// A page has no scheduler of its own: a note arrives while the app is open in a tab or window, also in the background.
// What was planned is kept, and what came due while the app was closed is shown when it opens. A push server could do better.
import { Failure } from 'blood'
import { nextNote, nextStep } from './times.js'
const timers = new Map()
let notes = {}, kept
const keep = () => localStorage.setItem(kept, JSON.stringify(notes))
const tapped = (plugin, id, button, data) => { focus(); plugin.emit({ tapped: { id, button, data } }) }
async function show(plugin, n) {
    const { id, title, body, data, sound, badge, buttons } = n, options = { body, tag: id, silent: !sound, icon: plugin.config.icon, data: { id, data } }
    if (badge >= 0) navigator.setAppBadge?.(badge)
    // Buttons need a service worker, which passes the answer on. So does any note on Android.
    const worker = await navigator.serviceWorker?.getRegistration()
    if (worker?.active) await worker.showNotification(title, { ...options, actions: buttons.map((b) => ({ action: b.id, title: b.words })) })
    else new Notification(title, options).onclick = () => tapped(plugin, id, '', data)
    plugin.emit({ arrived: { id, title, body, data } })
}
function due(plugin, n) {
    delete notes[n.id]
    if (n.every) plan(plugin, { ...n, time: nextStep(Date.now(), n.time, n.every) })
    else if (n.hour !== undefined) plan(plugin, { ...n, time: nextNote(Date.now(), n) })
    keep()
    if (globalThis.Notification?.permission === 'granted') show(plugin, n).catch(console.warn)
}
function plan(plugin, n) {
    clearTimeout(timers.get(n.id))
    notes[n.id] = n
    // A timer holds at most 24 days, and one that slept through its time is late, not lost.
    const wait = () => { const left = n.time - Date.now(); timers.set(n.id, left > 0 ? setTimeout(wait, Math.min(left, 6e5)) : (due(plugin, n), 0)) }
    wait()
}
// A browser asks once: after a no, only the settings beside the address change it.
function access() {
    if (!globalThis.Notification) throw new Failure('unavailable', 'This browser has no notifications.')
    return { access: { granted: 'allowed', denied: 'settingsOnly' }[Notification.permission] ?? 'canAsk' }
}
function add(plugin, n) {
    if (globalThis.Notification?.permission !== 'granted') throw new Failure('denied', 'Notifications are not allowed for this app.')
    plan(plugin, n)
    keep()
    return { scheduled: n.id }
}
const cancel = (id) => { clearTimeout(timers.get(id)); timers.delete(id); delete notes[id] }
const clear = async (id) => { for (const n of await (await navigator.serviceWorker?.getRegistration())?.getNotifications(id ? { tag: id } : {}) ?? []) n.close() }

export default {
    start() {
        kept = `blood:${this.config.bundle}:notes`
        try { notes = JSON.parse(localStorage.getItem(kept)) ?? {} } catch { /* Start over. */ }
        for (const n of Object.values(notes)) setTimeout(plan, 0, this, n)
        navigator.serviceWorker?.addEventListener('message', ({ data }) => { if (data?.blood === 'tapped') tapped(this, data.id, data.button, data.data) })
        // Opened by a tap on a note.
        const from = new URLSearchParams(location.hash.slice(1)).get('note')
        if (from) { history.replaceState(history.state, '', location.pathname + location.search); try { const n = JSON.parse(from); setTimeout(() => tapped(this, n.id, n.button, n.data), 0) } catch { /* Not ours. */ } }
    },
    here: () => ({ here: globalThis.Notification ? 'yes' : 'noneHere' }),
    access,
    async ask() { await globalThis.Notification?.requestPermission(); return access() },
    // A browser's note comes on time while the app is open, and there is nothing to allow.
    exact: () => ({ exact: 'allowed' }),
    askExact: () => ({ exact: 'allowed' }),
    after({ note, seconds }) { return add(this, { ...note, time: Date.now() + seconds * 1000 }) },
    at({ note, time }) { return add(this, { ...note, time: time * 1000 }) },
    daily(n) { return this.weekly(n) },
    every({ note, seconds }) { return add(this, { ...note, every: seconds * 1000, time: Date.now() + seconds * 1000 }) },
    weekly({ note, weekday, hour, minute, day }) { const n = { ...note, weekday, day, hour, minute }; return add(this, { ...n, time: nextNote(Date.now(), n) }) },
    monthly(n) { return this.weekly(n) },
    cancel({ id }) { cancel(id); keep(); return clear(id) },
    cancelAll() { Object.keys(notes).forEach(cancel); keep(); return clear() },
    waiting: () => ({ waiting: Object.keys(notes) }),
    // Kinds of notifications, and channels, are things of phones. A push to a browser names its own buttons.
    category() {},
    channel() {},
    async badge({ count }) { await (count > 0 ? navigator.setAppBadge?.(count) : navigator.clearAppBadge?.()) },
}
