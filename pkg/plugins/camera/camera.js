import { Failure, choose } from 'blood'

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
    let stream = null, front, last = '', torch = false, codes = false, scan = 0, open = true, recorder = null, zoom = 1, changing = false, again = false
    const problem = (code, words) => say({ failed: new Failure(code, words) })
    const stop = () => stream?.getTracks().forEach((t) => t.stop())
    const can = () => stream?.getVideoTracks()[0].getCapabilities?.() ?? {}
    // Some cameras count their zoom from 100 and not from 1, and some go below the 1 that is all of the lens.
    const widest = (range) => Math.max(1, range.min)
    // The light and the zoom, as far as this camera has them. One change at a time: a pinch asks faster than it follows.
    const adjust = async () => {
        again = true
        if (changing) return
        changing = true
        while (again) {
            again = false
            const has = can(), set = {}
            if (has.torch) set.torch = torch
            if (has.zoom) set.zoom = Math.min(has.zoom.max, widest(has.zoom) * Math.max(1, zoom))
            if (Object.keys(set).length) await stream.getVideoTracks()[0].applyConstraints({ advanced: [set] }).catch(() => {})
        }
        changing = false
    }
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
        } catch (e) { return e.name === 'NotAllowedError' ? problem('denied', 'Camera access is off. You can turn it on beside the address.') : problem('unavailable', 'This device has no camera.') }
        adjust()
        // A browser has no flash for a photo.
        const { zoom: range, torch: light } = can()
        say({ opened: { mostZoom: range ? range.max / widest(range) : 1, flash: false, torch: !!light } })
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
        set(f, t, c, z) {
            torch = t
            zoom = z
            if (f !== front) { front = f; start() } else adjust()
            if (c !== codes) { codes = c; look() }
        },
        shoot() {
            if (!stream || !video.videoWidth) return
            const p = Object.assign(document.createElement('canvas'), { width: video.videoWidth, height: video.videoHeight })
            p.getContext('2d').drawImage(video, 0, 0)
            p.toBlob(async (blob) => { const path = `tmp:camera-${crypto.randomUUID()}.jpg`; await m.files.write(path, blob); say({ photo: { path, width: p.width, height: p.height } }) }, 'image/jpeg', 0.92)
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

/** A photo that was chosen or taken in the panel, kept and measured. */
const photo = async (files, blob) => {
    const b = await createImageBitmap(blob).catch(() => null)
    if (!b) throw new Failure('failed', 'This browser cannot read that picture.')
    const path = `tmp:camera-${crypto.randomUUID()}.${blob.type.split('/')[1]?.replace('jpeg', 'jpg') ?? 'img'}`
    await files.write(path, blob)
    const made = { path, width: b.width, height: b.height }
    b.close()
    return { photo: made }
}
const film = async (files, blob) => {
    const path = `tmp:camera-${crypto.randomUUID()}.${blob.name?.split('.').pop() || (blob.type.includes('mp4') ? 'mp4' : 'webm')}`
    await files.write(path, blob)
    return { video: path }
}

// Phones open their own camera app. On a computer there is none to send someone to: the page shows the picture itself,
// with `buttons` under it.
const pocket = () => matchMedia('(pointer: coarse)').matches
async function panel(plugin, title, settings, buttons) {
    if (!navigator.mediaDevices) throw new Failure('unavailable', 'This browser has no camera.')
    const stream = await navigator.mediaDevices.getUserMedia(settings).catch((e) => { throw e.name === 'NotAllowedError' ? new Failure('denied', 'The app may not use the camera.') : new Failure('unavailable', 'There is no camera.') })
    const sheet = plugin.sheet(title), view = document.createElement('video'), bar = document.createElement('div')
    Object.assign(view, { srcObject: stream, autoplay: true, muted: true, playsInline: true })
    view.style.cssText = 'display:block;max-width:100%;max-height:70vh;background:#000;'
    bar.style.cssText = 'display:flex;justify-content:space-between;padding:12px 16px;'
    for (const [words, press] of [['Cancel', () => sheet.close()], ...buttons(stream, view, sheet)]) {
        const b = document.createElement('button')
        b.textContent = words
        b.style.cssText = 'font:inherit;padding:8px 16px;'
        b.onclick = () => press(b)
        bar.append(b)
    }
    sheet.element.append(view, bar)
    await sheet.done
    stream.getTracks().forEach((t) => t.stop())
}

const access = async () => {
    // A browser that cannot say has not been asked, as far as the app can tell.
    const state = await navigator.permissions?.query({ name: 'camera' }).then((p) => p.state, () => 'prompt') ?? 'prompt'
    return { access: { granted: 'allowed', denied: 'settingsOnly' }[state] ?? 'canAsk' }
}

/** The camera that draws the live picture, while there is one: what `shoot` takes its photo with. */
let now = null

export default {
    async here() {
        const devices = await navigator.mediaDevices?.enumerateDevices().catch(() => []) ?? []
        return { here: devices.some((d) => d.kind === 'videoinput') ? 'yes' : 'noneHere' }
    },
    access,
    async ask() {
        try {
            const stream = await navigator.mediaDevices.getUserMedia({ video: true })
            for (const track of stream.getTracks()) track.stop()
        } catch {
            // Refused, or there is no camera: what `access` says next is the answer.
        }
        return access()
    },
    async take() {
        if (pocket()) return photo(this.files, (await choose({ accept: 'image/*', capture: 'environment' }))[0])
        let taken = null
        await panel(this, 'Take a photo', { video: { width: 1920, height: 1440 } }, (_, view, sheet) => [['Take Photo', () => {
            const c = Object.assign(document.createElement('canvas'), { width: view.videoWidth, height: view.videoHeight })
            c.getContext('2d').drawImage(view, 0, 0)
            taken = new Promise((r) => c.toBlob(r, 'image/jpeg', 0.9))
            sheet.close()
        }]])
        if (!taken) throw new Failure('cancelled', 'Nothing was taken.')
        return photo(this.files, await taken)
    },
    async takeVideo({ seconds }) {
        if (pocket()) return film(this.files, (await choose({ accept: 'video/*', capture: 'environment' }))[0])
        if (!window.MediaRecorder) throw new Failure('unavailable', 'This browser cannot record video.')
        const type = MediaRecorder.isTypeSupported('video/mp4') ? 'video/mp4' : 'video/webm'
        let recorder = null, taken = null
        await panel(this, 'Record a video', { video: { width: 1280, height: 720 }, audio: true }, (stream, _, sheet) => [['Record', (button) => {
            if (recorder) return recorder.stop()
            const parts = []
            recorder = new MediaRecorder(stream, { mimeType: type })
            recorder.ondataavailable = (e) => parts.push(e.data)
            // Also when the time is up. Closing the panel with Cancel stops the camera, which is not a video to keep.
            recorder.onstop = () => { if (button.isConnected) { taken = new Blob(parts, { type }); sheet.close() } }
            recorder.start()
            button.textContent = 'Stop'
            if (seconds > 0) setTimeout(() => recorder.state === 'recording' && recorder.stop(), seconds * 1000)
        }]])
        if (!taken) throw new Failure('cancelled', 'Nothing was taken.')
        return film(this.files, taken)
    },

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
                    l.set(a.front, a.torch, a.codes, a.zoom)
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
            update(options) {
                const zoom = options.find((o) => o.startsWith('zoom='))?.slice(5)
                l.set(options.includes('front'), options.includes('torch'), options.includes('codes'), zoom ? zoom / 100 : 1)
            },
            stop() { open = false; if (now === l) now = null; l.stop() },
        }
    },
}
