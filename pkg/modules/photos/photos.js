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
