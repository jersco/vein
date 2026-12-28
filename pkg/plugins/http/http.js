// The browser's own rules apply: a server on another address has to allow this page (CORS), and a page on https reaches only https.
import { Failure } from 'blood'

const sockets = new Map()

export default {
    async send({ request: { url: address, method, headers, body, timeout: seconds, saveTo: path, cookies } }, answers) {
        if (!URL.canParse(address)) throw new Failure('failed', `"${address}" is not a web address.`)
        const stop = new AbortController()
        let why = null
        const timer = seconds > 0 && setTimeout(() => { why = new Failure('unavailable', 'The request timed out.'); stop.abort() }, seconds * 1000)
        answers.onStop(() => { why = new Failure('cancelled', 'Cancelled.'); stop.abort() })
        try {
            const r = await fetch(address, { method, headers: headers.map((h) => [h.name, h.value]), body: body.length ? body : undefined, credentials: cookies ? 'include' : 'same-origin', signal: stop.signal })
            let got = new Uint8Array(0)
            if (path) {
                const all = Number(r.headers.get('content-length')), parts = []
                let done = 0
                if (r.body) for (const reader = r.body.getReader(); ;) {
                    const next = await reader.read()
                    if (next.done) break
                    parts.push(next.value)
                    done += next.value.length
                    if (all > 0) answers.send({ progress: Math.min(1, done / all) })
                }
                await this.files.write(path, new Blob(parts, { type: r.headers.get('content-type') ?? '' }))
            } else got = new Uint8Array(await r.arrayBuffer())
            if (why) throw why
            answers.send({ got: { status: r.status, headers: [...r.headers].map(([name, value]) => ({ name, value })), body: got } })
            answers.end()
        } catch (e) {
            throw why ?? (e instanceof TypeError ? new Failure('unavailable', `${new URL(address).host} did not answer, or does not allow this page to ask.`) : e)
        } finally { clearTimeout(timer) }
    },
    socket({ url: address, headers }, answers) {
        if (address.startsWith('/')) address = new URL(address, location.href).href.replace(/^http/, 'ws')
        if (!/^wss?:/.test(address)) throw new Failure('failed', 'A socket address starts with wss://.')
        if (headers.length) throw new Failure('unavailable', 'A browser does not let a page send headers with a web socket.')
        const socket = new WebSocket(address)
        let opened = false
        socket.binaryType = 'arraybuffer'
        sockets.set(answers.id, socket)
        const forget = () => sockets.delete(answers.id)
        answers.onStop(() => { socket.onclose = socket.onmessage = null; forget(); socket.close() })
        socket.onopen = () => { opened = true; answers.send('opened') }
        socket.onmessage = ({ data }) => answers.send(typeof data === 'string' ? { message: data } : { bytes: new Uint8Array(data) })
        socket.onclose = () => {
            forget()
            if (opened) answers.send('closed'); else answers.fail(new Failure('unavailable', `${new URL(address).host} did not answer.`))
            answers.end()
        }
    },
    write({ socket: id, words }) {
        const socket = sockets.get(id)
        if (socket?.readyState !== WebSocket.OPEN) throw new Failure('unavailable', 'The socket is not open.')
        socket.send(words)
    },
}
