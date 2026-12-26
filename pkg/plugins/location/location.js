import { Failure } from 'blood'

// A browser has two grades: from 'high' on it is asked for the satellites.
const options = (accuracy) => ({ enableHighAccuracy: ['high', 'highest', 'bestForNavigation'].includes(accuracy), timeout: 30000, maximumAge: 5000 })
const why = (e) => new Failure(['failed', 'denied', 'unavailable', 'unavailable'][e.code] ?? 'failed', e.code === 1 ? 'The app may not use your location.' : e.message || 'The location is not known.')
const need = () => { if (!navigator.geolocation) throw new Failure('unavailable', 'This browser does not know where it is.') }
const at = ({ coords: c, timestamp }) => ({ at: { lat: c.latitude, lon: c.longitude, accuracy: c.accuracy, altitude: c.altitude ?? 0, speed: c.speed ?? -1, course: Number.isFinite(c.heading) ? c.heading ?? -1 : -1, time: timestamp / 1000 } })
const meters = (a, b) => { const r = Math.PI / 180, x = Math.sin((b.latitude - a.latitude) * r / 2), y = Math.sin((b.longitude - a.longitude) * r / 2); return 12742017.6 * Math.asin(Math.sqrt(x * x + Math.cos(a.latitude * r) * Math.cos(b.latitude * r) * y * y)) }

// A browser asks once: after a no, only the settings beside the address change it.
const access = async () => {
    need()
    const state = (await navigator.permissions?.query({ name: 'geolocation' }).catch(() => null))?.state
    return { access: { granted: 'allowed', denied: 'settingsOnly' }[state] ?? 'canAsk' }
}
const noMaps = () => { throw new Failure('unavailable', 'A browser cannot look up addresses.') }

export default {
    here: () => ({ here: navigator.geolocation ? 'yes' : 'noneHere' }),
    access,
    async ask() {
        need()
        await new Promise((done) => navigator.geolocation.getCurrentPosition(done, done, { timeout: 30000 }))
        return access()
    },
    addressOf: noMaps,
    find: noMaps,
    once({ accuracy }) {
        need()
        return new Promise((done, fail) => navigator.geolocation.getCurrentPosition((p) => done(at(p)), (e) => fail(why(e)), options(accuracy)))
    },
    // Only what the browser holds already: with no time to look, it times out where it holds nothing.
    last() {
        need()
        return new Promise((done, fail) => navigator.geolocation.getCurrentPosition((p) => done(at(p)), (e) => fail(e.code === 3 ? new Failure('missing', 'This browser remembers no place yet.') : why(e)), { maximumAge: Infinity, timeout: 0 }))
    },
    watch({ meters: step, accuracy }, answers) {
        need()
        let last = null
        const id = navigator.geolocation.watchPosition((p) => { if (!last || meters(last, p.coords) >= step) { last = p.coords; answers.send(at(p)) } }, (e) => answers.fail(why(e)), options(accuracy))
        answers.onStop(() => navigator.geolocation.clearWatch(id))
    },
    async compass(_, answers) {
        const ask = globalThis.DeviceOrientationEvent?.requestPermission
        if (!globalThis.DeviceOrientationEvent || !matchMedia('(pointer: coarse)').matches) throw new Failure('unavailable', 'This device has no compass.')
        if (ask && await DeviceOrientationEvent.requestPermission() !== 'granted') throw new Failure('denied', 'The app may not use the compass.')
        const name = 'ondeviceorientationabsolute' in window ? 'deviceorientationabsolute' : 'deviceorientation'
        const hear = (e) => { const d = e.webkitCompassHeading ?? (e.absolute && e.alpha !== null ? 360 - e.alpha : null); if (d !== null) answers.send({ heading: (d + (screen.orientation?.angle ?? 0)) % 360 }) }
        addEventListener(name, hear)
        answers.onStop(() => removeEventListener(name, hear))
    },
}
