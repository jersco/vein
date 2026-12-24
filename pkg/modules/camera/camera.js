import { Failure } from 'blood'

/** The camera itself, for the view and for the picture that Blood draws. */
const lens = (m, say) => {
    const video = Object.assign(document.createElement('video'), { autoplay: true, muted: true, playsInline: true })
    let stream = null, front, last = '', torch = false, codes = false, scan = 0, open = true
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
    const look = () => {
        clearInterval(scan)
        if (!codes) return
        if (!globalThis.BarcodeDetector) return problem('unavailable', 'This browser cannot read codes.')
        const reader = new BarcodeDetector()
        scan = setInterval(async () => { if (video.readyState < 2) return; const found = (await reader.detect(video).catch(() => []))[0]?.rawValue; if (found && found !== last) { last = found; say({ code: found }) } }, 200)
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
        stop() { open = false; clearInterval(scan); stop() },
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
