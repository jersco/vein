// The browser's own rules apply: a server on another address has to allow this page (CORS), and a page on https reaches only https.
import { Failure } from 'blood'
export default (m) => {
    const sockets = new Map()
    m.on('send', async (call) => {
        const a = call.args, address = a.text()
        if (!URL.canParse(address)) throw new Failure('failed', `"${address}" is not a web address.`)
        const method = a.text(), body = a.data(), seconds = a.num(), path = a.text(), headers = a.list(() => [a.text(), a.text()]), stop = new AbortController()
        let why = null
        const timer = seconds > 0 && setTimeout(() => { why = new Failure('unavailable', 'The request timed out.'); stop.abort() }, seconds * 1000)
        call.onStop = () => { why = new Failure('cancelled', 'Cancelled.'); stop.abort() }
        try {
            const r = await fetch(address, { method, headers, body: body.length ? body : undefined, signal: stop.signal })
            let got = new Uint8Array(0)
            if (path) {
                const all = Number(r.headers.get('content-length')), parts = []
                let done = 0
                if (r.body) for (const reader = r.body.getReader(); ;) {
                    const next = await reader.read()
                    if (next.done) break
                    parts.push(next.value)
                    done += next.value.length
                    if (all > 0) call.reply('progress', (w) => w.num(Math.min(1, done / all)))
                }
                await m.files.write(path, new Blob(parts, { type: r.headers.get('content-type') ?? '' }))
            } else got = new Uint8Array(await r.arrayBuffer())
            if (why) throw why
            call.onStop = null
            call.reply('got', (w) => w.int(r.status).list([...r.headers], (w, [k, v]) => w.text(k).text(v)).data(got))
        } catch (e) {
            call.onStop = null
            throw why ?? (e instanceof TypeError ? new Failure('unavailable', `${new URL(address).host} did not answer, or does not allow this page to ask.`) : e)
        } finally { clearTimeout(timer) }
    })
    m.on('socket', (call) => {
        const address = call.args.text()
        if (!/^wss?:/.test(address)) throw new Failure('failed', 'A socket address starts with wss://.')
        if (call.args.list(() => [call.args.text(), call.args.text()]).length) throw new Failure('unavailable', 'A browser does not let a page send headers with a web socket.')
        const socket = new WebSocket(address)
        let opened = false
        socket.binaryType = 'arraybuffer'
        sockets.set(call.id, socket)
        const forget = () => { sockets.delete(call.id); call.onStop = null }
        call.onStop = () => { socket.onclose = socket.onmessage = null; forget(); socket.close() }
        socket.onopen = () => { opened = true; call.reply('opened') }
        socket.onmessage = ({ data }) => typeof data === 'string' ? call.reply('message', (w) => w.text(data)) : call.reply('bytes', (w) => w.data(new Uint8Array(data)))
        socket.onclose = () => { forget(); if (opened) call.reply('closed'); else call.fail('unavailable', `${new URL(address).host} did not answer.`) }
    })
    m.on('say', (call) => {
        const socket = sockets.get(BigInt.asUintN(64, call.args.big()))
        if (socket?.readyState !== WebSocket.OPEN) throw new Failure('unavailable', 'The socket is not open.')
        socket.send(call.args.text())
    })
}
