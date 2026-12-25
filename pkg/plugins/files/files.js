import { choose } from 'blood'

// What `files.pick` calls the kinds on Apple devices, as browsers know them.
const kinds = { 'public.item': '', 'public.data': '', 'public.image': 'image/*', 'public.movie': 'video/*', 'public.audio': 'audio/*', 'public.text': 'text/*', 'public.plain-text': '.txt', 'public.json': '.json', 'com.adobe.pdf': '.pdf', 'public.png': 'image/png', 'public.jpeg': 'image/jpeg', 'public.zip-archive': '.zip', 'public.comma-separated-values-text': '.csv' }

export default {
    async read({ path }) { return { data: { path, bytes: await this.files.read(path) } } },
    async write({ path, bytes }) { await this.files.write(path, bytes); return { done: path } },
    async remove({ path }) { await this.files.remove(path); return { done: path } },
    async list({ folder }) { return { names: { path: folder, entries: await this.files.list(folder) } } },
    async pick({ kinds: asked, many }) {
        const accept = asked.map((k) => kinds[k] ?? (k.includes('/') ? k : ''))
        const picked = []
        for (const f of await choose({ multiple: many, accept: accept.includes('') ? '' : accept.join() })) {
            const path = `tmp:picked/${crypto.randomUUID().slice(0, 8)}-${f.name}`
            await this.files.write(path, f)
            picked.push(path)
        }
        return { picked }
    },
}
