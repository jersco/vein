// A browser has no fences.
import { Failure } from 'blood'
const none = () => { throw new Failure('unavailable', 'A browser cannot watch a place for a page that is closed.') }

// A browser knows where it is only while the page is open, so it never may at all times.
const access = async () => {
    if (!navigator.geolocation) throw new Failure('unavailable', 'This browser does not know where it is.')
    const state = (await navigator.permissions?.query({ name: 'geolocation' }).catch(() => null))?.state
    return { access: { granted: 'partly', denied: 'settingsOnly' }[state] ?? 'canAsk' }
}

export default {
    here: () => ({ here: 'noneHere' }),
    access,
    async ask() {
        if (navigator.geolocation) await new Promise((done) => navigator.geolocation.getCurrentPosition(done, done, { timeout: 30000 }))
        return access()
    },
    add: none,
    remove() {},
    list: () => ({ fences: [] }),
}
