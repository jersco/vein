// Unpacks pictures in a worker, for native.js, and cuts large ones in strips. Safari unpacks on the thread that asks: a
// large sheet that comes while something moves would hold the page up for a tenth of a second.

const PLAIN = { premultiplyAlpha: 'none', colorSpaceConversion: 'default' }
/** Bytes of a picture that go up in one frame. */
const STRIP = 4 << 20

/** The picture in `blob`, no larger than `w` by `h` need. */
export async function raster(blob, w, h) {
    const full = await createImageBitmap(blob, PLAIN), shrink = Math.min(1, Math.max(w / full.width, h / full.height), 4096 / Math.max(full.width, full.height))
    if (shrink > 0.75) return full
    const small = await createImageBitmap(full, { ...PLAIN, resizeWidth: Math.max(1, Math.round(full.width * shrink)), resizeHeight: Math.max(1, Math.round(full.height * shrink)), resizeQuality: 'high' })
    full.close()
    return small
}

async function strips(blob, w, h) {
    const full = await raster(blob, w, h), { width, height } = full, rows = Math.max(1, Math.floor(STRIP / (width * 4)))
    if (rows >= height) return { width, height, parts: [full] }
    const parts = []
    for (let y = 0; y < height; y += rows) parts.push(await createImageBitmap(full, 0, y, width, Math.min(rows, height - y), PLAIN))
    full.close()
    return { width, height, parts }
}

if (typeof document === 'undefined' && typeof addEventListener === 'function') addEventListener('message', async ({ data: { id, blob, w, h } }) => {
    try {
        const made = await strips(blob, w, h)
        postMessage({ id, ...made }, made.parts)
    } catch { postMessage({ id }) }
})

let worker, asked = 0
const waiting = new Map()
/** Whoever waits is told that no worker will answer. */
function lost() { worker = null; for (const done of waiting.values()) done(null); waiting.clear() }

/** The picture in `blob` as strips from its top down: `{ width, height, parts }`. Null where no worker can do it. */
export function unpacked(blob, w, h) {
    if (worker === undefined) {
        try {
            worker = new Worker(new URL('./unpack.js', import.meta.url), { type: 'module' })
            worker.onmessage = ({ data }) => { waiting.get(data.id)?.(data.parts ? data : null); waiting.delete(data.id) }
            worker.onerror = lost
        } catch { worker = null }
    }
    if (!worker) return null
    return new Promise((done) => { waiting.set(++asked, done); worker.postMessage({ id: asked, blob, w, h }) })
}
