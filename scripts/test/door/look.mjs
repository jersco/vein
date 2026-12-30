// Compares the two halves of the proof's rows in a picture of its screen: painted by a door, and by plain boxes.
//   node scripts/test/door/look.mjs PICTURE.png [TARGET]
// Android's and the simulator's picture is smaller than the screen it was taken of, which smooths every edge in it.
import { readFileSync } from 'node:fs'
import { inflateSync } from 'node:zlib'

const names = ['records', 'the shader\'s numbers', 'one over another, and half clear', 'written by fn frame', 'a shape with indices', 'a picture under any alpha', 'a picture in layers', 'cut by round corners', 'faded', 'turned, with a box over it',
    'depth: two triangles that cross', 'depth: a later draw behind, and nothing before 0 or behind 1', 'depth: a hole by discard', 'the same shader without depth',
    'depth: two doors, one over the other', 'depth: two doors side by side', 'triangles seen from behind left out', 'depth: turned, faded and in round corners', 'depth: a picture in layers', 'a shape from files of assets/', 'depth: a sheer draw is hidden by what is nearer, and hides nothing', 'ground tilted and turned: tiles on it and above it', 'depth: a slanted edge is smooth where asked for, and only there', 'a slow door that may be coarser is, on a screen with pixels to spare, and the words over it are not', 'dots: at most so many pixels to a point, alone and coarser', 'depth: a draw that does not blend takes the place of what was there', 'a cast picture: what is nearer than half way, from its foot to its head']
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
// Nothing plain makes a slanted edge, so that row is not compared. Its door is painted four points to a pixel, since a
// picture of one pixel to a point smooths every finer edge by itself. Read in their middles, some of those large pixels
// are a shade between the two colours on the left, which asks for smooth edges, and none on the right.
const light = (c) => c.map((v) => ((v / 255 + 0.055) / 1.055) ** 2.4)
const shades = (row) => {
    // The picture's pixels in one of the door's, both ways: the door's is a whole number of them across the frame.
    // The screen's pixels a point, said by a gray and so to be rounded.
    const dot = 4 * (small ? 1 : Math.round(painted(row + 1)[1] * 8) / 8)
    const wx = p.wide / Math.round(p.wide / dot), wy = p.high / Math.round(p.high / dot)
    const tall0 = top + row * tall, ink = light(p.at(left + half * 0.1, tall0 + tall * 0.2)), ground = light(p.at(left + half * 0.9, tall0 + tall * 0.8))
    const way = ground.map((v, k) => v - ink[k]), long = way.reduce((sum, v) => sum + v * v, 0)
    return [left, left + half].map((from) => {
        let between = 0
        // Not those at the box's own edge, which every door smooths.
        for (let j = Math.ceil(tall0 / wy) + 1; (j + 2) * wy <= tall0 + tall; j++) {
            for (let i = Math.ceil(from / wx) + 1; (i + 2) * wx <= from + half; i++) {
                const c = light(p.at(i * wx + wx / 2 - 0.5, j * wy + wy / 2 - 0.5))
                const along = c.reduce((sum, v, k) => sum + (v - ink[k]) * way[k], 0) / long
                if (along > 0.15 && along < 0.85) between++
            }
        }
        return between
    })
}
// A gray of the last two rows is a quarter of the pixels in a point that its door was painted with. The right one is painted as
// fine as the screen is: the left one is coarser, unless that is 1.5 pixels a point or less.
const painted = (row) => [left, left + half].map((from) => p.at(from + half * 0.8, top + (row + 0.5) * tall)[0] / 255 * 4)
const small = ['android', 'sim'].includes(process.argv[3])
// The dark pixels of the words over each half's blue.
const inked = (row) => [left, left + half].map((from) => {
    let dark = 0
    for (let y = 2; y < tall * 0.6; y++) for (let x = 2; x < half * 0.5; x++) if (p.at(from + x, top + row * tall + y)[2] < 130) dark++
    return dark
})
for (const [row, name] of names.entries()) {
    if (row === 22) {
        const [smooth, hard] = shades(row), ok = smooth >= 4 && hard === 0
        if (!ok) bad++
        console.log(`${ok ? '✓' : '✗'} ${name}: ${smooth} shades between on the left, ${hard} on the right`)
        continue
    }
    // The halves of the row of `dots` are not alike. `screen` is what the screen has: the row before says it on its right.
    if (row === 24) {
        const [one, two] = painted(row), screen = painted(23)[1], most = Math.min(2, screen)
        const ok = Math.abs(one - Math.min(1, screen)) < 0.1 && (most > 1.7 ? two < most * 0.9 && two > 1.4 : Math.abs(two - most) < 0.1)
        if (!ok) bad++
        console.log(`${ok ? '✓' : '✗'} ${name}: ${one.toFixed(2)} pixels a point with one dot, ${two.toFixed(2)} with two and coarser, of ${screen.toFixed(2)}`)
        continue
    }
    // Of the row of coarser doors only the words over its blue are compared like the rest. A picture made smaller than the screen has
    // the two halves' words on different parts of its pixels: there the blue under them is compared, and their ink counted.
    const last = row === 23, wide_as = last ? half * 0.5 : half - 2
    let off = 0, all = 0, worst = 0, where = ''
    for (let y = last && small ? tall * 0.6 : 2.5; y < tall - 2; y += tall / 24) for (let x = 2.5; x < wide_as; x += half / 96) {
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
    let ok = off / all < 0.01, said = off ? `: ${(100 * off / all).toFixed(1)} % of it is another colour, worst ${where}` : ''
    if (last) {
        const [on_coarse, on_fine] = inked(row)
        ok &&= on_fine > 20 && Math.abs(on_coarse - on_fine) < on_fine / 4
        const [coarse, fine] = painted(row), may = fine > 1.6
        ok &&= may ? coarse < fine * 0.9 : Math.abs(coarse - fine) < 0.1
        said += `: ${coarse.toFixed(2)} pixels a point on the left, ${fine.toFixed(2)} on the right`
    }
    if (!ok) bad++
    console.log(`${ok ? '✓' : '✗'} ${name}${said}`)
}
console.log(bad ? `${bad} of ${names.length} rows are not painted as they should be` : `${names.length} rows as they should be (${p.wide} by ${p.high} pixels)`)
process.exit(bad ? 1 : 0)
