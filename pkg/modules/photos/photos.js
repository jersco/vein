import { Failure, choose } from 'blood'
export default (m) => {
    const keep = async (call, files) => {
        const all = []
        for (const f of files) {
            const b = await createImageBitmap(f).catch(() => null)
            if (!b) continue
            const path = `tmp:photos/${crypto.randomUUID()}.${f.type.split('/')[1]?.replace('jpeg', 'jpg') ?? 'img'}`
            await m.files.write(path, f)
            all.push([path, b.width, b.height])
            b.close()
        }
        if (!all.length) throw new Failure('failed', 'This browser cannot read that picture.')
        call.reply('picked', (w) => w.list(all, (w, [path, width, height]) => w.text(path).int(width).int(height)))
    }
    m.on('pick', async (call) => { const limit = Math.max(1, call.args.int()); await keep(call, (await choose({ accept: 'image/*', multiple: limit > 1 })).slice(0, limit)) })
    m.on('videos', async (call) => {
        const limit = Math.max(1, call.args.int()), all = []
        for (const f of (await choose({ accept: 'video/*', multiple: limit > 1 })).slice(0, limit)) {
            const path = `tmp:photos/${crypto.randomUUID()}.${f.name.split('.').pop() || 'mp4'}`
            await m.files.write(path, f)
            const v = await video(f).catch(() => null)
            all.push([path, v?.videoWidth ?? 0, v?.videoHeight ?? 0])
            v && URL.revokeObjectURL(v.src)
        }
        if (!all.length) throw new Failure('failed', 'This browser cannot read that video.')
        call.reply('picked', (w) => w.list(all, (w, [path, width, height]) => w.text(path).int(width).int(height)))
    })
    const video = (blob) => new Promise((done, fail) => {
        const v = document.createElement('video')
        Object.assign(v, { muted: true, playsInline: true, preload: 'auto', src: URL.createObjectURL(blob) })
        v.onloadeddata = () => done(v)
        v.onerror = () => fail(new Failure('failed', 'This browser cannot read that video.'))
    })
    const picture = async (call, canvas, png, quality) => {
        const path = `tmp:photos/${crypto.randomUUID()}.${png ? 'png' : 'jpg'}`
        await m.files.write(path, await new Promise((r) => canvas.toBlob(r, png ? 'image/png' : 'image/jpeg', quality)))
        call.reply('picked', (w) => w.list([[path, canvas.width, canvas.height]], (w, [path, width, height]) => w.text(path).int(width).int(height)))
    }
    const canvasOf = (width, height) => Object.assign(document.createElement('canvas'), { width: Math.max(1, Math.round(width)), height: Math.max(1, Math.round(height)) })
    m.on('frame', async (call) => {
        const from = call.args.text(), seconds = call.args.num(), longest = call.args.int()
        const v = await video(new Blob([await m.files.read(from)]))
        try {
            await new Promise((done) => { v.onseeked = done; v.currentTime = Math.min(Math.max(0, seconds), v.duration || 0) || 0.001 })
            const k = longest > 0 ? Math.min(1, longest / Math.max(v.videoWidth, v.videoHeight)) : 1
            const c = canvasOf(v.videoWidth * k, v.videoHeight * k)
            c.getContext('2d').drawImage(v, 0, 0, c.width, c.height)
            await picture(call, c, false, 0.85)
        } finally { URL.revokeObjectURL(v.src) }
    })
    m.on('edit', async (call) => {
        const a = call.args, from = a.text(), turn = a.num() * Math.PI / 180, mirror = a.flag()
        const crop = { x: a.int(), y: a.int(), width: a.int(), height: a.int() }
        const longest = a.int(), width = a.int(), height = a.int(), png = a.flag(), quality = a.num()
        const b = await createImageBitmap(new Blob([await m.files.read(from)])).catch(() => null)
        if (!b) throw new Failure('failed', 'This browser cannot read that picture.')
        // Turned and mirrored.
        const cos = Math.abs(Math.cos(turn)), sin = Math.abs(Math.sin(turn))
        let c = canvasOf(b.width * cos + b.height * sin, b.width * sin + b.height * cos), x = c.getContext('2d')
        x.translate(c.width / 2, c.height / 2)
        if (mirror) x.scale(-1, 1)
        x.rotate(mirror ? -turn : turn)
        x.drawImage(b, -b.width / 2, -b.height / 2)
        b.close()
        let sx = 0, sy = 0, sw = c.width, sh = c.height
        if (crop.width > 0 && crop.height > 0) {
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
        await picture(call, out, png, Math.min(1, Math.max(0, quality)))
    })
    m.on('jpeg', async (call) => {
        const from = call.args.text(), longest = Math.max(1, call.args.int())
        const b = await createImageBitmap(new Blob([await m.files.read(from)])).catch(() => null)
        if (!b) throw new Failure('failed', 'This browser cannot read that picture.')
        const k = Math.min(1, longest / Math.max(b.width, b.height))
        const c = Object.assign(document.createElement('canvas'), { width: Math.max(1, Math.round(b.width * k)), height: Math.max(1, Math.round(b.height * k)) })
        c.getContext('2d').drawImage(b, 0, 0, c.width, c.height)
        b.close()
        const path = `tmp:photos/${crypto.randomUUID()}.jpg`
        await m.files.write(path, await new Promise((r) => c.toBlob(r, 'image/jpeg', 0.82)))
        call.reply('picked', (w) => w.list([[path, c.width, c.height]], (w, [path, width, height]) => w.text(path).int(width).int(height)))
    })
    m.on('take', async (call) => {
        // Phones open their own camera. On a computer the page shows the picture and takes the shot.
        if (matchMedia('(pointer: coarse)').matches) return keep(call, await choose({ accept: 'image/*', capture: 'environment' }))
        if (!navigator.mediaDevices) throw new Failure('unavailable', 'This browser has no camera.')
        const stream = await navigator.mediaDevices.getUserMedia({ video: { width: 1920, height: 1440 } }).catch((e) => { throw e.name === 'NotAllowedError' ? new Failure('denied', 'The app may not use the camera.') : new Failure('unavailable', 'There is no camera.') })
        const sheet = m.sheet('Take a photo'), video = document.createElement('video'), bar = document.createElement('div')
        Object.assign(video, { srcObject: stream, autoplay: true, muted: true, playsInline: true })
        video.style.cssText = 'display:block;max-width:100%;max-height:70vh;background:#000;'
        bar.style.cssText = 'display:flex;justify-content:space-between;padding:12px 16px;'
        let taken = null
        for (const [words, f] of [['Cancel', () => sheet.close()], ['Take Photo', () => {
            const c = Object.assign(document.createElement('canvas'), { width: video.videoWidth, height: video.videoHeight })
            c.getContext('2d').drawImage(video, 0, 0)
            taken = new Promise((r) => c.toBlob(r, 'image/jpeg', 0.9))
            sheet.close()
        }]]) { const b = document.createElement('button'); b.textContent = words; b.style.cssText = 'font:inherit;padding:8px 16px;'; b.onclick = f; bar.append(b) }
        sheet.element.append(video, bar)
        await sheet.done
        stream.getTracks().forEach((t) => t.stop())
        if (!taken) throw new Failure('cancelled', 'Nothing was picked.')
        await keep(call, [await taken])
    })
}
