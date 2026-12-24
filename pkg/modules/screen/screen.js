import { Failure } from 'blood'
export default (m) => {
    const turns = () => screen.orientation?.lock && matchMedia('(pointer: coarse)').matches
    m.on('here', (call) => call.reply('can', (w) => [!!turns(), false, false, false, false, false, false].forEach((x) => w.flag(x))))
    m.on('lock', async (call) => {
        const turn = call.args.int()
        if (!turns()) throw new Failure('unavailable', 'This browser cannot hold the screen one way.')
        if (!turn) return screen.orientation.unlock()
        // Only a full screen, or an app installed from the page, may.
        await screen.orientation.lock(['portrait', 'landscape', 'landscape-secondary', 'landscape-primary'][turn - 1]).catch(() => { throw new Failure('unavailable', 'A browser holds the screen one way only in full screen.') })
    })
    const none = (name, words) => m.on(name, () => { throw new Failure('unavailable', words) })
    none('brightness', 'A browser does not say how bright the screen is.')
    none('dim', 'A browser cannot change the screen’s brightness.')
    none('protect', 'A browser cannot keep a page out of screenshots.')
    none('capture', 'A browser is not told of screenshots.')
    none('status', 'A browser keeps its bars to itself.')
    none('bottom', 'A browser keeps its bars to itself.')
}
