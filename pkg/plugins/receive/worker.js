// Part of the app's service worker. Something shared into the installed app comes as a form to the address the web
// manifest names, and waits in a cache of its own until the app, or its share screen, opened by this, takes it
// (receive.js). `item.json` is written last, so that nothing half kept is taken.
addEventListener('fetch', (e) => {
    const { request } = e, url = new URL(request.url)
    // With `?screen` the app has a share screen, which the page shows with `?vein-share`.
    if (request.method === 'POST' && url.pathname === new URL('share-target', registration.scope).pathname) e.respondWith(keep(request, url.searchParams.has('screen')))
})
async function keep(request, screen) {
    const form = await request.formData(), box = await caches.open('blood-shared'), at = `${screen ? 'screen' : 'shared'}/${Date.now()}-${Math.random().toString(36).slice(2, 8)}`
    // A form with nothing chosen still sends one empty, nameless file.
    const files = form.getAll('files').filter((f) => typeof f !== 'string' && (f.name || f.size))
    for (const [i, f] of files.entries()) await box.put(`${at}/${i}`, new Response(f))
    await box.put(`${at}/item.json`, Response.json({ text: form.get('text') ?? '', link: form.get('url') ?? '', files: files.map((f) => f.name) }))
    return Response.redirect(screen ? './?vein-share' : './', 303)
}
