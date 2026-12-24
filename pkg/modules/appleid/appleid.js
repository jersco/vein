import { Failure } from 'blood'
// A site signs in with Apple on Apple's own page, which answers to a server: use `web.sign_in` with yours.
export default (m) => {
    m.on('here', (call) => call.reply('here', (w) => w.flag(false)))
    for (const name of ['sign_in', 'check']) m.on(name, () => { throw new Failure('unavailable', "Sign in with Apple is only on Apple's devices.") })
}
