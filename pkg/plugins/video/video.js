import { Failure } from 'blood'

export default {
    views: {
        player({ say }) {
        const files = this.files
        const video = Object.assign(document.createElement('video'), { playsInline: true })
        video.style.cssText = 'width:100%;height:100%;background:#000;display:block;'
        let source = '', playing = false, url = ''
        const problem = (code, words) => say({ failed: new Failure(code, words) })
        video.onloadedmetadata = () => say({ ready: Number.isFinite(video.duration) ? video.duration : 0 })
        video.onerror = () => problem('failed', video.error?.message || 'The video did not open.')
        video.onended = () => { playing = false; video.currentTime = 0; say('ended') }
        const clock = setInterval(() => { if (!video.paused) say({ time: video.currentTime }) }, 500)
        const apply = () => { if (playing) video.play().catch((e) => { if (e.name === 'NotAllowedError') problem('denied', 'The browser starts sound only after a tap. A muted video may start by itself.') }); else video.pause() }
        return {
            element: video,
            update({ source: next, playing: play, controls, loops, muted, fill }) {
                video.controls = controls
                video.loop = loops
                video.muted = muted
                video.style.objectFit = fill ? 'cover' : 'contain'
                if (next !== source) {
                    source = next
                    playing = false
                    files.url(next).then((u) => { if (next !== source) return; URL.revokeObjectURL(url); video.src = url = u; apply() }, (e) => problem(e.code ?? 'failed', e.message))
                }
                // Only a change of the app's mind: the person may have used the buttons since.
                if (play !== playing) { playing = play; if (video.src) apply() }
            },
            gone() { clearInterval(clock); video.pause(); video.removeAttribute('src'); URL.revokeObjectURL(url) },
        }
    },
    },
}
