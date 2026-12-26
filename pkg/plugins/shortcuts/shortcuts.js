import { Failure } from 'blood'

// A web page has no icon of its own to hold a list, unless it is installed, and then only one fixed when it is built.
export default {
    here: () => ({ here: 'noneHere' }),
    set() { throw new Failure('unavailable', 'A web page has no quick actions.') },
}
