// What of a frame is as it was in the one before, for render.js: all that lies from some band on. The instances of a
// frame lie in the order they are drawn, so what is still is the end of each of its lists.

/** The cut right behind the last door, in the middle of its band. */
export const DOOR = -1
const NONE = 0xFFFFFFFF
// As many instances as make up for laying a picture over the screen.
const WORTH = 24
const words = (data) => new Uint32Array(data.buffer, data.byteOffset, data.byteLength >> 2)

/** The lists of the frame `r` has, copied: Blood's memory holds the next one's soon. */
export function noted(r) {
    const old = r.before, lists = {}
    for (const name in r.batches) {
        const { data, ranges, count } = r.batches[name], was = old?.lists[name], n = count ? data.byteLength >> 2 : 0
        const room = was && was.room.length >= n ? was.room : new Uint32Array(Math.max(n * 2, 64))
        if (count) room.set(words(data))
        lists[name] = { room, n, ranges: new Map([...ranges].map(([key, range]) => [key, range[1]])) }
    }
    const n = r.clipCount * 8, room = old && old.clips.length >= n ? old.clips : new Float32Array(Math.max(n * 2, 64))
    room.set(r.clipData.subarray(0, n))
    return { lists, clips: room, clipCount: r.clipCount }
}

/** The number of the clip an instance of `name` at word `at` is cut by. */
function clipAt(name, list, at) {
    if (name === 'quad' || name === 'image') { const flags = list[at + (name === 'quad' ? 9 : 15)]; return flags & 32 ? flags >>> 16 : NONE }
    return list[at + 12]
}

/** The first instance from which on a list is as it was, counted from its end. */
function stillEnd(name, { data, stride }, was, moved) {
    const now = words(data), old = was.room
    let i = now.length, j = was.n
    while (i > 0 && j > 0 && now[i - 1] === old[j - 1]) { i--; j-- }
    let first = Math.ceil(i * 4 / stride)
    if (moved.size) for (let k = now.length / (stride >> 2) - 1; k >= first; k--) if (moved.has(clipAt(name, now, k * (stride >> 2)))) { first = k + 1; break }
    return first
}

/** The lowest cut from which on the frame of `r` is as the last one was, and whether a picture of that is worth it. Null
 *  where even the last band is not. */
export function stillFrom(r) {
    const { before, batches, bands, parting } = r
    if (!before) return null
    const moved = new Set()
    for (let i = 0; i < r.clipCount; i++) {
        let same = i < before.clipCount
        for (let k = i * 8; same && k < i * 8 + 8; k++) same = r.clipData[k] === before.clips[k]
        if (!same) moved.add(i)
    }
    const first = {}
    for (const name in batches) if (batches[name].count) first[name] = stillEnd(name, batches[name], before.lists[name], moved)
    const kept = (name, key, from) => {
        const range = batches[name].ranges.get(key), was = before.lists[name].ranges.get(key)
        return range ? (from ?? range[0]) >= first[name] && (from !== undefined || range[1] === was) : was === undefined || from !== undefined
    }
    let cut = null, many = 0
    for (let b = bands.length - 1; b >= 0; b--) {
        const key = bands[b]
        if (key < parting.key) break
        if (key === parting.key) {
            if (kept('image', key, parting.at + 1) && kept('stroke', key) && kept('glyph', key)) cut = DOOR
            break
        }
        let still = true
        for (const name in batches) still &&= kept(name, key)
        if (!still) break
        cut = key
        for (const name in batches) many += batches[name].ranges.get(key)?.[1] ?? 0
    }
    return cut === null ? null : { cut, worth: many >= WORTH }
}
