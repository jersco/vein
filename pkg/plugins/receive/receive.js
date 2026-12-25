// What someone shares into the installed app. The service worker (worker.js) keeps it in a cache of its own and
// opens the app, which takes it here.
import { Failure } from 'blood'

export default {
    async start() {
        if (!globalThis.caches) return
        try {
            const box = await caches.open('blood-shared')
            const waiting = (await box.keys()).map((r) => r.url).filter((url) => url.endsWith('/item.json')).sort()
            for (const url of waiting) {
                const item = await (await box.match(url))?.json()
                // Taken once, also with two windows open.
                if (!item || !await box.delete(url)) continue
                const files = []
                let lost = false
                for (const [i, name] of item.files.entries()) {
                    const at = url.replace(/item\.json$/, i), kept = await box.match(at)
                    const path = `tmp:received/${crypto.randomUUID().slice(0, 8)}-${name.replace(/[/\\]/g, '_') || 'file'}`
                    try { await this.files.write(path, await kept.blob()); files.push(path) } catch (e) { console.warn('Blood:', e); lost = true }
                    await box.delete(at)
                }
                // As on a phone: words that are one link and nothing else are a link.
                let text = item.text.trim(), link = item.link.trim()
                if (!link && /^https?:\/\/\S+$/.test(text)) link = text
                if (text === link) text = ''
                if (lost) this.emit({ failed: new Failure('failed', 'Some of what was shared could not be read.') })
                if (text || link || files.length) this.emit({ got: { text, link, files } })
            }
        } catch (e) { console.warn('Blood: what was shared could not be taken.', e) }
    },
}
