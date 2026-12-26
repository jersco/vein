import { Failure } from 'blood'
import { read, stretches, write } from './mp4.js'

const able = () => [globalThis.VideoDecoder, globalThis.VideoEncoder, globalThis.VideoFrame, globalThis.OffscreenCanvas].every((x) => typeof x === 'function')
const soon = () => new Promise((done) => setTimeout(done, 4))
const even = (n) => Math.max(2, Math.round(n / 2) * 2)

/** The first H.264 setting this browser encodes, from the best one. */
async function setting(width, height, bitrate, framerate) {
    for (const codec of ['avc1.640028', 'avc1.4d0028', 'avc1.42e01f']) {
        const config = { codec, width, height, bitrate, framerate, avc: { format: 'avc' }, latencyMode: 'quality' }
        if ((await VideoEncoder.isConfigSupported(config).catch(() => null))?.supported) return config
    }
    throw new Failure('unavailable', 'This browser cannot write video.')
}

/** The picture again, upright, `width` by `height` at about `bitrate`, up to `length` seconds. */
async function encoded(blob, picture, width, height, bitrate, length, say, stopped) {
    const samples = picture.samples.filter((s) => s.decode < length + 1)
    const canvas = new OffscreenCanvas(width, height), pen = canvas.getContext('2d'), sideways = picture.turn % 180 !== 0
    const made = []
    let avcC = null, failed = null, key = -Infinity, said = 0
    const encoder = new VideoEncoder({
        output: (chunk, about) => {
            const description = about?.decoderConfig?.description
            if (description) avcC = new Uint8Array(description.buffer ?? description, description.byteOffset ?? 0, description.byteLength).slice()
            const data = new Uint8Array(chunk.byteLength)
            chunk.copyTo(data)
            made.push({ data, time: chunk.timestamp / 1e6, length: (chunk.duration ?? 33_333) / 1e6, key: chunk.type === 'key' })
        },
        error: (e) => { failed = e },
    })
    const decoder = new VideoDecoder({
        // A browser draws an HDR picture into an ordinary canvas as an ordinary one.
        output: (frame) => {
            try {
                if (frame.timestamp >= length * 1e6 || frame.timestamp < 0) return
                pen.save()
                pen.translate(width / 2, height / 2)
                pen.rotate(picture.turn * Math.PI / 180)
                const [w, h] = sideways ? [height, width] : [width, height]
                pen.drawImage(frame, -w / 2, -h / 2, w, h)
                pen.restore()
                const next = new VideoFrame(canvas, { timestamp: frame.timestamp, duration: frame.duration ?? undefined })
                const whole = frame.timestamp - key >= 4e6
                if (whole) key = frame.timestamp
                encoder.encode(next, { keyFrame: whole })
                next.close()
                const at = frame.timestamp / 1e6 / length
                if (at - said >= 0.01) { said = at; say(Math.min(1, at)) }
            } catch (e) { failed = e } finally { frame.close() }
        },
        error: (e) => { failed = e },
    })
    try {
        const config = { codec: picture.codec, description: picture.description, codedWidth: picture.width, codedHeight: picture.height }
        if (!(await VideoDecoder.isConfigSupported(config).catch(() => null))?.supported) throw new Failure('unavailable', 'This browser cannot read this kind of video.')
        decoder.configure(config)
        const framerate = Math.round(samples.filter((s) => s.time < length).length / length) || 30
        encoder.configure(await setting(width, height, bitrate, framerate))
        const bytes = stretches(blob)
        for (const s of samples) {
            while ((decoder.decodeQueueSize > 8 || encoder.encodeQueueSize > 8) && !failed && !stopped()) await soon()
            if (failed || stopped()) break
            decoder.decode(new EncodedVideoChunk({ type: s.key ? 'key' : 'delta', timestamp: Math.round(s.time * 1e6), duration: Math.round(s.length * 1e6), data: await bytes(s.at, s.size) }))
        }
        if (!failed && !stopped()) { await decoder.flush(); await encoder.flush() }
        if (failed) throw new Failure('failed', `That video could not be made smaller: ${failed.message}`)
    } finally {
        if (decoder.state !== 'closed') decoder.close()
        if (encoder.state !== 'closed') encoder.close()
    }
    return { scale: 90_000, width, height, avcC, samples: made }
}

/** The sound as it is, up to `length` seconds. */
async function sounded(blob, sound, length) {
    if (!sound) return null
    if (!sound.config) throw new Failure('unavailable', 'This browser cannot keep this video’s sound.')
    const bytes = stretches(blob), samples = []
    for (const s of sound.samples) if (s.decode < length) samples.push({ data: await bytes(s.at, s.size), time: s.decode, length: s.length, key: true })
    return { scale: sound.scale, rate: sound.rate, channels: sound.channels, config: sound.config, samples }
}

export default {
    here: () => ({ here: able() ? 'yes' : 'noneHere' }),
    async video({ path, bytes, seconds, sizes }, answers) {
        if (!able()) throw new Failure('unavailable', 'This browser cannot make a video smaller.')
        let stopped = false
        answers.onStop(() => { stopped = true })
        const blob = await this.files.blob(path), film = await read(blob)
        const length = seconds > 0 ? Math.min(seconds, film.length) : film.length
        const sound = await sounded(blob, film.sound, length)
        const heard = sound ? sound.samples.reduce((n, s) => n + s.data.length, 0) * 8 / length : 0
        const sideways = film.picture.turn % 180 !== 0
        const shown = sideways ? [film.picture.height, film.picture.width] : [film.picture.width, film.picture.height]
        // What the bytes allow each second, with a little kept for the file's own tables.
        let budget = bytes * 8 / length * 0.92
        for (const size of sizes) {
            const picture = Math.min(size.most, budget - heard)
            if (picture < size.least) continue
            const scale = Math.min(1, size.side / Math.max(...shown)), width = even(shown[0] * scale), height = even(shown[1] * scale)
            const video = await encoded(blob, film.picture, width, height, Math.round(picture), length, (value) => answers.send({ progress: value }), () => stopped)
            if (stopped) return
            const out = new Blob(write(sound ? [video, sound] : [video]), { type: 'video/mp4' })
            if (out.size <= bytes) {
                const made = `tmp:compress/${crypto.randomUUID()}.mp4`
                await this.files.write(made, out)
                if (stopped) return
                answers.send({ made: { path: made, size: out.size, width, height, length } })
                return answers.end()
            }
            budget *= bytes / out.size * 0.95
        }
        answers.send('tooLong')
        answers.end()
    },
}
