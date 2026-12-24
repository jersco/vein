import { Failure } from 'blood'
export default (m) => {
    let track = null
    const session = navigator.mediaSession
    const end = () => {
        if (!track) return
        const { call, audio, timer, url, remote } = track
        track = null
        clearInterval(timer)
        audio.onplay = audio.onpause = audio.onended = audio.onerror = null
        audio.pause()
        if (!remote) URL.revokeObjectURL(url)
        call.onStop = null
        if (session) { session.metadata = null; session.playbackState = 'none' }
    }
    const report = () => {
        if (!track) return
        const { call, audio } = track, length = Number.isFinite(audio.duration) ? audio.duration : 0
        if (session) {
            session.playbackState = audio.paused ? 'paused' : 'playing'
            if (length) try { session.setPositionState({ duration: length, position: Math.min(audio.currentTime, length), playbackRate: audio.playbackRate }) } catch {}
        }
        call.reply('at', (w) => w.num(audio.currentTime).num(length).flag(!audio.paused))
    }
    const go = () => track?.audio.play().catch(() => report())
    const button = (name, body) => { try { session?.setActionHandler(name, body) } catch {} }

    m.on('play', async (call) => {
        const source = call.args.text(), title = call.args.text(), artist = call.args.text(), album = call.args.text(), artwork = call.args.text()
        const from = call.args.num(), speed = Math.max(0.5, Math.min(2, call.args.num())), skips = call.args.flag()
        const remote = /^https?:\/\//.test(source), url = remote ? source : await m.files.url(source)
        const picture = artwork ? await m.files.url(artwork).catch(() => null) : null
        end()
        const audio = new Audio(url)
        audio.defaultPlaybackRate = audio.playbackRate = speed
        if (from > 0) audio.currentTime = from
        track = { call, audio, url, remote, timer: setInterval(report, 500) }
        call.onStop = end
        audio.onplay = audio.onpause = report
        audio.onended = () => { end(); call.reply('finished') }
        audio.onerror = () => { end(); call.fail('failed', `${source} cannot be played.`) }
        if (session) session.metadata = new MediaMetadata({ title, artist, album, artwork: picture ? [{ src: picture }] : [] })
        button('play', go)
        button('pause', () => track?.audio.pause())
        button('seekto', (e) => { if (track) { track.audio.currentTime = e.seekTime; report() } })
        button('nexttrack', skips ? () => track?.call.reply('next') : null)
        button('previoustrack', skips ? () => track?.call.reply('previous') : null)
        try { await audio.play() } catch (e) {
            if (track?.call !== call) return
            end()
            throw e.name === 'NotAllowedError' ? new Failure('denied', 'The browser plays sound only after a tap.') : new Failure('failed', `${source} cannot be played.`)
        }
        report()
    })
    const mine = (call) => track && BigInt.asUintN(64, call.args.big()) === track.call.id
    m.on('pause', (call) => { if (mine(call)) track.audio.pause() })
    m.on('go', (call) => { if (mine(call)) go() })
    m.on('seek', (call) => { if (mine(call)) { track.audio.currentTime = Math.max(0, call.args.num()); report() } })
    m.on('speed', (call) => { if (mine(call)) { track.audio.defaultPlaybackRate = track.audio.playbackRate = Math.max(0.5, Math.min(2, call.args.num())); report() } })
}
