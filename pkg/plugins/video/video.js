import { Failure } from 'blood'

/** The videos on screen, by the key the app seeks them by. */
const shown = new Map()

export default {
    seek({ name, seconds }) { shown.get(name)?.(seconds) },
    views: {
        player({ say }) {
        const files = this.files
        const video = Object.assign(document.createElement('video'), { playsInline: true })
        video.style.cssText = 'width:100%;height:100%;background:#000;display:block;'
        let source = '', playing = false, url = '', name = '', begin = 0, told = -1, speed = 1
        const problem = (code, words) => say({ failed: new Failure(code, words) })
        const jump = (seconds) => { if (video.readyState) video.currentTime = Math.max(0, seconds); else begin = seconds }
        video.onloadedmetadata = () => { say({ ready: Number.isFinite(video.duration) ? video.duration : 0 }); if (begin > 0) jump(begin) }
        video.onerror = () => problem('failed', /^https?:/.test(source) ? 'The video did not open. Check the connection and try again.' : video.error?.message || 'The video did not open.')
        video.onended = () => { playing = false; video.currentTime = 0; say('ended') }
        // A paused one says where it is once, when it has stopped or been moved.
        const clock = setInterval(() => { if (video.readyState && !video.seeking && (!video.paused || video.currentTime !== told)) say({ time: told = video.currentTime }) }, 500)
        const apply = () => { if (playing) video.play().catch((e) => { if (e.name === 'NotAllowedError') problem('denied', 'The browser starts sound only after a tap. A muted video may start by itself.') }); else video.pause() }
        return {
            element: video,
            update({ name: called, source: next, playing: play, controls, loops, muted, volume, speed: fast, from, fill }) {
                if (called !== name) { shown.delete(name); shown.set(name = called, jump) }
                video.volume = Math.max(0, Math.min(1, volume))
                // Only a change of the app's mind: the browser's own buttons have a speed too.
                const pace = Math.max(0.5, Math.min(2, fast))
                if (pace !== speed) video.playbackRate = video.defaultPlaybackRate = speed = pace
                video.controls = controls
                video.loop = loops
                video.muted = muted
                video.style.objectFit = fill ? 'cover' : 'contain'
                if (next !== source) {
                    source = next
                    playing = false
                    begin = from
                    told = -1
                    files.url(next).then((u) => { if (next !== source) return; URL.revokeObjectURL(url); video.src = url = u; apply() }, (e) => problem(e.code ?? 'failed', e.message))
                }
                // Only a change of the app's mind: the person may have used the buttons since.
                if (play !== playing) { playing = play; if (video.src) apply() }
            },
            gone() { if (shown.get(name) === jump) shown.delete(name); clearInterval(clock); video.pause(); video.removeAttribute('src'); URL.revokeObjectURL(url) },
        }
    },
    },
}
