import { choose, Failure } from 'blood'

// A browser names the kind of a file the person picked, and not of one the app writes.
const kinds = { txt: 'text/plain', md: 'text/markdown', csv: 'text/csv', html: 'text/html', json: 'application/json', xml: 'application/xml', pdf: 'application/pdf', zip: 'application/zip', png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', gif: 'image/gif', webp: 'image/webp', heic: 'image/heic', svg: 'image/svg+xml', mp3: 'audio/mpeg', m4a: 'audio/mp4', wav: 'audio/wav', mp4: 'video/mp4', mov: 'video/quicktime' }
const mime = (path) => kinds[path.slice(path.lastIndexOf('.') + 1).toLowerCase()] ?? ''
const within = (folder, name) => folder === '' || folder.endsWith(':') || folder.endsWith('/') ? folder + name : `${folder}/${name}`

/** Copies a file, or every file of a folder: a browser keeps no folders of their own. */
async function relocate(files, from, to, moving) {
    if (to.startsWith('asset:') || (moving && from.startsWith('asset:'))) throw new Failure('denied', 'Files in assets cannot be changed.')
    if (await files.find(to) || (await files.list(to)).length) throw new Failure('failed', `There is already a file at ${to}.`)
    const all = []
    const walk = async (old, now) => { for (const e of await files.list(old)) { if (e.folder) await walk(within(old, e.name), within(now, e.name)); else all.push([within(old, e.name), within(now, e.name)]) } }
    if (await files.find(from)) all.push([from, to])
    else await walk(from, to)
    if (!all.length) throw new Failure('missing', `There is no file ${from}.`)
    for (const [old, now] of all) await files.write(now, await files.find(old))
    if (moving) await files.remove(from)
    return { done: to }
}

export default {
    async read({ path }) { return { data: { path, bytes: await this.files.read(path) } } },
    async readText({ path }) {
        const bytes = await this.files.read(path)
        try { return { text: { path, text: new TextDecoder('utf-8', { fatal: true }).decode(bytes) } } } catch { throw new Failure('failed', `${path} is not UTF-8 text.`) }
    },
    // As a `File`, which remembers when it was written.
    async write({ path, bytes }) { await this.files.write(path, new File([bytes], path.slice(path.lastIndexOf('/') + 1), { type: mime(path), lastModified: Date.now() })); return { done: path } },
    async info({ path }) {
        const file = await this.files.find(path)
        if (file) return { info: { path, exists: true, folder: false, size: file.size, mime: file.type || mime(path), modified: (file.lastModified ?? 0) / 1000 } }
        const top = path.replace(/^tmp:/, '') === ''
        const folder = top || (await this.files.list(path)).length > 0
        return { info: { path, exists: folder, folder, size: 0, mime: '', modified: 0 } }
    },
    copy({ from, to }) { return relocate(this.files, from, to, false) },
    rename({ from, to }) { return relocate(this.files, from, to, true) },
    async remove({ path }) { await this.files.remove(path); return { done: path } },
    async list({ folder }) { return { names: { path: folder, entries: await this.files.list(folder) } } },
    async pick({ kinds: asked, many }) {
        const picked = []
        for (const f of await choose({ multiple: many, accept: asked.includes('*/*') ? '' : asked.join() })) {
            const path = `tmp:picked/${crypto.randomUUID().slice(0, 8)}/${f.name}`
            await this.files.write(path, f)
            picked.push({ path, name: f.name, size: f.size, mime: f.type || mime(f.name) })
        }
        return { picked }
    },
}
