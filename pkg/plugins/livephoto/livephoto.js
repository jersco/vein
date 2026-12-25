import { Failure } from 'blood'

export default {
    // A browser's file picker hands over one file, and a Live Photo is two.
    here: () => ({ here: 'noneHere' }),
    pick() { throw new Failure('unavailable', 'A browser cannot pick a Live Photo.') },
    views: {
        photo() {
            const files = this.files
            const box = document.createElement('div'), picture = document.createElement('img'), video = Object.assign(document.createElement('video'), { muted: true, playsInline: true })
            box.style.cssText = 'width:100%;height:100%;position:relative;'
            picture.style.cssText = video.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;object-fit:cover;'
            video.style.display = 'none'
            box.append(picture, video)
            const move = () => { video.style.display = 'block'; video.currentTime = 0; video.play().catch(() => {}) }, rest = () => { video.pause(); video.style.display = 'none' }
            box.addEventListener('pointerdown', move)
            for (const name of ['pointerup', 'pointerleave', 'pointercancel']) box.addEventListener(name, rest)
            video.onended = rest
            let shown = '', urls = []
            const drop = () => { urls.forEach(URL.revokeObjectURL); urls = [] }
            return {
                element: box,
                update({ still, video: moving }) {
                    if (still + moving === shown) return
                    shown = still + moving
                    Promise.all([still, moving].map((p) => p ? files.url(p) : '')).then((u) => {
                        if (still + moving !== shown) return
                        drop()
                        urls = u.filter(Boolean)
                        picture.src = u[0]
                        video.src = u[1]
                    }, () => {})
                },
                gone() { rest(); drop() },
            }
        },
    },
}
