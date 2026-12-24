import { Failure } from 'blood'
export default (m) => {
    m.on('watch', async (call) => {
        const every = 1000 / Math.min(Math.max(1, call.args.num()), 100)
        if (!globalThis.DeviceMotionEvent || !matchMedia('(pointer: coarse)').matches) throw new Failure('unavailable', 'This device has no motion sensors.')
        if (DeviceMotionEvent.requestPermission && await DeviceMotionEvent.requestPermission() !== 'granted') throw new Failure('denied', 'The app may not use the motion sensors.')
        // Android measures with the opposite sign.
        const sign = /iPhone|iPad|Mac/.test(navigator.userAgent) ? 1 / 9.80665 : -1 / 9.80665
        let last = 0
        const hear = ({ acceleration: a, accelerationIncludingGravity: g, timeStamp }) => {
            if (!g || g.x === null || timeStamp - last < every * 0.9) return
            last = timeStamp
            const push = [a?.x ?? 0, a?.y ?? 0, a?.z ?? 0], all = [g.x, g.y, g.z]
            call.reply('tilt', (w) => { all.forEach((v, i) => w.num((v - push[i]) * sign)); push.forEach((v) => w.num(v * sign)) })
        }
        addEventListener('devicemotion', hear)
        call.onStop = () => removeEventListener('devicemotion', hear)
    })
    // The sensors by their own names, where a browser has them: Chrome on Android has the first two.
    const kinds = ['Accelerometer', 'Gyroscope', 'Magnetometer', null, 'AmbientLightSensor']
    const has = (name) => !!(name && globalThis[name]) && matchMedia('(pointer: coarse)').matches
    m.on('here', (call) => call.reply('here', (w) => [...kinds.map(has), false, false].forEach((x) => w.flag(x))))
    m.on('sense', (call) => {
        const kind = call.args.int(), every = Math.min(Math.max(1, call.args.num()), 60), name = kinds[kind]
        if (!has(name)) throw new Failure('unavailable', 'This browser does not have that sensor.')
        const sensor = new globalThis[name]({ frequency: every })
        sensor.onerror = (e) => call.fail(new Failure(e.error.name === 'NotAllowedError' || e.error.name === 'SecurityError' ? 'denied' : 'unavailable', 'The browser did not give that sensor.'))
        sensor.onreading = () => {
            if (kind === 4) return call.reply('light', (w) => w.num(sensor.illuminance))
            // A browser counts away from the ground, in meters a second squared. Apps get Apple's.
            const k = kind === 0 ? -1 / 9.80665 : 1
            call.reply('reading', (w) => w.int(kind).num(sensor.x * k).num(sensor.y * k).num(sensor.z * k))
        }
        sensor.start()
        call.onStop = () => sensor.stop()
    })
    m.on('history', () => { throw new Failure('unavailable', 'A browser does not count steps.') })
    m.on('steps', () => { throw new Failure('unavailable', 'A browser does not count steps.') })
}
