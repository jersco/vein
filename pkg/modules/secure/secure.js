// A browser has no keychain. The values are encrypted with a key the browser keeps and never shows, which protects them
// in a copy of the disk. Code that runs in this page can still read them: keep long-lived secrets on a server.
import { Failure } from 'blood'
export default (m) => {
    const kept = (mode, body) => m.files.store(mode, body, 'kept')
    let making
    const key = () => making ??= (async () => {
        if (!crypto.subtle) throw new Failure('unavailable', 'Keeping secrets needs a page on https.')
        const old = await kept('readonly', (s) => s.get('key'))
        if (old) return old
        const made = await crypto.subtle.generateKey({ name: 'AES-GCM', length: 256 }, false, ['encrypt', 'decrypt'])
        // Another tab may have been first.
        await kept('readwrite', (s) => { s.get('key').onsuccess = (e) => { if (!e.target.result) s.put(made, 'key') } })
        return kept('readonly', (s) => s.get('key'))
    })().catch((e) => { making = null; throw e })
    m.on('put', async (call) => {
        const name = call.args.text(), value = call.args.data(), iv = crypto.getRandomValues(new Uint8Array(12))
        const data = await crypto.subtle?.encrypt({ name: 'AES-GCM', iv }, await key(), value)
        await kept('readwrite', (s) => s.put({ iv, data }, `secret:${name}`))
        call.reply('kept', (w) => w.text(name))
    })
    m.on('get', async (call) => {
        const name = call.args.text(), found = await kept('readonly', (s) => s.get(`secret:${name}`))
        const value = found && new Uint8Array(await crypto.subtle.decrypt({ name: 'AES-GCM', iv: found.iv }, await key(), found.data))
        call.reply('value', (w) => { w.text(name).flag(value); if (value) w.data(value) })
    })
    m.on('seed', (call) => call.reply('seed', (w) => w.data(crypto.getRandomValues(new Uint8Array(32)))))
    m.on('remove', (call) => { const name = call.args.text(); return kept('readwrite', (s) => s.delete(`secret:${name}`)) })
}
