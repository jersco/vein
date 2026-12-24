import { Failure, choose } from 'blood'

const fresh = (kind) => `tmp:photos/${crypto.randomUUID()}.${kind}`
const canvasOf = (width, height) => Object.assign(document.createElement('canvas'), { width: Math.max(1, Math.round(width)), height: Math.max(1, Math.round(height)) })
const video = (blob) => new Promise((done, fail) => {
    const v = document.createElement('video')
    Object.assign(v, { muted: true, playsInline: true, preload: 'auto', src: URL.createObjectURL(blob) })
    v.onloadeddata = () => done(v)
    v.onerror = () => fail(new Failure('failed', 'This browser cannot read that video.'))
})

async function keep(files, chosen) {
    const all = []
    for (const f of chosen) {
        const b = await createImageBitmap(f).catch(() => null)
        if (!b) continue
        const path = fresh(f.type.split('/')[1]?.replace('jpeg', 'jpg') ?? 'img')
        await files.write(path, f)
        all.push({ path, width: b.width, height: b.height })
        b.close()
    }
    if (!all.length) throw new Failure('failed', 'This browser cannot read that picture.')
    return { picked: all }
}

async function films(files, chosen) {
    const all = []
    for (const f of chosen) {
        const path = fresh(f.name?.split('.').pop() || (f.type.includes('mp4') ? 'mp4' : 'webm'))
        await files.write(path, f)
        const v = await video(f).catch(() => null)
        all.push({ path, width: v?.videoWidth ?? 0, height: v?.videoHeight ?? 0 })
        v && URL.revokeObjectURL(v.src)
    }
    if (!all.length) throw new Failure('failed', 'This browser cannot read that video.')
    return { picked: all }
}

const canvasPicture = async (files, canvas, png, quality) => {
    const path = fresh(png ? 'png' : 'jpg')
    await files.write(path, await new Promise((r) => canvas.toBlob(r, png ? 'image/png' : 'image/jpeg', quality)))
    return { picked: [{ path, width: canvas.width, height: canvas.height }] }
}

const stored = async (files, path) => new Blob([await files.read(path)])
const bitmap = async (files, path) => {
    const b = await createImageBitmap(await stored(files, path)).catch(() => null)
    if (!b) throw new Failure('failed', 'This browser cannot read that picture.')
    return b
}

// On a computer there is no camera app to send someone to: the page shows the picture itself, with `buttons` under it.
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

export default {
    async pick({ limit }) {
        const most = Math.max(1, limit)
        return keep(this.files, (await choose({ accept: 'image/*', multiple: most > 1 })).slice(0, most))
    },

    async videos({ limit }) {
        const most = Math.max(1, limit)
        return films(this.files, (await choose({ accept: 'video/*', multiple: most > 1 })).slice(0, most))
    },

    async take() {
        // Phones open their own camera.
        if (matchMedia('(pointer: coarse)').matches) return keep(this.files, await choose({ accept: 'image/*', capture: 'environment' }))
        let taken = null
        await panel(this, 'Take a photo', { video: { width: 1920, height: 1440 } }, (_, view, sheet) => [['Take Photo', () => {
            const c = canvasOf(view.videoWidth, view.videoHeight)
            c.getContext('2d').drawImage(view, 0, 0)
            taken = new Promise((r) => c.toBlob(r, 'image/jpeg', 0.9))
            sheet.close()
        }]])
        if (!taken) throw new Failure('cancelled', 'Nothing was picked.')
        return keep(this.files, [await taken])
    },

    async record({ seconds }) {
        if (matchMedia('(pointer: coarse)').matches) return films(this.files, await choose({ accept: 'video/*', capture: 'environment' }))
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
        if (!taken) throw new Failure('cancelled', 'Nothing was picked.')
        return films(this.files, [taken])
    },

    async frame({ path, seconds, longest }) {
        const v = await video(await stored(this.files, path))
        try {
            await new Promise((done) => { v.onseeked = done; v.currentTime = Math.min(Math.max(0, seconds), v.duration || 0) || 0.001 })
            const k = longest > 0 ? Math.min(1, longest / Math.max(v.videoWidth, v.videoHeight)) : 1
            const c = canvasOf(v.videoWidth * k, v.videoHeight * k)
            c.getContext('2d').drawImage(v, 0, 0, c.width, c.height)
            return await canvasPicture(this.files, c, false, 0.85)
        } finally { URL.revokeObjectURL(v.src) }
    },

    async edit({ path, change }) {
        const { mirror, crop, longest, width, height, png, quality } = change, turn = change.turn * Math.PI / 180
        const b = await bitmap(this.files, path)
        // Turned and mirrored.
        const cos = Math.abs(Math.cos(turn)), sin = Math.abs(Math.sin(turn))
        const c = canvasOf(b.width * cos + b.height * sin, b.width * sin + b.height * cos), x = c.getContext('2d')
        x.translate(c.width / 2, c.height / 2)
        if (mirror) x.scale(-1, 1)
        x.rotate(mirror ? -turn : turn)
        x.drawImage(b, -b.width / 2, -b.height / 2)
        b.close()
        let sx = 0, sy = 0, sw = c.width, sh = c.height
        if (crop && crop.width > 0 && crop.height > 0) {
            sx = Math.max(0, crop.x); sy = Math.max(0, crop.y)
            sw = Math.min(c.width, crop.x + crop.width) - sx; sh = Math.min(c.height, crop.y + crop.height) - sy
            if (sw <= 0 || sh <= 0) throw new Failure('failed', 'Nothing of the picture is in that crop.')
        }
        let w = sw, h = sh
        if (width > 0 || height > 0) { w = width > 0 ? width : sw * height / sh; h = height > 0 ? height : sh * width / sw }
        else if (longest > 0 && Math.max(w, h) > longest) { const k = longest / Math.max(w, h); w *= k; h *= k }
        const out = canvasOf(w, h), o = out.getContext('2d')
        if (!png) { o.fillStyle = '#000'; o.fillRect(0, 0, out.width, out.height) }
        o.imageSmoothingQuality = 'high'
        o.drawImage(c, sx, sy, sw, sh, 0, 0, out.width, out.height)
        return canvasPicture(this.files, out, png, Math.min(1, Math.max(0, quality)))
    },

    async jpeg({ path, longest }) {
        const b = await bitmap(this.files, path)
        const k = Math.min(1, Math.max(1, longest) / Math.max(b.width, b.height))
        const c = canvasOf(b.width * k, b.height * k)
        c.getContext('2d').drawImage(b, 0, 0, c.width, c.height)
        b.close()
        return canvasPicture(this.files, c, false, 0.82)
    },
}
