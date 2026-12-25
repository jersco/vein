import { Failure } from 'blood'

// A browser has no model of its own that a page can count on.
const none = () => { throw new Failure('unavailable', 'This device has no model to ask.') }

export default {
    here: () => ({ here: 'not_this_phone' }),
    ask: none,
    fill: none,
}
