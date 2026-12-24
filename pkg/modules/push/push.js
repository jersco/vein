// The browser's own push service (Web Push). The server signs with the private half of the key in app.json. The service
// worker shows what comes (a browser insists that the person sees something) and hands the data to an open page.
import { Failure } from 'blood'
export default (m) => {
    const key = m.config.push?.web_key
    const can = () => !!key && 'serviceWorker' in navigator && 'PushManager' in globalThis && isSecureContext
    const worker = async () => await navigator.serviceWorker.getRegistration() ?? (await navigator.serviceWorker.register('sw.js'), navigator.serviceWorker.ready)
    const bytes = (text) => Uint8Array.from(atob(text.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0))
    m.on('here', (call) => call.reply('here', (w) => w.flag(can())))
    m.on('register', async (call) => {
        if (!can()) throw new Failure('unavailable', key ? 'This browser has no push messages.' : 'app.json has no "push": { "web_key": "…" }.')
        if (await Notification.requestPermission() !== 'granted') throw new Failure('denied', 'Notifications are not allowed.')
        const at = (await worker()).pushManager
        const subscription = await at.getSubscription() ?? await at.subscribe({ userVisibleOnly: true, applicationServerKey: bytes(key) })
        call.reply('token', (w) => w.text('web').text(JSON.stringify(subscription)))
    })
    m.on('unregister', async () => { await (await (await navigator.serviceWorker?.getRegistration())?.pushManager.getSubscription())?.unsubscribe() })
    navigator.serviceWorker?.addEventListener('message', ({ data }) => { if (data?.blood === 'push') m.emit('message', (w) => w.text(data.data).flag(!document.hidden).int(0)) })
}
