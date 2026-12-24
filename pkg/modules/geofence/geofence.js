// A browser knows where it is only while the page is open, so it has no fences. It follows for as long as the page does.
import { Failure } from 'blood'
export default (m) => {
    let watching = null
    const stop = () => { if (watching !== null) navigator.geolocation.clearWatch(watching); watching = null }
    const meters = (a, b) => { const r = Math.PI / 180, x = Math.sin((b.latitude - a.latitude) * r / 2), y = Math.sin((b.longitude - a.longitude) * r / 2); return 12742017.6 * Math.asin(Math.sqrt(x * x + Math.cos(a.latitude * r) * Math.cos(b.latitude * r) * y * y)) }
    const none = () => { throw new Failure('unavailable', 'A browser cannot watch a place for a page that is closed.') }
    m.on('here', (call) => call.reply('here', (w) => w.flag(false)))
    m.on('ask', (call) => {
        const tell = (yes) => call.reply('allowed', (w) => w.flag(yes).flag(false))
        if (!navigator.geolocation) return tell(false)
        navigator.geolocation.getCurrentPosition(() => tell(true), (e) => tell(e.code !== 1), { timeout: 30000 })
    })
    m.on('add', none)
    m.on('remove', () => {})
    m.on('list', (call) => call.reply('fences', (w) => w.int(0)))
    m.on('follow', (call) => {
        if (!navigator.geolocation) throw new Failure('unavailable', 'This browser does not know where it is.')
        const step = call.args.num()
        let last = null
        stop()
        watching = navigator.geolocation.watchPosition((p) => {
            const c = p.coords
            if (last && meters(last, c) < step) return
            last = c
            m.emit('moved', (w) => w.num(c.latitude).num(c.longitude).num(c.accuracy).num(c.altitude ?? 0).num(c.speed ?? -1).num(Number.isFinite(c.heading) ? c.heading ?? -1 : -1).num(p.timestamp / 1000).int(0))
        }, (e) => m.emit('trouble', (w) => w.text(e.code === 1 ? 'denied' : 'unavailable').text(e.message || 'The location is not known.')), { enableHighAccuracy: true })
    })
    m.on('unfollow', stop)
}
