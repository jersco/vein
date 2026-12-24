// Browsers have no widgets or Live Activities. The data is kept, so an app that reads back what it published works the same.
import { Failure } from 'blood'
export default (m) => {
    const key = (kind) => `blood:${m.config.bundle}:widget:${kind}`
    m.on('publish', (call) => localStorage.setItem(key(call.args.text()), call.args.text()))
    m.on('load', (call) => { const kind = call.args.text(); call.reply('data', (w) => w.text(kind).text(localStorage.getItem(key(kind)) ?? '')) })
    m.on('picture', () => {})
    m.on('activity', () => { throw new Failure('unavailable', 'A browser has no Live Activities.') })
    m.on('start_tokens', () => { throw new Failure('unavailable', 'A browser has no Live Activities.') })
    m.on('end', () => {})
}
