// The web's practice store, one thing after another: what pkg/plugins/store/store.js answers and tells.
import { readFileSync } from 'node:fs'
import assert from 'node:assert/strict'

const words = readFileSync(new URL('../store.js', import.meta.url), 'utf8')
    .replace("import { Failure } from 'blood'", 'class Failure extends Error { constructor(code, words) { super(words); this.code = code } }')
const { default: store } = await import(`data:text/javascript,${encodeURIComponent(words)}`)
const held = new Map()
globalThis.localStorage = { getItem: (k) => held.get(k) ?? null, setItem: (k, v) => held.set(k, v) }
// The person presses the button named here.
let press = 'Buy'
const element = () => ({ append() {}, remove() {}, showModal() { this.returnValue = press; this.onclose() }, close() {} })
globalThis.document = { createElement: element, body: { append() {} } }
const told = []
const app = () => ({ ...store, config: { bundle: 'a.b', store: [{ id: 'coins', price: 1, consumable: true }, { id: 'pro', price: 9 }] }, emit: (e) => told.push(e) })

assert.throws(() => app().buy({ id: 'coins' }), /store\.consumables/, 'a forgotten list stops before the question')
assert.deepEqual(app().consumables({ ids: ['coins'] }), { owned: [] })
assert.throws(() => app().buy({ id: 'pro' }) && app().consumables({ ids: ['pro'] }) && app().buy({ id: 'pro' }), /kept/)
app().consumables({ ids: ['coins'] })
const { paid } = await app().buy({ id: 'coins' })
assert.equal(paid.product, 'coins')
// The app is closed before it finishes: the same payment is told, and `buy` answers it without asking.
told.length = 0
app().consumables({ ids: ['coins'] })
assert.deepEqual(told, [{ paid }])
press = 'Cancel'
assert.deepEqual(app().buy({ id: 'coins' }), { paid })
assert.ok(!app().owned().owned.includes('coins'), 'what is used up is never owned')
assert.deepEqual(app().finish({ payment: paid.payment }), { finished: paid.payment })
assert.deepEqual(app().finish({ payment: paid.payment }), { finished: paid.payment }, 'finished twice is finished')
told.length = 0
app().consumables({ ids: ['coins'] })
assert.deepEqual(told, [])
console.log('✓ store rules, web')
