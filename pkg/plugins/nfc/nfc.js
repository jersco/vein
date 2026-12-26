// Web NFC, which only Chrome on Android has.
import { Failure } from 'blood'

const none = new Uint8Array(0)
let waiting = null

const reader = () => {
    if (!globalThis.NDEFReader) throw new Failure('unavailable', 'This browser cannot reach NFC tags.')
    return new NDEFReader()
}
const why = (e) => new Failure(e.name === 'NotAllowedError' ? 'denied' : e.name === 'NotSupportedError' || e.name === 'NotReadableError' ? 'unavailable' : 'failed', e.message)

const begin = (answers) => {
    if (waiting) {
        waiting.stop.abort()
        waiting.answers.fail(new Failure('cancelled', 'Another tag was asked for.'))
        waiting.answers.end()
    }
    const mine = { answers, stop: new AbortController() }
    waiting = mine
    answers.onStop(() => { mine.stop.abort(); if (waiting === mine) waiting = null })
    return mine
}
const finish = (mine, done) => {
    if (waiting !== mine) return
    waiting = null
    done()
    mine.answers.end()
    mine.stop.abort()
}

const told = (r) => {
    const bytes = r.data ? new Uint8Array(r.data.buffer, r.data.byteOffset, r.data.byteLength).slice() : none
    if (r.recordType === 'text') return { kind: 'text', mime: '', text: new TextDecoder(r.encoding || 'utf-8').decode(bytes), bytes: none }
    if (r.recordType === 'url' || r.recordType === 'absolute-url') return { kind: 'link', mime: '', text: new TextDecoder().decode(bytes), bytes: none }
    return { kind: 'data', mime: r.mediaType ?? (r.recordType.includes(':') ? r.recordType : ''), text: '', bytes }
}
const made = (r) => r.kind === 'text' ? { recordType: 'text', data: r.text } : r.kind === 'link' ? { recordType: 'url', data: r.text } : { recordType: 'mime', mediaType: r.mime, data: r.bytes }

export default {
    here: () => ({ here: globalThis.NDEFReader ? 'yes' : 'noneHere' }),
    async read(_, answers) {
        const tags = reader()
        const mine = begin(answers)
        tags.onreading = ({ serialNumber, message }) => finish(mine, () => answers.send({ read: { id: serialNumber.replaceAll(':', ''), records: message.records.filter((r) => r.recordType !== 'empty').map(told), writable: true, room: 0 } }))
        tags.onreadingerror = () => finish(mine, () => answers.fail(new Failure('unavailable', 'This tag holds no NDEF records.')))
        try {
            await tags.scan({ signal: mine.stop.signal })
        } catch (e) {
            if (waiting === mine) { waiting = null; throw why(e) }
        }
    },
    async write({ records }, answers) {
        const tags = reader()
        if (!records.length) throw new Failure('failed', 'Give at least one record.')
        const mine = begin(answers)
        try {
            await tags.write({ records: records.map(made) }, { signal: mine.stop.signal })
            finish(mine, () => answers.send('written'))
        } catch (e) {
            if (waiting === mine) { waiting = null; throw why(e) }
        }
    },
}
