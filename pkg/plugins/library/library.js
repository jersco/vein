import { Failure } from 'blood'

// A page is never shown what is on the computer unless the person picks it: `photos.pick` does that.
const closed = () => { throw new Failure('unavailable', 'A browser does not show a page the photo library.') }

export default {
    async save({ path }) {
        const url = await this.files.url(path).catch(() => { throw new Failure('missing', `There is no file ${path}.`) })
        Object.assign(document.createElement('a'), { href: url, download: path.split('/').pop() }).click()
        setTimeout(() => URL.revokeObjectURL(url), 30000)
        return { saved: path }
    },
    here: () => ({ here: 'noneHere' }),
    // Nobody can let a page see the library: it is not the person's to give.
    access: () => ({ access: 'forbidden' }),
    ask: () => ({ access: 'forbidden' }),
    choose: closed,
    albums: closed,
    page: closed,
    copy: closed,
    delete: closed,
    favorite: closed,
    addTo: closed,
}
