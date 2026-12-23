import { Failure } from 'blood'
export default (m) => {
    m.on('here', (call) => call.reply('here', (w) => w.flag(false)))
    for (const f of ['ask', 'today', 'daily', 'entries', 'latest', 'sleep', 'workouts', 'save', 'watch']) m.on(f, () => { throw new Failure('unavailable', 'Health data is only on an iPhone.') })
}
