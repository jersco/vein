import { Failure } from 'blood'
// Browsers check a face or a finger only for passkeys, which a server has to verify. Anything less could be skipped by the person.
export default (m) => {
    m.on('ask', () => { throw new Failure('unavailable', 'A browser cannot check who you are without a server. Use a passkey.') })
    m.on('kind', (call) => call.reply('kind', (w) => w.text('')))
}
