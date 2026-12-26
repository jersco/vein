// A browser runs nothing for a page that is closed, so there is no schedule. A hidden tab goes on running: holding takes
// nothing.
import { Failure } from 'blood'

export default {
    here: () => ({ here: 'noneHere' }),
    schedule() { throw new Failure('unavailable', 'A browser does not run a closed page on a schedule.') },
    unschedule() {},
    hold(_, answers) { answers.send('held') },
}
