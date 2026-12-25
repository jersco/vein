# PostHog

`vein add posthog`: what people do in your app, who they are, feature flags, and errors and crashes, in your
[PostHog](https://posthog.com) project, under the names PostHog's own libraries use, so its dashboards fill. With it,
what [`report`](device.md#events-errors-and-crashes) queues goes to PostHog: **an app has one destination for its
reports**, so an app that sends `report`'s batches to a server of its own chooses one of the two.

## Setting it up

Keep a client in your app, with your project's key and where the project is (`.US`, `.EU` or `.Own("https://…")`):

```blood
pub struct App { ph: posthog.Client = posthog.Client { key: "phc_…", host: .EU } }
```

Start it, let it read its answers before anything else does, and hand them back to it:

```blood
// in `update`, at the message your `heard` makes of native.Life.Started
.Started => s.ph.start(mut cmds)
.PostHog(e) => s.ph.take(mut cmds, e)

// once, at the end of app.blood
pub fn App.heard(s: App, mut r: native.Reply) -> Option<Msg> {
    if s.ph.heard(mut r) is .Some(e) { return .Some(.PostHog(e)) }
    if native.life(mut r) is .Some(.Started) { return .Some(.Started) }
    .None
}
```

Then, anywhere in `update`:

```blood
.Buy => s.ph.capture(mut cmds, "checkout", [posthog.prop("seats", s.seats), posthog.prop("plan", s.plan)])
.Page(name) => s.ph.screen(mut cmds, name)
.SignedIn(id) => s.ph.identify(mut cmds, id, [posthog.prop("plan", s.plan)])
.SignedOut => s.ph.reset(mut cmds)
.Failed(why) => s.ph.exception(mut cmds, "upload", why)
```

A property is a name and any value that can be written as JSON. A number written in place takes its type's ending,
`posthog.prop("seats", 3i64)`.

`s.ph.heard` takes the answers to its own calls only: what your app asks `application`, `http`, `files`, `secure` or
`device` still reaches you. It takes two things you might want: `report`'s batches, which go to PostHog, and
`application`'s `.Active` and `.Inactive`, which it hands on in its own events (`if e is .Active`), unless
`app_events` is off.

## The person

Until someone signs in they are an id made up on the phone. `identify` gives them yours, and PostHog counts what they did
before as theirs. `reset` makes them nobody again, with a new id. `alias`, `group`, `register` and `unregister` are
PostHog's own.

As PostHog's libraries do, only people who were identified, have a group or an alias are made a person in PostHog, which
changes what your project pays. `profiles: .Always` makes one of everybody, `.Never` of nobody.

## Feature flags

The flags are loaded at the start and when the person or their groups change. They are kept for the next start, so a
screen has them at once, also without a network.

```blood
// in a screen
if s.ph.peek("new-cart") is .Some(.On) { … }
let color = if s.ph.peek("color") is .Some(f) { f.variant() } else { "" }
// in `update`, where the person meets what the flag decides: PostHog is told it was read, as experiments need
if s.ph.flag(mut cmds, "new-cart") is .Some(f) && f.on() { … }
// what was written with it, as JSON
let text = s.ph.payload("new-cart")
```

`take` of `.Flags` says new ones came: `.PostHog(e) => { s.ph.take(mut cmds, e); if e is .Flags { … } }`. An app without
flags sets `load_flags: false` and makes no requests for them.

## What is sent, and when

- Events wait in a file on the phone and go in batches of 20: 10 seconds after the first, at once when 20 wait, when the
  person leaves the app, at the next start, and at `flush`.
- Without a network, or when the server is down or refuses the key, they wait and are tried again, after half a minute
  and then longer, up to an hour. At most 1,000 events and 1,000,000 characters wait: then the oldest go first, and
  crashes last. A batch the server calls wrong (400) is dropped.
- An app that is killed loses nothing that was written, and a batch that reaches the server twice has the same ids, so
  PostHog counts it once.
- Nothing is sent from a build made for development (`vein dev`, a Debug run from Xcode) or from `vein test`. To try it
  against your project, set `in_dev: true`.
- Put nothing that a person typed, and no name, address or password, in a property. Nothing typed into a field is read by
  this package.

**Opting out.** `opt_out` holds at once: nothing more is captured, what was waiting is deleted, the request on the way is
given up, and no flags are asked for. The phone remembers it until `opt_in`. `opted_out()` says it for your switch.

Besides your events, PostHog gets "Application Installed", "Application Updated", "Application Opened" and "Application
Backgrounded" (`app_events: false` turns them off; a browser says the first three, at the start only), "$screen",
"$identify" and its kind, "$feature_flag_called", and "$exception".

On a phone, "Backgrounded" is said whenever something comes in front of the app, also Control Center or a question for a
permission, where PostHog's own libraries wait until the app is in the background.

## Errors and crashes

`exception` puts an error your app met into PostHog's error tracking, with its `code` and `their_code` as properties.
When your app's Blood code stops (an index past the end, an overflow, a false `assert`), that goes there by itself, with
the file and line on a phone. `report.event` and `report.error`, which other packages may call, arrive too.

The stores, not PostHog, show crashes of Swift and Kotlin code.

## Coming from Expo

| `posthog-react-native` | Here | Why it differs |
|---|---|---|
| `PostHogProvider`, `usePostHog()` | `s.ph`, a field of your app | No provider to wrap |
| `new PostHog(key, { host })` | `posthog.Client { key, host: .EU }` | The two clouds are words |
| `capture(name, { seats: 3 })` | `capture(mut cmds, name, [posthog.prop("seats", s.seats)])` | Typed values |
| `screen(name)`, or the navigation container | `screen(mut cmds, name)` | A package cannot see your navigation |
| `identify`, `alias`, `group`, `register`, `unregister`, `reset`, `flush`, `optIn`, `optOut` | The same words, `opt_in` and `opt_out` | |
| `getFeatureFlag`, `isFeatureEnabled` | `flag(mut cmds, key)`, `.on()` | One call |
| `getFeatureFlagPayload` | `payload(key)` | |
| `useFeatureFlag` | `peek(key)` in a screen | The screen follows the app |
| `reloadFeatureFlagsAsync` | `reload_flags(mut cmds)`, then `.Flags` | |
| `captureException` | `exception(mut cmds, name, error)` | |
| `$lib` is `posthog-react-native` | `posthog-vein` | |

Your project, its flags and its dashboards stay as they are. The anonymous id of an app that moves over starts anew.

**Not there:** session replay, surveys, autocapture of touches and screens, the screen's size, evaluating flags on the
phone, and starting with flags given in code.

## Your privacy declarations

For the iPhone and the Mac, `vein` writes the package's part of the privacy manifest: product interaction, user id, crash
data, other diagnostic data and coarse location (PostHog works it out from the address a request comes from), linked to
the person, for analytics, and no tracking. Add in `app.json` under `"privacy"` what your own properties hold.

In Google Play's Data safety form the same is: **App activity** (app interactions), **App info and performance** (crash
logs, diagnostics), **Device or other IDs**, **Personal info** (user IDs, if you call `identify`) and **Location**
(approximate, unless your PostHog project has GeoIP off). All of it is sent encrypted to `.US` and `.EU`. Deleting a
person's data on request is done in PostHog.

## Tests

`p.says(mut app, posthog.fake.ready())` is the phone having answered, and then `p.asked("report.add", "checkout")`
counts what the app captured. `p.fake("http.send", posthog.fake.flags("{\"new-cart\":true}"), "/flags/")` is the server's
flags. Add `Dep { name: "posthog.fake", allow_ffi: true }` beside `testing` in `package.blood`.
