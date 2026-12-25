import { Failure } from 'blood'

export default {
    // A browser has no scanner of its own.
    here: () => ({ here: false }),
    scan() { throw new Failure('unavailable', 'A browser cannot scan.') },
}
