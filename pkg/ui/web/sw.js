// Written by vein. Keeps this build of the app for when there is no network.
const kept = 'blood {hash}', files = {files}
addEventListener('install', (e) => e.waitUntil(caches.open(kept).then((c) => c.addAll(files.map((f) => new Request(f, { cache: 'reload' })))).then(() => skipWaiting())))
addEventListener('activate', (e) => e.waitUntil((async () => {
    for (const k of await caches.keys()) if (k.startsWith('blood ') && k !== kept) await caches.delete(k)
    await clients.claim()
})()))
addEventListener('fetch', (e) => {
    const { request } = e, url = new URL(request.url)
    if (request.method !== 'GET' || url.origin !== location.origin || request.headers.has('range')) return
    e.respondWith((async () => {
        // The page itself comes from the network, so a new build is seen at once. Everything it names belongs to one build.
        if (request.mode === 'navigate') {
            try { const r = await fetch(request); if (r.ok) return r } catch { /* No network. */ }
            return await caches.match(url.pathname.endsWith('back.html') ? 'back.html' : './', { cacheName: kept, ignoreSearch: true }) ?? Response.error()
        }
        return await caches.match(request, { cacheName: kept }) ?? fetch(request)
    })())
})
addEventListener('notificationclick', (e) => {
    e.notification.close()
    const { id, data } = e.notification.data ?? {}, said = { id, data, button: e.action ?? '' }
    e.waitUntil((async () => {
        const [open] = await clients.matchAll({ type: 'window' })
        if (open) { await open.focus(); open.postMessage({ blood: 'tapped', ...said }) } else await clients.openWindow(`./#note=${encodeURIComponent(JSON.stringify(said))}`)
    })())
})
// A message from a server, for apps with the `push` module. A browser wants the person to see each one unless the app is
// in front of them.
addEventListener('push', (e) => {
    let said = {}
    try { said = e.data?.json() ?? {} } catch { said = { body: e.data?.text() } }
    const data = typeof said.data === 'string' ? said.data : said.data === undefined ? '' : JSON.stringify(said.data)
    e.waitUntil((async () => {
        const open = await clients.matchAll({ type: 'window', includeUncontrolled: true })
        if (data) for (const page of open) page.postMessage({ blood: 'push', data })
        if (!said.title && !said.body && open.some((page) => page.visibilityState === 'visible')) return
        await registration.showNotification(said.title ?? '', { body: said.body, tag: said.id, data: { id: said.id ?? '', data }, actions: (said.buttons ?? []).map((b) => ({ action: b.id, title: b.words })) })
    })())
})
