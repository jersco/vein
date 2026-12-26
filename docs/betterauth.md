# Accounts with Better Auth

`vein add betterauth` is the client of [Better Auth](https://better-auth.com) for your app: accounts on your own server,
with the words Better Auth uses. It works with the server you have. On iPhone, Android and the Mac the session is kept in
the keychain or keystore; on the web it is the browser's own cookie. It is written in Blood alone: no native code of its
own.

## The server

Nothing changes on a server that already serves an Expo app. For one that does not:

```ts
import { betterAuth } from "better-auth"
import { expo } from "@better-auth/expo"

export const auth = betterAuth({
    // …your database and providers
    emailAndPassword: { enabled: true },
    trustedOrigins: ["myapp://"],   // your app's scheme, from app.json
    plugins: [expo()],
})
```

`bearer()` in place of `expo()` works for passwords, email codes, providers' tokens and two-factor. Signing in on a
provider's web page and magic links need `expo()`, which brings the session back into the app. The two can stand side by
side.

A web app also needs its own address in `trustedOrigins`, and, when the server is on another host, CORS headers from your
server framework: `Access-Control-Allow-Origin` with exactly that address and `Access-Control-Allow-Credentials: true`.
Put the two on one site (`app.example.com` and `api.example.com`): browsers hold back cookies of another site.

## The app

The scheme is your app's own, which links and sign-in pages come back to. Name it in `app.json`:
`"links": ["myapp"]`.

```blood
pub enum Msg { Start, Auth(betterauth.Step), Email(str), Password(str), SignIn, SignOut }

pub struct App {
    auth: betterauth.Auth = betterauth.client("https://api.example.com", "myapp")
    email: str = ""
    password: str = ""
    refused: str = ""
}

// in `App.heard`: what the client hears goes back to it
if native.life(mut r) is .Some(.Started) { return .Some(.Start) }
if s.auth.heard(mut r) is .Some(step) { return .Some(.Auth(step)) }

// in `App.update`
.Start => s.auth.start(mut cmds)
.Email(x) => s.email = x.clone()
.Password(x) => s.password = x.clone()
.SignIn => s.auth.sign_in(mut cmds, s.email, s.password)
.SignOut => s.auth.sign_out(mut cmds)
.Auth(step) => if s.auth.take(step, mut cmds) is .Some(e) {
    match e {
        .Session(_) => { s.password = ""; s.refused = "" }
        .Failed(why) => if why.code != "cancelled" { s.refused = why.words.clone() }
        _ => ()
    }
}

// in `App.screen`
if s.auth.loading() {
    vein.skeleton_row(mut v, e, "wait")
} else if s.auth.user() is .Some(user) {
    vein.text(mut v, e, "who", user.email, .Body, .Primary)
    vein.button(mut v, e, "out", "Sign out", .SignOut)
} else {
    vein.field(mut v, e, "email", vein.FieldOptions { hint: "Email", holds: .Email }, s.email) { move x => .Email(move x) }
    vein.field(mut v, e, "password", vein.FieldOptions { hint: "Password", holds: .Password }, s.password) { move x => .Password(move x) }
    vein.button(mut v, e, "in", "Sign in", .SignIn, vein.ButtonSpec { sends: .Go })
    if s.refused != "" { vein.text(mut v, e, "refused", s.refused, .Footnote, .Secondary) }
}
```

`start` gives the session kept from last time at once, without a network, and then asks the server whether it still
holds. `refresh` asks again. A session that has ended arrives as `.Session(.None)`. The client keeps itself: leave it out
of what `App.save` keeps.

## The ways to sign in

| Call | Answered with | Server plugin |
|---|---|---|
| `sign_up(cmds, email, password, name)` | `.Session`, or `.Done` when the email has to be verified first | `emailAndPassword` |
| `sign_in(cmds, email, password)` | `.Session` or `.TwoFactor` | `emailAndPassword` |
| `social(cmds, "google")` | `.Session` | the provider, and `expo()` |
| `id_token(cmds, "apple", token, nonce)` | `.Session` | the provider |
| `magic_link(cmds, email)` | `.Sent`, then `.Session` when the link is opened | `magicLink`, and `expo()` |
| `send_email_otp(cmds, email)`, then `email_otp(cmds, email, otp)` | `.Sent`, `.Session` | `emailOTP` |
| `request_password_reset(cmds, email)` | `.Sent`, then `.ResetPassword(token)` when the link is opened | `emailAndPassword` with `sendResetPassword` |
| `reset_password(cmds, token, new_password)` | `.Done` | |
| `sign_out(cmds)` | `.Session(.None)` | |

Every refusal is `.Failed`, with Better Auth's message in `words` and its code, such as "INVALID_EMAIL_OR_PASSWORD", in
`their_code`.

A link in an email opens your app by its scheme, and counts only if it answers something this app asked for on this
device. A link someone else made cannot sign your app in to an account of theirs.

### Apple and Google

Where the app gets a token from the provider itself, `id_token` signs in with it. With [Sign in with
Apple](device.md#signing-in) on iPhone, iPad and Mac:

```blood
.Apple => { let _ = appleid.sign_in(mut cmds, appleid.Wanted { nonce: s.nonce }) }
.AppleSaid(e) => if e is .SignedIn(person) { s.auth.id_token(mut cmds, "apple", person.token, s.nonce) }
```

`nonce` is a random string made for this one sign-in, such as `Dice.secret` of [`secure`](device.md). The server's `apple`
provider needs your bundle id as `appBundleIdentifier`. Elsewhere, and for Google, `social` opens the provider's page.

### Two-factor

After `.TwoFactor(methods)`, ask for the code and give it with `verify_two_factor(cmds, .Totp(code))`, `.Otp(code)` after
`send_two_factor_otp(cmds)`, or `.BackupCode(code)`. `trust: true` asks no more on this device for a while. Turning it on
is `post(cmds, "/two-factor/enable", …)`.

### Passkeys

With `vein add passkeys` and [its two files on your site](device.md#signing-in), and the `passkey` plugin on the server:

```blood
.UsePasskey => s.auth.passkey_options(mut cmds)          // to make one while signed in: adding: true
.Auth(step) => // …  .Passkey(options) => { let _ = passkeys.sign_in(mut cmds, options) }  // or passkeys.create
.Keys(e) => match e {
    .SignedIn(json) => s.auth.passkey(mut cmds, json)
    .Made(json) => s.auth.passkey(mut cmds, json)
    _ => ()
}
```

The server has to accept where each app comes from: `passkey({ rpID: "example.com", origin: ["https://example.com",
"android:apk-key-hash:…"] })`.

## Your own server, and other plugins

`send_to_server` sends a request of yours with the session, and answers `.Answer` by the number it returned:

```blood
.Load => s.asked = s.auth.send_to_server(mut cmds, http.Request { url: "/api/notes" })
.Auth(step) => // …  .Answer { id, response } => if id == s.asked { s.notes = response.text() }
```

It goes to the server of the client and nowhere else: a path there, or a whole address that begins with it. Anything else
is refused, with the code "denied", and a redirect to another host does not take the session along.

For an endpoint of a plugin this client has no call for, `fetch` reads and `post` sends: `fetch(cmds,
"/organization/list")`, `post(cmds, "/organization/create", NewTeam { name, slug })`. After an endpoint that signs in,
such as the `username` plugin's, call `refresh`.

## In a test

No server and no network:

```blood
test "signing in" {
    let p = testing.phone<notes.Msg>()
    let app = notes.App { system: p.system }
    p.fake("secure.get", betterauth.fake.signed_out())
    p.fake("http.send", betterauth.fake.signed_in())
    assert p.tap(mut app, "Sign in") && p.sees("ada@example.com")
}
```

Also `betterauth.fake.session()`, `kept()`, `ended()`, `two_factor()`, `done()` and `error(status, code, words)`. They
need the dependency `betterauth.fake`.

## Coming from Expo

| With `@better-auth/expo` | Here | Why |
|---|---|---|
| `createAuthClient({ baseURL, plugins: [expoClient({ scheme, storage: SecureStore })] })` | `betterauth.client(url, scheme)` | The session is always kept in the keychain. The client has no plugins to add: the server's plugins decide what works. |
| `useSession()` | `user()`, `loading()` and `.Session` | No provider and no hook. |
| `signUp.email`, `signIn.email`, `signOut` | `sign_up`, `sign_in`, `sign_out` | |
| `signIn.social({ provider, callbackURL })` | `social(cmds, provider)` | It always comes back into the app. |
| `signIn.social({ provider, idToken })` | `id_token` | |
| `signIn.magicLink`, `emailOtp.sendVerificationOtp`, `signIn.emailOtp` | `magic_link`, `send_email_otp`, `email_otp` | The link is opened by the client, nothing to handle yourself. |
| `requestPasswordReset`, `resetPassword` | `request_password_reset`, `reset_password` | |
| `twoFactor.verifyTotp`, `verifyOtp`, `verifyBackupCode`, `sendOtp` | `verify_two_factor`, `send_two_factor_otp` | One call, the kind of code in its type. |
| `getCookie()` and your own `fetch` | `send_to_server` | The session cannot be sent to another host by mistake. |
| `{ data, error }` of each call | events, and `.Failed` | |
| Client plugins such as `organizationClient()` | `fetch`, `post` | |

Not here: calls for changing a password or a profile, deleting an account and listing sessions (use `post` and `fetch`),
linking a second provider to an account, and a server that is not the one of the client: your API on another host gets no
session.
