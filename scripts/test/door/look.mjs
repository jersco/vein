// Compares the two halves of the proof's rows in a picture of its screen: painted by a door, and by plain boxes.
//   node scripts/test/door/look.mjs PICTURE.png [TARGET]
// Android's and the simulator's picture is smaller than the screen it was taken of, which smooths every edge in it.
import { readFileSync } from 'node:fs'
import { inflateSync } from 'node:zlib'

const names = ['records', 'the shader\'s numbers', 'one over another, and half clear', 'written by fn frame', 'a shape with indices', 'a picture under any alpha', 'a picture in layers', 'cut by round corners', 'faded', 'turned, with a box over it',
    'depth: two triangles that cross', 'depth: a later draw behind, and nothing before 0 or behind 1', 'depth: a hole by discard', 'the same shader without depth',
    'depth: two doors, one over the other', 'depth: two doors side by side', 'triangles seen from behind left out', 'depth: turned, faded and in round corners', 'depth: a picture in layers', 'a shape from files of assets/', 'depth: a slanted edge is smooth where asked for, and only there']
const near = 10 // How far apart two channels may be, of 255.

function png(file) {
    const b = readFileSync(file), parts = []
    let wide, high, bits, kind
    for (let at = 8; at < b.length;) {
        const size = b.readUInt32BE(at), name = b.toString('latin1', at + 4, at + 8), data = b.subarray(at + 8, at + 8 + size)
        if (name === 'IHDR') { [wide, high, bits, kind] = [data.readUInt32BE(0), data.readUInt32BE(4), data[8], data[9]]; if (data[12]) throw new Error('an interlaced picture') }
        if (name === 'IDAT') parts.push(data)
        at += size + 12
    }
    const channels = { 2: 3, 6: 4 }[kind], bytes = bits / 8
    if (!channels || (bits !== 8 && bits !== 16)) throw new Error(`a picture of kind ${kind} with ${bits} bits`)
    const raw = inflateSync(Buffer.concat(parts)), px = channels * bytes, line = wide * px, out = Buffer.alloc(line * high)
    for (let y = 0; y < high; y++) {
        const how = raw[y * (line + 1)]
        for (let x = 0; x < line; x++) {
            const a = x >= px ? out[y * line + x - px] : 0, up = y ? out[(y - 1) * line + x] : 0, c = x >= px && y ? out[(y - 1) * line + x - px] : 0
            let add = 0
            if (how === 1) add = a
            else if (how === 2) add = up
            else if (how === 3) add = (a + up) >> 1
            else if (how === 4) { const p = a + up - c, [d, e, f] = [Math.abs(p - a), Math.abs(p - up), Math.abs(p - c)]; add = d <= e && d <= f ? a : e <= f ? up : c }
            out[y * line + x] = raw[y * (line + 1) + 1 + x] + add
        }
    }
    return { wide, high, at: (x, y) => [0, 1, 2].map((k) => out[Math.round(y) * line + Math.round(x) * px + k * bytes]) }
}

const p = png(process.argv[2])
// The edge round it all is a pink that nothing else has, also where the picture is kept in another colour space.
const pink = ([r, g, b]) => r > 200 && b > 200 && g < 110
const inner = (from, to, get) => {
    const step = Math.sign(to - from)
    let at = from
    while (at !== to && !pink(get(at))) at += step
    while (at !== to && pink(get(at))) at += step
    return at
}
const wide = [p.wide - 1, 0], down = Math.floor(p.high / 2)
const left = inner(0, wide[0], (x) => p.at(x, down)), right = inner(wide[0], 0, (x) => p.at(x, down)), mid = Math.floor(left + (right - left) * 0.3)
const top = inner(0, p.high - 1, (y) => p.at(mid, y)), bottom = inner(p.high - 1, 0, (y) => p.at(mid, y))
if (!(right - left > 100 && bottom - top > 100)) { console.log(`no proof in this picture (${left} to ${right}, ${top} to ${bottom} of ${p.wide} by ${p.high})`); process.exit(1) }
const half = (right - left + 1) / 2, tall = (bottom - top + 1) / names.length
let bad = 0
// Nothing plain makes a slanted edge, so the last row is not compared: its lines with a pixel between the two colours
// are counted, most of them on the left, which asks for smooth edges, and hardly one on the right, which does not.
const smoothed = (row) => {
    const tall0 = top + row * tall, ink = p.at(left + half * 0.1, tall0 + tall * 0.2), ground = p.at(left + half * 0.9, tall0 + tall * 0.8)
    const apart = (a, b) => Math.max(...a.map((c, k) => Math.abs(c - b[k]))) > near
    return [left, left + half].map((from) => {
        let lines = 0, between = 0
        for (let y = 3; y < tall - 3; y++, lines++) {
            for (let x = 3; x < half - 3; x++) {
                const c = p.at(from + x, tall0 + y)
                if (apart(c, ink) && apart(c, ground)) { between++; break }
            }
        }
        return between / lines
    })
}
for (const [row, name] of names.entries()) {
    if (row === names.length - 1) {
        if (['android', 'sim'].includes(process.argv[3])) { console.log(`– ${name}: not told in a picture made smaller than the screen`); continue }
        const [with_depth, without] = smoothed(row), ok = with_depth > 0.8 && without < 0.1
        if (!ok) bad++
        console.log(`${ok ? '✓' : '✗'} ${name}${ok ? '' : `: ${(100 * with_depth).toFixed(0)} % of the lines on the left have a pixel between, and ${(100 * without).toFixed(0)} % on the right`}`)
        continue
    }
    let off = 0, all = 0, worst = 0, where = ''
    for (let y = 2.5; y < tall - 2; y += tall / 24) for (let x = 2.5; x < half - 2; x += half / 96) {
        // Two colours meet at each quarter, inside a pixel, and a painter is free in how it mixes them there.
        if (Math.abs(x - Math.round(x / half * 4) * half / 4) < 1.6) continue
        const mine = p.at(left + x, top + row * tall + y)
        // Its like may lie a pixel to one side, where an edge falls between two.
        let least = 255
        for (const dy of [-1, 0, 1]) for (const dx of [-1, 0, 1]) {
            const other = p.at(left + half + x + dx, top + row * tall + y + dy)
            least = Math.min(least, Math.max(...mine.map((c, k) => Math.abs(c - other[k]))))
        }
        all++
        if (least > near) { off++; if (least > worst) { worst = least; where = `at ${(x / half).toFixed(2)}, ${(y / tall).toFixed(2)}: ${mine} and not ${p.at(left + half + x, top + row * tall + y)}` } }
    }
    const ok = off / all < 0.01
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} ${name}${off ? `: ${(100 * off / all).toFixed(1)} % of it is another colour, worst ${where}` : ''}`)
}
console.log(bad ? `${bad} of ${names.length} rows are not painted as they should be` : `${names.length} rows as they should be (${p.wide} by ${p.high} pixels)`)
process.exit(bad ? 1 : 0)
