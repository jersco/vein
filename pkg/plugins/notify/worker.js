// Part of the app's service worker: a tap on a notification opens the app, or comes to it, and notify.js is told.
addEventListener('notificationclick', (e) => {
    e.notification.close()
    const { id, data } = e.notification.data ?? {}, said = { id, data, button: e.action ?? '' }
    e.waitUntil((async () => {
        const [open] = await clients.matchAll({ type: 'window' })
        if (open) { await open.focus(); open.postMessage({ blood: 'tapped', ...said }) } else await clients.openWindow(`./#note=${encodeURIComponent(JSON.stringify(said))}`)
    })())
})
