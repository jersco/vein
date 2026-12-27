// The browser's host sends a failure with the kit's own code, and "" for one that had none.
import assert from 'node:assert/strict'
import { Failure, Native, Reader } from '../../pkg/ui/ext/web/native.js'

const heard = []
const hears = (...[, , , , bytes]) => {
    const r = new Reader(bytes)
    r.text()
    r.text()
    if (!r.flag()) heard.push([r.text(), r.text(), r.text()])
    return true
}
globalThis.addEventListener = () => {}
globalThis.document = { addEventListener: () => {} }
globalThis.location = new URL('https://example.com/')
const kit = (m) => {
    m.on('pay', (call) => call.fail(new Failure('failed', 'The card was declined.', 'card_declined')))
    m.on('ask', () => { throw new Failure('denied', 'No.') })
}
const native = new Native({ config: {}, send: hears }, { kit })
native.start()
await native.run(1n, 'kit.pay', new Uint8Array(0))
await native.run(2n, 'kit.ask', new Uint8Array(0))
assert.deepEqual(heard, [['failed', 'The card was declined.', 'card_declined'], ['denied', 'No.', '']])
console.log("✓ browser: a failure carries the kit's code")
