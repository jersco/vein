import { choose } from 'blood'
// What `files.pick` calls the kinds on Apple devices, as browsers know them.
const kinds = { 'public.item': '', 'public.data': '', 'public.image': 'image/*', 'public.movie': 'video/*', 'public.audio': 'audio/*', 'public.text': 'text/*', 'public.plain-text': '.txt', 'public.json': '.json', 'com.adobe.pdf': '.pdf', 'public.png': 'image/png', 'public.jpeg': 'image/jpeg', 'public.zip-archive': '.zip', 'public.comma-separated-values-text': '.csv' }
export default (m) => {
    m.on('read', async (call) => { const path = call.args.text(), bytes = await m.files.read(path); call.reply('data', (w) => w.text(path).data(bytes)) })
    m.on('write', async (call) => { const path = call.args.text(); await m.files.write(path, call.args.data()); call.reply('done', (w) => w.text(path)) })
    m.on('remove', async (call) => { const path = call.args.text(); await m.files.remove(path); call.reply('done', (w) => w.text(path)) })
    m.on('list', async (call) => { const path = call.args.text(), all = await m.files.list(path); call.reply('names', (w) => w.text(path).list(all, (w, e) => w.text(e.name).int(e.size).flag(e.folder))) })
    m.on('pick', async (call) => {
        const multiple = call.args.flag(), asked = call.args.list(() => call.args.text()).map((k) => kinds[k] ?? (k.includes('/') ? k : ''))
        const files = await choose({ multiple, accept: asked.includes('') ? '' : asked.join() }), paths = []
        for (const f of files) { const path = `tmp:picked/${crypto.randomUUID().slice(0, 8)}-${f.name}`; await m.files.write(path, f); paths.push(path) }
        call.reply('picked', (w) => w.list(paths, (w, p) => w.text(p)))
    })
}
