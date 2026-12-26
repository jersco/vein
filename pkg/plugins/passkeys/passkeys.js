import { Failure } from 'blood'

// base64url without padding, which is how the standard writes bytes in JSON.
const written = (bytes) => btoa(String.fromCharCode(...new Uint8Array(bytes))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
const read = (text) => Uint8Array.from(atob(text.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0))
const listed = (list) => list?.map((c) => ({ ...c, id: read(c.id) }))

// Not every browser turns the standard's JSON into what it takes itself, so it is done here.
const creation = (o) => ({ ...o, challenge: read(o.challenge), user: { ...o.user, id: read(o.user.id) }, excludeCredentials: listed(o.excludeCredentials) })
const request = (o) => ({ ...o, challenge: read(o.challenge), allowCredentials: listed(o.allowCredentials) })

const answer = (credential, response) => JSON.stringify({
    id: credential.id, rawId: written(credential.rawId), type: credential.type,
    authenticatorAttachment: credential.authenticatorAttachment ?? undefined,
    response, clientExtensionResults: credential.getClientExtensionResults(),
})

function ask(options, how) {
    if (!window.PublicKeyCredential) throw new Failure('unavailable', 'This browser has no passkeys.')
    try { return how(JSON.parse(options)) } catch { throw new Failure('failed', 'The options are not what the standard describes.') }
}

// The browser says "not allowed" both when the person says no and when nothing happens in time.
const why = (e) => (e instanceof Failure ? e : new Failure(e.name === 'NotAllowedError' ? 'cancelled' : 'failed', e.message))

export default {
    here: () => ({ here: window.PublicKeyCredential ? 'yes' : 'noneHere' }),
    async create({ options }) {
        try {
            const c = await navigator.credentials.create({ publicKey: ask(options, creation) })
            const r = c.response
            return { made: answer(c, { clientDataJSON: written(r.clientDataJSON), attestationObject: written(r.attestationObject), transports: r.getTransports?.() ?? [] }) }
        } catch (e) { throw why(e) }
    },
    async signIn({ options }) {
        try {
            const c = await navigator.credentials.get({ publicKey: ask(options, request) })
            const r = c.response
            return { signedIn: answer(c, { clientDataJSON: written(r.clientDataJSON), authenticatorData: written(r.authenticatorData), signature: written(r.signature), userHandle: r.userHandle ? written(r.userHandle) : undefined }) }
        } catch (e) { throw why(e) }
    },
}
