import { Failure } from 'blood'
export default (m) => {
    m.on('save', async (call) => {
        const path = call.args.text()
        const url = await m.files.url(path).catch(() => { throw new Failure('missing', `There is no file ${path}.`) })
        Object.assign(document.createElement('a'), { href: url, download: path.split('/').pop() }).click()
        setTimeout(() => URL.revokeObjectURL(url), 30000)
        call.reply('saved', (w) => w.text(path))
    })
}
