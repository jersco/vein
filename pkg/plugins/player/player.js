import { Failure } from 'blood'

let now = null
const session = () => navigator.mediaSession
const end = () => {
    if (!now) return
    const { answers, audio, timer, url, remote } = now
    now = null
    clearInterval(timer)
    audio.onplay = audio.onpause = audio.onended = audio.onerror = null
    audio.pause()
    if (!remote) URL.revokeObjectURL(url)
    answers.end()
    if (session()) { session().metadata = null; session().playbackState = 'none' }
}
const report = () => {
    if (!now) return
    const { answers, audio } = now, length = Number.isFinite(audio.duration) ? audio.duration : 0
    if (session()) {
        session().playbackState = audio.paused ? 'paused' : 'playing'
        if (length) try { session().setPositionState({ duration: length, position: Math.min(audio.currentTime, length), playbackRate: audio.playbackRate }) } catch {}
    }
    answers.send({ at: { seconds: audio.currentTime, length, playing: !audio.paused } })
}
const go = () => now?.audio.play().catch(() => report())
const button = (name, body) => { try { session()?.setActionHandler(name, body) } catch {} }
const jump = (seconds) => { now.audio.currentTime = Math.max(0, seconds); report() }
const within = (volume) => Math.max(0, Math.min(1, volume))

export default {
    async play({ track: { source, title, artist, album, artwork, from, speed, volume, loops, skips } }, answers) {
        const remote = /^https?:\/\//.test(source), url = remote ? source : await this.files.url(source)
        const picture = artwork ? await this.files.url(artwork).catch(() => null) : null
        end()
        const audio = new Audio(url)
        audio.defaultPlaybackRate = audio.playbackRate = Math.max(0.5, Math.min(2, speed))
        audio.volume = within(volume)
        audio.loop = loops
        if (from > 0) audio.currentTime = from
        now = { answers, audio, url, remote, timer: setInterval(report, 500) }
        audio.onplay = audio.onpause = report
        audio.onended = () => { end(); answers.send('ended') }
        audio.onerror = () => { end(); answers.fail(new Failure('failed', `${source} cannot be played.`)) }
        if (session()) session().metadata = new MediaMetadata({ title, artist, album, artwork: picture ? [{ src: picture }] : [] })
        button('play', go)
        button('pause', () => now?.audio.pause())
        button('seekto', (e) => { if (now) jump(e.seekTime) })
        button('nexttrack', skips ? () => now?.answers.send('next') : null)
        button('previoustrack', skips ? () => now?.answers.send('previous') : null)
        answers.onStop(end)
        if (!now) return
        try { await audio.play() } catch (e) {
            if (now?.answers !== answers) return
            end()
            throw e.name === 'NotAllowedError' ? new Failure('denied', 'The browser plays sound only after a tap.') : new Failure('failed', `${source} cannot be played.`)
        }
        report()
    },
    pause({ id }) { if (now?.answers.id === id) now.audio.pause() },
    resume({ id }) { if (now?.answers.id === id) go() },
    seek({ id, seconds }) { if (now?.answers.id === id) jump(seconds) },
    setSpeed({ id, speed }) {
        if (now?.answers.id !== id) return
        now.audio.defaultPlaybackRate = now.audio.playbackRate = Math.max(0.5, Math.min(2, speed))
        report()
    },
    setVolume({ id, volume }) { if (now?.answers.id === id) now.audio.volume = within(volume) },
    setLoops({ id, loops }) { if (now?.answers.id === id) now.audio.loop = loops },
}
