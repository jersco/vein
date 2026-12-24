import { Failure } from 'blood'
export default (m) => {
    // A browser has no scanner of its own.
    m.on('here', (call) => call.reply('here', (w) => w.flag(false)))
    m.on('scan', () => { throw new Failure('unavailable', 'A browser cannot scan.') })
}
