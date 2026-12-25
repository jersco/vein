import { Failure } from 'blood'

// A site signs in with Apple on Apple's own page, which answers to a server: use `web.sign_in` with yours.
const no = () => { throw new Failure('unavailable', "Sign in with Apple is only on Apple's devices.") }

export default {
    here: () => ({ here: 'noneHere' }),
    signIn: no,
    check: no,
}
