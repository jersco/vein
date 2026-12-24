import { Failure } from 'blood'

// The sensors by their own names, where a browser has them: Chrome on Android has the first two.
const kinds = { accelerometer: 'Accelerometer', gyroscope: 'Gyroscope', magnetometer: 'Magnetometer', barometer: null, light: 'AmbientLightSensor' }
const has = (name) => !!(name && globalThis[name]) && matchMedia('(pointer: coarse)').matches
const no = () => { throw new Failure('unavailable', 'A browser does not count steps.') }

export default {
    async watch({ timesPerSecond }, answers) {
        const every = 1000 / Math.min(Math.max(1, timesPerSecond), 100)
        if (!globalThis.DeviceMotionEvent || !matchMedia('(pointer: coarse)').matches) throw new Failure('unavailable', 'This device has no motion sensors.')
        if (DeviceMotionEvent.requestPermission && await DeviceMotionEvent.requestPermission() !== 'granted') throw new Failure('denied', 'The app may not use the motion sensors.')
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
    here: () => ({ here: { ...Object.fromEntries(Object.entries(kinds).map(([kind, name]) => [kind, has(name)])), steps: false, history: false } }),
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
