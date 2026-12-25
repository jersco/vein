import { Failure } from 'blood'

// The iPhone's kinds of code, by the names `BarcodeDetector` has for them.
const KINDS = ['qr_code', 'ean_13', 'ean_8', 'code_128', 'code_39', 'upc_e', 'pdf417', 'aztec', 'data_matrix']

/** Ours, in a worker of its own, so that looking for a code holds up nothing the app draws. Fetched only here. */
async function ourReader() {
    // A new worker each time: a load that failed is not remembered in it.
    const worker = new Worker(new URL('./web/codes.js', import.meta.url), { type: 'module' })
    const heard = () => new Promise((got, lost) => { worker.onmessage = (e) => got(e.data); worker.onerror = lost })
    try { if ((await heard()).failed) throw new Error('The reader did not start.') }
    catch (e) { worker.terminate(); throw e }
    const canvas = document.createElement('canvas'), g = canvas.getContext('2d', { willReadFrequently: true })
    const read = async (video) => {
        // No larger than it takes to read a code, which keeps a look quick on a slow phone.
        const small = Math.min(1, 1280 / Math.max(video.videoWidth, video.videoHeight))
        canvas.width = Math.round(video.videoWidth * small)
        canvas.height = Math.round(video.videoHeight * small)
        g.drawImage(video, 0, 0, canvas.width, canvas.height)
        const { data, width, height } = g.getImageData(0, 0, canvas.width, canvas.height), answer = heard()
        worker.postMessage({ data, width, height }, [data.buffer])
        return (await answer).code
    }
    read.close = () => worker.terminate()
    return read
}

/** Reads the code in a video's picture: the browser's own reader, or else ours. */
async function codeReader() {
    const own = await globalThis.BarcodeDetector?.getSupportedFormats().catch(() => []) ?? []
    const formats = KINDS.filter((k) => own.includes(k))
    if (!formats.length) return ourReader()
    const reader = new BarcodeDetector({ formats })
    return async (video) => (await reader.detect(video))[0]?.rawValue
}

/** When the network is back, or in half a minute, for a server that only stumbled. */
const later = () => new Promise((again) => { const go = () => { clearTimeout(timer); removeEventListener('online', go); again() }, timer = setTimeout(go, 30_000); addEventListener('online', go) })

/** The camera itself, for the view and for the picture that Blood draws. */
const lens = (m, say) => {
    const video = Object.assign(document.createElement('video'), { autoplay: true, muted: true, playsInline: true })
    let stream = null, front, last = '', torch = false, codes = false, scan = 0, open = true, recorder = null
    const problem = (code, words) => say({ failed: new Failure(code, words) })
    const stop = () => stream?.getTracks().forEach((t) => t.stop())
    const light = () => { const t = stream?.getVideoTracks()[0]; if (t?.getCapabilities?.().torch) t.applyConstraints({ advanced: [{ torch }] }).catch(() => {}) }
    const start = async () => {
        stop()
        if (!navigator.mediaDevices) return problem('unavailable', 'This browser has no camera.')
        try {
            const got = await navigator.mediaDevices.getUserMedia({ video: { facingMode: front ? 'user' : 'environment', width: { ideal: 1920 } } })
            if (!open) return got.getTracks().forEach((t) => t.stop())
            it.mirrored = front || got.getVideoTracks()[0].getSettings().facingMode === 'user'
            video.style.transform = it.mirrored ? 'scaleX(-1)' : ''
            video.srcObject = stream = got
            video.play().catch(() => {})
            light()
        } catch (e) { if (e.name === 'NotAllowedError') problem('denied', 'Camera access is off. You can turn it on beside the address.'); else problem('unavailable', 'This device has no camera.') }
    }
    // A look begins when the last one has ended, so each is at the newest picture.
    const look = async () => {
        const turn = ++scan, wanted = () => turn === scan && open
        if (!codes) return
        let read, told = false
        while (!read) {
            try { read = await codeReader() } catch {
                // Codes may have been turned off meanwhile, or the camera taken away.
                if (!wanted()) return
                if (!told) problem('unavailable', 'The reader for codes could not be loaded. It is tried again when the network is back.')
                told = true
                await later()
                if (!wanted()) return
            }
        }
        while (wanted()) {
            const found = video.readyState >= 2 ? await read(video).catch(() => null) : null
            if (found && found !== last && turn === scan) { last = found; say({ code: found }) }
            await new Promise((done) => setTimeout(done, 200))
        }
        read.close?.()
    }
    const it = {
        video, mirrored: false,
        set(f, t, c) {
            torch = t
            if (f !== front) { front = f; start() } else light()
            if (c !== codes) { codes = c; look() }
        },
        shoot() {
            if (!stream || !video.videoWidth) return
            const p = Object.assign(document.createElement('canvas'), { width: video.videoWidth, height: video.videoHeight })
            p.getContext('2d').drawImage(video, 0, 0)
            p.toBlob(async (blob) => { const path = `tmp:camera-${crypto.randomUUID()}.jpg`; await m.files.write(path, blob); say({ photo: path }) }, 'image/jpeg', 0.92)
        },
        async record() {
            if (!stream) throw new Failure('unavailable', 'The camera is not ready.')
            if (!window.MediaRecorder) throw new Failure('unavailable', 'This browser cannot record video.')
            if (recorder) throw new Failure('unavailable', 'It is recording already.')
            // Without sound where the microphone is refused.
            const ear = await navigator.mediaDevices.getUserMedia({ audio: true }).catch(() => null)
            const type = MediaRecorder.isTypeSupported('video/mp4') ? 'video/mp4' : 'video/webm', parts = []
            const r = recorder = new MediaRecorder(new MediaStream([...stream.getVideoTracks(), ...(ear?.getTracks() ?? [])]), { mimeType: type })
            r.ondataavailable = (e) => parts.push(e.data)
            r.onstart = () => say('recording')
            r.onstop = async () => {
                recorder = null
                ear?.getTracks().forEach((t) => t.stop())
                const path = `tmp:camera-${crypto.randomUUID()}.${type.slice(6)}`
                await m.files.write(path, new Blob(parts, { type }))
                say({ video: path })
            }
            r.start()
        },
        finish() {
            if (!recorder) throw new Failure('unavailable', 'Nothing is being recorded.')
            recorder.stop()
        },
        stop() { open = false; scan++; recorder?.stop(); stop() },
    }
    return it
}

/** The camera that draws the live picture, while there is one: what `shoot` takes its photo with. */
let now = null

export default {
    shoot() {
        if (!now) throw new Failure('unavailable', 'No live camera is on screen.')
        now.shoot()
    },
    record() {
        if (!now) throw new Failure('unavailable', 'No live camera is on screen.')
        return now.record()
    },
    finish() {
        if (!now) throw new Failure('unavailable', 'No live camera is on screen.')
        now.finish()
    },
    views: {
        preview({ say }) {
            const l = lens(this, say)
            l.video.style.cssText = 'width:100%;height:100%;object-fit:cover;background:#000;display:block;'
            let shots = null
            return {
                element: l.video,
                update(a) {
                    l.set(a.front, a.torch, a.codes)
                    if (shots !== null && a.shots > shots) l.shoot()
                    shots = a.shots
                },
                gone: l.stop,
            }
        },
    },
    live({ show }) {
        const l = now = lens(this, (event) => this.emit(event)), { video } = l
        let open = true, flipped = null
        const next = (f) => video.requestVideoFrameCallback ? video.requestVideoFrameCallback(f) : requestAnimationFrame(f)
        const frame = () => {
            if (!open) return
            const w = video.videoWidth, h = video.videoHeight
            if (w && video.readyState >= 2) {
                if (l.mirrored) {
                    if (flipped?.width !== w || flipped?.height !== h) flipped = Object.assign(document.createElement('canvas'), { width: w, height: h })
                    const c = flipped.getContext('2d')
                    c.setTransform(-1, 0, 0, 1, w, 0)
                    c.drawImage(video, 0, 0)
                }
                show(l.mirrored ? flipped : video, w, h)
            }
            next(frame)
        }
        next(frame)
        return {
            update(options) { l.set(options.includes('front'), options.includes('torch'), options.includes('codes')) },
            stop() { open = false; if (now === l) now = null; l.stop() },
        }
    },
}
