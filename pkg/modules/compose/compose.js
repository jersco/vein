import { Failure } from 'blood'
// A browser has links that open the person's mail or messaging app, and nothing more: no files go with them.
export default (m) => {
    const open = (call, url) => {
        Object.assign(document.createElement('a'), { href: url }).click()
        call.reply('done', (w) => w.int(3))
    }
    const list = (a) => a.list(() => a.text())
    const query = (pairs) => pairs.filter(([, v]) => v).map(([k, v]) => `${k}=${encodeURIComponent(v)}`).join('&')
    m.on('here', (call) => call.reply('can', (w) => w.flag(true).flag(matchMedia('(pointer: coarse)').matches)))
    m.on('mail', (call) => {
        const a = call.args
        const to = list(a), cc = list(a), bcc = list(a), subject = a.text(), body = a.text(), html = a.flag(), files = list(a)
        if (files.length) throw new Failure('unavailable', 'A browser cannot attach files to an email.')
        const plain = html ? new DOMParser().parseFromString(body, 'text/html').body.textContent : body
        open(call, `mailto:${to.map(encodeURIComponent).join(',')}?${query([['cc', cc.join(',')], ['bcc', bcc.join(',')], ['subject', subject], ['body', plain]])}`)
    })
    m.on('message', (call) => {
        const a = call.args
        const to = list(a), body = a.text(), files = list(a)
        if (files.length) throw new Failure('unavailable', 'A browser cannot put files in a message.')
        open(call, `sms:${to.map(encodeURIComponent).join(',')}?${query([['body', body]])}`)
    })
}
