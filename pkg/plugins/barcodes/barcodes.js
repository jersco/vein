import { Failure } from 'blood'
import { codeReader } from '../zxing/web/reader.js'

export default {
    async read({ path }) {
        const bytes = await this.files.read(path).catch(() => { throw new Failure('missing', `There is no file ${path}.`) })
        // The way up the camera meant.
        const picture = await createImageBitmap(new Blob([bytes])).catch(() => { throw new Failure('failed', 'That picture can’t be read.') })
        const reader = await codeReader().catch(() => { throw new Failure('unavailable', 'The reader for codes could not be loaded.') })
        try { return { codes: await reader.all(picture) } }
        finally {
            reader.close()
            picture.close()
        }
    },
}
