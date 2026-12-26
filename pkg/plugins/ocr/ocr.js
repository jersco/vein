import { Failure } from 'blood'

export default {
    // A browser has nothing that reads the words in a picture.
    here: () => ({ here: 'noneHere' }),
    read() { throw new Failure('unavailable', 'A browser cannot read the words in a picture.') },
}
