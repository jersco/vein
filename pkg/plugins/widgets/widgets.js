// Browsers have no widgets or Live Activities. The data is kept, so an app that reads back what it published works the same.
import { Failure } from 'blood'

const none = () => { throw new Failure('unavailable', 'A browser has no Live Activities.') }

export default {
    publish({ kind, data }) { localStorage.setItem(`blood:${this.config.bundle}:widget:${kind}`, data) },
    load({ kind }) { return { data: { kind, data: localStorage.getItem(`blood:${this.config.bundle}:widget:${kind}`) ?? '' } } },
    sharePicture() {},
    show: none,
    startTokens: none,
    finishActivity() {},
}
