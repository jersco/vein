import { Failure } from 'blood'

// A web page has no place in a phone's search. What search engines find of it is the site's business.
const none = () => { throw new Failure('unavailable', 'A web page cannot put things in the phone’s search.') }

export default {
    here: () => ({ here: 'noneHere' }),
    add: none,
    remove: none,
    clear: none,
}
