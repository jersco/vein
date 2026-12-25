import { Failure } from 'blood'

const done = (sent, how) => ({ done: { sent, with: how } })
/** The system's own sheet where the browser has one, otherwise the clipboard or a download. */
const share = async (what, instead) => {
    if (navigator.share && (!what.files || navigator.canShare?.(what))) {
        try { await navigator.share(what); return done(true, '') } catch (e) {
            if (e.name === 'AbortError') return done(false, '')
            if (e.name !== 'NotAllowedError') throw e
        }
    }
    return done(true, await instead())
}
const copy = async (words) => { if (!navigator.clipboard) throw new Failure('unavailable', 'This browser cannot share.'); await navigator.clipboard.writeText(words); return 'clipboard' }
const send = async (kept, paths) => {
    const all = await Promise.all(paths.map(async (path) => {
        const blob = await kept.blob(path)
        return new File([blob], path.replace(/^\w+:/, '').split('/').pop(), { type: blob.type || 'application/octet-stream' })
    }))
    return share({ files: all }, async () => {
        for (const file of all) {
            const url = URL.createObjectURL(file)
            Object.assign(document.createElement('a'), { href: url, download: file.name }).click()
            setTimeout(() => URL.revokeObjectURL(url), 60000)
        }
        return 'download'
    })
}

export default {
    text({ words }) { return share({ text: words }, () => copy(words)) },
    link({ url }) {
        if (!URL.canParse(url)) throw new Failure('failed', 'That is not a link.')
        return share({ url }, () => copy(url))
    },
    file({ path }) { return send(this.files, [path]) },
    files({ paths }) { return send(this.files, paths) },
}
