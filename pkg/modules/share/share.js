import { Failure } from 'blood'
export default (m) => {
    /** The system's own sheet where the browser has one, otherwise the clipboard or a download. */
    const share = async (call, what, instead) => {
        if (navigator.share && (!what.files || navigator.canShare?.(what))) {
            try { await navigator.share(what); return call.reply('done', (w) => w.flag(true).text('')) } catch (e) {
                if (e.name === 'AbortError') return call.reply('done', (w) => w.flag(false).text(''))
                if (e.name !== 'NotAllowedError') throw e
            }
        }
        const how = await instead()
        call.reply('done', (w) => w.flag(true).text(how))
    }
    const copy = async (words) => { if (!navigator.clipboard) throw new Failure('unavailable', 'This browser cannot share.'); await navigator.clipboard.writeText(words); return 'clipboard' }
    m.on('text', (call) => { const text = call.args.text(); return share(call, { text }, () => copy(text)) })
    m.on('link', (call) => {
        const url = call.args.text()
        if (!URL.canParse(url)) throw new Failure('failed', 'That is not a link.')
        return share(call, { url }, () => copy(url))
    })
    m.on('file', async (call) => {
        const path = call.args.text(), blob = await m.files.blob(path), name = path.replace(/^\w+:/, '').split('/').pop()
        return share(call, { files: [new File([blob], name, { type: blob.type || 'application/octet-stream' })] }, async () => {
            const url = URL.createObjectURL(blob)
            Object.assign(document.createElement('a'), { href: url, download: name }).click()
            setTimeout(() => URL.revokeObjectURL(url), 60000)
            return 'download'
        })
    })
}
