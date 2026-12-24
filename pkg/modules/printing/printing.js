import { Failure } from 'blood'
export default (m) => {
    // A frame nobody sees holds what is printed.
    const print = (call, fill) => new Promise((done, fail) => {
        const frame = document.createElement('iframe')
        frame.style.cssText = 'position:fixed;width:0;height:0;border:0;'
        frame.onload = () => {
            const w = frame.contentWindow
            w.onafterprint = () => setTimeout(() => frame.remove(), 1000)
            try { w.focus(); w.print(); call.reply('printed', (x) => x.flag(true)); done() } catch { fail(new Failure('unavailable', 'This browser cannot print it.')) }
        }
        fill(frame)
        document.body.append(frame)
    })
    m.on('page', (call) => { const html = call.args.text(); return print(call, (f) => { f.srcdoc = html }) })
    m.on('file', async (call) => {
        const path = call.args.text()
        const url = await m.files.url(path).catch(() => { throw new Failure('missing', `There is no file ${path}.`) })
        setTimeout(() => URL.revokeObjectURL(url), 600000)
        await print(call, (f) => { if (path.toLowerCase().endsWith('.pdf')) f.src = url; else f.srcdoc = `<style>@page{margin:12mm}img{max-width:100%;max-height:100vh}</style><img src="${url}">` })
    })
    m.on('pdf', () => { throw new Failure('unavailable', 'A browser cannot make a PDF of a page. Print it, and choose to save.') })
    m.on('pictures', async (call) => {
        const paths = call.args.list(() => call.args.text()), path = call.args.text()
        const width = call.args.num(), height = call.args.num(), margin = call.args.num()
        if (!paths.length) throw new Failure('failed', 'There are no pictures to put in it.')
        const pages = []
        for (const name of paths) {
            const b = await createImageBitmap(new Blob([await m.files.read(name)])).catch(() => { throw new Failure('missing', `There is no picture ${name}.`) })
            const c = Object.assign(document.createElement('canvas'), { width: b.width, height: b.height }), x = c.getContext('2d')
            x.fillStyle = '#fff'
            x.fillRect(0, 0, c.width, c.height)
            x.drawImage(b, 0, 0)
            b.close()
            const jpeg = new Uint8Array(await (await new Promise((r) => c.toBlob(r, 'image/jpeg', 0.85))).arrayBuffer())
            pages.push({ jpeg, w: c.width, h: c.height })
        }
        await m.files.write(path, pdf(pages, width, height, margin))
        call.reply('made', (w) => w.text(path).int(pages.length))
    })
    // A PDF of JPEG pictures is small enough to write by hand: a list of objects, and where each starts.
    const pdf = (pages, width, height, margin) => {
        const parts = [], starts = [], text = new TextEncoder()
        let length = 0
        const add = (x) => { const bytes = typeof x === 'string' ? text.encode(x) : x; parts.push(bytes); length += bytes.length }
        const object = (n, ...body) => { starts[n] = length; add(`${n} 0 obj\n`); body.forEach(add); add('\nendobj\n') }
        add('%PDF-1.4\n')
        object(1, '<</Type/Catalog/Pages 2 0 R>>')
        object(2, `<</Type/Pages/Count ${pages.length}/Kids[${pages.map((_, i) => `${3 + i * 3} 0 R`).join(' ')}]>>`)
        pages.forEach(({ jpeg, w, h }, i) => {
            const page = 3 + i * 3, k = Math.min((width - 2 * margin) / w, (height - 2 * margin) / h)
            const draw = `q ${w * k} 0 0 ${h * k} ${(width - w * k) / 2} ${(height - h * k) / 2} cm /P Do Q`
            object(page, `<</Type/Page/Parent 2 0 R/MediaBox[0 0 ${width} ${height}]/Resources<</XObject<</P ${page + 2} 0 R>>>>/Contents ${page + 1} 0 R>>`)
            object(page + 1, `<</Length ${draw.length}>>\nstream\n${draw}\nendstream`)
            object(page + 2, `<</Type/XObject/Subtype/Image/Width ${w}/Height ${h}/ColorSpace/DeviceRGB/BitsPerComponent 8/Filter/DCTDecode/Length ${jpeg.length}>>\nstream\n`, jpeg, '\nendstream')
        })
        const table = length
        add(`xref\n0 ${starts.length}\n0000000000 65535 f \n${starts.slice(1).map((s) => `${String(s).padStart(10, '0')} 00000 n \n`).join('')}trailer\n<</Size ${starts.length}/Root 1 0 R>>\nstartxref\n${table}\n%%EOF\n`)
        const all = new Uint8Array(length)
        let at = 0
        for (const p of parts) { all.set(p, at); at += p.length }
        return all
    }
}
