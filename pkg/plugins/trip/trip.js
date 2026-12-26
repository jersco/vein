// A browser knows where it is only while the page is open: it watches for as long as the page does.
import { Failure } from 'blood'
let watching = null
const stop = () => { if (watching !== null) navigator.geolocation.clearWatch(watching); watching = null }
const meters = (a, b) => { const r = Math.PI / 180, x = Math.sin((b.latitude - a.latitude) * r / 2), y = Math.sin((b.longitude - a.longitude) * r / 2); return 12742017.6 * Math.asin(Math.sqrt(x * x + Math.cos(a.latitude * r) * Math.cos(b.latitude * r) * y * y)) }
const known = () => { if (!navigator.geolocation) throw new Failure('unavailable', 'This browser does not know where it is.') }

const access = async () => {
    known()
    const state = (await navigator.permissions?.query({ name: 'geolocation' }).catch(() => null))?.state
    return { access: { granted: 'allowed', denied: 'settingsOnly' }[state] ?? 'canAsk' }
}

export default {
    here: () => ({ here: navigator.geolocation ? 'yes' : 'noneHere' }),
    access,
    async ask() {
        if (navigator.geolocation) await new Promise((done) => navigator.geolocation.getCurrentPosition(done, done, { timeout: 30000 }))
        return access()
    },
    watch({ how }) {
        known()
        let last = null
        stop()
        watching = navigator.geolocation.watchPosition((p) => {
            const c = p.coords
            if (last && meters(last, c) < how.meters) return
            last = c
            const place = { lat: c.latitude, lon: c.longitude, accuracy: c.accuracy, altitude: c.altitude ?? 0, speed: c.speed ?? -1, course: Number.isFinite(c.heading) ? c.heading ?? -1 : -1, time: p.timestamp / 1000 }
            this.emit({ moved: { place, job: 0 } })
        }, (e) => this.emit({ failed: new Failure(e.code === 1 ? 'denied' : 'unavailable', e.message || 'The location is not known.') }), { enableHighAccuracy: true })
    },
    unwatch: stop,
}
