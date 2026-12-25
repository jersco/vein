// Written by vein. Keeps this build of the app for when there is no network.
// `later` are not fetched beforehand: each is kept when the app first asks for it.
const kept = 'blood {hash}', files = {files}, later = {later}
addEventListener('install', (e) => e.waitUntil(caches.open(kept).then((c) => c.addAll(files.map((f) => new Request(f, { cache: 'reload' })))).then(() => skipWaiting())))
addEventListener('activate', (e) => e.waitUntil((async () => {
    for (const k of await caches.keys()) if (k.startsWith('blood ') && k !== kept) await caches.delete(k)
    await clients.claim()
})()))
addEventListener('fetch', (e) => {
    const { request } = e, url = new URL(request.url)
    // Something shared into the installed app: the manifest names this address.
    if (request.method === 'POST' && url.href === new URL('share-target', registration.scope).href) return e.respondWith(keep(request))
    if (request.method !== 'GET' || url.origin !== location.origin || request.headers.has('range')) return
    e.respondWith((async () => {
        // The page itself comes from the network, so a new build is seen at once. Everything it names belongs to one build.
        if (request.mode === 'navigate') {
            try { const r = await fetch(request); if (r.ok) return r } catch { /* No network. */ }
            return await caches.match(url.pathname.endsWith('back.html') ? 'back.html' : './', { cacheName: kept, ignoreSearch: true }) ?? Response.error()
        }
        const found = await caches.match(request, { cacheName: kept })
        if (found) return found
        const r = await fetch(request)
        if (r.ok && later.some((f) => new URL(f, location).href === url.href)) await (await caches.open(kept)).put(request, r.clone())
        return r
    })())
})
// What was shared waits here until the app, opened by this, takes it (the receive module). `item.json` is written last,
// so that nothing half kept is taken.
async function keep(request) {
    const form = await request.formData(), box = await caches.open('blood-shared'), at = `shared/${Date.now()}-${Math.random().toString(36).slice(2, 8)}`
    // A form with nothing chosen still sends one empty, nameless file.
    const files = form.getAll('files').filter((f) => typeof f !== 'string' && (f.name || f.size))
    for (const [i, f] of files.entries()) await box.put(`${at}/${i}`, new Response(f))
    await box.put(`${at}/item.json`, Response.json({ text: form.get('text') ?? '', link: form.get('url') ?? '', files: files.map((f) => f.name) }))
    return Response.redirect('./', 303)
}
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
