import { Failure } from 'blood'

const board = () => { if (!navigator.clipboard) throw new Failure('unavailable', 'The clipboard needs a page on https.'); return navigator.clipboard }

/** Browsers take only PNG from a page. */
const png = async (blob) => {
    if (blob.type === 'image/png') return blob
    const picture = await createImageBitmap(blob)
    const canvas = new OffscreenCanvas(picture.width, picture.height)
    canvas.getContext('2d').drawImage(picture, 0, 0)
    return canvas.convertToBlob({ type: 'image/png' })
}

export default {
    async copy({ words }) { await board().writeText(words) },
    async paste() {
        if (!board().readText) throw new Failure('unavailable', 'This browser does not let a page read the clipboard.')
        const words = await board().readText()
        if (!words) throw new Failure('missing', 'There is no text on the clipboard.')
        return { text: words }
    },
    async copyPicture({ path }) {
        if (!globalThis.ClipboardItem) throw new Failure('unavailable', 'This browser does not copy pictures.')
        // Handed over as a promise: Safari takes a write only while the tap that asked for it is being handled.
        await board().write([new ClipboardItem({ 'image/png': this.files.blob(path).then(png) })])
    },
    async pastePicture() {
        if (!board().read) throw new Failure('unavailable', 'This browser does not let a page read pictures from the clipboard.')
        for (const item of await board().read()) {
            const type = item.types.find((t) => t.startsWith('image/'))
            if (!type) continue
            const path = `tmp:pasted/${crypto.randomUUID()}.${type.slice(6).split('+')[0]}`
            await this.files.write(path, await item.getType(type))
            return { picture: path }
        }
        throw new Failure('missing', 'There is no picture on the clipboard.')
    },
}
