import { Failure } from 'blood'

// A page shows no other programs of this computer.
export default {
    watch() {},
    async go() { throw new Failure('unavailable', 'A page shows no other apps of this computer.') },
}
