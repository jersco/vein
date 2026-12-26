// Web Bluetooth, which Chrome and Edge have and Safari and Firefox do not. A page cannot listen for devices: the browser
// shows a list of its own, and the person picks one.
import { Failure } from 'blood'

const devices = new Map()
const links = new Map()

const radio = () => {
    if (!navigator.bluetooth) throw new Failure('unavailable', 'This browser has no Bluetooth.')
    return navigator.bluetooth
}
const why = (e) => e instanceof Failure ? e : new Failure(e.name === 'SecurityError' || e.name === 'NotAllowedError' ? 'denied' : e.name === 'NotSupportedError' ? 'unavailable' : 'failed', e.message)

async function device(id) {
    const known = devices.get(id) ?? (await radio().getDevices?.() ?? []).find((d) => d.id === id)
    if (!known) throw new Failure('missing', `There is no device ${id}. Scan for it again.`)
    devices.set(id, known)
    return known
}

const find = (id, service, characteristic) => {
    const link = links.get(id)
    if (!link) throw new Failure('failed', 'Not connected to the device. Call connect first.')
    const found = link.values.get(`${service} ${characteristic}`)
    if (!found) throw new Failure('missing', 'The device has no such characteristic.')
    return { link, found }
}
const bytesOf = (view) => new Uint8Array(view.buffer, view.byteOffset, view.byteLength).slice()

// A browser has no question beforehand: its list of devices is where the person chooses.
const listed = () => {
    if (!navigator.bluetooth) throw new Failure('unavailable', 'This browser does not reach Bluetooth devices.')
    return { access: 'allowed' }
}

export default {
    here: () => ({ here: navigator.bluetooth ? 'yes' : 'noneHere' }),
    access: listed,
    ask: listed,
    async scan({ services }, answers) {
        let device
        try {
            device = await radio().requestDevice(services.length ? { filters: services.map((s) => ({ services: [s] })) } : { acceptAllDevices: true })
        } catch (e) {
            throw e.name === 'NotFoundError' ? new Failure('cancelled', 'No device was picked.') : why(e)
        }
        devices.set(device.id, device)
        answers.send({ found: { id: device.id, name: device.name ?? '', signal: 0, services } })
        answers.end()
    },
    async connect({ id }) {
        const found = await device(id)
        let link = links.get(id)
        if (!link) {
            let timer
            try {
                const late = new Promise((_, fail) => { timer = setTimeout(() => { found.gatt.disconnect(); fail(new Failure('failed', 'The device did not answer.')) }, 15000) })
                await Promise.race([found.gatt.connect(), late])
                const values = new Map(), all = []
                const services = await found.gatt.getPrimaryServices().catch((e) => { if (e.name === 'NotFoundError') return []; throw e })
                for (const service of services) for (const c of await service.getCharacteristics()) {
                    const p = c.properties
                    values.set(`${service.uuid} ${c.uuid}`, c)
                    all.push({ service: service.uuid, id: c.uuid, read: p.read, write: p.write || p.writeWithoutResponse, watch: p.notify || p.indicate })
                }
                link = { values, all, watches: new Map(), asked: false }
                links.set(id, link)
                found.addEventListener('gattserverdisconnected', () => {
                    links.delete(id)
                    for (const set of link.watches.values()) for (const w of set) w.end()
                    if (!link.asked) this.emit({ disconnected: id })
                }, { once: true })
            } catch (e) {
                throw why(e)
            } finally { clearTimeout(timer) }
        }
        return { connected: { id, characteristics: link.all } }
    },
    async disconnect({ id }) {
        const link = links.get(id)
        if (link) link.asked = true
        devices.get(id)?.gatt.disconnect()
        return { disconnected: id }
    },
    async read({ id, service, characteristic }) {
        const { found } = find(id, service, characteristic)
        if (!found.properties.read) throw new Failure('unavailable', 'This characteristic cannot be read.')
        try {
            return { value: { id, service, characteristic, bytes: bytesOf(await found.readValue()) } }
        } catch (e) { throw why(e) }
    },
    async write({ id, service, characteristic, bytes, confirm }) {
        const { found } = find(id, service, characteristic)
        if (confirm && !found.properties.write) throw new Failure('unavailable', 'This characteristic takes no write that is confirmed: pass confirm: false.')
        if (!confirm && !found.properties.writeWithoutResponse) throw new Failure('unavailable', 'This characteristic only takes writes that are confirmed.')
        try {
            await (confirm ? found.writeValueWithResponse(bytes) : found.writeValueWithoutResponse(bytes))
        } catch (e) { throw why(e) }
        return { written: { id, service, characteristic } }
    },
    async watch({ id, service, characteristic }, answers) {
        const { link, found } = find(id, service, characteristic)
        if (!found.properties.notify && !found.properties.indicate) throw new Failure('unavailable', 'This characteristic does not send changes.')
        const key = `${service} ${characteristic}`
        const set = link.watches.get(key) ?? new Set()
        link.watches.set(key, set)
        set.add(answers)
        const hear = () => answers.send({ value: { id, service, characteristic, bytes: bytesOf(found.value) } })
        found.addEventListener('characteristicvaluechanged', hear)
        answers.onStop(() => {
            found.removeEventListener('characteristicvaluechanged', hear)
            set.delete(answers)
            if (!set.size && links.get(id) === link) found.stopNotifications().catch(() => {})
        })
        try { await found.startNotifications() } catch (e) { throw why(e) }
    },
}
