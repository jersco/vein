// A browser has no keychain. The values are encrypted with a key the browser keeps and never shows, which protects them
// in a copy of the disk. Code that runs in this page can still read them: keep long-lived secrets on a server.
import { Failure } from 'blood'

const kept = (files, mode, body) => files.store(mode, body, 'kept')
let making
const key = (files) => making ??= (async () => {
    if (!crypto.subtle) throw new Failure('unavailable', 'Keeping secrets needs a page on https.')
    const old = await kept(files, 'readonly', (s) => s.get('key'))
    if (old) return old
    const made = await crypto.subtle.generateKey({ name: 'AES-GCM', length: 256 }, false, ['encrypt', 'decrypt'])
    // Another tab may have been first.
    await kept(files, 'readwrite', (s) => { s.get('key').onsuccess = (e) => { if (!e.target.result) s.put(made, 'key') } })
    return kept(files, 'readonly', (s) => s.get('key'))
})().catch((e) => { making = null; throw e })

export default {
    async put({ key: name, value }) {
        const iv = crypto.getRandomValues(new Uint8Array(12))
        const data = await crypto.subtle?.encrypt({ name: 'AES-GCM', iv }, await key(this.files), new TextEncoder().encode(value))
        await kept(this.files, 'readwrite', (s) => s.put({ iv, data }, `secret:${name}`))
        return { kept: name }
    },
    async get({ key: name }) {
        const found = await kept(this.files, 'readonly', (s) => s.get(`secret:${name}`))
        const value = found ? new TextDecoder().decode(await crypto.subtle.decrypt({ name: 'AES-GCM', iv: found.iv }, await key(this.files), found.data)) : null
        return { value: { key: name, value } }
    },
    putLocked() { throw new Failure('unavailable', 'A browser cannot lock a secret behind your face or finger.') },
    getLocked() { throw new Failure('unavailable', 'A browser cannot lock a secret behind your face or finger.') },
    remove({ key: name }) { return kept(this.files, 'readwrite', (s) => s.delete(`secret:${name}`)) },
    seed: () => ({ seed: { seed: crypto.getRandomValues(new Uint8Array(32)) } }),
}
