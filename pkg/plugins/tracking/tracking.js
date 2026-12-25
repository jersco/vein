import { Failure } from 'blood'

// A browser asks about this itself, or not at all.
const none = () => { throw new Failure('unavailable', "Only Apple's devices ask about tracking.") }

export default {
    here: () => ({ here: 'noneHere' }),
    access: none, ask: none, advertisingId: none,
}
