// A real Better Auth server for `vein test betterauth`, on this computer only, with a database that is gone when it
// stops. Every person, key and provider in it is made up; nothing leaves the computer. run.sh starts it.
//   node server.mjs PORT expo|bearer     expo: the server an Expo app has (`expo()`); bearer: only `bearer()`
import http from 'node:http'
import { DatabaseSync } from 'node:sqlite'
import { betterAuth } from 'better-auth'
import { toNodeHandler } from 'better-auth/node'
import { bearer, emailOTP, genericOAuth, magicLink, twoFactor } from 'better-auth/plugins'
import { getMigrations } from 'better-auth/db/migration'
import { expo } from '@better-auth/expo'

const [port, mode] = [Number(process.argv[2] ?? 4599), process.argv[3] ?? 'expo']
const base = `http://localhost:${port}`
// What would have been emailed, read by the test. A person's mail is read once, so tests can run side by side.
let mail = []
const send = (kind, to, what) => { mail.push({ kind, to, ...what }) }

const options = {
    baseURL: base,
    secret: 'a-made-up-secret-of-this-test-server-only',
    database: new DatabaseSync(':memory:'),
    trustedOrigins: ['myapp://'],
    rateLimit: { enabled: false },
    logger: { level: 'error' },
    emailAndPassword: {
        enabled: true,
        sendResetPassword: async ({ user, url }) => send('reset', user.email, { url }),
    },
    socialProviders: {
        // Apple's part for a token from the phone: any token of "made-up" passes.
        apple: {
            clientId: 'made-up', clientSecret: 'made-up', appBundleIdentifier: 'made.up.app',
            verifyIdToken: async (token) => token === 'made-up-apple-token',
            getUserInfo: async () => ({ user: { id: 'apple-1', email: 'apple@example.test', name: 'Appa', emailVerified: true }, data: { sub: 'apple-1' } }),
        },
    },
    plugins: [
        mode === 'expo' ? expo() : bearer(),
        magicLink({ sendMagicLink: async ({ email, url }) => send('magic', email, { url }) }),
        emailOTP({ sendVerificationOTP: async ({ email, otp }) => send('code', email, { otp }) }),
        twoFactor({ skipVerificationOnEnable: true, otpOptions: { sendOTP: async ({ user, otp }) => send('second', user.email, { otp }) } }),
        // A provider whose page is nowhere: the test plays the browser and goes straight to the way back.
        genericOAuth({ config: [{
            providerId: 'fake', clientId: 'made-up', clientSecret: 'made-up',
            authorizationUrl: 'https://provider.example.test/authorize', tokenUrl: 'https://provider.example.test/token',
            getToken: async () => ({ accessToken: 'made-up' }),
            getUserInfo: async () => ({ id: 'social-1', email: 'social@example.test', name: 'Sid', emailVerified: true }),
        }] }),
    ],
}
await (await getMigrations(options)).runMigrations()
const server = betterAuth(options)
const auth = toNodeHandler(server)

http.createServer((q, r) => {
    if (q.url.startsWith('/test/mail?to=')) {
        const to = decodeURIComponent(q.url.slice('/test/mail?to='.length))
        r.end(JSON.stringify(mail.filter((m) => m.to === to))); mail = mail.filter((m) => m.to !== to)
        return
    }
    // The app's own server, beside Better Auth: it answers who the request is from, by Better Auth's session.
    if (q.url === '/api/me') {
        return server.api.getSession({ headers: new Headers(Object.entries(q.headers)) })
            .then((s) => { r.writeHead(s ? 200 : 401, { 'content-type': 'application/json' }); r.end(JSON.stringify({ email: s?.user.email ?? null })) })
    }
    auth(q, r)
}).listen(port, '127.0.0.1', () => console.log(`Better Auth (${mode}) on ${base}`))
