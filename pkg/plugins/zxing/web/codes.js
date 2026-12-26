// QR and bar codes where the browser has no reader of its own, as in Safari and Firefox: ZXing-C++ as WebAssembly, hosted
// with the app and fetched only then. The same kinds as the iPhone's and Android's, and the same answers.
import { prepareZXingModule, readBarcodes } from './zxing/reader/index.js'

// UPC-A is not asked for, so it is read as the EAN-13 with a 0 in front, as the iPhone says it.
const FORMATS = ['QRCode', 'EAN-13', 'EAN-8', 'Code128', 'Code39', 'UPC-E', 'PDF417', 'Aztec', 'DataMatrix']
// The kinds of `native.BarcodeKind`, by how the library's name of what it found begins: it names variants too.
const KINDS = [['QRCode', 'qr'], ['EAN13', 'ean13'], ['EAN8', 'ean8'], ['UPCE', 'upcE'], ['Code39', 'code39'], ['Code128', 'code128'], ['PDF417', 'pdf417'], ['Aztec', 'aztec'], ['DataMatrix', 'dataMatrix']]
// Most kinds are read only when they stand near straight, so every other look is at the middle of the picture turned by
// one of these, and a code held at any angle is read within a few seconds. The same as Android's.
const LEANS = [45, 135, 18, 108, 63, 153, 27, 117, 72, 162, 9, 99, 54, 144, 36, 126, 81, 171]

/** The middle square of a picture, turned about its centre. Outside the picture is grey. */
export function lean({ data, width, height }, degrees) {
    const side = Math.min(width, height), from = new Uint32Array(data.buffer, data.byteOffset, width * height), to = new Uint32Array(side * side)
    const c = Math.cos(degrees * Math.PI / 180), s = Math.sin(degrees * Math.PI / 180), half = side / 2
    let i = 0
    for (let y = 0; y < side; y++) {
        let x0 = width / 2 - half * c + (y - half) * s, y0 = height / 2 + half * s + (y - half) * c
        for (let x = 0; x < side; x++, x0 += c, y0 -= s) to[i++] = x0 >= 0 && x0 < width && y0 >= 0 && y0 < height ? from[(y0 | 0) * width + (x0 | 0)] : 0xff808080
    }
    return { data: new Uint8ClampedArray(to.buffer), width: side, height: side }
}

/** What was found, as the app hears it; null for what is no whole code. */
function said(found) {
    const kind = KINDS.find(([name]) => found.format.startsWith(name))?.[1]
    if (!found.isValid || !kind) return null
    // Of a UPC-E the short form that is printed under the bars, not the long one it stands for.
    return { text: kind === 'upcE' ? JSON.parse(found.extra || '{}').UPCE ?? found.text : found.text, kind }
}

const ready = (wasm) => prepareZXingModule({ overrides: wasm ?? { locateFile: () => new URL('./zxing/reader/zxing_reader.wasm', import.meta.url).href }, fireImmediately: true })
const look = async (picture, most) => (await readBarcodes(picture, { formats: FORMATS, tryHarder: true, maxNumberOfSymbols: most })).map(said).filter(Boolean)

/** A function that takes one picture (an `ImageData`) at a time and says the code in it, or null. */
export async function codeReader(wasm) {
    await ready(wasm)
    let looks = 0
    return async (picture) => {
        const n = looks++
        return (await look(n % 2 ? lean(picture, LEANS[(n >> 1) % LEANS.length]) : picture, 1))[0] ?? null
    }
}

/** Every code in a still picture: straight, and where that finds none, its middle turned a little at a time. */
export async function allCodes(picture, wasm) {
    await ready(wasm)
    let found = await look(picture, 255)
    for (let i = 0; !found.length && i < LEANS.length; i++) found = await look(lean(picture, LEANS[i]), 255)
    return found
}

// The reader runs this file as a worker: it says when it is there, then answers each picture with what is in it.
if (globalThis.WorkerGlobalScope && self instanceof WorkerGlobalScope) {
    codeReader().then((read) => {
        onmessage = async ({ data }) => postMessage(data.all ? { codes: await allCodes(data).catch(() => []) } : { code: await read(data).catch(() => null) })
        postMessage({})
    }, () => postMessage({ failed: true }))
}
