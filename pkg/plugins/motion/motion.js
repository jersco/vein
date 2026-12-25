import { Failure } from 'blood'

// The sensors by their own names, where a browser has them: Chrome on Android has the first two.
const kinds = { accelerometer: 'Accelerometer', gyroscope: 'Gyroscope', magnetometer: 'Magnetometer', barometer: null, light: 'AmbientLightSensor' }
const has = (name) => !!(name && globalThis[name]) && matchMedia('(pointer: coarse)').matches
// iPhones ask first.
const allowed = async (events) => {
    if (!events || !matchMedia('(pointer: coarse)').matches) throw new Failure('unavailable', 'This device has no motion sensors.')
    if (events.requestPermission && await events.requestPermission() !== 'granted') throw new Failure('denied', 'The app may not use the motion sensors.')
}
// Only Safari asks about the sensors, and it cannot be asked what was said, so the answer is kept.
let said
const access = () => {
    if (!globalThis.DeviceMotionEvent) throw new Failure('unavailable', 'This device has no motion sensors.')
    return { access: said ?? (DeviceMotionEvent.requestPermission ? 'canAsk' : 'allowed') }
}
const no = () => { throw new Failure('unavailable', 'A browser does not count steps.') }

export default {
    access,
    async ask() {
        if (globalThis.DeviceMotionEvent?.requestPermission) said = await DeviceMotionEvent.requestPermission() === 'granted' ? 'allowed' : 'settingsOnly'
        return access()
    },
    async watch({ timesPerSecond }, answers) {
        const every = 1000 / Math.min(Math.max(1, timesPerSecond), 100)
        await allowed(globalThis.DeviceMotionEvent)
        // Android measures with the opposite sign.
        const sign = /iPhone|iPad|Mac/.test(navigator.userAgent) ? 1 / 9.80665 : -1 / 9.80665
        let last = 0
        const hear = ({ acceleration: a, accelerationIncludingGravity: g, timeStamp }) => {
            if (!g || g.x === null || timeStamp - last < every * 0.9) return
            last = timeStamp
            const push = [a?.x ?? 0, a?.y ?? 0, a?.z ?? 0]
            const [x, y, z] = [g.x, g.y, g.z].map((v, i) => (v - push[i]) * sign)
            answers.send({ tilt: { x, y, z, pushX: push[0] * sign, pushY: push[1] * sign, pushZ: push[2] * sign } })
        }
        addEventListener('devicemotion', hear)
        answers.onStop(() => removeEventListener('devicemotion', hear))
    },
    async attitude({ timesPerSecond }, answers) {
        const every = 1000 / Math.min(Math.max(1, timesPerSecond), 100), rad = Math.PI / 180
        await allowed(globalThis.DeviceOrientationEvent)
        let last = 0, began = null
        const hear = ({ alpha, beta, gamma, timeStamp }) => {
            if (beta === null || gamma === null || timeStamp - last < every * 0.9) return
            last = timeStamp
            const a = (alpha ?? 0) * rad, b = beta * rad, g = gamma * rad
            // A browser's angles turn in the same order, but it is `pitch` that it lets go all the way round, not `roll`.
            const yaw = Math.atan2(Math.sin(a) * Math.cos(b), Math.cos(a) * Math.cos(b))
            began ??= yaw
            answers.send({ attitude: { pitch: Math.asin(Math.sin(b)), roll: Math.atan2(Math.cos(b) * Math.sin(g), Math.cos(b) * Math.cos(g)), yaw: Math.atan2(Math.sin(yaw - began), Math.cos(yaw - began)) } })
        }
        addEventListener('deviceorientation', hear)
        answers.onStop(() => removeEventListener('deviceorientation', hear))
    },
    here: () => {
        const said = (yes) => yes ? 'yes' : 'noneHere'
        const sensors = Object.fromEntries(Object.entries(kinds).map(([kind, name]) => [kind, said(has(name))]))
        return { here: { ...sensors, steps: 'noneHere', history: 'noneHere', angles: said(!!globalThis.DeviceOrientationEvent && matchMedia('(pointer: coarse)').matches) } }
    },
    sense({ sensor: kind, timesPerSecond }, answers) {
        const name = kinds[kind]
        if (!has(name)) throw new Failure('unavailable', 'This browser does not have that sensor.')
        const sensor = new globalThis[name]({ frequency: Math.min(Math.max(1, timesPerSecond), 60) })
        sensor.onerror = (e) => answers.fail(new Failure(e.error.name === 'NotAllowedError' || e.error.name === 'SecurityError' ? 'denied' : 'unavailable', 'The browser did not give that sensor.'))
        sensor.onreading = () => {
            if (kind === 'light') return answers.send({ light: sensor.illuminance })
            // A browser counts away from the ground, in meters a second squared. Apps get Apple's.
            const k = kind === 'accelerometer' ? -1 / 9.80665 : 1
            answers.send({ reading: { sensor: kind, x: sensor.x * k, y: sensor.y * k, z: sensor.z * k } })
        }
        sensor.start()
        answers.onStop(() => sensor.stop())
    },
    history: no,
    steps: no,
}
