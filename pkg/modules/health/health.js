import { Failure } from 'blood'

// A browser has no Health.
const none = () => { throw new Failure('unavailable', 'Health data is only on an iPhone.') }

export default {
    here: () => ({ here: false }),
    ask: none, today: none, daily: none, entries: none, latest: none, sleep: none, workouts: none, save: none, watch: none, shared: none,
}
