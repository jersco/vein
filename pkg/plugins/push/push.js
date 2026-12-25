// The browser's own push service (Web Push). The server signs with the private half of the key in app.json. The service
// worker shows what comes (a browser insists that the person sees something) and hands the data to an open page.
import { Failure } from 'blood'
const bytes = (text) => Uint8Array.from(atob(text.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0))
const worker = async () => await navigator.serviceWorker.getRegistration() ?? (await navigator.serviceWorker.register('sw.js'), navigator.serviceWorker.ready)
const can = (key) => !!key && 'serviceWorker' in navigator && 'PushManager' in globalThis && isSecureContext

export default {
    start() {
        navigator.serviceWorker?.addEventListener('message', ({ data }) => { if (data?.blood === 'push') this.emit({ message: { data: data.data, front: !document.hidden, job: 0 } }) })
    },
    here() { return { here: !can('any') ? 'noneHere' : this.config.push?.web_key ? 'yes' : 'notSetUp' } },
    async register() {
        const key = this.config.push?.web_key
        if (!can(key)) throw new Failure('unavailable', key ? 'This browser has no push messages.' : 'app.json has no "push": { "web_key": "…" }.')
        if (await Notification.requestPermission() !== 'granted') throw new Failure('denied', 'Notifications are not allowed.')
        const at = (await worker()).pushManager
        const subscription = await at.getSubscription() ?? await at.subscribe({ userVisibleOnly: true, applicationServerKey: bytes(key) })
        return { token: { service: 'web', token: JSON.stringify(subscription) } }
    },
    async unregister() { await (await (await navigator.serviceWorker?.getRegistration())?.pushManager.getSubscription())?.unsubscribe() },
}
