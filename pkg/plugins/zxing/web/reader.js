// QR and bar codes in a browser, for the live camera and for a picture: the browser's own reader, or else ZXing in a
// worker of its own, so that looking for a code holds up nothing the app draws.

// The kinds of `native.BarcodeKind`, by the names `BarcodeDetector` has for them.
const KINDS = { qr_code: 'qr', ean_13: 'ean13', ean_8: 'ean8', code_128: 'code128', code_39: 'code39', upc_e: 'upcE', pdf417: 'pdf417', aztec: 'aztec', data_matrix: 'dataMatrix' }

/** Ours, fetched only when a browser needs it. */
async function ourReader() {
    // A new worker each time: a load that failed is not remembered in it.
    const worker = new Worker(new URL('./codes.js', import.meta.url), { type: 'module' })
    const heard = () => new Promise((got, lost) => { worker.onmessage = (e) => got(e.data); worker.onerror = lost })
    try { if ((await heard()).failed) throw new Error('The reader did not start.') }
    catch (e) { worker.terminate(); throw e }
    const canvas = document.createElement('canvas'), g = canvas.getContext('2d', { willReadFrequently: true })
    const ask = (source, wide, high, most, all) => {
        // No larger than it takes to read a code, which keeps a look quick on a slow phone.
        const small = Math.min(1, most / Math.max(wide, high))
        canvas.width = Math.round(wide * small)
        canvas.height = Math.round(high * small)
        g.drawImage(source, 0, 0, canvas.width, canvas.height)
        const { data, width, height } = g.getImageData(0, 0, canvas.width, canvas.height), answer = heard()
        worker.postMessage({ data, width, height, all }, [data.buffer])
        return answer
    }
    return {
        first: async (video) => (await ask(video, video.videoWidth, video.videoHeight, 1280, false)).code,
        all: async (picture) => (await ask(picture, picture.width, picture.height, 4096, true)).codes,
        close: () => worker.terminate(),
    }
}

/**
 * A reader of codes: `first` gives the code in a video's picture or nothing, `all` every code in a still one, each as
 * `{ text, kind }`. A browser with a reader of its own looks for the kinds it says it has.
 */
export async function codeReader() {
    const own = await globalThis.BarcodeDetector?.getSupportedFormats().catch(() => []) ?? []
    const formats = Object.keys(KINDS).filter((k) => own.includes(k))
    if (!formats.length) return ourReader()
    const detector = new BarcodeDetector({ formats })
    const all = async (picture) => (await detector.detect(picture)).map((found) => ({ text: found.rawValue, kind: KINDS[found.format] }))
    return { first: async (video) => (await all(video))[0], all, close() {} }
}
