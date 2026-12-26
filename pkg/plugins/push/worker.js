// Part of the app's service worker: a message from a server. A browser wants the person to see each one unless the app is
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
