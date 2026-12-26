// What someone shares into the installed app. The service worker (worker.js) keeps it in a cache of its own and opens
// the app, or its share screen, which takes it here. What the share screen keeps for the app waits in the same cache.
import { Failure } from 'blood'

const random = () => `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`
const file = (path) => path.slice(path.lastIndexOf('/') + 1)

/** Takes what waits under `from`, oldest first. */
async function take(plugin, from) {
    const box = await caches.open('blood-shared'), under = new URL(`${from}/`, location.href).href
    const waiting = (await box.keys()).map((r) => r.url).filter((url) => url.startsWith(under) && url.endsWith('/item.json')).sort()
    for (const url of waiting) {
        const item = await (await box.match(url))?.json()
        // Taken once, also with two windows open.
        if (!item || !await box.delete(url)) continue
        const files = []
        let lost = false
        for (const [i, name] of item.files.entries()) {
            const at = url.replace(/item\.json$/, i), kept = await box.match(at)
            const path = `tmp:received/${crypto.randomUUID().slice(0, 8)}-${name.replace(/[/\\]/g, '_') || 'file'}`
            try { await plugin.files.write(path, await kept.blob()); files.push(path) } catch (e) { console.warn('Blood:', e); lost = true }
            await box.delete(at)
        }
        let { text, link, data = '' } = item
        // As on a phone: words that are one link and nothing else are a link. What the share screen kept is as it left it.
        if (from !== 'kept') {
            text = text.trim()
            link = link.trim()
            if (!link && /^https?:\/\/\S+$/.test(text)) link = text
            if (text === link) text = ''
        }
        if (lost) plugin.emit({ failed: new Failure('failed', 'Some of what was shared could not be read.') })
        if (text || link || data || files.length) plugin.emit({ got: { text, link, files, data } })
    }
}

/** Whether this is the share screen. `vein dev --share` runs it in the app's place, which only says what it would do. */
function screen(plugin, call, what) {
    if (plugin.config.sharing && !plugin.config.dev) return true
    if (!plugin.config.sharing) throw new Failure('unavailable', 'Only the share screen keeps and finishes: see docs/device.md.')
    console.log(`vein dev: ${call}`, what)
    return false
}

export default {
    async start() {
        // `vein dev --share`: made-up content, as if it had just been shared.
        const made = this.config.dev && new URLSearchParams(location.search).get('vein-share')
        if (made) {
            const link = /^https?:\/\/\S+$/.test(made)
            this.emit({ got: { text: link ? '' : made, link: link ? made : '', files: [], data: '' } })
        }
        if (!globalThis.caches) return
        try {
            for (const from of this.config.sharing ? ['screen'] : ['shared', 'kept']) await take(this, from)
        } catch (e) { console.warn('Blood: what was shared could not be taken.', e) }
    },
    async keep({ shared }) {
        if (!screen(this, 'receive.keep', shared)) return
        const box = await caches.open('blood-shared'), at = `kept/${this.kept ??= random()}`
        // A later one takes the place of the earlier, and keeping nothing takes it back.
        for (const r of await box.keys()) if (r.url.includes(`/${at}/`)) await box.delete(r)
        if (!shared.text && !shared.link && !shared.data && !shared.files.length) return
        for (const [i, path] of shared.files.entries()) await box.put(`${at}/${i}`, new Response(await this.files.blob(path)))
        await box.put(`${at}/item.json`, Response.json({ text: shared.text, link: shared.link, data: shared.data, files: shared.files.map(file) }))
    },
    async finish() {
        if (!screen(this, 'receive.finish', '')) return
        // A browser lets a page close only a window that a script opened: otherwise the app takes its place.
        window.close()
        setTimeout(() => location.replace('./'), 200)
    },
}
