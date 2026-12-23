export default (m) => {
    m.view('player', ({ say }) => {
        const video = Object.assign(document.createElement('video'), { playsInline: true })
        video.style.cssText = 'width:100%;height:100%;background:#000;display:block;'
        let source = '', playing = false, url = ''
        const problem = (words) => say('problem', (w) => w.text(words))
        video.onloadedmetadata = () => say('ready', (w) => w.num(Number.isFinite(video.duration) ? video.duration : 0))
        video.onerror = () => problem(video.error?.message || 'The video did not open.')
        video.onended = () => { playing = false; video.currentTime = 0; say('ended') }
        const clock = setInterval(() => { if (!video.paused) say('time', (w) => w.num(video.currentTime)) }, 500)
        const apply = () => { if (playing) video.play().catch((e) => { if (e.name === 'NotAllowedError') problem('The browser starts sound only after a tap. A muted video may start by itself.') }); else video.pause() }
        return {
            element: video,
            update(r) {
                const next = r.text(), play = r.flag()
                video.controls = r.flag()
                video.loop = r.flag()
                video.muted = r.flag()
                video.style.objectFit = r.flag() ? 'cover' : 'contain'
                if (next !== source) {
                    source = next
                    playing = false
                    m.files.url(next).then((u) => { if (next !== source) return; URL.revokeObjectURL(url); video.src = url = u; apply() }, (e) => problem(e.message))
                }
                // Only a change of the app's mind: the person may have used the buttons since.
                if (play !== playing) { playing = play; if (video.src) apply() }
            },
            gone() { clearInterval(clock); video.pause(); video.removeAttribute('src'); URL.revokeObjectURL(url) },
        }
    })
}
