import { Failure } from 'blood'

const turns = () => screen.orientation?.lock && matchMedia('(pointer: coarse)').matches
const none = (words) => () => { throw new Failure('unavailable', words) }
const named = { portrait: 'portrait', landscape: 'landscape', landscapeLeft: 'landscape-secondary', landscapeRight: 'landscape-primary' }

export default {
    here: () => {
        const no = 'noneHere'
        return { here: { turn: turns() ? 'yes' : no, brightness: no, protect: no, screenshots: no, recording: no, statusBar: no, bottomBar: no } }
    },
    async lock({ turn }) {
        if (!turns()) throw new Failure('unavailable', 'This browser cannot hold the screen one way.')
        if (turn === 'any') return screen.orientation.unlock()
        // Only a full screen, or an app installed from the page, may.
        await screen.orientation.lock(named[turn]).catch(() => { throw new Failure('unavailable', 'A browser holds the screen one way only in full screen.') })
    },
    brightness: none('A browser does not say how bright the screen is.'),
    dim: none('A browser cannot change the screen’s brightness.'),
    protect: none('A browser cannot keep a page out of screenshots.'),
    capture: none('A browser is not told of screenshots.'),
    status: none('A browser keeps its bars to itself.'),
    bottom: none('A browser keeps its bars to itself.'),
    ready: () => { dispatchEvent(new Event('blood:ready')) },
}
