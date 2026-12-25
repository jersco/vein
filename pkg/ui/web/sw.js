// Written by vein. Keeps this build of the app, for when the network does not answer. After it stands what each plugin
// does while no page is open ("web_worker" in its plugin.json).
// `files`: each file of the build and how its SHA-256 begins. `later` are not among them: each is kept when the app first
// asks for it. `addressed`: whether addresses of the app's own lead to its page (`vein.addresses`).
const build = '{hash}', kept = `blood ${build}`, files = {files}, later = {later}, addressed = {addressed}
// How long the page may take to come from the network before the kept one is shown.
const patience = 3000
// A page names its pictures and fonts with each file's checksum, so that one address is one file in whichever build.
const named = (file) => file.startsWith('assets/') || file.startsWith('launch') ? `${file}?blood=${files[file]}` : file
// A file under code-…/ without that folder, which is new with every change of any of them.
const inner = (address) => address.replace(/\/code-\w+\//, '/code/')

/** What the copies of other builds hold. */
async function earlier() {
    const held = new Map()
    for (const k of await caches.keys()) {
        if (!k.startsWith('blood ') || k === kept) continue
        const cache = await caches.open(k)
        for (const request of await cache.keys()) held.set(inner(request.url), () => cache.match(request))
    }
    return held
}

/** One file of this build: from an earlier copy or the browser's own cache where its sum says it is the same file. */
async function take(file, sum, held) {
    const ask = (cache) => fetch(named(file), { cache })
    const right = async (r) => r?.ok && Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', await r.clone().arrayBuffer())), (x) => x.toString(16).padStart(2, '0')).join('').startsWith(sum)
    let r = await held.get(inner(new URL(named(file), location).href))?.()
    if (!await right(r)) r = await ask('default')
    if (!await right(r)) r = await ask('reload')
    if (!await right(r)) {
        // A host may rewrite what it serves. It is believed while it still serves this build's page, and not with a page
        // where a file belongs.
        const page = !file.endsWith('/') && !file.endsWith('.html') && r.headers.get('content-type')?.startsWith('text/html')
        if (!r.ok || page || !(await (await fetch('./', { cache: 'reload' })).text()).includes(build)) throw new Error(`${file} is not of this build.`)
    }
    // Without the address it came from. A script is run as from the address its answer carries: one out of an earlier
    // copy would load that build's files, not this one's. And a host may answer "back.html" with a redirect to "back",
    // which a browser takes for no page.
    return new Response(r.body, r)
}

addEventListener('install', (e) => e.waitUntil((async () => {
    const held = await earlier()
    const got = await Promise.all(Object.entries(files).map(async ([file, sum]) => [file, await take(file, sum, held)]))
    const cache = await caches.open(kept)
    await Promise.all(got.map(([file, r]) => cache.put(named(file), r)))
    await skipWaiting()
})()))
/**
 * Drops the copies of builds that no open page is of, but for the one before this: a page from it may be on its way, not
 * to be asked yet. Each open page is asked which build it is of (index.html). One that does not say in time, asleep or
 * busy, may be of any: then all stay until the next build.
 */
async function tidy() {
    const open = await Promise.all((await clients.matchAll({ type: 'window' })).map((page) => new Promise((said) => {
        const { port1, port2 } = new MessageChannel()
        port1.onmessage = (e) => said(e.data)
        setTimeout(said, 2000)
        page.postMessage({ blood: 'build?' }, [port2])
    })))
    if (open.includes(undefined)) return
    // In the order they were made.
    const older = (await caches.keys()).filter((k) => k.startsWith('blood ') && k !== kept).slice(0, -1)
    for (const k of older) if (!open.includes(k)) await caches.delete(k)
}
// Not waited for: until a worker is active, the pages it has claimed get no answer to anything they ask for.
addEventListener('activate', (e) => e.waitUntil(clients.claim().then(() => { tidy() })))

// The page comes from the network, so a new build is seen at once. Where the network does not answer in time, or answers
// with an error, the kept page does.
async function page(e, path) {
    const { request } = e
    const had = (file) => caches.match(file, { cacheName: kept, ignoreSearch: true })
    // The way back from a sign-in needs nothing from a server, and keeps its own address.
    if (path.endsWith('back.html')) return await had('back.html') ?? fetch(request)
    // Only the app's page has a stand-in that is waited for no longer: anything else may be a server's own answer.
    const ours = path === '' || path === 'index.html' || addressed && !path.split('/').pop().includes('.')
    // All of it, not only its first line: a network can stop in the middle.
    const asked = fetch(request).then(async (r) => { if (ours && r.ok) await r.clone().arrayBuffer(); return r })
    const soon = await Promise.race([asked.catch(() => null), ...(ours ? [new Promise((late) => setTimeout(late, patience))] : [])])
    // A redirect is an answer too: the app has moved, or wants a sign-in first. The browser follows it.
    if (soon?.ok || soon?.type === 'opaqueredirect') return soon
    const copy = await had('./')
    if (!copy) return asked
    // A new worker takes over once this one has nothing left to do, which must not be while the kept page loads its files:
    // Firefox then asks the server for them, where they may be gone.
    e.waitUntil(new Promise((loaded) => setTimeout(loaded, 10000)))
    return copy
}

addEventListener('fetch', (e) => {
    const { request } = e, url = new URL(request.url)
    if (request.method !== 'GET' || url.origin !== location.origin || request.headers.has('range')) return
    e.respondWith((async () => {
        const path = url.pathname.slice(new URL('./', location).pathname.length)
        if (request.mode === 'navigate') return page(e, path)
        // Code is told apart by its folder, what a page names beside it by ?blood=: such an address is one file in every
        // build that has it, so any build's copy may answer, and an open page of an older one gets its own.
        const one = path.startsWith('code-') || url.searchParams.has('blood')
        const found = await caches.match(request, one ? {} : { cacheName: kept, ignoreSearch: !url.search })
        if (found) return found
        const r = await fetch(request)
        if (r.ok && later.some((f) => new URL(f, location).href === url.href)) await (await caches.open(kept)).put(request, r.clone())
        return r
    })())
})
