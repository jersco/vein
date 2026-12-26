import { Failure, choose } from 'blood'

const fresh = (kind) => `tmp:photos/${crypto.randomUUID()}.${kind}`
const canvasOf = (width, height) => Object.assign(document.createElement('canvas'), { width: Math.max(1, Math.round(width)), height: Math.max(1, Math.round(height)) })
const video = (blob) => new Promise((done, fail) => {
    const v = document.createElement('video')
    Object.assign(v, { muted: true, playsInline: true, preload: 'auto', src: URL.createObjectURL(blob) })
    v.onloadeddata = () => done(v)
    v.onerror = () => fail(new Failure('failed', 'This browser cannot read that video.'))
})

// Each chosen file is copied, and told as it is: a video's size and length, a picture's size the way up it is shown.
async function keep(files, chosen) {
    const all = []
    for (const f of chosen) {
        const moves = f.type.startsWith('video/')
        const seen = await (moves ? video(f) : createImageBitmap(f)).catch(() => null)
        // A picture that cannot be read is left out. A video is kept all the same: another player may know it.
        if (!seen && !moves) continue
        const path = fresh(moves ? f.name?.split('.').pop() || (f.type.includes('mp4') ? 'mp4' : 'webm') : f.type.split('/')[1]?.replace('jpeg', 'jpg') ?? 'img')
        await files.write(path, f)
        const length = moves && Number.isFinite(seen?.duration) ? seen.duration : 0
        all.push({ path, width: (moves ? seen?.videoWidth : seen.width) ?? 0, height: (moves ? seen?.videoHeight : seen.height) ?? 0, length, size: f.size, mime: f.type })
        if (moves) seen && URL.revokeObjectURL(seen.src)
        else seen.close()
    }
    if (!all.length) throw new Failure('failed', 'This browser cannot read that picture.')
    return { picked: all }
}

const canvasPicture = async (files, canvas, png, quality) => {
    const path = fresh(png ? 'png' : 'jpg'), mime = png ? 'image/png' : 'image/jpeg'
    const made = await new Promise((r) => canvas.toBlob(r, mime, quality))
    await files.write(path, made)
    return { picked: [{ path, width: canvas.width, height: canvas.height, length: 0, size: made.size, mime }] }
}

const stored = async (files, path) => new Blob([await files.read(path)])
const bitmap = async (files, path) => {
    const b = await createImageBitmap(await stored(files, path)).catch(() => null)
    if (!b) throw new Failure('failed', 'This browser cannot read that picture.')
    return b
}

export default {
    async pick({ limit, what }) {
        // 0 is as many as the person likes.
        const most = limit === 0 ? Infinity : Math.max(1, limit)
        const accept = { pictures: 'image/*', videos: 'video/*', both: 'image/*,video/*' }[what]
        return keep(this.files, (await choose({ accept, multiple: most > 1 })).slice(0, most))
    },

    async save({ path }) {
        const url = await this.files.url(path).catch(() => { throw new Failure('missing', `There is no file ${path}.`) })
        Object.assign(document.createElement('a'), { href: url, download: path.split('/').pop() }).click()
        setTimeout(() => URL.revokeObjectURL(url), 30000)
        return { saved: path }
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
