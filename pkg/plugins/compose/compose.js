import { Failure } from 'blood'

// A browser has links that open the person's mail or messaging app, and nothing more: no files go with them.
const open = (url) => {
    Object.assign(document.createElement('a'), { href: url }).click()
    return { done: 'unknown' }
}
const query = (pairs) => pairs.filter(([, v]) => v).map(([k, v]) => `${k}=${encodeURIComponent(v)}`).join('&')
const people = (all) => all.map(encodeURIComponent).join(',')

export default {
    here: () => ({ here: { mail: 'yes', message: matchMedia('(pointer: coarse)').matches ? 'yes' : 'noneHere' } }),
    mail({ mail: { to, cc, bcc, subject, body, html, files } }) {
        if (files.length) throw new Failure('unavailable', 'A browser cannot attach files to an email.')
        const plain = html ? new DOMParser().parseFromString(body, 'text/html').body.textContent : body
        return open(`mailto:${people(to)}?${query([['cc', cc.join(',')], ['bcc', bcc.join(',')], ['subject', subject], ['body', plain]])}`)
    },
    message({ message: { to, body, files } }) {
        if (files.length) throw new Failure('unavailable', 'A browser cannot put files in a message.')
        return open(`sms:${people(to)}?${query([['body', body]])}`)
    },
}
