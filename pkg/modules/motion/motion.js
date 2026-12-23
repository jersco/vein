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
    m.on('steps', () => { throw new Failure('unavailable', 'A browser does not count steps.') })
}
