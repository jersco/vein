// A browser runs nothing for a page that is closed, so there is no schedule. A hidden tab goes on running: holding takes
// nothing, and transfers last as long as the page does.
import { Failure } from 'blood'
export default (m) => {
    const running = new Map()
    m.on('here', (call) => call.reply('here', (w) => w.flag(false)))
    m.on('schedule', () => { throw new Failure('unavailable', 'A browser does not run a closed page on a schedule.') })
    m.on('unschedule', () => {})
    m.on('hold', (call) => { call.onStop = () => {}; call.reply('held') })
    const failed = (name, code, words) => m.emit('transfer_failed', (w) => w.text(name).text(code).text(words).int(0))
    const start = (up) => async (call) => {
        const a = call.args, name = a.text(), address = a.text(), file = a.text(), method = a.text()
        a.flag() // a page cannot know what the network costs
        const headers = a.list(() => [a.text(), a.text()])
        if (!URL.canParse(address)) throw new Failure('failed', `"${address}" is not a web address.`)
        const body = up ? await m.files.blob(file) : undefined
        running.get(name)?.abort()
        const stop = new AbortController()
        running.set(name, stop)
        try {
            const r = await fetch(address, { method: method || (up ? 'POST' : 'GET'), headers, body, signal: stop.signal })
            if (!up && !r.ok) return failed(name, 'failed', `The server answered ${r.status}.`)
            let got = new Uint8Array(0)
            if (up) got = new Uint8Array(await r.arrayBuffer())
            else {
                const all = Number(r.headers.get('content-length')), parts = []
                let done = 0
                if (r.body) for (const reader = r.body.getReader(); ;) {
                    const next = await reader.read()
                    if (next.done) break
                    parts.push(next.value)
                    done += next.value.length
                    if (all > 0) m.emit('progress', (w) => w.text(name).num(Math.min(1, done / all)))
                }
                await m.files.write(file, new Blob(parts, { type: r.headers.get('content-type') ?? '' }))
            }
            if (!stop.signal.aborted) m.emit('finished', (w) => w.text(name).int(r.status).data(got).int(0))
        } catch (e) {
            if (!stop.signal.aborted) failed(name, 'unavailable', e?.message || String(e))
        } finally {
            if (running.get(name) === stop) running.delete(name)
        }
    }
    m.on('download', start(false))
    m.on('upload', start(true))
    m.on('cancel', (call) => { const name = call.args.text(); running.get(name)?.abort(); running.delete(name) })
    m.on('transfers', (call) => call.reply('transfers', (w) => w.list([...running.keys()].sort(), (w, name) => w.text(name))))
}
