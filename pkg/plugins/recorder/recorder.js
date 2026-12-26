import { Failure } from 'blood'

let context
const audio = async () => { context ??= new AudioContext(); if (context.state === 'suspended') await context.resume(); return context }
/** How loud it is now, 0 to 1. */
const meter = (node) => { const a = node.context.createAnalyser(), data = new Float32Array(1024); node.connect(a); return () => { a.getFloatTimeDomainData(data); return Math.min(1, Math.sqrt(data.reduce((s, x) => s + x * x, 0) / data.length)) } }

/** The recording there is: how to end it, keeping the file or not, and how to pause it or go on. */
let running = null, holding = null
const ending = (keep) => {
    if (!running) throw new Failure('unavailable', 'Nothing is being recorded.')
    running(keep)
}

const hold = (on) => {
    if (!holding) throw new Failure('unavailable', 'Nothing is being recorded.')
    holding(on)
}

const access = async () => {
    // A browser that cannot say has not been asked, as far as the app can tell.
    const state = await navigator.permissions?.query({ name: 'microphone' }).then((p) => p.state, () => 'prompt') ?? 'prompt'
    return { access: { granted: 'allowed', denied: 'settingsOnly' }[state] ?? 'canAsk' }
}

export default {
    async start({ path }, answers) {
        if (!navigator.mediaDevices || !globalThis.MediaRecorder) throw new Failure('unavailable', 'This browser cannot record.')
        const c = await audio(), stream = await navigator.mediaDevices.getUserMedia({ audio: true }).catch((e) => { throw e.name === 'NotAllowedError' ? new Failure('denied', 'The app may not use the microphone.') : e })
        if (running) { stream.getTracks().forEach((t) => t.stop()); throw new Failure('unavailable', 'It is recording already.') }
        // Safari records what phones do. Others have their own format, under the name the app chose.
        const type = ['audio/mp4', 'audio/webm'].find((t) => MediaRecorder.isTypeSupported(t)), recorder = new MediaRecorder(stream, { mimeType: type }), parts = [], level = meter(c.createMediaStreamSource(stream))
        // `idle` is when it was paused, or 0: that time is not part of the recording.
        let timer = 0, kept = true, over = false, began = performance.now(), idle = 0
        const end = (keep) => {
            if (over) return
            over = true
            kept = keep
            running = holding = null
            clearInterval(timer)
            recorder.stop()
        }
        recorder.ondataavailable = (e) => parts.push(e.data)
        recorder.onstop = async () => {
            stream.getTracks().forEach((t) => t.stop())
            // Also when the browser takes the microphone away by itself.
            over = true
            running = holding = null
            clearInterval(timer)
            answers.end()
            if (!kept) return
            try { await this.files.write(path, new Blob(parts, { type: recorder.mimeType })); answers.send({ recorded: path }) } catch (e) { answers.fail(e) }
        }
        recorder.start()
        running = end
        holding = (on) => {
            if (on && !idle) { recorder.pause(); idle = performance.now() }
            if (!on && idle) { recorder.resume(); began += performance.now() - idle; idle = 0 }
        }
        timer = setInterval(() => { if (!idle) answers.send({ at: { seconds: (performance.now() - began) / 1000, level: level() } }) }, 100)
        answers.onStop(() => end(true))
    },
    finish: () => ending(true),
    cancel: () => ending(false),
    pause: () => hold(true),
    resume: () => hold(false),
    async here() {
        const devices = await navigator.mediaDevices?.enumerateDevices().catch(() => []) ?? []
        return { here: devices.some((d) => d.kind === 'audioinput') ? 'yes' : 'noneHere' }
    },
    access,
    async ask() {
        try {
            const stream = await navigator.mediaDevices.getUserMedia({ audio: true })
            for (const track of stream.getTracks()) track.stop()
        } catch {
            // Refused, or there is no microphone: what `access` says next is the answer.
        }
        return access()
    },
}
