import { Failure } from 'blood'
export default (m) => {
    m.on('copy', async (call) => {
        const words = call.args.text()
        if (!navigator.clipboard) throw new Failure('unavailable', 'The clipboard needs a page on https.')
        await navigator.clipboard.writeText(words)
    })
    m.on('paste', async (call) => {
        if (!navigator.clipboard?.readText) throw new Failure('unavailable', 'This browser does not let a page read the clipboard.')
        const words = await navigator.clipboard.readText()
        if (!words) throw new Failure('missing', 'There is no text on the clipboard.')
        call.reply('text', (w) => w.text(words))
    })
}
