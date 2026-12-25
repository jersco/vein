// A browser runs nothing for a page that is closed, so there is no schedule. A hidden tab goes on running: holding takes
// nothing, and transfers last as long as the page does.
import { Failure } from 'blood'
const running = new Map()

async function start(plugin, { name, url, file, method, headers, wifiOnly: _ }, up) {
    // A page cannot know what the network costs.
    const failed = (code, words) => plugin.emit({ transferFailed: { name, error: new Failure(code, words), job: 0 } })
    if (!URL.canParse(url)) throw new Failure('failed', `"${url}" is not a web address.`)
    const body = up ? await plugin.files.blob(file) : undefined
    running.get(name)?.abort()
    const stop = new AbortController()
    running.set(name, stop)
    // The call is over once it is under way: what comes of it is an event.
    ;(async () => {
        try {
            const r = await fetch(url, { method: method || (up ? 'POST' : 'GET'), headers: headers.map((h) => [h.name, h.value]), body, signal: stop.signal })
            if (!up && !r.ok) return failed('failed', `The server answered ${r.status}.`)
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
                    if (all > 0) plugin.emit({ progress: { name, value: Math.min(1, done / all) } })
                }
                await plugin.files.write(file, new Blob(parts, { type: r.headers.get('content-type') ?? '' }))
            }
            if (!stop.signal.aborted) plugin.emit({ transferred: { name, status: r.status, body: got, job: 0 } })
        } catch (e) {
            if (!stop.signal.aborted) failed('unavailable', e?.message || String(e))
        } finally {
            if (running.get(name) === stop) running.delete(name)
        }
    })()
}

export default {
    here: () => ({ here: 'noneHere' }),
    schedule() { throw new Failure('unavailable', 'A browser does not run a closed page on a schedule.') },
    unschedule() {},
    hold(_, answers) { answers.send('held') },
    download({ transfer }) { return start(this, transfer, false) },
    upload({ transfer }) { return start(this, transfer, true) },
    cancel({ name }) { running.get(name)?.abort(); running.delete(name) },
    transfers: () => ({ transfers: [...running.keys()].sort() }),
}
