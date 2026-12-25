import { Failure } from 'blood'

// A page has nothing that vouches for it. What a site has for this is passkeys and its own checks.
const none = () => { throw new Failure('unavailable', 'A web page cannot be attested.') }

export default {
    here: () => ({ here: 'noneHere' }),
    newKey: none, prove: none, sign: none, check: none,
}
