// Just enough of MP4 and MOV: the picture's and the sound's samples out of one, and both into a new MP4 that holds
// nothing else. WebCodecs decodes and encodes samples but knows no file.
import { Failure } from 'blood'

const word = (b, at) => String.fromCharCode(b[at], b[at + 1], b[at + 2], b[at + 3])
const view = (b) => new DataView(b.buffer, b.byteOffset, b.byteLength)
const RATES = [96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350]
const notVideo = () => new Failure('failed', 'That is not a video that can be read.')

/** The boxes that lie between `from` and `to`. */
function boxes(b, from = 0, to = b.length) {
    const v = view(b), out = []
    for (let at = from; at + 8 <= to;) {
        let size = v.getUint32(at), head = 8
        if (size === 1) { size = Number(v.getBigUint64(at + 8)); head = 16 } else if (size === 0) size = to - at
        if (size < head || at + size > to) break
        out.push({ type: word(b, at + 4), from: at + head, to: at + size })
        at += size
    }
    return out
}
const inside = (b, box, type) => box && boxes(b, box.from, box.to).find((x) => x.type === type)
const down = (b, box, ...types) => types.reduce((x, type) => inside(b, x, type), box)

/** The `moov` box of a file, read without the media around it. */
async function moov(blob) {
    for (let at = 0; at + 8 <= blob.size;) {
        const head = new Uint8Array(await blob.slice(at, at + 16).arrayBuffer()), v = view(head)
        let size = v.getUint32(0), skip = 8
        if (size === 1 && head.length >= 16) { size = Number(v.getBigUint64(8)); skip = 16 } else if (size === 0) size = blob.size - at
        if (at === 0 && v.getUint32(0) === 0x1a45dfa3) throw new Failure('unavailable', 'This browser can make only MP4 and MOV videos smaller.')
        if (word(head, 4) === 'moov') return new Uint8Array(await blob.slice(at + skip, at + size).arrayBuffer())
        if (size < skip) break
        at += size
    }
    throw notVideo()
}

/** The bytes of one MPEG-4 descriptor with `tag`, looked for in those that hold others. */
function descriptor(b, from, to, tag) {
    for (let at = from; at + 2 <= to;) {
        const what = b[at++]
        let size = 0
        for (let i = 0; i < 4; i++) { const x = b[at++]; size = size * 128 + (x & 127); if (!(x & 128)) break }
        if (what === tag) return b.slice(at, at + size)
        const inner = what === 3 ? at + 3 : what === 4 ? at + 13 : 0
        if (inner) { const found = descriptor(b, inner, at + size, tag); if (found) return found }
        at += size
    }
    return null
}

/** The name WebCodecs knows the picture's coding by, and what its decoder is set up with. */
function codec(b, entry) {
    const children = boxes(b, entry.from + 78, entry.to), of = (type) => children.find((x) => x.type === type)
    const hex = (n) => n.toString(16).padStart(2, '0')
    const avc = of('avcC'), hevc = of('hvcC'), vp9 = of('vpcC')
    if (avc) {
        const description = b.slice(avc.from, avc.to)
        return { codec: `avc1.${hex(description[1])}${hex(description[2])}${hex(description[3])}`, description }
    }
    if (hevc) {
        const d = b.slice(hevc.from, hevc.to), flags = view(d).getUint32(2)
        let reversed = 0
        for (let i = 0; i < 32; i++) reversed = reversed * 2 + ((flags >>> i) & 1)
        const constraints = [...d.slice(6, 12)]
        while (constraints.length && !constraints[constraints.length - 1]) constraints.pop()
        const name = ['hvc1', `${['', 'A', 'B', 'C'][d[1] >> 6]}${d[1] & 31}`, reversed.toString(16).toUpperCase(), `${d[1] & 32 ? 'H' : 'L'}${d[12]}`, ...constraints.map((x) => hex(x).toUpperCase())]
        return { codec: name.join('.'), description: d }
    }
    if (vp9) return { codec: `vp09.${[b[vp9.from + 4], b[vp9.from + 5], b[vp9.from + 6] >> 4].map((n) => String(n).padStart(2, '0')).join('.')}` }
    throw new Failure('unavailable', 'This browser cannot read this kind of video.')
}

/** The samples of a track in the order they are decoded: where each is, and when, in seconds. */
function samples(b, stbl, scale, shift) {
    const v = view(b), table = (type) => inside(b, stbl, type)
    const rows = (box, at, size) => Array.from({ length: v.getUint32(box.from + at) }, (_, i) => box.from + at + 4 + i * size)
    const stsz = table('stsz'), stts = table('stts'), stsc = table('stsc'), stco = table('stco'), co64 = table('co64'), ctts = table('ctts'), stss = table('stss')
    if (!stsz || !stts || !stsc || !(stco || co64)) throw notVideo()
    const fixed = v.getUint32(stsz.from + 4), count = v.getUint32(stsz.from + 8)
    const out = Array.from({ length: count }, (_, i) => ({ size: fixed || v.getUint32(stsz.from + 12 + i * 4), at: 0, decode: 0, time: 0, length: 0, key: !stss }))
    let i = 0, clock = 0
    for (const row of rows(stts, 4, 8)) for (let n = v.getUint32(row); n > 0 && i < count; n--, i++) {
        out[i].decode = clock / scale
        out[i].length = v.getUint32(row + 4) / scale
        out[i].time = out[i].decode
        clock += v.getUint32(row + 4)
    }
    i = 0
    if (ctts) for (const row of rows(ctts, 4, 8)) for (let n = v.getUint32(row); n > 0 && i < count; n--, i++) out[i].time += v.getInt32(row + 4) / scale
    for (const s of out) s.time -= shift / scale
    if (stss) for (const row of rows(stss, 4, 4)) { const s = out[v.getUint32(row) - 1]; if (s) s.key = true }
    const chunks = stco ? rows(stco, 4, 4).map((at) => v.getUint32(at)) : rows(co64, 4, 8).map((at) => Number(v.getBigUint64(at)))
    const runs = rows(stsc, 4, 12).map((at) => ({ first: v.getUint32(at), each: v.getUint32(at + 4) }))
    i = 0
    for (let c = 0, run = 0; c < chunks.length && i < count; c++) {
        if (run + 1 < runs.length && c + 1 >= runs[run + 1].first) run++
        for (let n = runs[run].each, at = chunks[c]; n > 0 && i < count; n--, i++) { out[i].at = at; at += out[i].size }
    }
    return out
}

/** What is in a file: its picture, its first sound, and how many seconds it runs. */
export async function read(blob) {
    const b = await moov(blob), v = view(b)
    let picture = null, sound = null
    for (const trak of boxes(b).filter((x) => x.type === 'trak')) {
        const mdia = inside(b, trak, 'mdia'), hdlr = inside(b, mdia, 'hdlr'), mdhd = inside(b, mdia, 'mdhd')
        const stbl = down(b, mdia, 'minf', 'stbl'), stsd = inside(b, stbl, 'stsd'), tkhd = inside(b, trak, 'tkhd')
        if (!hdlr || !mdhd || !stsd || !tkhd) continue
        const kind = word(b, hdlr.from + 8), scale = v.getUint32(mdhd.from + (b[mdhd.from] === 1 ? 20 : 12))
        // Where the track begins: an edit list skips what an encoder put before the first real sample.
        const elst = down(b, trak, 'edts', 'elst')
        let shift = 0
        if (elst && v.getUint32(elst.from + 4) > 0) {
            const at = elst.from + 8, media = b[elst.from] === 1 ? Number(v.getBigInt64(at + 8)) : v.getInt32(at + 4)
            if (media > 0) shift = media
        }
        const entry = boxes(b, stsd.from + 8, stsd.to)[0]
        if (!entry) continue
        if (kind === 'vide' && !picture) {
            const matrix = tkhd.from + (b[tkhd.from] === 1 ? 52 : 40)
            const turn = (Math.round(Math.atan2(v.getInt32(matrix + 4), v.getInt32(matrix)) / (Math.PI / 2)) * 90 + 360) % 360
            picture = { ...codec(b, entry), width: v.getUint16(entry.from + 24), height: v.getUint16(entry.from + 26), turn, samples: samples(b, stbl, scale, shift) }
        }
        if (kind === 'soun' && !sound) {
            // QuickTime's later versions of this entry are longer, and may wrap the descriptor in `wave`.
            const start = entry.from + 28 + [0, 16, 36][v.getUint16(entry.from + 8)]
            const children = boxes(b, start, entry.to), wave = children.find((x) => x.type === 'wave')
            const esds = children.find((x) => x.type === 'esds') ?? inside(b, wave, 'esds')
            const config = entry.type === 'mp4a' && esds ? descriptor(b, esds.from + 4, esds.to, 5) : null
            const rate = config ? RATES[(config[0] & 7) * 2 + (config[1] >> 7)] : 0
            sound = { config, rate, channels: config ? (config[1] >> 3) & 15 : 0, scale, samples: samples(b, stbl, scale, shift) }
        }
    }
    if (!picture?.samples.length) throw notVideo()
    const last = picture.samples.reduce((end, s) => Math.max(end, s.time + s.length), 0)
    return { picture, sound, length: last }
}

/** Reads stretches of a file without holding all of it. */
export function stretches(blob) {
    let from = 0, held = null
    return async (at, size) => {
        if (!held || at < from || at + size > from + held.length) {
            from = at
            held = new Uint8Array(await blob.slice(at, at + Math.max(size, 4 << 20)).arrayBuffer())
        }
        return held.slice(at - from, at - from + size)
    }
}

// Writing

const bytes = (...parts) => {
    const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0))
    let at = 0
    for (const p of parts) { out.set(p, at); at += p.length }
    return out
}
const numbers = (size, set) => (...all) => {
    const out = new Uint8Array(all.length * size), v = view(out)
    all.forEach((x, i) => set(v, i * size, x))
    return out
}
const u32 = numbers(4, (v, at, x) => v.setUint32(at, x))
const u16 = numbers(2, (v, at, x) => v.setUint16(at, x))
const text = (s) => new TextEncoder().encode(s)
const zeros = (n) => new Uint8Array(n)
const box = (type, ...parts) => { const body = bytes(...parts); return bytes(u32(body.length + 8), text(type), body) }
const full = (type, version, flags, ...parts) => box(type, u32(version * 16777216 + flags), ...parts)
const UNTURNED = u32(65536, 0, 0, 0, 65536, 0, 0, 0, 1073741824)
const table = (type, rows, width, version = 0) => full(type, version, 0, u32(rows.length / width, ...rows))
/** A descriptor with its tag and length. */
const tagged = (tag, ...parts) => { const body = bytes(...parts); return bytes(new Uint8Array([tag, 128 | (body.length >> 7), body.length & 127]), body) }

/** Rows of (how many, value) for equal neighbours. */
const runs = (values) => values.reduce((out, x) => { if (out.length && out[out.length - 1] === x) out[out.length - 2]++; else out.push(1, x); return out }, [])

function track(id, t, offsets) {
    const picture = !!t.avcC
    const dts = picture ? t.samples.map((s) => s.time).sort((a, b) => a - b) : null
    const units = (seconds) => Math.round(seconds * t.scale)
    const lengths = t.samples.map((s, i) => picture ? (i + 1 < dts.length ? units(dts[i + 1]) - units(dts[i]) : units(s.length)) : units(s.length))
    const late = picture ? t.samples.map((s, i) => units(s.time) - units(dts[i])) : []
    const total = lengths.reduce((a, b) => a + b, 0)
    const entry = picture
        ? box('avc1', zeros(6), u16(1), zeros(16), u16(t.width, t.height), u32(0x480000, 0x480000, 0), u16(1), zeros(32), u16(24, 0xffff), box('avcC', t.avcC))
        : box('mp4a', zeros(6), u16(1), zeros(8), u16(t.channels, 16, 0, 0), u32((t.rate & 0xffff) * 65536),
            full('esds', 0, 0, tagged(3, u16(0), new Uint8Array([0]), tagged(4, new Uint8Array([0x40, 0x15]), zeros(3), u32(0, 0), tagged(5, t.config)), tagged(6, new Uint8Array([2])))))
    const stbl = box('stbl',
        full('stsd', 0, 0, u32(1), entry),
        table('stts', runs(lengths), 2),
        ...(late.some((x) => x !== 0) ? [table('ctts', runs(late).map((x) => x >>> 0), 2, 1)] : []),
        ...(picture ? [table('stss', t.samples.flatMap((s, i) => s.key ? [i + 1] : []), 1)] : []),
        table('stsc', [1, 1, 1], 3),
        full('stsz', 0, 0, u32(0, t.samples.length, ...t.samples.map((s) => s.data.length))),
        table('stco', offsets, 1))
    const duration = Math.round(total / t.scale * 1000)
    return { duration, box: box('trak',
        full('tkhd', 0, 3, u32(0, 0, id, 0, duration), zeros(8), u16(0, 0, picture ? 0 : 256, 0), UNTURNED, u32(picture ? t.width * 65536 : 0, picture ? t.height * 65536 : 0)),
        box('mdia',
            full('mdhd', 0, 0, u32(0, 0, t.scale, total), u16(0x55c4, 0)),
            full('hdlr', 0, 0, u32(0), text(picture ? 'vide' : 'soun'), zeros(12), zeros(1)),
            box('minf', picture ? full('vmhd', 0, 1, zeros(8)) : full('smhd', 0, 0, zeros(4)),
                box('dinf', full('dref', 0, 0, u32(1), full('url ', 0, 1))), stbl))) }
}

/** An MP4 of those tracks, with what is needed to play it first. Each is `{ scale, samples: [{ data, time, length, key }] }`
 * and either `{ width, height, avcC }` or `{ rate, channels, config }`, its samples in the order they are decoded. */
export function write(tracks) {
    const all = tracks.flatMap((t, which) => t.samples.map((s, i) => ({ which, i, at: s.decode ?? s.time, data: s.data })))
    // By time, so that a player finds the sound beside its picture.
    all.sort((a, b) => a.at - b.at || a.which - b.which || a.i - b.i)
    const head = box('ftyp', text('isom'), u32(512), text('isomiso2avc1mp41'))
    const movie = (start) => {
        const offsets = tracks.map((t) => new Array(t.samples.length))
        let at = start
        for (const s of all) { offsets[s.which][s.i] = at; at += s.data.length }
        const made = tracks.map((t, i) => track(i + 1, t, offsets[i]))
        const duration = Math.max(...made.map((t) => t.duration))
        return box('moov', full('mvhd', 0, 0, u32(0, 0, 1000, duration, 65536), u16(256, 0), zeros(8), UNTURNED, zeros(24), u32(tracks.length + 1)), ...made.map((t) => t.box))
    }
    const size = all.reduce((n, s) => n + s.data.length, 0)
    // The table's length does not hang on what the offsets are, so it is made once to learn it.
    const start = head.length + movie(0).length + 8
    return [head, movie(start), u32(size + 8), text('mdat'), ...all.map((s) => s.data)]
}
