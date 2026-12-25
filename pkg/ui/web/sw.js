// Written by vein. Keeps this build of the app for when there is no network. After it stands what each module does while
// no page is open ("web_worker" in its module.json).
// `later` are not fetched beforehand: each is kept when the app first asks for it.
const kept = 'blood {hash}', files = {files}, later = {later}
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
        const found = await caches.match(request, { cacheName: kept })
        if (found) return found
        const r = await fetch(request)
        if (r.ok && later.some((f) => new URL(f, location).href === url.href)) await (await caches.open(kept)).put(request, r.clone())
        return r
    })())
})
