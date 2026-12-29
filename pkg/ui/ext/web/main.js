// The page of an app: loads what vein made and starts it.
import { BloodView } from './host.js'
import { plugins } from '../plugins.js'

// All that is imported has loaded and run: from here `start` says what goes wrong, not index.html.
removeEventListener('error', globalThis.early, true)

const config = JSON.parse(document.getElementById('config').textContent), box = document.getElementById('app'), here = new URL('..', import.meta.url)
// `?vein-share`: the app's share screen, which the service worker opens with what was shared.
config.sharing = new URLSearchParams(location.search).has('vein-share')

/** The icons this app names, from symbols.json, which vein made from the drawings the app has for the web. */
async function icons() {
    const { icons: drawn } = await fetch(new URL('symbols.json', here)).then((r) => r.json()), made = new Map(), missed = new Set()
    return {
        find(written, weight) {
            // `apple|android|web`, where an empty part means Apple's name.
            const parts = written.split('|'), name = parts[2] || parts[0]
            const shape = drawn[name] ?? (name.endsWith('.fill') ? drawn[name.slice(0, -5)] : undefined)
            if (!shape) {
                if (!missed.has(name)) { missed.add(name); console.warn(`Blood: no drawing for the icon "${name}" on the web. Put one in assets/symbols/${name}.svg, or list it in "symbols" in app.json if the code makes up its name.`) }
                return null
            }
            const heavy = weight >= 2, key = `${name} ${heavy}`
            let found = made.get(key)
            if (!found) {
                const cut = (heavy && shape.bold) || shape
                made.set(key, found = {
                    view: cut.view, rule: cut.evenodd ? 'evenodd' : 'nonzero',
                    fill: cut.fill ? new Path2D(cut.fill) : null, line: cut.line ? new Path2D(cut.line) : null,
                    // Without a heavier drawing, the strokes get heavier.
                    width: cut.width * (heavy && !shape.bold ? 1.35 : 1),
                })
            }
            return found
        },
    }
}

/** The launch shell in index.html goes away softly once the first picture stands, two frames on. */
addEventListener('blood:ready', () => requestAnimationFrame(() => requestAnimationFrame(() => globalThis.__veinLaunchDone?.())), { once: true })

/** The launch screen kept up until the app says `screen.ready`, or `seconds` have passed: a cover that looks the same. */
function hold(seconds) {
    const cover = document.body.appendChild(Object.assign(document.createElement('div'), { id: 'hold' }))
    // Two frames on, so that what the app drew last is what comes into view.
    addEventListener('blood:ready', () => requestAnimationFrame(() => requestAnimationFrame(() => cover.remove())), { once: true })
    setTimeout(() => cover.remove(), seconds * 1000)
}

async function start() {
    let about = null
    const unread = new Set()
    const code = async () => {
        const r = await fetch(new URL('app.wasm', here)), copy = r.clone()
        // Under `vein dev`, code that does not link comes with the linker's words.
        if (!r.ok) throw Object.assign(new Error(`app.wasm: ${r.status}`), { words: config.dev && r.status === 500 ? await r.text() : '' })
        about = r.headers.get('x-blood')
        // Some servers do not know what a .wasm file is.
        return WebAssembly.compileStreaming(r).catch(async () => WebAssembly.compile(await copy.arrayBuffer()))
    }
    const [module, symbols] = await Promise.all([
        code(),
        icons(),
        // Text is measured with the app's own fonts from the first frame on. Each has a second face of the same file, for
        // digits of one width (`cli/fonts.blood`): left to turn up when first drawn, it has all the words drawn again.
        ...(config.families ?? []).flatMap((f) => [f, `${f} tnum`].flatMap((n) => ['', 'italic '].flatMap((s) => [400, 500, 600, 700].map((w) => document.fonts.load(`${s}${w} 17px "${n}"`).catch(() => unread.add(f)))))),
    ])
    // Not over the share screen: it is small, and nothing there says `screen.ready`.
    if (config.launch_hold > 0 && !config.sharing) hold(config.launch_hold)
    // Before the view, which reads the address too.
    const dev = config.dev ? await import('./dev.js') : null, key = dev?.token()
    const view = new BloodView(box, { config, symbols, plugins, whole: true })
    if (dev) await dev.develop(view, JSON.parse(about), key)
    await view.start(module)
    // The app has opened: its first picture stands within a frame or two, so the launch shell (index.html) goes
    // away softly then. (Nothing dispatches `blood:ready` yet, which the shell also listens for.)
    requestAnimationFrame(() => requestAnimationFrame(() => globalThis.__veinLaunchDone?.()))
    // The app still runs, in the system's font.
    if (unread.size) view.amiss(`Cannot read a font file of ${[...unread].join(', ')}. Its text is drawn in the system's font.`)
    globalThis.blood = view
    // Keeps the app for when there is no network, and lets the browser install it.
    if (!config.dev && 'serviceWorker' in navigator && isSecureContext) navigator.serviceWorker.register('sw.js').catch((e) => console.warn('Blood: no offline copy.', e))
    // One that an earlier `vein serve` left on this port would answer with that build while `vein dev` is busy building.
    if (config.dev) navigator.serviceWorker?.getRegistration().then((r) => r?.unregister())
}
start().catch((e) => {
    console.error(e)
    // What went wrong is shown, so nothing stays over it.
    document.getElementById('hold')?.remove()
    document.getElementById('vein-launch')?.remove()
    box.replaceChildren(Object.assign(document.createElement('p'), { textContent: e.words || (e.cause ? config.stopped : globalThis.WebAssembly && document.createElement('canvas').getContext('webgl2') ? 'The app did not load. Check your connection and try again.' : 'This browser is too old for the app, or does not let it draw. It needs WebAssembly and WebGL 2.') }))
    // The next save that links brings the page back.
    if (config.dev) new EventSource('/blood/events').onmessage = ({ data }) => { if (['code', 'page'].includes(JSON.parse(data)[0])) location.reload() }
})
