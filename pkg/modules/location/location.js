import { Failure } from 'blood'
const options = { enableHighAccuracy: true, timeout: 30000, maximumAge: 5000 }
export default (m) => {
    const why = (e) => new Failure(['failed', 'denied', 'unavailable', 'unavailable'][e.code] ?? 'failed', e.code === 1 ? 'The app may not use your location.' : e.message || 'The location is not known.')
    const need = () => { if (!navigator.geolocation) throw new Failure('unavailable', 'This browser does not know where it is.') }
    const at = (call, p) => call.reply('at', (w) => { const c = p.coords; w.num(c.latitude).num(c.longitude).num(c.accuracy).num(c.altitude ?? 0).num(c.speed ?? -1).num(Number.isFinite(c.heading) ? c.heading ?? -1 : -1).num(p.timestamp / 1000) })
    const meters = (a, b) => { const r = Math.PI / 180, x = Math.sin((b.latitude - a.latitude) * r / 2), y = Math.sin((b.longitude - a.longitude) * r / 2); return 12742017.6 * Math.asin(Math.sqrt(x * x + Math.cos(a.latitude * r) * Math.cos(b.latitude * r) * y * y)) }
    m.on('once', (call) => { need(); navigator.geolocation.getCurrentPosition((p) => at(call, p), (e) => call.fail(why(e)), options) })
    m.on('watch', (call) => {
        need()
        const step = call.args.num()
        let last = null
        const id = navigator.geolocation.watchPosition((p) => { if (!last || meters(last, p.coords) >= step) { last = p.coords; at(call, p) } }, (e) => call.fail(why(e)), options)
        call.onStop = () => navigator.geolocation.clearWatch(id)
    })
    m.on('compass', async (call) => {
        const ask = globalThis.DeviceOrientationEvent?.requestPermission
        if (!globalThis.DeviceOrientationEvent || !matchMedia('(pointer: coarse)').matches) throw new Failure('unavailable', 'This device has no compass.')
        if (ask && await DeviceOrientationEvent.requestPermission() !== 'granted') throw new Failure('denied', 'The app may not use the compass.')
        const name = 'ondeviceorientationabsolute' in window ? 'deviceorientationabsolute' : 'deviceorientation'
        const hear = (e) => { const d = e.webkitCompassHeading ?? (e.absolute && e.alpha !== null ? 360 - e.alpha : null); if (d !== null) call.reply('heading', (w) => w.num((d + (screen.orientation?.angle ?? 0)) % 360)) }
        addEventListener(name, hear)
        call.onStop = () => removeEventListener(name, hear)
    })
}
