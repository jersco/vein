# Every plugin

<!-- Written by scripts/check/api.mjs from the comments in the code. Change those, not this page. -->

What each plugin offers. Every one also has `heard`, which turns a reply into its `Event`. [The phone](../device.md) shows how they are used, and [Plugins](../plugins.md) how to write one.

- [ai](#ai): `Event`, `here`, `write`, `cancel`, `fill`, `read`, `filled`
- [appleid](#appleid): `Wanted`, `Person`, `State`, `Event`, `here`, `sign_in`, `check`, `signed_in`
- [application](#application): `About`, `Locale`, `Event`, `Clock`, `Shift`, `Clock.ahead`, `Clock.day`, `Clock.minute`, `Clock.at`, `about`, `locale`, `watch_clock`, `unwatch`, `now`, `open`, `can_open`, `open_settings`, `hide_keyboard`, `drag_hides_keyboard`, `stay_awake`, `frame_meter`, `locale`, `about`
- [attest](#attest): `Event`, `here`, `new_key`, `prove`, `sign`, `check`
- [background](#background): `Schedule`, `Event`, `here`, `schedule`, `unschedule`, `hold`, `finish`, `due`
- [barcodes](#barcodes): `Event`, `read`
- [beside](#beside): `App`, `Seat`, `State`, `Event`, `watch`, `unwatch`, `go`, `look`, `Live`, `live`
- [betterauth](#betterauth): `Auth.heard`, `Auth.take`, `User`, `Factor`, `Event`, `Step`, `Auth`, `client`, `Auth.user`, `Auth.loading`, `Auth.start`, `Auth.refresh`, `Auth.sign_up`, `Auth.sign_in`, `Auth.sign_out`, `Auth.social`, `Auth.id_token`, `Auth.magic_link`, `Auth.send_email_otp`, `Auth.email_otp`, `Auth.request_password_reset`, `Auth.reset_password`, `Auth.verify_two_factor`, `Auth.send_two_factor_otp`, `Auth.passkey_options`, `Auth.passkey`, `Auth.fetch`, `Auth.post`, `Auth.send_to_server`, `user`, `signed_in`, `session`, `ended`, `two_factor`, `error`, `done`, `signed_out`, `kept`
- [biometrics](#biometrics): `Prompt`, `Event`, `confirm`, `confirm_with`, `here`, `kind`
- [ble](#ble): `Device`, `Characteristic`, `Event`, `here`, `access`, `ask`, `scan`, `connect`, `disconnect`, `read`, `write`, `watch`, `uuid`, `unwatch`
- [calendar](#calendar): `Appointment`, `Reminder`, `Here`, `Event`, `here`, `access`, `ask`, `add`, `agenda`, `change`, `remove`, `remind`, `reminders`, `complete`
- [camera](#camera): `Flash`, `Spec`, `Event`, `View`, `Live`, `live`, `shoot`, `record`, `finish`, `take`, `take_video`, `here`, `access`, `ask`, `preview`, `said`, `photo`, `opened`
- [cellular](#cellular): `About`, `Event`, `about`, `about`
- [clipboard](#clipboard): `Event`, `copy`, `paste`, `copy_picture`, `paste_picture`
- [compose](#compose): `Mail`, `Message`, `Here`, `Outcome`, `Event`, `here`, `mail`, `message`
- [compress](#compress): `Video`, `Size`, `Event`, `video`, `cancel`, `here`, `progress`, `made`, `too_long`, `failed`
- [contacts](#contacts): `Phone`, `Email`, `Contact`, `Event`, `here`, `access`, `ask`, `pick`, `all`
- [device](#device): `About`, `Event`, `about`, `network_address`, `watch_battery`, `watch_network`, `unwatch`, `about`, `network_address`
- [dictation](#dictation): `Event`, `here`, `access`, `ask`, `listen`, `finish`, `cancel`, `level`, `words`, `ended`
- [files](#files): `Entry`, `Info`, `Picked`, `Event`, `read`, `read_text`, `write_text`, `write`, `remove`, `list`, `info`, `copy`, `rename`, `pick`
- [geofence](#geofence): `crossed`, `Fence`, `Event`, `here`, `access`, `ask`, `add`, `remove`, `list`
- [haptics](#haptics): `Weight`, `Outcome`, `Event`, `tap`, `tick`, `outcome`, `here`
- [health](#health): `daily`, `synced`, `news`, `Kind`, `Kind.unit`, `Value`, `Sleep`, `Entry`, `Workout`, `Reach`, `Event`, `here`, `ask`, `today`, `daily`, `entries`, `latest`, `sleep`, `workouts`, `save`, `watch`, `shared`, `unwatch`, `Record`, `Amount`, `Item`, `sync`, `wake_on`, `writable`
- [http](#http): `got`, `offline`, `Header`, `Request`, `Response`, `Response.ok`, `Response.text`, `Response.header`, `Event`, `send`, `get`, `post_json`, `cancel`, `finish`, `socket`, `socket_with`, `write`, `Asked`, `asked`
- [library](#library): `saved`, `Item`, `Album`, `Event`, `save`, `here`, `access`, `ask`, `choose`, `albums`, `page`, `copy`, `delete`, `favorite`, `add_to`, `picture`
- [livephoto](#livephoto): `here`, `picked`, `Event`, `View`, `here`, `pick`, `photo`
- [location](#location): `at`, `Place`, `Accuracy`, `Address`, `Spot`, `Event`, `here`, `access`, `ask`, `once`, `watch`, `last`, `compass`, `address_of`, `find`, `Place.distance`, `unwatch`
- [maps](#maps): `Region`, `Pin`, `Style`, `Spec`, `Event`, `View`, `map`, `said`
- [nfc](#nfc): `Kind`, `Record`, `Tag`, `Event`, `here`, `read`, `write`, `cancel`, `text`, `link`, `data`
- [notify](#notify): `access`, `exact`, `Note`, `Importance`, `Channel`, `Button`, `Every`, `Event`, `here`, `access`, `ask`, `after`, `daily`, `at`, `every`, `cancel`, `cancel_all`, `waiting`, `badge`, `category`, `channel`, `exact`, `ask_exact`
- [ocr](#ocr): `here`, `read`, `Point`, `Corners`, `Word`, `Line`, `Page`, `Event`, `here`, `read`
- [passkeys](#passkeys): `made`, `signed_in`, `Event`, `here`, `create`, `sign_in`
- [photos](#photos): `Shape`, `Cropper`, `CropTap`, `Cropper.open`, `Cropper.cut`, `Cropper.failed`, `Cropper.area`, `Cropper.change`, `Cropper.follow`, `cropper`, `picked`, `Photo`, `Media`, `Event`, `pick`, `save`, `jpeg`, `frame`, `Crop`, `Edit`, `edit`
- [player](#player): `at`, `ended`, `next`, `previous`, `Track`, `Event`, `play`, `pause`, `resume`, `seek`, `set_speed`, `set_volume`, `set_loops`, `cancel`
- [posthog](#posthog): `ready`, `flags`, `Host`, `Profiles`, `Prop`, `prop`, `Flag`, `Flag.on`, `Flag.variant`, `Client`, `Client.start`, `Client.capture`, `Client.screen`, `Client.exception`, `Client.identify`, `Client.alias`, `Client.group`, `Client.register`, `Client.unregister`, `Client.reset`, `Client.flag`, `Client.peek`, `Client.payload`, `Client.reload_flags`, `Client.flush`, `Client.opt_out`, `Client.opt_in`, `Client.opted_out`, `Client.distinct_id`, `Event`, `Client.heard`, `Client.take`, `State`, `Msg`, `App`, `App.heard`, `App.screen`, `App.update`
- [printing](#printing): `Paper`, `Paper.letter`, `Event`, `page`, `file`, `pdf`, `pdf_of_pictures`
- [push](#push): `token`, `message`, `Event`, `here`, `register`, `unregister`
- [receive](#receive): `Shared`, `Event`, `keep`, `finish`
- [recorder](#recorder): `Event`, `start`, `pause`, `resume`, `finish`, `cancel`, `here`, `access`, `ask`
- [report](#report): `batch`, `Kind`, `Field`, `Entry`, `Event`, `field`, `event`, `error`, `sent`, `allow`, `allowed`, `flush`
- [revenuecat](#revenuecat): `offerings`, `customer_info`, `purchased`, `person`, `failed`, `Configuration`, `Period`, `Period.words`, `Product`, `Package`, `Offering`, `Offering.package`, `Offering.monthly`, `Offering.annual`, `Offerings`, `Offerings.offering`, `Entitlement`, `CustomerInfo`, `CustomerInfo.entitlement`, `CustomerInfo.has`, `Event`, `Attribute`, `configure`, `offerings`, `purchase`, `restore`, `customer_info`, `log_in`, `log_out`, `set_attributes`, `manage_subscriptions`
- [revenuecat_ui](#revenuecat_ui): `purchased`, `restored`, `cancelled`, `Event`, `paywall`, `paywall_if_needed`, `customer_center`
- [review](#review): `request`
- [scanner](#scanner): `here`, `pages`, `Event`, `here`, `scan`
- [screen](#screen): `here`, `screenshot`, `recording`, `brightness`, `Turn`, `Ink`, `Here`, `Event`, `ready`, `here`, `lock`, `brightness`, `set_brightness`, `restore_brightness`, `protect`, `watch_capture`, `status_bar`, `bottom_bar`, `unwatch`
- [search](#search): `Item`, `Event`, `item`, `here`, `add`, `remove`, `clear`
- [seats](#seats): `all`, `Seat`, `Those`, `Event`, `watch`, `unwatch`, `Live`, `live`
- [secure](#secure): `Event`, `put`, `get`, `put_locked`, `get_locked`, `remove`, `seed`, `Dice`, `Dice.new`, `Dice.unset`, `Dice.ready`, `Dice.roll`, `Dice.secret`, `Dice.uuid`, `challenge`
- [sensors](#sensors): `here`, `reading`, `attitude`, `Sensor`, `Here`, `Event`, `watch`, `watch_attitude`, `watch_steps`, `sense`, `steps_between`, `here`, `access`, `ask`, `unwatch`
- [share](#share): `Event`, `text`, `link`, `file`, `files`
- [shortcuts](#shortcuts): `Action`, `Event`, `here`, `set`
- [sound](#sound): `voices`, `Event`, `Speaker`, `Voice`, `play`, `volume`, `speak`, `cancel`, `voices`
- [sqlite](#sqlite): `Value`, `Rows`, `Statement`, `Event`, `run`, `batch`, `Value.text`, `Value.int`, `Value.num`, `Rows.column`, `Rows.get`
- [store](#store): `Product`, `Trial`, `Trial.words`, `Purchase`, `Event`, `products`, `buy`, `owned`, `restore`, `consumables`, `finish`
- [stripe](#stripe): `declined`, `Intent`, `Customer`, `PaymentSheet`, `Event`, `Paint`, `Look`, `payment_sheet`, `wrong`, `look`
- [tracking](#tracking): `Event`, `here`, `access`, `ask`, `advertising_id`
- [transfers](#transfers): `transferred`, `transfer_failed`, `Transfer`, `Event`, `download`, `upload`, `cancel`, `list`
- [trip](#trip): `moved`, `Watch`, `Event`, `here`, `access`, `ask`, `watch`, `unwatch`
- [video](#video): `Spec`, `Event`, `View`, `seek`, `view`, `said`
- [web](#web): `Event`, `open`, `sign_in`, `prepare`, `finish`, `return_address`
- [webview](#webview): `Shown`, `Browser`, `BrowserTap`, `Browser.open`, `address`, `Browser.address_now`, `Browser.name`, `Browser.follow`, `browser`, `Written`, `Answer`, `Document`, `page`, `element`, `Document.answering`, `Document.found`, `Step`, `Attribute`, `Element`, `Element.attribute`, `Found`, `Found.step`, `Found.words`, `perform`, `read`, `Cause`, `Trouble`, `Page`, `Rules`, `Verdict`, `judge`, `scheme_of`, `host_of`, `host_name`, `Do`, `Event`, `View`, `tell`, `page`
- [widgets](#widgets): `Event`, `publish`, `load`, `share_picture`, `Activity`, `Later`, `show_activity`, `start_tokens`, `content_state`, `finish_activity`

## ai

### Event

```blood
pub enum Event {
    /// Whether this phone has a model to ask: `.NotYet` while the phone is still getting it (ask again later),
    /// `.TurnedOff` where the person has turned Apple Intelligence off.
    Here(native.Here)
    /// The answer so far, again and longer each time.
    Writing(str)
    /// The whole answer.
    Done(str)
    /// The struct `fill` asked for, packed: read it with `ai.read`.
    Filled(Vec<u8>)
    /// The model will not answer this. The words say why, for the person.
    Refused(str)
    /// The question and its answer do not fit in what the model can hold. Ask with less.
    TooLong
    /// Asked too often, mostly by an app that is not on screen. Ask again later.
    RateLimited
    /// The words are for the person. What Apple or Google said instead is in the log, `vein logs`.
    Failed(native.Error)
}
```

### ai.here

Asks whether there is a model here, answered with `Here`. An Android phone that has not fetched its model yet starts
fetching it.

On Android this is Google's ML Kit. Its terms (https://developers.google.com/ml-kit/genai-terms) bind the app's owner:
not for an app that people under 18 are likely to use, nor for medical advice. What is written and answered is
processed on the phone, but ML Kit sends Google metrics about its use, which you have to tell your users and Google
Play (https://developers.google.com/ml-kit/android-data-disclosure).

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### ai.write

Has the model write. `Writing` brings the answer as it is written and `Done` the whole of it; `cancel` with the
number this returns ends it early. `instructions` say how to answer, and `longest` limits it, in the model's tokens,
0 for no limit.

```blood
pub fn write<Msg>(mut c: ui.Cmds<Msg>, prompt: str, instructions: str = "", longest: i64 = 0) -> u64
```

### ai.cancel

Ends a `write` or a `fill` early.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### ai.fill

Asks the model for a `T`, answered with `Filled`: `ai.fill<Recipe, Msg>(mut cmds, "A quick soup")`.

```blood
pub fn fill<T: ai.Answer, Msg>(mut c: ui.Cmds<Msg>, prompt: str, instructions: str = "") -> u64
```

### ai.read

The struct a `Filled` brought: `.Filled(bytes) => s.recipe = ai.read<Recipe>(bytes)`.

```blood
pub fn read<T: native.Data>(packed: [u8]) -> T
```

### ai.filled

The `Filled` a test answers with: `p.fake("ai.fill", ai.filled(Recipe { title: "Soup", minutes: 20 }))`.

```blood
pub fn filled<T: native.Data>(value: T) -> Event
```

## appleid

### Wanted

```blood
pub struct Wanted {
    name: bool = true
    email: bool = true
    /// Put into the token as it is, so that your server can tell that the token was made for this sign-in.
    nonce: str = ""
}
```

### Person

```blood
pub struct Person {
    /// The same for this person every time, in every app of yours.
    user: str
    /// Apple gives the name and the email only the first time a person signs in to your app. Keep them then.
    name: str
    email: str
    /// A signed JSON Web Token for your server to check, and a code it can trade for more.
    token: str
    code: str
}
```

### State

```blood
pub enum State {
    Authorized
    /// The person has taken the permission back: sign them out.
    Revoked
    Unknown
}
```

### Event

```blood
pub enum Event {
    /// From `here`: whether this device has Apple's sheet. Android and the web have none.
    Here(native.Here)
    SignedIn(Person)
    /// The answer to `check`: the user id, and how things stand.
    Checked(str, State)
    /// `error.code` is "cancelled" when the person closed Apple's sheet.
    Failed(native.Error)
}
```

### appleid.here

Whether to show the button.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### appleid.sign_in

Shows Apple's sheet.

```blood
pub fn sign_in<Msg>(mut c: ui.Cmds<Msg>, wanted: Wanted) -> u64
```

### appleid.check

Whether someone who signed in before still lets you: worth asking when the app starts.

```blood
pub fn check<Msg>(mut c: ui.Cmds<Msg>, user: str) -> u64
```

### appleid.signed_in

Who `appleid.sign_in` brings back. Apple gives the name and email only the first time: pass "" for later ones.

```blood
pub fn signed_in(user: str = "001.test", name: str = "Ada Lovelace", email: str = "ada@example.com") -> appleid.Event
```

## application

### About

This app, as it is installed.

```blood
pub struct About {
    /// The name under its icon, and its identifier.
    pub name: str
    pub id: str
    pub version: str
    pub build: str
    /// When the app was put on the device, in seconds since 1970, or 0 where it is not told.
    pub installed: i64
    /// Where this copy came from: "store" for the App Store and Google Play, "testflight", "web", the identifier of
    /// another store, or "" where it is not told, as in a browser, a simulator or a build you put on a phone yourself.
    /// An app can be lied to about this: a server that has to know asks `attest`.
    pub source: str = ""
    /// A build made for development: `vein dev`, on an iPhone also `vein build sim` and a Debug run from Xcode, and a
    /// project that Vein Go shows. `false` in what you give people. `vein test` runs no build: there it is what the test
    /// says, `false` unless asked (`application.fake.about("store", true)`). For what should not count while you work, such
    /// as analytics.
    pub dev: bool = false
    /// The folder of the project on this machine, for a Mac app that `vein dev` opened, and "" for every other. Several
    /// checkouts of one project may run at once: by this an app finds the helper that serves its own.
    pub project: str = ""
}
```

### Locale

How the device is set up for where its person is. The first day of a week, the units and the order of a date come
with `Clock`, and so does the time zone, which the clock's sums need.

```blood
pub struct Locale {
    /// Every language they asked for, the first one first, such as ["fr-CA", "en-US"].
    pub languages: Vec<str>
    pub country: str
    /// A code such as "EUR", or "" where the device does not say, as in a browser.
    pub currency: str
    /// What stands before the decimals, and between the thousands.
    pub decimal: str
    pub grouping: str
    pub hours24: bool
    pub right_to_left: bool
    /// "gregory", "buddhist", "japanese", "islamic" and so on, as browsers name them.
    pub calendar: str
}
```

### Event

What the app is told.

```blood
pub enum Event {
    /// The person is looking at the app, or no longer is.
    Active, Inactive
    About(application.About)
    Locale(application.Locale)
    /// The time, from `watch_clock`.
    @native.Events(newest: true)
    Time(application.Clock)
    /// The moment, from `now`.
    Now(i64)
    /// Whether some app on this device would take `link`, from `can_open`.
    CanOpen { link: str, can: bool }
    Failed(native.Error)
}
```

### Clock

The time and the device's time zone. `now` is in seconds since 1970, in UTC, as are all moments here.

```blood
pub struct Clock {
    pub now: i64 = 0
    /// From each moment on, how many seconds the zone is ahead of UTC, oldest first. Covers five years back and two ahead.
    pub zone: Vec<application.Shift> = []
    /// The zone's name, "America/New_York", for servers that work out days themselves.
    pub place: str = ""
    /// The day a week starts on where the device is set up for: 0 for Sunday, 1 for Monday, 6 for Saturday.
    pub week_start: i64 = 0
    /// Whether people there use kilograms and centimeters, rather than pounds and feet.
    pub metric: bool = true
    /// Whether they write the day before the month: "23 December", not "December 23".
    pub day_first: bool = false
}
```

### Shift

From `from` on, the zone is `ahead` seconds ahead of UTC.

```blood
pub struct Shift { pub from: i64, pub ahead: i64 }
```

### application.Clock.ahead

How many seconds the device's zone is ahead of UTC at `moment`: summer and winter time included.

```blood
pub fn Clock.ahead(c: Clock, moment: i64) -> i64
```

### application.Clock.day

The local day of `moment`, counted in days since 1970: `std.time.civil_from_days` gives its date.

```blood
pub fn Clock.day(c: Clock, moment: i64) -> i64
```

### application.Clock.minute

The local time of day of `moment`, in minutes after midnight.

```blood
pub fn Clock.minute(c: Clock, moment: i64) -> i64
```

### application.Clock.at

The moment of a local day and minute.

```blood
pub fn Clock.at(c: Clock, day: i64, minute: i64) -> i64
```

### application.about

Asks what this app is: its name, identifier, version, where this copy came from and whether it is a development
build. Sends `About`.

```blood
pub fn about<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### application.locale

Sends `Locale` once.

```blood
pub fn locale<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### application.watch_clock

Sends `Time` now, at each new minute, and when the app comes back or the zone changes, until `unwatch`.

```blood
pub fn watch_clock<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### application.unwatch

Ends a `watch_clock`.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### application.now

Sends `Now` once: the moment to the second, for what `watch_clock`'s minutes are too coarse for, such as a stopwatch
that must be right after the app was away.

```blood
pub fn now<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### application.open

Opens a link in whichever app takes it: https, which goes to the browser itself, tel:, mailto:, maps:. One that could
run code or read a file of the app's (`native.never_opened`) is not opened. Nor is an address with no scheme, such as
"example.com" for "https://example.com": a development build says so in its log.

```blood
pub fn open<Msg>(mut c: ui.Cmds<Msg>, link: str) -> u64
```

### application.can_open

Asks whether some app on this device would take `link`, to decide whether to show a button. Sends `CanOpen`.
An iPhone only answers for the schemes the app lists: this plugin lists tel, sms, mailto, maps, facetime and
itms-apps, and another app's scheme goes in app.json as `LSApplicationQueriesSchemes` in `plist`, and on Android as
an `<intent>` in `android.queries`. A browser only knows for web, mail and telephone links.

```blood
pub fn can_open<Msg>(mut c: ui.Cmds<Msg>, link: str) -> u64
```

### application.open_settings

This app's page in Settings, for permissions that were refused.

```blood
pub fn open_settings<Msg>(mut c: ui.Cmds<Msg>)
```

### application.hide_keyboard

Puts the keyboard away, as setting a `@FocusState` to false does: whatever is being written in lets go of it, one of
Blood's fields or a native text view. What was written stays. A tap beside a field does this by itself, and one on a
button does not, so call it where a button should, such as for sending a message.

```blood
pub fn hide_keyboard<Msg>(mut c: ui.Cmds<Msg>)
```

### application.drag_hides_keyboard

While `on`, a finger dragged down into the keyboard puts it away, as `scrollDismissesKeyboard(.interactively)` does,
except that the keyboard goes at once rather than following the finger. For a conversation above a native text view,
such as `vein.growing_field`. On iPhone and Android.
A field of Blood's own keeps its focus, and a tap brings its keyboard back.

```blood
pub fn drag_hides_keyboard<Msg>(mut c: ui.Cmds<Msg>, on: bool)
```

### application.stay_awake

Keeps the screen from turning off.

```blood
pub fn stay_awake<Msg>(mut c: ui.Cmds<Msg>, on: bool)
```

### application.frame_meter

Shows over the app how quickly its pictures come, for you while you make it: how many a second and the slowest, how long
your app took for one, and a bar for each of the last ones. The system draws it, and your app does not hear of it, so
that it slows nothing down. It takes no touches. On an iPhone it also says how long the graphics chip took. Android
shows nothing yet.

```blood
pub fn frame_meter<Msg>(mut c: ui.Cmds<Msg>, on: bool)
```

### application.locale

What `application.locale` answers: someone in France, or with `right_to_left` in Egypt.

```blood
pub fn locale(right_to_left: bool = false) -> application.Event
```

### application.about

What `application.about` answers, for an app called "App" from `source`, such as "store" or "testflight", and with
`dev` for a build made for development.

```blood
pub fn about(source: str = "store", dev: bool = false) -> application.Event
```

## attest

### Event

```blood
pub enum Event {
    /// Whether this phone can: `.NoneHere` in a browser, a simulator or an Android phone without the Play Store, and
    /// `.NotSetUp` on Android before app.json has `integrity.cloud_project`.
    Here(native.Here)
    /// The id of a new key in the phone's secure chip. Keep it, with `secure`.
    Key(str)
    /// Apple's statement that the key is in your app on a real device, in base64, for your server.
    Proof(str)
    /// `sign`'s answer, in base64: the key's mark on your request, for your server.
    Signed(str)
    /// Google Play's verdict about your request, sealed, for your server to have Google open.
    Checked(str)
    Failed(native.Error)
}
```

### attest.here

Asks whether this phone can, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### attest.new_key

iPhone and Mac.

```blood
pub fn new_key<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### attest.prove

iPhone and Mac: once for each key. `challenge` is words your server made up for this one time.

```blood
pub fn prove<Msg>(mut c: ui.Cmds<Msg>, key: str, challenge: str) -> u64
```

### attest.sign

iPhone and Mac: marks `request`, the words you are about to send, with a proved key.

```blood
pub fn sign<Msg>(mut c: ui.Cmds<Msg>, key: str, request: str) -> u64
```

### attest.check

Android: asks Google Play about this app and phone, for `request`, the words you are about to send.

```blood
pub fn check<Msg>(mut c: ui.Cmds<Msg>, request: str) -> u64
```

## background

### Schedule

```blood
pub struct Schedule {
    /// The least time between two runs, in minutes, and never under 15. The phone decides when, and may wait hours.
    pub every: f64 = 60.0
    /// The run may take minutes, not half a minute. An iPhone then picks a quiet time, usually at night on the charger.
    pub long: bool = false
    /// Only with a connection. On iPhone this counts only for a long one.
    pub network: bool = false
    /// Only while charging. On iPhone this counts only for a long one.
    pub charging: bool = false
}
```

### Event

```blood
pub enum Event {
    /// Whether the phone runs a `schedule` here, after `here`: `.TurnedOff` where the person turned background
    /// refresh off, `.NoneHere` in a browser and on the iPhone simulator.
    Here(native.Here)
    /// The scheduled time has come.
    Due { job: u64 }
    /// `hold` took.
    Held
    /// The time `hold` gave is up: put away what matters now.
    Expiring
    Failed(native.Error)
}
```

### background.here

Asks whether a `schedule` runs here, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### background.schedule

Runs the app now and then from here on, also after a restart of the phone. There is one schedule: asking again with
the same one changes nothing, so it can be asked for at every start.

```blood
pub fn schedule<Msg>(mut c: ui.Cmds<Msg>, s: Schedule) -> u64
```

### background.unschedule

Stops the runs that `schedule` asked for.

```blood
pub fn unschedule<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### background.hold

Keeps the app running after it leaves the screen, to finish what it has begun: about half a minute on iPhone, a few
minutes on Android. Let go with `finish` as soon as you have finished.

```blood
pub fn hold<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### background.finish

Lets go of the `hold` with this id.

```blood
pub fn finish<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### background.due

The time `background.schedule` asked for has come, for `Phone.says`.

```blood
pub fn due(job: u64 = 1) -> background.Event
```

## barcodes

### Event

```blood
pub enum Event {
    /// Every code in the picture, in no set order. Empty where there is none.
    Codes(Vec<native.Barcode>)
    /// `missing`: there is no such file. `failed`: the file is no picture that can be read. `unavailable`: this device
    /// cannot read codes.
    Failed(native.Error)
}
```

### barcodes.read

Reads the codes in the picture at `path`: one that `photos`, `camera`, `files` or `scanner` gave, or an `asset:`.
The answer arrives in `heard`, with the number this returns.

```blood
.Read(path) => { let _ = barcodes.read(mut cmds, path) }
.Heard(.Codes(found)) => for c in found { s.seen.push(c.text.clone()) }
```

```blood
pub fn read<Msg>(mut c: ui.Cmds<Msg>, path: str) -> u64
```

## beside

### App

An app that runs, by the file in which its `vein dev` says how to reach it: `.vein/drive/NAME-mac.json` in its project.
Which seat of it is looked at is by name; small letters, digits and -.

```blood
pub struct App { pub file: str, pub seat: str = "beside" }
```

### Seat

Somebody at work in that app: the seat, the address it opened last, or "", and when it was last asked to do something, in
seconds since 1970. That is 0 for one that is only shown.

```blood
pub struct Seat { pub name: str, pub at: str = "", pub worked: i64 = 0 }
```

### State

Whether it can be seen: `why` not, or "". `seats` are all that app has, this one too: who else works there. With "" for its
`seat` it is the answer to `look`.

```blood
pub struct State { pub file: str, pub seat: str, pub why: str = "", pub seats: Vec<beside.Seat> = [] }
```

### Event

```blood
pub enum Event {
    Says(beside.State)
    /// The mouse was pressed over this one, and the keys are its own now. Something of yours that is typed in gives them up
    /// with `cmds.focus(ui.Id.none())`.
    Pressed(beside.State)
    /// `go` was passed on.
    Went
    Failed(native.Error)
}
```

### beside.watch

Until `unwatch`, sends `Says` for each app that is shown, and again whenever one comes or goes or has other seats, and
`Pressed`.

```blood
pub fn watch<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### beside.unwatch

Ends the `watch` that gave this number.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### beside.go

Has an app that is shown open an address of its own, such as `/list/7`. It goes there again when it was stopped and starts anew.

```blood
pub fn go<Msg>(mut c: ui.Cmds<Msg>, app: beside.App, address: str)
```

### beside.look

Of these apps, by their files, `watch` also tells who works there while none of their seats is shown: `Says` with "" for the
seat, now and whenever somebody comes, goes or does something. The files of the last call count, and `[]` ends it.

```blood
pub fn look<Msg>(mut c: ui.Cmds<Msg>, files: Vec<str>)
```

### Live

```blood
pub struct Live {
    /// Its time goes on. Without this it stands still between what is done there.
    pub runs: bool = true
    /// The mouse, the wheel and the keys over the picture go to it. Several may be held at once: the keys go to the one that was
    /// pressed last, or that the mouse came over last while nothing is typed in your own app.
    pub held: bool = false
    /// Somebody else has that seat, and it is only looked at: it keeps its own size, and the picture is fitted into yours.
    pub visits: bool = false
}
```

### beside.live

What the app draws, `size` points large: its page is laid out for just that.

```blood
pub fn live<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size, app: beside.App, spec: Live = Live {})
```

## betterauth

### betterauth.Auth.heard

What `r` holds for this client, in `App.heard`. It takes only answers to its own calls, and of the links that open
the app only those that come back from the server.

```blood
pub fn Auth.heard(a: betterauth.Auth, mut r: native.Reply) -> Option<betterauth.Step>
```

### betterauth.Auth.take

Takes what `heard` found, in `update`. What the app has to know comes back.

```blood
pub fn Auth.take<Msg>(mut a: betterauth.Auth, step: betterauth.Step, mut c: ui.Cmds<Msg>) -> Option<betterauth.Event>
```

### User

Who is signed in.

```blood
pub struct User {
    pub id: str
    pub email: str = ""
    pub name: str = ""
    pub email_verified: bool = false
    pub image: str = ""
    /// All the server said of them, as JSON: your own fields and those of its plugins, such as "role" or "username".
    pub json: str = ""
}
```

### Factor

The second step of a sign-in, for a person who has two-factor on.

```blood
pub enum Factor {
    /// From an authenticator app.
    Totp(str)
    /// The code `send_two_factor_otp` had sent.
    Otp(str)
    /// One of the codes kept for when nothing else works.
    BackupCode(str)
}
```

### Event

```blood
pub enum Event {
    /// Who is signed in, or `.None`: when the app starts, after signing in or out, and when the session ends.
    Session(Option<betterauth.User>)
    /// `sign_in` needs a second step: `verify_two_factor`. The ways the server offers, "totp" and "otp".
    TwoFactor(Vec<str>)
    /// An email is on its way, with a link or a code.
    Sent
    /// Done, with no change to who is signed in: a password was reset, an account made that has to verify its email first.
    Done
    /// The person opened the link of `request_password_reset`: ask for a new password and give it to `reset_password`.
    ResetPassword(str)
    /// The options the server made for `passkeys.sign_in` or `passkeys.create`: what that answers goes to `passkey`.
    Passkey(str)
    /// What `fetch`, `post` or `send_to_server` got, by the number they returned.
    Answer { id: u64, response: http.Response }
    /// `their_code` and `words` are Better Auth's, such as "INVALID_EMAIL_OR_PASSWORD". `code` is "cancelled" when the
    /// person closed a sign-in page or said no on it.
    Failed(native.Error)
}
```

### Step

What `heard` found for this client: give it to `take`.

```blood
pub struct Step { priv id: u64, priv got: Got }
```

### Auth

A client of one server. Keep it in your app, outside what `App.save` keeps: it keeps itself.

```blood
pub struct Auth {
}
```

### betterauth.client

The client of the Better Auth server at `url`, such as "https://api.example.com". Where the server has another
`basePath` than "/api/auth", give all of it. `scheme` is your app's, under `links` in `app.json`, and among the server's
`trustedOrigins` as "myapp://".

```blood
pub fn client(url: str, scheme: str) -> betterauth.Auth
```

### betterauth.Auth.user

Who is signed in.

```blood
pub fn Auth.user(a: betterauth.Auth) -> Option<betterauth.User>
```

### betterauth.Auth.loading

Until the kept session has been read, after `start`.

```blood
pub fn Auth.loading(a: betterauth.Auth) -> bool
```

### betterauth.Auth.start

Call it when the app starts. The session kept from last time comes first, as `.Session`, then the server is asked
whether it still holds.

```blood
pub fn Auth.start<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>)
```

### betterauth.Auth.refresh

Asks the server again who is signed in: when the app comes back to the front, for one. `.Session` comes only when
something changed.

```blood
pub fn Auth.refresh<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>)
```

### betterauth.Auth.sign_up

A new account. `.Session` when the server signs the person in at once, else `.Done`.

```blood
pub fn Auth.sign_up<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, email: str, password: str, name: str)
```

### betterauth.Auth.sign_in

Email and password: `.Session`, or `.TwoFactor`.

```blood
pub fn Auth.sign_in<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, email: str, password: str)
```

### betterauth.Auth.sign_out

Signs out: at once on this device, and `.Session(.None)` once the server has heard or cannot be reached.

```blood
pub fn Auth.sign_out<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>)
```

### betterauth.Auth.social

Signs in on the provider's web page, such as "google", "github" or "apple". Answered with `.Session`. On iPhone and
Android the server needs Better Auth's `expo()` plugin.

```blood
pub fn Auth.social<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, provider: str)
```

### betterauth.Auth.id_token

Signs in with a token the app got from the provider itself, such as `appleid`'s. `nonce` is the one the token was
made with.

```blood
pub fn Auth.id_token<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, provider: str, token: str, nonce: str = "")
```

### betterauth.Auth.magic_link

Emails a link that signs in (Better Auth's `magicLink` plugin): `.Sent`, and `.Session` once the link is opened.

```blood
pub fn Auth.magic_link<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, email: str)
```

### betterauth.Auth.send_email_otp

Emails a code that signs in (the `emailOTP` plugin): `.Sent`, then `email_otp`.

```blood
pub fn Auth.send_email_otp<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, email: str)
```

### betterauth.Auth.email_otp

Signs in with the code of `send_email_otp`.

```blood
pub fn Auth.email_otp<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, email: str, otp: str)
```

### betterauth.Auth.request_password_reset

Emails a link to choose a new password: `.Sent`, and `.ResetPassword` once the link is opened.

```blood
pub fn Auth.request_password_reset<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, email: str)
```

### betterauth.Auth.reset_password

The new password, with the token of `.ResetPassword`.

```blood
pub fn Auth.reset_password<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, token: str, new_password: str)
```

### betterauth.Auth.verify_two_factor

The second step after `.TwoFactor`. With `trust` this device is not asked again for a while.

```blood
pub fn Auth.verify_two_factor<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, factor: betterauth.Factor, trust: bool = false)
```

### betterauth.Auth.send_two_factor_otp

Has the server send the code of `.Otp`.

```blood
pub fn Auth.send_two_factor_otp<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>)
```

### betterauth.Auth.passkey_options

Asks for `.Passkey` options: to sign in, or with `adding` to make a passkey for who is signed in. Needs Better Auth's
`passkey` plugin, and the app runs Vein's `passkeys` with them.

```blood
pub fn Auth.passkey_options<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, adding: bool = false)
```

### betterauth.Auth.passkey

What `passkeys` answered for those options: `.Session` when signing in, `.Done` for a new passkey.

```blood
pub fn Auth.passkey<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, answer: str)
```

### betterauth.Auth.fetch

Asks an endpoint of the server this client has no call for, such as "/organization/list", in the name of who is signed
in. Answered with `.Answer`; read it with `std.json.decode<T>(response.text())`.

```blood
pub fn Auth.fetch<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, path: str) -> u64
```

### betterauth.Auth.post

The same with a body, sent as JSON with POST.

```blood
pub fn Auth.post<T: std.Json, Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, path: str, body: T) -> u64
```

### betterauth.Auth.send_to_server

A request to your own app's server, in the name of who is signed in: the server of the client, and no other. Its
`url` is a path there, such as "/api/notes", or a whole address that begins with the server's. Any other is refused,
with nothing sent. Answered with `.Answer`, whatever the status.

```blood
pub fn Auth.send_to_server<Msg>(mut a: betterauth.Auth, mut c: ui.Cmds<Msg>, q: http.Request) -> u64
```

### betterauth.user

The person of these answers, made up.

```blood
pub fn user(email: str = "ada@example.com", name: str = "Ada") -> str
```

### betterauth.signed_in

The answer to signing in, by any of the ways: the person, and the session in a cookie.

```blood
pub fn signed_in(email: str = "ada@example.com", name: str = "Ada") -> http.Event
```

### betterauth.session

The answer to `/get-session`, for a session that holds.

```blood
pub fn session(email: str = "ada@example.com", name: str = "Ada") -> http.Event
```

### betterauth.ended

The answer to `/get-session` once the session has ended.

```blood
pub fn ended() -> http.Event
```

### betterauth.two_factor

A sign-in that needs the second step, with the cookie the second step is asked with.

```blood
pub fn two_factor() -> http.Event
```

### betterauth.error

The server's refusal, in its code and words: `error(401, "INVALID_EMAIL_OR_PASSWORD", "Invalid email or password")`.

```blood
pub fn error(status: i64, code: str, words: str) -> http.Event
```

### betterauth.done

The answer to sending an email, or to a password that was reset.

```blood
pub fn done() -> http.Event
```

### betterauth.signed_out

Nothing kept from last time: the answer to `secure.get` of a phone where nobody signed in.

```blood
pub fn signed_out() -> secure.Event
```

### betterauth.kept

A session kept from last time.

```blood
pub fn kept(email: str = "ada@example.com", name: str = "Ada") -> secure.Event
```

## biometrics

### Prompt

How `confirm_with` asks.

```blood
pub struct Prompt {
    /// Completes "The app wants to…".
    pub reason: str
    /// The phone's code will do where a face or a finger will not. With `false` only a face or a finger does, and `kind`
    /// says whether there is one.
    pub passcode: bool = true
    /// The words on the button that gives up, "" for the phone's own. Android takes them only with `passcode: false`.
    pub cancel: str = ""
}
```

### Event

```blood
pub enum Event {
    /// It is the owner.
    Passed
    /// "Face ID", "Touch ID", "Optic ID" or "" for a phone without one, or with it turned off.
    Kind(str)
    /// Whether `confirm` can work here: `.TurnedOff` on a phone without a passcode or screen lock.
    Here(native.Here)
    Failed(native.Error)
}
```

### biometrics.confirm

Asks the person to show that the phone is theirs, with a face, a finger or the phone's code, and answers `Passed` or
`Failed`. `reason` completes "The app wants to…".

```blood
pub fn confirm<Msg>(mut c: ui.Cmds<Msg>, reason: str) -> u64
```

### biometrics.confirm_with

`confirm` with a say in how.

```blood
biometrics.confirm_with(mut cmds, biometrics.Prompt { reason: "show your codes", passcode: false, cancel: "Not now" })
```

```blood
pub fn confirm_with<Msg>(mut c: ui.Cmds<Msg>, prompt: Prompt) -> u64
```

### biometrics.here

Asks whether `confirm` can work here, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### biometrics.kind

What the phone unlocks with, answered with `Kind`.

```blood
pub fn kind<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## ble

### Device

A device that is advertising.

```blood
pub struct Device {
    /// What `connect` takes. It stays the same on this phone, so it can be kept, but another phone names it differently.
    pub id: str
    /// "" when it does not say.
    pub name: str
    /// How strong it is heard, in dBm: -40 is close, -90 far.
    pub signal: i64
    /// The services it says it has, as full UUIDs. It may have more.
    pub services: Vec<str>
}
```

### Characteristic

A value a connected device offers, and what it allows.

```blood
pub struct Characteristic {
    pub service: str
    pub id: str
    pub read: bool
    pub write: bool
    /// `watch` works on it.
    pub watch: bool
}
```

### Event

What the phone says.

```blood
pub enum Event {
    /// From `here`: whether this device has Bluetooth Low Energy that the app can reach. `.TurnedOff` on an Android
    /// phone with Bluetooth off; an iPhone only says so when the radio is used.
    Here(native.Here)
    /// From `access` and `ask`. A browser has no question of this kind: its list of devices is where the person chooses.
    Access(native.Access)
    /// From `scan`, once for each device.
    Found(Device)
    Connected { id: str, characteristics: Vec<Characteristic> }
    /// From `disconnect`, and by itself when the device goes out of reach or turns off.
    Disconnected(str)
    /// From `read` once, and from `watch` each time the device sends.
    Value { id: str, service: str, characteristic: str, bytes: Vec<u8> }
    Written { id: str, service: str, characteristic: str }
    Failed(native.Error)
}
```

### ble.here

Asks whether this device has Bluetooth at all, and answers `Here`, without asking the person anything. Ask before you
show a button for it.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### ble.access

Whether the app may use Bluetooth, without asking the person. Answered with `Access`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### ble.ask

Asks for permission where the system still asks, and answers `Access` either way. `scan` and `connect` ask by
themselves: call this to ask at a moment of your own choosing.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### ble.scan

Listens for devices until `unwatch` of the number this returns, and answers `Found` for each. With `services`,
only devices that advertise one of them. Scanning costs battery, so stop when you have what you need. A browser shows
its own list to pick one device from instead, and lets the page reach only the services named here.

```blood
pub fn scan<Msg>(mut c: ui.Cmds<Msg>, services: Vec<str> = []) -> u64
```

### ble.connect

Connects to a device that was found, now or on an earlier day, and answers `Connected` with what it offers. It gives
up after 15 seconds.

```blood
pub fn connect<Msg>(mut c: ui.Cmds<Msg>, id: str) -> u64
```

### ble.disconnect

Lets the device go, and answers `Disconnected`.

```blood
pub fn disconnect<Msg>(mut c: ui.Cmds<Msg>, id: str) -> u64
```

### ble.read

Asks a connected device for a value, and answers `Value`.

```blood
pub fn read<Msg>(mut c: ui.Cmds<Msg>, id: str, service: str, characteristic: str) -> u64
```

### ble.write

Sends bytes to a connected device, and answers `Written`. With `confirm` the device says that it got them; without,
it goes faster and nothing says so. A characteristic allows one, the other or both. A phone takes about 180 bytes at
a time, and more on newer ones: cut longer messages up.

```blood
pub fn write<Msg>(mut c: ui.Cmds<Msg>, id: str, service: str, characteristic: str, bytes: [u8], confirm: bool = true) -> u64
```

### ble.watch

Answers `Value` each time the device sends a new one, until `unwatch` of the number this returns or until the
device is gone.

```blood
pub fn watch<Msg>(mut c: ui.Cmds<Msg>, id: str, service: str, characteristic: str) -> u64
```

### ble.uuid

A UUID as `Device`, `Characteristic` and `Value` give it: in full and in small letters. "180D" and "180d" are the
standard's "0000180d-0000-1000-8000-00805f9b34fb".

```blood
pub fn uuid(s: str) -> str
```

### ble.unwatch

Ends a `scan` or a `watch`.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

## calendar

### Appointment

`from` and `to` are seconds since 1970.

```blood
pub struct Appointment {
    pub title: str
    pub from: f64
    pub to: f64
    pub place: str = ""
    pub notes: str = ""
    /// For whole days: those that `from` to `to` touch, where the person is. `agenda` gives it from the midnight its
    /// first day starts to the midnight its last day ends.
    pub all_day: bool = false
    /// When the calendar rings, in minutes before `from`: `[60, 0]` rings an hour before and at the start. A whole
    /// day starts at midnight.
    pub alarms: Vec<i64> = []
    /// The device gives it, and `change` and `remove` take it. All the times of a repeating appointment have one.
    pub id: str = ""
}
```

### Reminder

Something to be done. `due` is seconds since 1970, and 0 is no day. The device gives `id`.

```blood
pub struct Reminder { pub title: str, pub due: f64 = 0.0, pub notes: str = "", pub done: bool = false, pub id: str = "" }
```

### Here

What can be done here besides adding to the calendar, so that a button for it is shown or not.

```blood
pub struct Here {
    /// The calendar can be read, with `agenda`.
    pub agenda: native.Here = .NoneHere
    /// There are reminders, for `remind` and `reminders`.
    pub reminders: native.Here = .NoneHere
}
```

### Event

```blood
pub enum Event {
    Here(Here)
    /// Whether the app may use the calendar: `.Partly` where it may only add to it.
    Access(native.Access)
    Added(str)
    /// The appointment with this id is as `change` said.
    Changed(str)
    /// The appointment with this id is gone.
    Removed(str)
    Agenda(Vec<Appointment>)
    Reminders(Vec<Reminder>)
    /// The reminder with this id is marked done.
    Completed(str)
    Failed(native.Error)
}
```

### calendar.here

Whether the calendar can be read here, and whether there are reminders.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### calendar.access

Whether the app may use the calendar, without asking the person. Answered with `Access`. Reminders are a leave of
their own on an iPhone, which `remind` and `reminders` ask for.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### calendar.ask

Asks the person to let the app read and add to the calendar, answered with `Access`.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### calendar.add

Adds to the calendar, answered with `Added` and its id. Asks for permission to add, not to read. The `id` given is
not looked at.

```blood
pub fn add<Msg>(mut c: ui.Cmds<Msg>, a: Appointment) -> u64
```

### calendar.agenda

What is in the calendar between two moments. Asks for permission.

```blood
pub fn agenda<Msg>(mut c: ui.Cmds<Msg>, from: f64, to: f64) -> u64
```

### calendar.change

Puts `a` in place of the appointment that has its `id`, answered with `Changed`. Every field is replaced, so start
from what `agenda` gave and change that. Asks for permission to read and add. A repeating appointment is not
changed: it answers `Failed`, as a browser does.

```blood
pub fn change<Msg>(mut c: ui.Cmds<Msg>, a: Appointment) -> u64
```

### calendar.remove

Takes an appointment out of the calendar, answered with `Removed`. Asks for permission to read and add. A repeating
one is not removed: it answers `Failed`.

```blood
pub fn remove<Msg>(mut c: ui.Cmds<Msg>, id: str) -> u64
```

### calendar.remind

Adds to the list of reminders, and answers `Added` with its id.

```blood
pub fn remind<Msg>(mut c: ui.Cmds<Msg>, r: Reminder) -> u64
```

### calendar.reminders

The reminders that are not done.

```blood
pub fn reminders<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### calendar.complete

Marks a reminder done, answered with `Completed`.

```blood
pub fn complete<Msg>(mut c: ui.Cmds<Msg>, id: str) -> u64
```

## camera

### Flash

The flash for a photo of the live camera: a burst as it is taken. `.Auto` leaves it to the camera, by the light there is.

```blood
pub enum Flash { Off, On, Auto }
```

### Spec

```blood
pub struct Spec {
    pub front: bool = false
    /// The light that stays on, to film or to read codes in the dark. A camera without one stays dark.
    pub torch: bool = false
    /// Looks for QR and bar codes, of the kinds of `native.BarcodeKind` (a UPC-A is read as the EAN-13 with a 0 in
    /// front). Android needs the `barcodes` package beside `camera`.
    pub codes: bool = false
    /// Add 1 to take a photo.
    pub shots: i64 = 0
    /// What `shoot` and `shots` take with it. A camera without a flash takes the photo without one.
    pub flash: Flash = .Off
    /// How many times as large as the lens sees: 1 is all of it. Held to what the camera can do, as `Opened` says.
    pub zoom: f64 = 1.0
}
```

### Event

```blood
pub enum Event {
    /// The camera on screen opened, or turned to its other side: `zoom` goes up to `most_zoom` times, and it has a
    /// `flash` for photos and a light for `torch`, or does not.
    Opened { most_zoom: f64, flash: bool, torch: bool }
    /// A code that was read. The same code is told once until another is seen.
    Code(native.Barcode)
    /// A photo, from `shoot` or `take`: a path for `files`, `vein.picture` and `photos`, and its size in pixels, the way
    /// up it is shown.
    Photo { path: str, width: i64, height: i64 }
    /// The video is being made, from `record`.
    Recording
    /// The path of the video, after `finish` or from `take_video`.
    Video(str)
    /// Whether this device has a camera, from `here`.
    Here(native.Here)
    /// Whether the app may use it, from `access` and `ask`.
    Access(native.Access)
    Failed(native.Error)
}
```

### View

```blood
pub enum View {
    /// Apple's own view of the camera, behind the page.
    Preview { front: bool, torch: bool, codes: bool, shots: i64, flash: Flash, zoom: f64 }
}
```

### Live

```blood
pub struct Live {
    pub front: bool = false
    /// The light that stays on, as `Spec.torch` says.
    pub torch: bool = false
    /// Looks for QR and bar codes, as `Spec.codes` says.
    pub codes: bool = false
    /// What `shoot` takes with it, as `Spec.flash` says.
    pub flash: Flash = .Off
    /// As `Spec.zoom` says. Change it with every frame of a pinch: it goes to the camera with the frame.
    pub zoom: f64 = 1.0
    pub fit: ui.Fit = .Fill
}
```

### camera.live

The camera, `size` points large. Put it in a container and do with that what you like. Showing it in several places at
once costs no more than once. The front camera is a mirror. In the simulator it is a moving test picture.

```blood
v.stack("me", ui.Box { w: .Fixed(size), h: .Fixed(size), style: round }) { mut v =>
    v.shift(at.x, at.y)
    camera.live(mut v, "camera", ui.Size { w: size, h: size }, camera.Live { front: true })
}
```

```blood
pub fn live<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size, spec: Live)
```

### camera.shoot

Takes a photo with the live camera on screen. It arrives in `heard`.

```blood
pub fn shoot<Msg>(mut c: ui.Cmds<Msg>)
```

### camera.record

Starts a video with the live camera on screen. `Recording` says it has begun, and `finish` ends it. An iPhone and a
browser ask for the microphone when recording starts, and record without sound when the person says no. On Android
it has sound only in an app that declares the microphone itself, so that one which only takes photos does not: in
app.json, `"android": { "permissions": ["RECORD_AUDIO"] }`. An app with the `recorder` plugin has that.
While it records with sound, what plays in the app pauses, and a phone call ends the video. So does leaving the app:
`Video` follows with what there is. On Android a phone with little room left answers `Failed`, and one that fills
ends the video with what there is and says so.

```blood
pub fn record<Msg>(mut c: ui.Cmds<Msg>)
```

### camera.finish

Ends the video. It arrives in `heard` as `Video`.

```blood
pub fn finish<Msg>(mut c: ui.Cmds<Msg>)
```

### camera.take

Opens the phone's camera app for one photo, which arrives in `heard` as `Photo`. A person who closes it without one
is `Failed` with the code "cancelled". A computer's browser takes it in a panel on the page.

```blood
pub fn take<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### camera.take_video

Opens the camera app for one video, at most `seconds` long, or as long as they like for 0. It arrives as `Video`.
Where the camera cannot record, as on an iPhone's simulator, it answers `Failed`. A computer's browser records in a
panel on the page.

```blood
pub fn take_video<Msg>(mut c: ui.Cmds<Msg>, seconds: i64 = 0) -> u64
```

### camera.here

Whether this device has a camera: `Here(native.Here)`. An iPhone's simulator has none, though `live` shows it a moving
test picture.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### camera.access

Whether the app may use the camera, without asking the person: `Access(native.Access)`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### camera.ask

Asks the person for the camera, at a moment of your own, and answers like `access`. The views and `take` ask by
themselves.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### camera.preview

The live camera as a view, which tells `send` about each photo and code. See `camera.live` for one that moves and takes glass.

```blood
pub fn preview<Msg>(mut v: ui.View<Msg>, key: str, spec: Spec, w: ui.Sizing, h: ui.Sizing, radius: f32, send: |Event| -> Option<Msg>)
```

### camera.said

```blood
pub fn said(mut r: native.Reply) -> Option<Event>
```

### camera.photo

What `camera.take` and `camera.shoot` bring back.

```blood
pub fn photo(path: str = "tmp:photo.jpg") -> camera.Event
```

### camera.opened

What a camera on screen says as it opens: with `p.says`. A back camera with a flash and a light, unless told otherwise.

```blood
pub fn opened(most_zoom: f64 = 8.0, flash: bool = true, torch: bool = true) -> camera.Event
```

## cellular

### About

`generation` is "2G", "3G", "4G" or "5G", and "" with no SIM or where it is not told. An iPhone tells no carrier.

```blood
pub struct About { pub generation: str, pub carrier: str }
```

### Event

What the app is told.

```blood
pub enum Event {
    About(cellular.About)
    Failed(native.Error)
}
```

### cellular.about

Sends `About` once. A Mac has no mobile network, and most browsers do not say.

```blood
pub fn about<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### cellular.about

What `cellular.about` answers.

```blood
pub fn about(generation: str = "5G", carrier: str = "") -> cellular.Event
```

## clipboard

### Event

```blood
pub enum Event {
    Text(str)
    /// A copy of the picture that was there, as a path for `files`. It is temporary: move what you keep.
    Picture(str)
    Failed(native.Error)
}
```

### clipboard.copy

Puts words on the clipboard, in place of what was there. Android shows them on screen as it takes them, and there is
no way yet to mark them as secret.

```blood
pub fn copy<Msg>(mut c: ui.Cmds<Msg>, words: str)
```

### clipboard.paste

Answers with `Text`. With no words there, an empty clipboard too, it answers `Failed` with "missing": there is no
call that only asks whether there are some. An iPhone asks the person first when another app put them there, and a
person who says no is answered the same way; a browser may ask too.

```blood
pub fn paste<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### clipboard.copy_picture

Puts the picture in the file `path` on the clipboard, for another app to paste.

```blood
pub fn copy_picture<Msg>(mut c: ui.Cmds<Msg>, path: str)
```

### clipboard.paste_picture

Answers with `Picture`, or fails with `missing` when there is none.

```blood
pub fn paste_picture<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## compose

### Mail

```blood
pub struct Mail {
    pub to: Vec<str> = []
    pub cc: Vec<str> = []
    pub bcc: Vec<str> = []
    pub subject: str = ""
    pub body: str = ""
    /// The body is HTML.
    pub html: bool = false
    /// Files to attach, as in `files`.
    pub files: Vec<str> = []
}
```

### Message

```blood
pub struct Message {
    pub to: Vec<str> = []
    pub body: str = ""
    pub files: Vec<str> = []
}
```

### Here

```blood
pub struct Here {
    /// `.TurnedOff` where no account to send email from is set up.
    pub mail: native.Here = .NoneHere
    pub message: native.Here = .NoneHere
}
```

### Outcome

`Unknown` is all that Android and browsers say: their mail apps tell nothing about what the person did.

```blood
pub enum Outcome { Sent, Saved, Cancelled, Unknown }
```

### Event

```blood
pub enum Event {
    /// What `here` asked for.
    Here(Here)
    Done(Outcome)
    Failed(native.Error)
}
```

### compose.here

Whether there is something to write email and messages with, so that a button can be left out.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### compose.mail

Opens an email filled in like this. The person sends it or not, answered with `Done`.

```blood
pub fn mail<Msg>(mut c: ui.Cmds<Msg>, m: Mail) -> u64
```

### compose.message

The same for a text message.

```blood
pub fn message<Msg>(mut c: ui.Cmds<Msg>, m: Message) -> u64
```

## compress

### Video

The video that was made.

```blood
pub struct Video {
    /// An MP4 in "tmp:", as `files` names it.
    pub path: str
    /// Its size in bytes, at most what was asked.
    pub size: i64
    /// As it is shown, the way up it was filmed.
    pub width: i64
    pub height: i64
    /// How many seconds it runs.
    pub length: f64
}
```

### Size

One size the video is tried at. `video` has three, from large to small; only `compress.Call` takes others.

```blood
pub struct Size {
    /// The longest side in pixels. A smaller video is not made larger.
    pub side: i64
    /// The most bits a second of picture, and the fewest at which this size still looks right.
    pub most: i64
    pub least: i64
    /// Bits a second of sound.
    pub sound: i64
}
```

### Event

What the phone says.

```blood
pub enum Event {
    /// How far the try under way is, 0 to 1. When a smaller size is tried it starts over.
    @native.Events(newest: true)
    Progress(f64)
    /// The video is made.
    Made(Video)
    /// Even the smallest size is more than the bytes asked: the video is too long. Ask for fewer seconds or more bytes.
    TooLong
    /// Whether this device can make one, from `here`.
    Here(native.Here)
    /// "missing": no such file. "failed": not a video that can be read, or the phone had no room for the new one.
    /// "unavailable": this browser cannot do it.
    Failed(native.Error)
}
```

### compress.video

Makes an MP4 of the video at `path` that has at most `max_bytes`, and returns the number `cancel` takes. With
`max_seconds` above 0 only that much of its start is kept. It is tried at 960 points, then 640, then 480, each with as
many bits as the bytes allow: `Progress` comes, then `Made`, `TooLong` or `Failed`.

The picture stays upright, the sound stays, and an HDR video is made into an ordinary one, so that it is not grey
where HDR cannot be shown. Nothing of where, when or on what it was filmed goes into the new file.

```blood
pub fn video<Msg>(mut c: ui.Cmds<Msg>, path: str, max_bytes: i64, max_seconds: f64 = 0.0) -> u64
```

### compress.cancel

Stops the video that number is making and throws away what there is. Nothing more comes from it.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### compress.here

Whether this device can make a video smaller: `Here(native.Here)`. A phone can, and a browser with WebCodecs.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### compress.progress

How far it is, 0 to 1.

```blood
pub fn progress(value: f64) -> compress.Event
```

### compress.made

The video was made, this many bytes long and `length` seconds, in "tmp:compress/small.mp4".

```blood
pub fn made(size: i64, length: f64 = 10.0) -> compress.Event
```

### compress.too_long

The video did not fit even at the smallest size.

```blood
pub fn too_long() -> compress.Event
```

### compress.failed

It did not work out: "failed" for what is no video, "missing" for no such file, "unavailable" in a browser without.

```blood
pub fn failed(code: str = "failed", words: str = "That is not a video that can be read.") -> compress.Event
```

## contacts

### Phone

A number or an address says what it is for in `label`: "mobile", "home", "work", "other", the person's own word as
they typed it, or "" where the phone does not say, as a browser never does.

```blood
pub struct Phone { pub number: str, pub label: str = "" }
```

### Email

```blood
pub struct Email { pub address: str, pub label: str = "" }
```

### Contact

`name` is the whole name as the phone writes it. `given` and `family` are its parts, "" where the phone does not say:
in a browser, and from the one number an older Android lends.

```blood
pub struct Contact { pub name: str, pub given: str = "", pub family: str = "", pub phones: Vec<Phone> = [], pub emails: Vec<Email> = [] }
```

### Event

```blood
pub enum Event {
    /// Whether all contacts can be read here, with `all`. In a browser they cannot: only `pick` may work there.
    Here(native.Here)
    /// Whether the app may read all contacts: `.Partly` on an iPhone where the person chose which.
    Access(native.Access)
    Picked(Contact)
    All(Vec<Contact>)
    Failed(native.Error)
}
```

### contacts.here

Whether all contacts can be read here, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### contacts.access

Whether the app may read all contacts, without asking the person. Answered with `Access`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### contacts.ask

Asks the person to let the app read their contacts, answered with `Access`.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### contacts.pick

Lets the person pick one contact, answered with `Picked`. It asks for no permission: the app gets what was picked and
nothing about anybody else. That is the name, every number and every address on an iPhone and on Android 17 and
newer. **An older Android lends one number:** the
name and the number tapped come, `emails` is empty, and people without a number are not listed. An app that was let
read contacts (`ask`) gets everything there too.

```blood
pub fn pick<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### contacts.all

Every contact, by name. Asks for permission. An app that only needs one person asks with `pick` instead.

```blood
pub fn all<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## device

### About

What the app runs on.

```blood
pub struct About {
    pub maker: str
    /// The maker's short name for the model, such as "iPhone18,2" or "Pixel 8". It is not the name on the box.
    pub model_id: str
    /// The system and its version, such as "Android 15", or the browser and the system it is on.
    pub system: str
    pub tablet: bool
    pub simulator: bool
    /// In bytes, and 0 where it is not told.
    pub memory: i64
    pub cores: i64
}
```

### Event

What the app is told.

```blood
pub enum Event {
    About(device.About)
    /// This device's address on the network it is on, or "".
    NetworkAddress(str)
    /// `level` goes from 0 to 1, and is -1 where the device doesn't tell, as in the simulator.
    @native.Events(newest: true)
    Battery { level: f64, charging: bool, low_power: bool }
    /// `kind` is "wifi", "cellular", "wired", "other" or "none".
    @native.Events(newest: true)
    Network { online: bool, kind: str, expensive: bool }
    Failed(native.Error)
}
```

### device.about

Asks what the app runs on. Sends `About`.

```blood
pub fn about<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### device.network_address

Sends `NetworkAddress` once. A browser does not tell, and fails with `unavailable`.

```blood
pub fn network_address<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### device.watch_battery

Sends `Battery` now and on every change, until `unwatch`.

```blood
pub fn watch_battery<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### device.watch_network

Sends `Network` now and on every change, until `unwatch`.

```blood
pub fn watch_network<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### device.unwatch

Ends a `watch_battery` or a `watch_network`.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### device.about

What `device.about` answers: a phone or a tablet with 8 GB.

```blood
pub fn about(tablet: bool = false) -> device.Event
```

### device.network_address

What `device.network_address` answers.

```blood
pub fn network_address(at: str = "192.168.1.20") -> device.Event
```

## dictation

### Event

```blood
pub enum Event {
    /// How loud it is, in decibels: about -50 in a quiet room, -10 close to the microphone.
    Level(f64)
    /// `settled` stays as it is; `unsure` comes after it and may still change. `language` is the one they are written in,
    /// such as "en-US", which can be another than the phone's.
    Words { settled: str, unsure: str, language: str }
    /// It heard everything it is going to.
    Ended
    /// From `access` and `ask`: the microphone, and on an iPhone also speech recognition.
    Access(native.Access)
    /// Whether this device can turn speech into words.
    Here(native.Here)
    /// `denied`: the person said no. `missing`: no recognizer for this language. `unavailable`: this device has none.
    /// `failed`: it broke off.
    Failed(native.Error)
}
```

### dictation.here

Asks whether this device can turn speech into words, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### dictation.access

Whether the app may listen, without asking the person. Answered with `Access`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### dictation.ask

Asks for permission where the system still asks, and answers `Access` either way.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### dictation.listen

Starts to listen. `language` is a code such as "en-US", or "" for the phone's own. Asks for permission the first time.
What plays in the app pauses meanwhile; a phone call ends it, keeping the words. Not while `recorder` records.

```blood
pub fn listen<Msg>(mut c: ui.Cmds<Msg>, language: str) -> u64
```

### dictation.finish

Turns the microphone off and lets the last words settle. `Ended` follows.

```blood
pub fn finish<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### dictation.cancel

Turns the microphone off at once. Nothing follows.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### dictation.level

How loud it is while `dictation.listen` listens, in decibels. The first one means that the microphone is on.

```blood
pub fn level(decibels: f64) -> dictation.Event
```

### dictation.words

Everything the person said so far: what stays, and what the recognizer may still change.

```blood
pub fn words(settled: str, unsure: str = "") -> dictation.Event
```

### dictation.ended

The last words are in, after `dictation.finish`.

```blood
pub fn ended() -> dictation.Event
```

## files

### Entry

```blood
pub struct Entry { pub name: str, pub size: i64, pub folder: bool }
```

### Info

One file or folder, as `info` tells it. `mime` goes by the name's ending and is "" for one nobody knows, `modified`
is in seconds since 1970 and 0 where it is not told. A folder's `size` is 0.

```blood
pub struct Info { pub path: str, pub exists: bool, pub folder: bool = false, pub size: i64 = 0, pub mime: str = "", pub modified: f64 = 0.0 }
```

### Picked

A copy of a file the person picked, under `tmp:`: `path` ends in its `name`.

```blood
pub struct Picked { pub path: str, pub name: str, pub size: i64 = 0, pub mime: str = "" }
```

### Event

```blood
pub enum Event {
    Data { path: str, bytes: Vec<u8> }
    /// What `read_text` asked for.
    Text { path: str, text: str }
    Names { path: str, entries: Vec<Entry> }
    Info(Info)
    /// Written, removed, copied or moved.
    Done(str)
    /// Copies of what the person picked.
    Picked(Vec<Picked>)
    Failed(native.Error)
}
```

### files.read

Reads a whole file, and answers `Data` with its bytes.

```blood
pub fn read<Msg>(mut c: ui.Cmds<Msg>, path: str) -> u64
```

### files.read_text

Reads a whole file of UTF-8, and answers `Text`. Other bytes answer `Failed`.

```blood
pub fn read_text<Msg>(mut c: ui.Cmds<Msg>, path: str) -> u64
```

### files.write_text

`write` for text.

```blood
pub fn write_text<Msg>(mut c: ui.Cmds<Msg>, path: str, text: str) -> u64
```

### files.write

Replaces the file in one step, and makes the folders it needs.

```blood
pub fn write<Msg>(mut c: ui.Cmds<Msg>, path: str, bytes: [u8]) -> u64
```

### files.remove

Deletes a file or a folder with what is in it, and answers `Done`.

```blood
pub fn remove<Msg>(mut c: ui.Cmds<Msg>, path: str) -> u64
```

### files.list

What is in a folder, "" for the app's Documents, and answers `Names`.

```blood
pub fn list<Msg>(mut c: ui.Cmds<Msg>, folder: str) -> u64
```

### files.info

Whether there is a file or a folder, and how large, of what kind and how old: answers `Info`. A path that is not
there is `exists: false`, not `Failed`.

```blood
pub fn info<Msg>(mut c: ui.Cmds<Msg>, path: str) -> u64
```

### files.copy

Copies a file, or a folder with what is in it, and answers `Done(to)`. It makes the folders it needs, and answers
`Failed` when something is at `to` already: `remove` it first.

```blood
pub fn copy<Msg>(mut c: ui.Cmds<Msg>, from: str, to: str) -> u64
```

### files.rename

`copy`, and `from` is gone after it: a new name, or another folder.

```blood
pub fn rename<Msg>(mut c: ui.Cmds<Msg>, from: str, to: str) -> u64
```

### files.pick

Lets the person pick files, and answers `Picked`. `kinds` are MIME types such as "application/pdf" or "image/*", or Apple's names for the
common ones such as "public.image" and "com.adobe.pdf" (`ui.mime_of_kind`). None is any file. A kind nobody knows
answers `Failed`.

```blood
pub fn pick<Msg>(mut c: ui.Cmds<Msg>, kinds: [str], many: bool) -> u64
```

## geofence

### geofence.crossed

The phone went into the `geofence` called `id`, or out of it.

```blood
pub fn crossed(id: str, inside: bool = true, job: u64 = 1) -> geofence.Event
```

### Fence

A circle on the ground. `radius` is in meters, and phones are not sure of less than about 100.

```blood
pub struct Fence { pub id: str, pub lat: f64, pub lon: f64, pub radius: f64 = 150.0 }
```

### Event

```blood
pub enum Event {
    /// Whether this phone can watch fences. A browser cannot.
    Here(native.Here)
    /// From `access` and `ask`. `.Allowed` is the location at all times, which the app needs to hear anything while it
    /// is closed; `.Partly` is only while it is open.
    Access(native.Access)
    /// The phone went into the fence `id`, or out of it.
    Crossed { id: str, inside: bool, job: u64 }
    /// The fences being watched, after `list`.
    Fences(Vec<Fence>)
    Failed(native.Error)
}
```

### geofence.here

Asks whether this phone can watch fences, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### geofence.access

Whether the app may use the location, without asking the person. Answered with `Access`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### geofence.ask

Asks for the location, then for it at all times, and answers `Access`. Android opens its settings page for the second.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### geofence.add

Watches a fence, also after the app is closed and the phone restarted, and on Android again after location was switched
off and on. One with the same `id` is replaced. An iPhone watches 20 at most.

```blood
pub fn add<Msg>(mut c: ui.Cmds<Msg>, f: Fence) -> u64
```

### geofence.remove

Stops watching the fence `id`.

```blood
pub fn remove<Msg>(mut c: ui.Cmds<Msg>, id: str) -> u64
```

### geofence.list

The fences being watched, answered with `Fences`.

```blood
pub fn list<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## haptics

### Weight

```blood
pub enum Weight { Light, Medium, Heavy, Soft, Rigid }
```

### Outcome

```blood
pub enum Outcome { Success, Warning, Error }
```

### Event

```blood
pub enum Event {
    /// Whether a tap can be felt here.
    Here(native.Here)
    Failed(native.Error)
}
```

### haptics.tap

A single tap, such as when something snaps into place.

```blood
pub fn tap<Msg>(mut c: ui.Cmds<Msg>, weight: Weight = .Medium)
```

### haptics.tick

The small tick of a value passing by.

```blood
pub fn tick<Msg>(mut c: ui.Cmds<Msg>)
```

### haptics.outcome

How something ended.

```blood
pub fn outcome<Msg>(mut c: ui.Cmds<Msg>, o: Outcome)
```

### haptics.here

Asks whether a tap can be felt here, answered with `Here`. The other calls do nothing where it cannot.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## health

### health.daily

One value a day, oldest first and the last of them today's: what `health.daily` answers. `today` is when today began.

```blood
pub fn daily(kind: health.Kind, values: [f64], today: f64 = 1_700_000_000.0) -> health.Event
```

### health.synced

`health.sync` kept it: how many entries it wrote and removed, and the kinds the person does not let the app write.

```blood
pub fn synced(written: i64 = 0, removed: i64 = 0, refused: Vec<health.Kind> = []) -> health.Event
```

### health.news

Others wrote or removed values of these kinds, which `health.wake_on` tells: `p.says(mut app, health.fake.news([.Weight]))`.

```blood
pub fn news(kinds: [health.Kind]) -> health.Event
```

### Kind

```blood
pub enum Kind {
    Steps, Distance, Flights, ActiveEnergy, RestingEnergy, ExerciseMinutes
    HeartRate, RestingHeartRate, HeartRateVariability, BloodOxygen, BreathingRate
    Weight, Height, BodyFat, BodyTemperature, BloodGlucose, Water, Caffeine, Calories
    // What food holds, as Health lists it.
    Protein, Carbs, Fat, Fiber, Sugar, SaturatedFat, MonounsaturatedFat, PolyunsaturatedFat
    Cholesterol, Sodium, Potassium, Calcium, Iron, Magnesium, Phosphorus, Zinc
    Copper, Manganese, Selenium, VitaminA, VitaminC, VitaminD, VitaminE, VitaminK
    Thiamin, Riboflavin, Niacin, PantothenicAcid, VitaminB6, Folate, VitaminB12
    CyclingDistance, SwimmingDistance
}
```

### health.Kind.unit

The unit its values are in.

```blood
pub fn Kind.unit(k: Kind) -> str
```

### Value

`at` is in seconds since 1970.

```blood
pub struct Value { pub at: f64, pub value: f64 }
```

### Sleep

One night's stretch. `stage` is "bed", "awake", "core", "deep", "rem" or "asleep".

```blood
pub struct Sleep { pub from: f64, pub to: f64, pub stage: str }
```

### Entry

A single value as an app or a device wrote it. `id` stays the same each time it is read.

```blood
pub struct Entry { pub id: str, pub at: f64, pub value: f64 }
```

### Workout

A workout from any app or a watch. `sport` is "running", "strength", "cycling" and so on, or "other". What was not
measured is 0. `seconds` leaves out the pauses; the heart rates are the average and the highest.

```blood
pub struct Workout { pub id: str, pub sport: str, pub from: f64, pub to: f64, pub kcal: f64, pub meters: f64, pub app: str, pub seconds: f64 = 0.0, pub heart: f64 = 0.0, pub heart_most: f64 = 0.0 }
```

### Reach

How far back a kind may be read: nothing from before `since`, in seconds since 1970. `None` is all of it.

```blood
pub struct Reach { pub kind: Kind, pub since: Option<f64> }
```

### Event

```blood
pub enum Event {
    /// Whether this device has Health at all: `.NoneHere` in a browser, on a Mac and before Android 14, `.NotSetUp`
    /// in a build signed without Health or an Android app that names no health permission.
    Here(native.Here)
    /// The question was asked and answered. It does not say how, so health has no `access` and no `native.Access`.
    Asked
    /// A total since midnight, or an average for kinds that do not add up.
    Today { kind: Kind, value: f64 }
    /// One value for each day, oldest first.
    Daily { kind: Kind, days: Vec<Value> }
    /// The single values, newest first.
    Entries { kind: Kind, all: Vec<Entry> }
    Latest { kind: Kind, value: Option<Value> }
    Slept(Vec<Sleep>)
    Trained(Vec<Workout>)
    /// New values came in for a kind you watch.
    Changed(Kind)
    Saved(Kind)
    /// `sync` is done: how many of its entries were written and how many taken out (a changed one is both), and which of
    /// its kinds the app may not write.
    Synced { written: i64, removed: i64, refused: Vec<Kind> }
    /// The kinds of `writable` that the app may write.
    Writable(Vec<Kind>)
    /// After `wake_on`: values came in from elsewhere, or were removed. When the app is not on screen, `update` runs
    /// without drawing: say `native.done(cmds, job)` when you have finished. Until then the phone tells it again.
    News { kinds: Vec<Kind>, job: u64 }
    /// How far back you may read what `shared` asked about. `sleep` and `workouts` are `None` too when you did not ask.
    Shared { kinds: Vec<Reach>, sleep: Option<f64>, workouts: Option<f64> }
    Failed(native.Error)
}
```

### health.here

Asks whether there is a Health to ask, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### health.ask

Asks to read some kinds and write others, and to read sleep and workouts. Ask only for what the screen in front needs.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>, read: [Kind], write: [Kind], sleep: bool, workouts: bool = false) -> u64
```

### health.today

Today's total since midnight, or average for kinds that do not add up, answered with `Today`.

```blood
pub fn today<Msg>(mut c: ui.Cmds<Msg>, k: Kind) -> u64
```

### health.daily

`others` leaves out what this app saved itself.

```blood
pub fn daily<Msg>(mut c: ui.Cmds<Msg>, k: Kind, days: i64, others: bool = false) -> u64
```

### health.entries

Every single value of the last `days` days, for kinds that are measured now and then, such as weight.

```blood
pub fn entries<Msg>(mut c: ui.Cmds<Msg>, k: Kind, days: i64, others: bool = false) -> u64
```

### health.latest

The newest single value of a kind, answered with `Latest`.

```blood
pub fn latest<Msg>(mut c: ui.Cmds<Msg>, k: Kind) -> u64
```

### health.sleep

Sleep over the last `days` days.

```blood
pub fn sleep<Msg>(mut c: ui.Cmds<Msg>, days: i64) -> u64
```

### health.workouts

Workouts of the last `days` days, newest first.

```blood
pub fn workouts<Msg>(mut c: ui.Cmds<Msg>, days: i64) -> u64
```

### health.save

Saves one value, measured now or at `at` (seconds since 1970). A meal, or anything that may change or be removed
later, goes in with `sync`.

```blood
pub fn save<Msg>(mut c: ui.Cmds<Msg>, k: Kind, value: f64, at: Option<f64> = .None) -> u64
```

### health.watch

Sends `Changed` when Health gets new values, until `unwatch`.

```blood
pub fn watch<Msg>(mut c: ui.Cmds<Msg>, k: Kind) -> u64
```

### health.shared

How far back each may be read. On an iPhone with iOS 27 a person can share only a stretch of their data. Android shows
an app nothing from more than 30 days before it was first allowed to read, unless app.json names
`android.permission.health.READ_HEALTH_DATA_HISTORY` and the person agrees to that too. Say so where you show history.

```blood
pub fn shared<Msg>(mut c: ui.Cmds<Msg>, kinds: [Kind], sleep: bool = false, workouts: bool = false) -> u64
```

### health.unwatch

Ends a `watch`.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### Record

Something the app has, to be kept in Health: a meal with what it holds, a weigh-in, a drink of water. `id` is the
app's own and stays with it through every change, `at` is in seconds since 1970 and not in the future, and `name` is
what a meal is called. Values are in the unit of their kind.

```blood
pub struct Record { pub id: str, pub at: f64, pub values: Vec<health.Amount>, pub name: str = "" }
```

### Amount

One value of a `Record`.

```blood
pub struct Amount { pub kind: Kind, pub value: f64 }
```

### Item

What `sync` hands the phone, made from a `Record`: one sample, or for a meal's values one food entry. `mark` changes
with anything in it, and is how the phone knows what it already holds.

```blood
pub struct Item { pub id: str, pub at: f64, pub name: str, pub food: bool, pub mark: u32, pub values: Vec<health.Amount> }
```

### health.sync

Makes what Health holds of this app's own, from `from` until `until` (seconds since 1970), match `records`: what
changed is replaced, what is not among them is removed, what is new is written and what is right is left alone.
Other apps' data is never touched. Only the kinds in `kinds` and in the records are looked at, so name in `kinds`
what may now have nothing left: an empty `records` with `[.Weight]` removes the app's weigh-ins of that stretch. A
meal is one entry, so any kind of food names all of the app's food. A record outside the stretch is left out, and of
two with one `id` the later counts. Answered with `Synced`. Kinds the person does not let the app write are skipped
and named there.

```blood
pub fn sync<Msg>(mut c: ui.Cmds<Msg>, from: f64, until: f64, kinds: [Kind], records: Vec<Record> = []) -> u64
```

### health.wake_on

From here on, new values of these kinds that other apps and devices write wake the app, also while it is closed:
`update` hears `News` without drawing. It is kept, and asking again changes nothing, so ask at every start. An empty
list ends it.

```blood
pub fn wake_on<Msg>(mut c: ui.Cmds<Msg>, kinds: [Kind]) -> u64
```

### health.writable

Which of these the app may write now, as the person last answered, answered with `Writable`.

```blood
pub fn writable<Msg>(mut c: ui.Cmds<Msg>, kinds: [Kind]) -> u64
```

## http

### http.got

A server's answer to `http.send`.

```blood
pub fn got(status: i64, body: str) -> http.Event
```

### http.offline

No answer from a server: no network.

```blood
pub fn offline() -> http.Event
```

### Header

```blood
pub struct Header { pub name: str, pub value: str }
```

### Request

```blood
pub struct Request {
    pub url: str
    pub method: str = "GET"
    pub headers: Vec<Header> = []
    pub body: Vec<u8> = []
    /// Seconds without any data before it gives up. 0 or less means no limit.
    pub timeout: f64 = 60.0
    /// Writes the answer to this file, named as in `files`, and leaves `body` empty. For anything large.
    pub save_to: str = ""
    /// On the web, sends the browser's cookies to a server on another address too, and keeps those it sets. That server
    /// has to name the page's address in `Access-Control-Allow-Origin`, not `*`, and answer
    /// `Access-Control-Allow-Credentials: true`. iPhone and Android keep no cookies: send them as a header.
    pub cookies: bool = false
}
```

### Response

```blood
pub struct Response { pub status: i64, pub headers: Vec<Header>, pub body: Vec<u8> }
```

### http.Response.ok

```blood
pub fn Response.ok(r: Response) -> bool
```

### http.Response.text

```blood
pub fn Response.text(r: Response) -> str
```

### http.Response.header

A header by its lowercase name, or "".

```blood
pub fn Response.header(r: Response, name: str) -> str
```

### Event

```blood
pub enum Event {
    /// The server answered, whatever the status.
    Got(Response)
    /// How much of the answer is in, 0 to 1. Only with `save_to`.
    Progress(f64)
    /// A web socket is open, sent something, or closed.
    Opened, Message(str), Bytes(Vec<u8>), Closed
    /// There was no answer.
    Failed(native.Error)
}
```

### http.send

Asks a server anything, with a method, headers or a time limit. Answered with `Got`.

```blood
pub fn send<Msg>(mut c: ui.Cmds<Msg>, q: Request) -> u64
```

### http.get

Asks for what is at `url`, answered with `Got`.

```blood
pub fn get<Msg>(mut c: ui.Cmds<Msg>, url: str) -> u64
```

### http.post_json

Posts JSON, for example from `std.json.encode`.

```blood
pub fn post_json<Msg>(mut c: ui.Cmds<Msg>, url: str, json: str) -> u64
```

### http.cancel

Gives up on a request.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### http.finish

Closes a socket, named by what `socket` returned.

```blood
pub fn finish<Msg>(mut c: ui.Cmds<Msg>, socket: u64)
```

### http.socket

Opens a web socket. `finish` closes it. A phone pings it while the app is in front, so that a line nothing answers
on any more fails. A browser cannot: there the app sends a message of its own now and then and waits for an answer.
On the web a `url` that begins with `/` is on the server the page came from.

```blood
pub fn socket<Msg>(mut c: ui.Cmds<Msg>, url: str) -> u64
```

### http.socket_with

The same with headers, for a server that wants a token. It fails with "denied" when the server answers 401 or 403.
Browsers do not let a page send headers with a socket: there it fails when there are any.

```blood
pub fn socket_with<Msg>(mut c: ui.Cmds<Msg>, url: str, headers: [Header]) -> u64
```

### http.write

Sends these words through the socket that `socket` opened.

```blood
pub fn write<Msg>(mut c: ui.Cmds<Msg>, socket: u64, words: str)
```

### Asked

What a call of this plugin asks a server for. A socket's has no method, body or time limit.

```blood
pub struct Asked { pub request: Request, pub socket: bool }
```

### http.asked

Reads back what a call asks for, from its name and bytes, or `.None` for a call that asks no server. It is how a
tool between the app and the phone (`vein do requests`) sees requests without knowing how they travel.

```blood
pub fn asked(name: str, args: [u8]) -> Option<Asked>
```

## library

### library.saved

What `library.save` says when it worked.

```blood
pub fn saved(path: str) -> library.Event
```

### Item

A photo or a video.

```blood
pub struct Item {
    pub id: str
    pub video: bool
    /// In pixels, the way up it is shown.
    pub width: i64
    pub height: i64
    /// When it was taken, in seconds since 1970.
    pub taken: i64
    /// How long a video is, in seconds. 0 for a photo.
    pub seconds: f64
    /// Whether it is one of the person's favorites, as `favorite` sets it. Always false on Android 10, which has none.
    pub favorite: bool = false
}
```

### Album

```blood
pub struct Album {
    pub id: str
    pub title: str
    pub count: i64
    /// Its newest item, for `picture`.
    pub cover: str
}
```

### Event

What the phone says.

```blood
pub enum Event {
    /// It is in the album. The path is the one you gave to `save`.
    Saved(str)
    /// How much of the library the app may see, from `access`, `ask` and `choose`: `.Allowed` is all of it, `.Partly`
    /// only what the person chose.
    Access(native.Access)
    Albums(Vec<Album>)
    /// Items `from` and on of an album, newest first. `more` says there are older ones.
    Page { album: str, from: i64, items: Vec<Item>, more: bool }
    /// The item as a file of the app's own, from `copy`.
    Copied { id: str, path: str }
    /// These are gone, from `delete`.
    Deleted(Vec<str>)
    /// What `favorite` or `add_to` asked for is done: ask for the page or the albums again.
    Changed
    /// Whether the app can show the library: `.NotSetUp` in an Android app that names no permission to see it, where
    /// `save` still works.
    Here(native.Here)
    Failed(native.Error)
}
```

### library.save

Puts the picture or video at `path` into the album called `album`, which is made when it is not there: an iPhone has
to see the library for this, so the person is asked for that. To add one without an album, asking only to add, use
`photos.save`. It answers `Saved`. A browser has no albums and downloads the file instead.

```blood
pub fn save<Msg>(mut c: ui.Cmds<Msg>, path: str, album: str) -> u64
```

### library.here

Asks whether the app can show the library here, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### library.access

How much of the library the app may see, without asking the person: `Access(native.Access)`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### library.ask

Asks to see the library, and answers like `access`. `albums` and `page` ask by themselves the first time, so this is
for asking at a moment of your own.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### library.choose

Where the person chose only some pictures, lets them choose again. It answers `Access`: ask for the page again.
A Mac has no such choice here.

```blood
pub fn choose<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### library.albums

The albums there are, with how many items each holds. Every item is in the album "", which is not among them.

```blood
pub fn albums<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### library.page

Up to `count` items of an album, or of the whole library for "", newest first, leaving out the first `from`.

```blood
pub fn page<Msg>(mut c: ui.Cmds<Msg>, album: str, from: i64, count: i64) -> u64
```

### library.copy

Copies the whole photo or video into the app's files, to send or to edit. An iPhone fetches it from iCloud first
when it must. A photo can be in a format such as HEIC: `photos.jpeg` makes a JPEG of it.

```blood
pub fn copy<Msg>(mut c: ui.Cmds<Msg>, id: str) -> u64
```

### library.delete

Removes these from the library. The system asks the person first; `Failed` with the code "cancelled" says they said
no, or on Android 10, which asks once for the storage and not about each picture, "denied". It answers `Deleted` with
the ids that are gone. An iPhone keeps them among the recently deleted for a while.

```blood
pub fn delete<Msg>(mut c: ui.Cmds<Msg>, ids: Vec<str>) -> u64
```

### library.favorite

Makes the item a favorite, or with `on` false no longer one, and answers `Changed`. Android asks the person first
about a picture the app did not save itself. Android 10 has no favorites and answers `Failed` with "unavailable".

```blood
pub fn favorite<Msg>(mut c: ui.Cmds<Msg>, id: str, on: bool) -> u64
```

### library.add_to

Puts these into the album with the id `album`, one of `albums`, and answers `Changed`. An iPhone lists them there
and keeps them where they were. On Android an album is a folder: the files move into it, and the system asks first
where the app may not already change them.
Android lets pictures and videos into only some folders, and an iPhone's own albums take nothing: `Failed` says so.

```blood
pub fn add_to<Msg>(mut c: ui.Cmds<Msg>, album: str, ids: Vec<str>) -> u64
```

### library.picture

What to give `vein.picture` for a small picture of the item `id`, a video's too. The phone makes it at the size it
is shown and keeps it, so a grid of thousands scrolls freely. Nothing shows without access to the item.

```blood
pub fn picture(id: str) -> str
```

## livephoto

### livephoto.here

What `livephoto.here` answers.

```blood
pub fn here(here: native.Here = .Yes) -> livephoto.Event
```

### livephoto.picked

The two files of the one `livephoto.pick` brought back.

```blood
pub fn picked(still: str = "tmp:live.heic", video: str = "tmp:live.mov") -> livephoto.Event
```

### Event

```blood
pub enum Event {
    /// Whether this device can pick one. Android and the web have nothing like it.
    Here(native.Here)
    Picked { still: str, video: str }
    Failed(native.Error)
}
```

### View

```blood
pub enum View {
    Photo { still: str, video: str }
}
```

### livephoto.here

Ask before showing a button.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### livephoto.pick

Lets the person pick one Live Photo. It needs no permission: the app gets only what they pick.

```blood
pub fn pick<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### livephoto.photo

Shows the picture. It moves while a finger rests on it. A browser shows the picture and plays the video on a press.

```blood
pub fn photo<Msg>(mut v: ui.View<Msg>, key: str, still: str, video: str, w: ui.Sizing, h: ui.Sizing, radius: f32)
```

## location

### location.at

Where `location.once` or `location.watch` finds the phone.

```blood
pub fn at(lat: f64, lon: f64) -> location.Event
```

### Place

Degrees, meters, meters per second and seconds since 1970. `speed` and `course` are negative when unknown.

```blood
pub struct Place { pub lat: f64, pub lon: f64, pub accuracy: f64, pub altitude: f64, pub speed: f64, pub course: f64, pub time: f64 }
```

### Accuracy

How exact a fix should be, under Expo's names. The more exact, the longer the first fix and the more battery: from
`.High` on a phone turns its satellite receiver on. The person may let an app know only roughly, whatever it asks.

```blood
pub enum Accuracy {
    /// Within about three kilometers, from cell towers. Costs next to nothing.
    Lowest
    /// Within about a kilometer.
    Low
    /// Within about a hundred meters, from Wi-Fi and cell towers. Enough for what is nearby.
    Balanced
    /// Within about ten meters, by satellite.
    High
    /// As exact as the phone can tell.
    Highest
    /// As exact as it can be, with the phone's motion sensors too on an iPhone. For turn-by-turn directions, and best
    /// while the phone charges.
    BestForNavigation
}
```

### Address

What stands at a place, as far as the map knows. Any part may be "". `area` is the state, province or county.

```blood
pub struct Address { pub name: str = "", pub street: str = "", pub city: str = "", pub area: str = "", pub postcode: str = "", pub country: str = "", pub country_code: str = "" }
```

### Spot

A place found by words.

```blood
pub struct Spot { pub lat: f64, pub lon: f64, pub address: Address }
```

### Event

```blood
pub enum Event {
    At(Place)
    /// From `access` and `ask`. `.Partly` is a rough place only, which the person may choose.
    Access(native.Access)
    /// The address that `address_of` asked for.
    Named(Address)
    /// The places `find` knows by those words, the likeliest first. Empty where it knows none.
    Found(Vec<Spot>)
    /// Where the top of the phone points, in degrees clockwise from north. See `compass`.
    Heading(f64)
    /// Whether this device knows where it is: `.TurnedOff` where the phone's location is switched off.
    Here(native.Here)
    Failed(native.Error)
}
```

### location.here

Asks whether this device knows where it is, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### location.access

Whether the app may know where the phone is, without asking the person. Answered with `Access`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### location.ask

Asks for permission where the system still asks, and answers `Access` either way. `once` and `watch` ask by
themselves: call this to ask at a moment of your own choosing.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### location.once

One answer, as exact as `accuracy` says. Asks for permission the first time.

```blood
pub fn once<Msg>(mut c: ui.Cmds<Msg>, accuracy: Accuracy = .Balanced) -> u64
```

### location.watch

Sends `At` whenever the phone moved about `meters`, until `unwatch`.

```blood
pub fn watch<Msg>(mut c: ui.Cmds<Msg>, meters: f64, accuracy: Accuracy = .Balanced) -> u64
```

### location.last

Where the phone last knew it was, at once and without turning anything on: for a first screen. Its `time` and
`accuracy` say how much to trust it. Fails with "missing" where the phone remembers no place, and then `once` asks.
Asks for permission the first time.

```blood
pub fn last<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### location.compass

Sends `Heading`, until `unwatch`. From true north on a phone whose app may already know where it is (`ask` first);
from magnetic north otherwise, and in a browser. The heading is that of the top of the screen, so it follows the app
as it turns.

```blood
pub fn compass<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### location.address_of

The address at a place, answered with `Named`. It asks the maps of Apple or Google, so it needs a connection, and no
permission.

```blood
pub fn address_of<Msg>(mut c: ui.Cmds<Msg>, lat: f64, lon: f64) -> u64
```

### location.find

Where an address or a place's name is, answered with `Found`. The same maps, so the same needs.

```blood
pub fn find<Msg>(mut c: ui.Cmds<Msg>, words: str) -> u64
```

### location.Place.distance

Meters between two places, along the ground.

```blood
pub fn Place.distance(a: Place, b: Place) -> f64
```

### location.unwatch

Ends a `watch` or a `compass`.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

## maps

### Region

A place and how many meters across the map shows.

```blood
pub struct Region { pub lat: f64, pub lon: f64, pub meters: f64 = 1000.0 }
```

### Pin

```blood
pub struct Pin { pub lat: f64, pub lon: f64, pub title: str = "", pub symbol: str = "" }
```

### Style

```blood
pub enum Style { Standard, Satellite, Hybrid }
```

### Spec

```blood
pub struct Spec {
    pub style: Style = .Standard
    /// Shows the person's place. Ask for it with `location` first.
    pub me: bool = false
    /// `false` for a picture of a map that does not move.
    pub moves: bool = true
}
```

### Event

```blood
pub enum Event {
    /// The person moved the map here.
    Moved(Region)
    /// They tapped pin number `0` and so on.
    Tapped(u64)
    /// They held a finger on this place.
    Held(f64, f64)
}
```

### View

```blood
pub enum View {
    /// The map itself.
    Map { area: Region, style: Style, me: bool, moves: bool, pins: [Pin] }
}
```

### maps.map

The map goes to `area` whenever the app changes it.

```blood
pub fn map<Msg>(mut v: ui.View<Msg>, key: str, area: Region, pins: [Pin], spec: Spec, w: ui.Sizing, h: ui.Sizing, radius: f32, send: |Event| -> Option<Msg>)
```

### maps.said

```blood
pub fn said(mut r: native.Reply) -> Option<Event>
```

## nfc

### Kind

What a record is.

```blood
pub enum Kind { Text, Link, Data }
```

### Record

One of the things a tag holds. `text`, `link` and `data` make them.

```blood
pub struct Record {
    pub kind: Kind
    /// The type of a `Data` record, such as "application/json". "" for the others.
    pub mime: str
    /// The words of a `Text` record, or the address of a `Link` one.
    pub text: str
    /// What a `Data` record holds.
    pub bytes: Vec<u8>
}
```

### Tag

A tag that was held to the phone.

```blood
pub struct Tag {
    /// The number it was made with, in hex. "" on an iPhone, which does not say.
    pub id: str
    /// None on a blank tag.
    pub records: Vec<Record>
    pub writable: bool
    /// How many bytes its records may take up together. 0 when that is not known.
    pub room: i64
}
```

### Event

What the phone says.

```blood
pub enum Event {
    /// From `here`: whether this device can reach tags.
    Here(native.Here)
    /// From `read`.
    Read(Tag)
    /// From `write`.
    Written
    Failed(native.Error)
}
```

### nfc.here

Asks whether this device can reach tags, and answers `Here`. Ask before you show a button for it.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### nfc.read

Waits for a tag to be held to the phone and answers `Read`, once. An iPhone shows its own sheet with `message` on it;
elsewhere say on your screen that the app is waiting. `cancel` with the number this returns stops waiting.

```blood
pub fn read<Msg>(mut c: ui.Cmds<Msg>, message: str = "Hold your phone near the tag.") -> u64
```

### nfc.write

Waits for a tag like `read`, puts `records` in place of what it held, and answers `Written`.

```blood
pub fn write<Msg>(mut c: ui.Cmds<Msg>, records: Vec<Record>, message: str = "Hold your phone near the tag.") -> u64
```

### nfc.cancel

Stops waiting for a tag: `id` is what `read` or `write` returned. Nothing more is heard of it.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### nfc.text

Words, in the phone's language.

```blood
pub fn text(words: str) -> Record
```

### nfc.link

A web address, or any other link. A phone that is held to the tag without your app open offers to follow it.

```blood
pub fn link(url: str) -> Record
```

### nfc.data

Bytes of a kind you name with a MIME type, such as "application/json".

```blood
pub fn data(mime: str, bytes: [u8]) -> Record
```

## notify

### notify.access

Whether the app may show notes: what `notify.access` and `notify.ask` answer. `notify.fake.access(.SettingsOnly)` is a
person who said no.

```blood
pub fn access(may: native.Access = .Allowed) -> notify.Event
```

### notify.exact

Whether notes come at their moment: what `notify.exact` and `notify.ask_exact` answer. `notify.fake.exact(.SettingsOnly)`
is an Android phone where the person has not allowed it.

```blood
pub fn exact(may: native.Access = .Allowed) -> notify.Event
```

### Note

```blood
pub struct Note {
    /// A new note with the same id replaces the old one.
    pub id: str
    pub title: str
    pub body: str = ""
    /// Comes back in `Tapped`.
    pub data: str = ""
    pub sound: bool = true
    /// The number on the app's icon. Negative leaves it alone.
    pub badge: i64 = -1
    /// Buttons under the notification.
    pub buttons: Vec<Button> = []
    /// The Android channel it belongs to, made with `channel`. "" is the app's own.
    pub channel: str = ""
}
```

### Importance

How much a channel may interrupt: in the list only, with a sound, or also dropping in from the top.

```blood
pub enum Importance { Low, Normal, High }
```

### Channel

A kind of notification, which people can turn off by itself in Android's settings. Android keeps what the channel was
first made with, apart from its name.

```blood
pub struct Channel { pub id: str, pub name: str, pub importance: Importance = .High, pub sound: bool = true, pub vibrate: bool = true }
```

### Button

```blood
pub struct Button { pub id: str, pub words: str, pub destructive: bool = false }
```

### Every

How often `every` brings a note. Times of day are the phone's own, so 9 stays 9 when the clocks change.

```blood
pub enum Every {
    /// Every so many seconds from now on, 60 at least.
    Seconds(f64)
    /// Every week on this day at this time: `.Week { day: .Mon, hour: 9, minute: 0 }`.
    Week { day: std.time.Weekday, hour: i64, minute: i64 }
    /// Every month on this day at this time. A month without that day brings it on the 1st of the next, so the 31st
    /// comes on 1 March for February: keep to 1 to 28 to have it every month on its day.
    Month { day: i64, hour: i64, minute: i64 }
}
```

### Event

```blood
pub enum Event {
    /// From `here`: whether this device can show notes. Some browsers cannot.
    Here(native.Here)
    /// From `access` and `ask`: whether the app may. An iPhone says `Partly` when notes only come in quietly.
    Access(native.Access)
    /// The person tapped the note, or the button `button`. `data` as in `Arrived`.
    Tapped { id: str, button: str, data: str }
    /// It came while the app was open. It is shown anyway. `data` is `Note.data`, or what a server put under "data", or
    /// without that everything it sent beside the words to show, as JSON.
    Arrived { id: str, title: str, body: str, data: str }
    Scheduled(str)
    /// The ids still to come.
    Waiting(Vec<str>)
    /// From `exact` and `ask_exact`: whether notes come at their moment. `SettingsOnly` says they may come late until the
    /// person allows it, and `Partly` that they may and there is nothing to allow.
    Exact(native.Access)
    Failed(native.Error)
}
```

### notify.here

Whether this device can show notes, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### notify.access

Whether the app may, without asking the person. Answered with `Access`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### notify.ask

Asks for permission where the system still asks (`CanAsk`), and answers `Access` either way.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### notify.after

Shows the note once, this many seconds from now. Answered with `Scheduled`.

```blood
pub fn after<Msg>(mut c: ui.Cmds<Msg>, note: Note, seconds: f64) -> u64
```

### notify.daily

Every day at this time.

```blood
pub fn daily<Msg>(mut c: ui.Cmds<Msg>, note: Note, hour: i64, minute: i64) -> u64
```

### notify.at

Once, at this moment in seconds since 1970, not milliseconds.

```blood
pub fn at<Msg>(mut c: ui.Cmds<Msg>, note: Note, time: f64) -> u64
```

### notify.every

Again and again: every so many seconds, weekly or monthly, until `cancel`. Answered with `Scheduled`.

```blood
let _ = notify.every(mut cmds, note, .Week { day: .Mon, hour: 9, minute: 0 })
```

```blood
pub fn every<Msg>(mut c: ui.Cmds<Msg>, note: Note, how: Every) -> u64
```

### notify.cancel

Takes back a note, waiting or shown.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>, id: str)
```

### notify.cancel_all

Takes back every note, waiting or shown.

```blood
pub fn cancel_all<Msg>(mut c: ui.Cmds<Msg>)
```

### notify.waiting

The ids of the notes still to come, answered with `Waiting`.

```blood
pub fn waiting<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### notify.badge

The number on the app's icon, 0 for none. Android counts the notes shown by itself: there only 0 does something,
and takes them all away.

```blood
pub fn badge<Msg>(mut c: ui.Cmds<Msg>, n: i64)
```

### notify.category

Names a set of buttons that a message from a server can ask for by `id`, as its "category".

```blood
pub fn category<Msg>(mut c: ui.Cmds<Msg>, id: str, buttons: Vec<Button>)
```

### notify.channel

Makes or renames an Android channel. Elsewhere it does nothing.

```blood
pub fn channel<Msg>(mut c: ui.Cmds<Msg>, ch: Channel)
```

### notify.exact

Whether a note comes at its moment, answered with `Exact`. An iPhone's does; Android's may come late: see
"On time on Android" in docs/device.md.

```blood
pub fn exact<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### notify.ask_exact

Opens the page where the person allows that, where they can, and answers `Exact` once they are back.

```blood
pub fn ask_exact<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## ocr

### ocr.here

What `ocr.here` answers.

```blood
pub fn here(here: native.Here = .Yes) -> ocr.Event
```

### ocr.read

What `ocr.read` found: a line for each text, one under another, its words apart at the spaces. No texts is a
picture with nothing written on it.

```blood
pub fn read(texts: Vec<str>, languages: Vec<str> = ["en"]) -> ocr.Event
```

### Point

A place in the picture: pixels from its top left, with the picture the way up it is shown.

```blood
pub struct Point { pub x: f64, pub y: f64 }
```

### Corners

The four corners of a word or a line, named as the text reads, not as the picture hangs: `top_left` is where the
text begins, at the top of its letters. On a straight picture they are a rectangle's.

```blood
pub struct Corners { pub top_left: ocr.Point, pub top_right: ocr.Point, pub bottom_right: ocr.Point, pub bottom_left: ocr.Point }
```

### Word

```blood
pub struct Word { pub text: str, pub at: ocr.Corners }
```

### Line

```blood
pub struct Line { pub text: str, pub at: ocr.Corners, pub words: Vec<ocr.Word> }
```

### Page

What a picture says.

```blood
pub struct Page {
    /// The picture's size in pixels, the way up it is shown: what the corners are measured in.
    pub width: i64
    pub height: i64
    /// The languages it was read as, such as "en-US" or "ja".
    pub languages: Vec<str>
    /// In the order the device finds them: on a straight page mostly from the top down, on a turned picture not always
    /// the order one reads in. Empty where nothing was found.
    pub lines: Vec<ocr.Line>
}
```

### Event

```blood
pub enum Event {
    /// Whether this device can read pictures. A browser cannot.
    Here(native.Here)
    Read(ocr.Page)
    /// `unavailable`: no model reads the language asked for, or the device cannot read at all. `missing`: there is no
    /// such file, or the app does not carry the alphabet's model, and the words say what to add to app.json. `failed`:
    /// the file is no picture that can be read.
    Failed(native.Error)
}
```

### ocr.here

Ask before showing a button.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### ocr.read

Reads the words in the picture at `path`: one that `photos`, `camera`, `files` or `scanner` gave, or an `asset:`.

`languages` says what to expect, as codes such as "en", "ja" or "ru", the most likely first. None means the
languages the device itself is set to. On Android, one alphabet besides Latin at a time: Latin words are read along
with it. With no languages given, an Android phone set to a language it has no model for reads the Latin letters
and leaves the rest, and `languages` in the answer says so.

A second read may be asked for while one runs: each is answered with the number this returns.

```blood
pub fn read<Msg>(mut c: ui.Cmds<Msg>, path: str, languages: Vec<str> = []) -> u64
```

## passkeys

### passkeys.made

What `passkeys.create` brings back, to send to a server.

```blood
pub fn made(json: str = "{\"id\":\"test\"}") -> passkeys.Event
```

### passkeys.signed_in

What `passkeys.sign_in` brings back.

```blood
pub fn signed_in(json: str = "{\"id\":\"test\"}") -> passkeys.Event
```

### Event

```blood
pub enum Event {
    /// From `here`: whether there are passkeys here. An Android before 14 without Google Play services, or with one too
    /// old, has none, and neither have some browsers.
    Here(native.Here)
    /// A passkey was made: send this to your server, which keeps the public key in it.
    Made(str)
    /// The person used one: send this to your server, which checks the signature.
    SignedIn(str)
    /// `error.code` is "cancelled" when the person closed the sheet, "missing" when there is no passkey to use.
    Failed(native.Error)
}
```

### passkeys.here

Whether to show the button.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### passkeys.create

Makes a passkey. `options` is your server's `PublicKeyCredentialCreationOptionsJSON`.

```blood
pub fn create<Msg>(mut c: ui.Cmds<Msg>, options: str) -> u64
```

### passkeys.sign_in

Signs in with one. `options` is your server's `PublicKeyCredentialRequestOptionsJSON`.

```blood
pub fn sign_in<Msg>(mut c: ui.Cmds<Msg>, options: str) -> u64
```

## photos

### Shape

The shapes the screen offers. `Wide` is 4:3 and `Wider` 16:9, upright for an upright picture.

```blood
pub enum Shape { Free, Square, Wide, Wider }
```

### Cropper

A picture being cut. Keep one in your app and hand it every `CropTap`.

```blood
pub struct App { crop: photos.Cropper = photos.Cropper {} }             // keep it in the app
.Picked(all) => if s.crop.cut(all) is .Some(photo) { s.face = photo.path.clone() } else { s.crop.open(all[0]) }
photos.cropper(mut v, e, s.crop) { move t => .Crop(t) }           // once, in the screen, outside its lists
.Crop(t) => s.crop.follow(t, mut cmds)                                    // in `update`
```

```blood
pub struct Cropper {
    pub open: bool = false
    /// Done was tapped and the cut picture has not come yet.
    cutting: bool = false
    pub path: str = ""
    pub shape: Shape = .Free
    /// The only shape offered, width over height: 1.0 for a face. `.None` lets the person choose.
    pub only: Option<f64> = .None
    /// The longer side of the cut picture is at most this. 0 leaves it as large as it was cut.
    pub longest: i64 = 0
    /// Quarter turns clockwise, 0 to 3.
    pub turns: i64 = 0
    wide: f64 = 0.0
    high: f64 = 0.0
    kept: Area = Area {}
    /// The part as it was when the fingers took hold, and whether they hold a corner of it.
    held: Option<Area> = .None
    corner: bool = false
}
```

### CropTap

What the crop screen's buttons and fingers say. `dx` and `dy` are pixels of the picture since the fingers took
hold, and the `bool` last says that they let go with this.

```blood
pub enum CropTap {
    Cancel
    Done
    Turn
    Shaped(Shape)
    Moved(f64, f64, bool)
    /// Times as large, about the point `fx`, `fy` of the part as held, and how far the fingers' middle went.
    Pinched(f64, f64, f64, f64, f64, bool)
    /// The corner, clockwise from the top left, and how far it went.
    Cornered(i64, f64, f64, bool)
    /// The fingers were taken away from it.
    Let
}
```

### photos.Cropper.open

Opens the screen on a picture as `photos.pick` told of it, with all of it kept, or with `only` the
largest part of that shape.

```blood
pub fn Cropper.open(mut c: Cropper, photo: Photo, only: Option<f64> = .None)
```

### photos.Cropper.cut

The cut picture, when `all` is what Done asked for. `.None` for any other pick, which is yours to open.

```blood
pub fn Cropper.cut(mut c: Cropper, all: Vec<Photo>) -> Option<Photo>
```

### photos.Cropper.failed

Call on `Failed`: a cut that did not happen is not waited for, so the next pick is taken for itself.

```blood
pub fn Cropper.failed(mut c: Cropper)
```

### photos.Cropper.area

The part to keep, in whole pixels of the picture as turned.

```blood
pub fn Cropper.area(c: Cropper) -> Crop
```

### photos.Cropper.change

The change that cuts the picture as the screen shows it, for `photos.edit`.

```blood
pub fn Cropper.change(c: Cropper) -> Edit
```

### photos.Cropper.follow

Takes what the screen says. Done closes it and asks for the cut picture with `photos.edit`.

```blood
pub fn Cropper.follow<Msg>(mut c: Cropper, t: CropTap, mut cmds: ui.Cmds<Msg>)
```

### photos.cropper

The crop screen over the whole window, while `c.open`. `send` wraps what it says in a message of yours, and
`c.follow` takes it in `update`.

```blood
pub fn cropper<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: vein.Env, c: Cropper, send: |move CropTap| -> Msg)
```

### photos.picked

What the person picks in `photos.pick`, and what `photos.jpeg`, `edit` and `frame` make. A path that ends ".mp4" or
".mov" is a video of twelve seconds.

```blood
pub fn picked(paths: Vec<str>) -> photos.Event
```

### Photo

A copy the app may keep using until iOS cleans up. `path` works with `files` and `vein.image`.

```blood
pub struct Photo {
    pub path: str
    pub width: i64
    pub height: i64
    /// How long a video runs, in seconds, and 0 for a picture.
    pub length: f64 = 0.0
    /// The file's size in bytes, and what is in it, such as "image/jpeg", "image/heic" or "video/mp4".
    pub size: i64 = 0
    pub mime: str = ""
}
```

### Media

What to let the person choose from.

```blood
pub enum Media { Pictures, Videos, Both }
```

### Event

What the phone says.

```blood
pub enum Event {
    /// The pictures or videos, from any of the calls below but `save`.
    Picked(Vec<Photo>)
    /// It is in the person's photos. The path is the one you gave to `save`.
    Saved(str)
    Failed(native.Error)
}
```

### photos.pick

Lets the person pick one picture, or up to `limit` of them, or as many as the system lets them where `limit` is 0.
`what` can be `.Videos` or `.Both` instead. It needs no permission: the app gets only what they pick.

```blood
pub fn pick<Msg>(mut c: ui.Cmds<Msg>, limit: i64 = 1, what: Media = .Pictures) -> u64
```

### photos.save

Adds the picture or video at `path` to the person's photos: the person is asked to let the app add, never to look.
It answers `Saved`. To put it in an album of your own use `library.save`, which has to see the library. A browser
downloads the file instead.

```blood
pub fn save<Msg>(mut c: ui.Cmds<Msg>, path: str) -> u64
```

### photos.jpeg

An upright JPEG copy of the picture at `path`, at most `longest` pixels on its longer side, for sending somewhere:
a library's pictures can be large, and a format a server does not take. It answers `Picked` with the one copy.

```blood
pub fn jpeg<Msg>(mut c: ui.Cmds<Msg>, path: str, longest: i64) -> u64
```

### photos.frame

A still from the video at `path`, `seconds` into it, as a JPEG at most `longest` pixels on its longer side, or
full size for 0. It answers `Picked` with the one picture.

```blood
pub fn frame<Msg>(mut c: ui.Cmds<Msg>, path: str, seconds: f64, longest: i64 = 0) -> u64
```

### Crop

A part of a picture, in pixels from its top left corner.

```blood
pub struct Crop { pub x: i64, pub y: i64, pub width: i64, pub height: i64 }
```

### Edit

What to do to a picture, in this order: mirror, turn, crop, resize. Say only what you want done:
`photos.Edit { turn: 90.0, longest: 1600 }`.

```blood
pub struct Edit {
    /// Swaps left and right.
    pub mirror: bool = false
    /// Degrees clockwise. The picture grows to hold its corners.
    pub turn: f64 = 0.0
    /// The part to keep, of the picture as mirrored and turned.
    pub crop: Option<Crop> = .None
    /// The longer side is at most this. 0 leaves the size.
    pub longest: i64 = 0
    /// An exact size, and it wins over `longest`. With one of them 0, the proportions are kept.
    pub width: i64 = 0
    pub height: i64 = 0
    /// Saves a PNG, which keeps see-through parts, instead of a JPEG.
    pub png: bool = false
    /// The quality of the JPEG, 0 to 1.
    pub quality: f64 = 0.82
}
```

### photos.edit

A new copy of the picture at `path`, changed as `e` says, upright whichever way the phone was held. It answers
`Picked` with the one copy. The original stays as it is.

```blood
pub fn edit<Msg>(mut c: ui.Cmds<Msg>, path: str, e: Edit) -> u64
```

## player

### player.at

Where the track `player.play` started is, and whether it is playing.

```blood
pub fn at(seconds: f64, length: f64 = 180.0, playing: bool = true) -> player.Event
```

### player.ended

The track ends.

```blood
pub fn ended() -> player.Event
```

### player.next

The person asks for the next track on the lock screen or their headphones.

```blood
pub fn next() -> player.Event
```

### player.previous

The person asks for the track before.

```blood
pub fn previous() -> player.Event
```

### Track

What to play. Say only what you want changed: `player.Track { source: "asset:talk.mp3", title: "A talk" }`.

```blood
pub struct Track {
    /// A path as in `files`, or an address that begins with "https://".
    pub source: str
    /// What the lock screen shows. `artwork` is the path of a picture.
    pub title: str = ""
    pub artist: str = ""
    pub album: str = ""
    pub artwork: str = ""
    /// Where to begin, in seconds.
    pub from: f64 = 0.0
    /// 1 is the usual speed, from 0.5 to 2.
    pub speed: f64 = 1.0
    /// From 0 to 1, of the device's own. A browser on an iPhone keeps to the device's.
    pub volume: f64 = 1.0
    /// Starts over at its end, so `Ended` does not come.
    pub loops: bool = false
    /// Shows buttons for the next and the previous track, which arrive as `Next` and `Previous`.
    pub skips: bool = false
}
```

### Event

```blood
pub enum Event {
    /// Where it is, twice a second and at once when it pauses or goes on, however that came about.
    @native.Events(newest: true)
    At { seconds: f64, length: f64, playing: bool }
    /// It played to the end. `play` another to go on.
    Ended
    /// The person asked for the next or the previous track, on the lock screen or with their headphones.
    Next
    Previous
    Failed(native.Error)
}
```

### player.play

Starts a track, in place of the one before. The number it gives is what the other calls take, and `cancel` ends
it and takes it off the lock screen.

```blood
pub fn play<Msg>(mut c: ui.Cmds<Msg>, t: Track) -> u64
```

### player.pause

Stops where it is. `resume` goes on from there.

```blood
pub fn pause<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### player.resume

Goes on after `pause`.

```blood
pub fn resume<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### player.seek

Jumps to this second of the track.

```blood
pub fn seek<Msg>(mut c: ui.Cmds<Msg>, id: u64, seconds: f64)
```

### player.set_speed

How fast it plays: 1.0 is as it was recorded.

```blood
pub fn set_speed<Msg>(mut c: ui.Cmds<Msg>, id: u64, speed: f64)
```

### player.set_volume

How loud it plays, as `Track.volume`.

```blood
pub fn set_volume<Msg>(mut c: ui.Cmds<Msg>, id: u64, volume: f64)
```

### player.set_loops

Whether it starts over at its end, as `Track.loops`.

```blood
pub fn set_loops<Msg>(mut c: ui.Cmds<Msg>, id: u64, loops: bool)
```

### player.cancel

Ends the track, and takes it off the lock screen.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

## posthog

### posthog.ready

The phone has answered all that `start` asks, for a build that is not one for development.

```blood
pub fn ready() -> posthog.Event
```

### posthog.flags

The server's answer to a request for the flags: `values` is a JSON object of each flag's key and what it says, `true`,
`false` or a variant's name.

```blood
pub fn flags(values: str) -> http.Event
```

### Host

Where the project's data is.

```blood
pub enum Host {
    US, EU
    /// Your own server, such as "https://ph.example.com".
    Own(str)
}
```

### Profiles

Whose events make a person in PostHog, which changes what your project pays for.

```blood
pub enum Profiles {
    /// Those of people who were identified, have a group or an alias. The default, as PostHog's own.
    IdentifiedOnly
    Always
    /// Nobody: `identify`, `alias` and `group` do nothing.
    Never
}
```

### Prop

One property: a name and any value that can be written as JSON. `posthog.prop("seats", 3i64)`.

```blood
pub struct Prop { pub name: str, pub json: str }
```

### posthog.prop

One property, such as `posthog.prop("plan", s.plan)`.

```blood
pub fn prop<T: std.Json>(name: str, value: T) -> posthog.Prop
```

### Flag

What a feature flag says.

```blood
pub enum Flag {
    Off, On
    /// A flag with several variants says which one.
    Variant(str)
}
```

### posthog.Flag.on

Whether it is on, or on a variant.

```blood
pub fn Flag.on(f: posthog.Flag) -> bool
```

### posthog.Flag.variant

The variant's key, or "".

```blood
pub fn Flag.variant(f: posthog.Flag) -> str
```

### Client

PostHog in an app. Keep one in your app's struct: it holds the person, the flags and what is on the way.

```blood
pub struct Client {
    /// The project's key, "phc_…". It is in the app for anyone to read, as in every app that uses PostHog.
    pub key: str
    pub host: posthog.Host = .US
    pub profiles: posthog.Profiles = .IdentifiedOnly
    /// Capture "Application Installed", "Updated", "Opened" and "Backgrounded".
    pub app_events: bool = true
    /// Load the feature flags at the start and when the person changes. An app without flags saves the requests.
    pub load_flags: bool = true
    /// Send from a development build too.
    pub in_dev: bool = false
    /// What the client holds. Leave it as it is.
    pub state: posthog.State = posthog.State.new()
}
```

### posthog.Client.start

Reads what was kept from the last time, loads the flags and captures that the app opened. Call it at
`native.Life.Started`; a call that captures or asks something does it too.

```blood
pub fn Client.start<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>)
```

### posthog.Client.capture

Something a person did, with what to know about it. What is in the properties leaves the phone: put in nothing that a
person typed and no password.

```blood
pub fn Client.capture<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, name: str, props: Vec<posthog.Prop> = [])
```

### posthog.Client.screen

The screen the person is on now: captured as "$screen", and said with every event after it.

```blood
pub fn Client.screen<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, name: str, props: Vec<posthog.Prop> = [])
```

### posthog.Client.exception

An error the app met, in PostHog's error tracking. The app's own crashes go there by themselves.

```blood
pub fn Client.exception<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, name: str, error: native.Error, props: Vec<posthog.Prop> = [])
```

### posthog.Client.identify

Who the person is, after they signed in: your own id for them. What they did before is counted as theirs. `set`
changes what PostHog knows about them, `set_once` only what it does not know yet.

```blood
pub fn Client.identify<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, id: str, set: Vec<posthog.Prop> = [], set_once: Vec<posthog.Prop> = [])
```

### posthog.Client.alias

Another name for the same person.

```blood
pub fn Client.alias<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, alias: str)
```

### posthog.Client.group

The company, team or project the person is in now, such as `group(cmds, "company", "id7")`, said with every event.

```blood
pub fn Client.group<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, kind: str, key: str, props: Vec<posthog.Prop> = [])
```

### posthog.Client.register

Properties that go with every event from now on, also after a restart.

```blood
pub fn Client.register<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, props: Vec<posthog.Prop>)
```

### posthog.Client.unregister

```blood
pub fn Client.unregister<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, name: str)
```

### posthog.Client.reset

When the person signs out: a new anonymous id, and nothing of theirs left. What waits to be sent stays theirs.

```blood
pub fn Client.reset<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>)
```

### posthog.Client.flag

What the flag `key` says, or `.None` before the flags have come or when there is none of that name. Tells PostHog
that it was read ("$feature_flag_called", once for each answer), as experiments need. In a screen use `peek`.

```blood
pub fn Client.flag<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, key: str) -> Option<posthog.Flag>
```

### posthog.Client.peek

What the flag says, without telling PostHog: for a screen.

```blood
pub fn Client.peek(c: posthog.Client, key: str) -> Option<posthog.Flag>
```

### posthog.Client.payload

What was written with the flag's answer in PostHog, as JSON.

```blood
pub fn Client.payload(c: posthog.Client, key: str) -> Option<std.json.Value>
```

### posthog.Client.reload_flags

Asks for the flags again. `take` of `.Flags` says they came.

```blood
pub fn Client.reload_flags<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>)
```

### posthog.Client.flush

Sends what waits now, without the ten seconds.

```blood
pub fn Client.flush<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>)
```

### posthog.Client.opt_out

The person said no: from this moment nothing is captured or sent, what waited is deleted, and the phone remembers.

```blood
pub fn Client.opt_out<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>)
```

### posthog.Client.opt_in

```blood
pub fn Client.opt_in<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>)
```

### posthog.Client.opted_out

What the person last said, for the switch that shows it. `false` until the phone has answered `start`.

```blood
pub fn Client.opted_out(c: posthog.Client) -> bool
```

### posthog.Client.distinct_id

The id events are captured under: yours after `identify`, else one made up on this phone. "" before `start` is done.

```blood
pub fn Client.distinct_id(c: posthog.Client) -> str
```

### Event

What the phone and the server answer, for `take`. An app looks at `.Flags`, and may look at `.Active` and
`.Inactive`, which it would otherwise not hear.

```blood
pub enum Event {
    /// The server's answer to the flags: after `take`, `peek` says the new ones.
    Flags { status: i64, body: Vec<u8> }
    /// The person looks at the app again, or no longer does: as `application.heard` says it, which this package takes.
    Active, Inactive
    /// A test's: the phone has answered everything, for a build that is not one for development.
    Ready
    Saved(str)
    Seed(secure.Dice)
    About(application.About)
    Device(device.About)
    Locale(application.Locale)
    Zone(str)
    Consent(bool)
    Batch(Vec<report.Entry>)
    Sent(i64)
    Written(u64)
}
```

### posthog.Client.heard

Reads the answers that are this package's, in `App.heard`, before the app's own `application`, `report`, `http`,
`files`, `secure` and `device`. An answer to a call of the app's own is left for them.

```blood
pub fn Client.heard(c: posthog.Client, mut r: native.Reply) -> Option<posthog.Event>
```

### posthog.Client.take

Takes what `heard` gave, in `App.update`.

```blood
pub fn Client.take<Msg>(mut c: posthog.Client, mut cmds: ui.Cmds<Msg>, e: posthog.Event)
```

### State

The client's own memory. It has nothing for an app.

```blood
pub struct State {
}
```

### Msg

```blood
pub enum Msg { Heard(posthog.Event), Start, Buy, Twice, Open, SignIn, Alias, Team, Register, SignOut, Out, In, Read, Flush, Fail, Source, About(application.Event), Allowed }
```

### App

```blood
pub struct App {
    system: vein.System = vein.System {}
    ph: posthog.Client = posthog.Client { key: "phc_test", host: .Own("http://ph.test/") }
    said: str = ""
}
```

### posthog.App.heard

```blood
pub fn App.heard(s: App, mut r: native.Reply) -> Option<Msg>
```

### posthog.App.screen

```blood
pub fn App.screen(s: App, mut v: ui.View<Msg>)
```

### posthog.App.update

```blood
pub fn App.update(mut s: App, msg: Msg, mut cmds: ui.Cmds<Msg>)
```

## printing

### Paper

A sheet of paper in points, 72 to the inch, with the empty edge around it. This one is A4.

```blood
pub struct Paper {
    pub width: f64 = 595.0
    pub height: f64 = 842.0
    pub margin: f64 = 36.0
}
```

### printing.Paper.letter

The paper of North America.

```blood
pub fn Paper.letter() -> Paper
```

### Event

```blood
pub enum Event {
    /// The person printed, or closed the dialog. A browser says nothing about which, and is told as printed.
    Printed(bool)
    /// A PDF is at `path`.
    Made { path: str, pages: i64 }
    Failed(native.Error)
}
```

### printing.page

Opens the print dialog for a page of HTML.

```blood
pub fn page<Msg>(mut c: ui.Cmds<Msg>, html: str) -> u64
```

### printing.file

Opens the print dialog for a PDF or a picture.

```blood
pub fn file<Msg>(mut c: ui.Cmds<Msg>, path: str) -> u64
```

### printing.pdf

Makes a PDF of a page of HTML at `path`. Not in a browser.

```blood
pub fn pdf<Msg>(mut c: ui.Cmds<Msg>, html: str, path: str, paper: Paper = Paper {}) -> u64
```

### printing.pdf_of_pictures

Makes a PDF at `path` with one picture to a page, fitted within the margin.

```blood
pub fn pdf_of_pictures<Msg>(mut c: ui.Cmds<Msg>, pictures: [str], path: str, paper: Paper = Paper {}) -> u64
```

## push

### push.token

The address a server would send to, after `push.register`.

```blood
pub fn token(token: str, service: str = "apns") -> push.Event
```

### push.message

A message from a server with something for the app, for `Phone.says`. One that comes while the app is not on screen
has a `job` to finish with `native.done`.

```blood
pub fn message(data: str, front: bool = true, job: u64 = 0) -> push.Event
```

### Event

```blood
pub enum Event {
    /// Whether a server can reach the app here, after `here`: `.NotSetUp` before app.json names a Firebase project
    /// (Android) or a web key, `.NoneHere` without Google Play services or push in the browser.
    Here(native.Here)
    /// Where your server sends to, after `register` and whenever it changes. `service` says which it is: "apns" with the
    /// device token in hex, "fcm" with the registration token, or "web" with the subscription as JSON.
    Token { service: str, token: str }
    /// A message with something for the app: what the server put under "data". `front` when the app is on screen. When it
    /// is not, `update` runs without drawing: say `native.done(cmds, job)` when you have finished.
    Message { data: str, front: bool, job: u64 }
    Failed(native.Error)
}
```

### push.here

Asks whether there is push here, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### push.register

Asks for the address to send to. Messages the person sees also need `notify.ask`; ones only the app sees do not. In a
browser `register` asks for that permission itself, and has to follow a tap.

```blood
pub fn register<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### push.unregister

Stops this phone from being sent to.

```blood
pub fn unregister<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## receive

### Shared

```blood
pub struct Shared {
    /// Words that were shared, or "".
    pub text: str = ""
    /// A link that was shared, or "".
    pub link: str = ""
    /// Copies of the files, as paths for `files`. They are temporary: move what you keep.
    pub files: Vec<str> = []
    /// What the share screen left with it for the app, in any form you like, or "".
    pub data: str = ""
}
```

### Event

```blood
pub enum Event {
    Got(Shared)
    Failed(native.Error)
}
```

### receive.keep

Only in the share screen: leaves this for the app, which hears it as `Got` when it is next opened or in front. A
later `keep` takes the place of the earlier one, and one of an empty `Shared {}` takes it back. The person can
close the screen at any moment, so keep early what must not be lost.

```blood
receive.keep(mut cmds, receive.Shared { ..got, data: "imported" })
```

```blood
pub fn keep<Msg>(mut c: ui.Cmds<Msg>, shared: Shared) -> u64
```

### receive.finish

Only in the share screen: closes it, back to the app that shared.

```blood
pub fn finish<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## recorder

### Event

What the phone says. Hand it to the app from `App.heard`.

```blood
pub enum Event {
    /// How far a recording is, in seconds, and how loud it is now, 0 to 1. Ten times a second.
    @native.Events(newest: true)
    At { seconds: f64, level: f64 }
    /// The file is whole, at the path given to `start`.
    Recorded(str)
    /// Whether this device has a microphone, from `here`.
    Here(native.Here)
    /// Whether the app may use it, from `access` and `ask`.
    Access(native.Access)
    Failed(native.Error)
}
```

### recorder.start

Starts recording into the file at `path`, and asks for the microphone the first time. `At` follows until `finish`,
`cancel` or `native.stop`, which keeps the file as `finish` does. One recording at a time, and not while
`dictation` listens. What plays in the app pauses meanwhile, and other apps' sound stops and comes back after.

When the app is left, iPhone ends the recording (`Recorded` follows) and Android goes on but hears only silence,
unless app.json says `"background_recording": true` (or the words Android's notification should say, in place of
"Recording"). Then it goes on hearing: iPhone shows its orange dot, Android its own and a notification that leads back.
Ask for that only where people mean to keep recording: the stores ask why. A phone call or an alarm ends a
recording, and `Recorded` follows with what came before. Swiping the app out of the recent apps ends it, and `Recorded`
may then never arrive: at the next start, look for the file with `files.list`.
So it is with an app that dies while recording (a crash, no memory left): the file is at its path by the next start,
all but its last second or two.

A phone with no room answers `Failed` and leaves what was there. A recording that fills the phone ends with
`Recorded` and then `Failed`, which says why.

```blood
pub fn start<Msg>(mut c: ui.Cmds<Msg>, path: str) -> u64
```

### recorder.pause

Stops hearing for a while, until `resume` goes on in the same file. No `At` comes meanwhile, and the microphone stays
the app's. `finish` keeps what there is.

```blood
pub fn pause<Msg>(mut c: ui.Cmds<Msg>)
```

### recorder.resume

Goes on after `pause`.

```blood
pub fn resume<Msg>(mut c: ui.Cmds<Msg>)
```

### recorder.finish

Ends the recording and keeps the file: `Recorded` follows.

```blood
pub fn finish<Msg>(mut c: ui.Cmds<Msg>)
```

### recorder.cancel

Ends the recording and throws the file away. Nothing follows.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>)
```

### recorder.here

Whether this device has a microphone: `Here(native.Here)`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### recorder.access

Whether the app may use the microphone, without asking the person: `Access(native.Access)`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### recorder.ask

Asks the person for the microphone, at a moment of your own, and answers like `access`. `start` asks by itself.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## report

### report.batch

The entries a phone would give the app in one batch. A crash is given as the phone keeps it, with what Blood said
in its field "words", and `report.heard` names it.

```blood
pub fn batch(entries: [report.Entry]) -> report.Event
```

### Kind

```blood
pub enum Kind {
    Event
    Error
    /// The app's Blood code stopped: an index past the end, an overflow, a division by zero, a false `assert`.
    Crash
}
```

### Field

One thing to know about an entry. `report.field` makes one.

```blood
pub struct Field { pub name: str, pub value: str }
```

### Entry

One thing that happened.

```blood
pub struct Entry {
    /// The event's or the error's name. For a crash the kind of stop, such as "bounds_check".
    pub name: str
    pub kind: report.Kind = .Event
    /// The app's own. An error has "code" and "words" first. A crash has "words", what Blood said, and where Blood
    /// says it also "file" and "line".
    pub fields: Vec<report.Field> = []
    /// A random number of its own, so that a server can drop an entry that came twice.
    pub number: u64 = 0
    /// Milliseconds since 1970.
    pub at: u64 = 0
    /// How many times it happened. The same name and fields within a second of the last time count up.
    pub count: u64 = 1
    /// The app's version when it happened.
    pub version: str = ""
    /// The phone's system, or the browser.
    pub system: str = ""
}
```

### Event

```blood
pub enum Event {
    /// Up to 20 entries for the app to send, crashes first, then the oldest.
    Batch(Vec<report.Entry>)
    /// Whether reports are kept, from `allowed`: what `allow` was last told, `true` where it never was.
    Allowed(bool)
    Failed(native.Error)
}
```

### report.field

One thing to know about an event or an error: `report.field("items", "3")`.

```blood
pub fn field(name: str, value: str) -> report.Field
```

### report.event

Notes that something happened, such as a finished checkout. What is in the fields leaves the phone when the app
sends it: put in nothing that a person typed and no name, address or password.

```blood
pub fn event<Msg>(mut c: ui.Cmds<Msg>, name: str, fields: Vec<report.Field> = []) -> u64
```

### report.error

Notes an error the app met, such as the `Failed` of a request. Its words are kept too: a server's answer in them
may hold what a person typed.

```blood
pub fn error<Msg>(mut c: ui.Cmds<Msg>, name: str, error: native.Error, fields: Vec<report.Field> = []) -> u64
```

### report.sent

Forgets these entries, once the app's server has them. The next batch comes after this.

```blood
pub fn sent<Msg>(mut c: ui.Cmds<Msg>, batch: [report.Entry]) -> u64
```

### report.allow

What the person answered. `false` forgets what waits and keeps nothing more, crashes neither; `true` starts again.
The phone remembers the answer. An app that never says keeps reports.

```blood
pub fn allow<Msg>(mut c: ui.Cmds<Msg>, yes: bool) -> u64
```

### report.allowed

Asks what the phone remembers of `allow`, answered with `Allowed`: for the switch that shows the person's answer.

```blood
pub fn allowed<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### report.flush

Hands over what waits now, without the ten seconds or the pause, also a batch that was handed over and not said to
be sent: for when the app knows the network is back. Not while its request for the last batch is still on the way.

```blood
pub fn flush<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## revenuecat

### revenuecat.offerings

One offering, "default", with a month and a year.

```blood
pub fn offerings(monthly: str = "$$9.99", annual: str = "$$79.99") -> revenuecat.Event
```

### revenuecat.customer_info

A person with these entitlements, and with none when it is given none.

```blood
pub fn customer_info(entitlements: [str] = []) -> revenuecat.Event
```

### revenuecat.purchased

The answer to a purchase that went through.

```blood
pub fn purchased(entitlements: [str], product: str = "pro.monthly") -> revenuecat.Event
```

### revenuecat.person

The person of `customer_info`, where a test needs it as it is.

```blood
pub fn person(entitlements: [str]) -> revenuecat.CustomerInfo
```

### revenuecat.failed

A failure as theirs are told: `failed("unavailable", "No network.", "10")`.

```blood
pub fn failed(code: str, words: str, their_code: str = "") -> revenuecat.Event
```

### Configuration

The public key of each platform, from the dashboard's API keys. These are not secret. A key that begins with `test_`
is the Test Store's: it works in development builds only, and a release build with one stops as it starts.

```blood
pub struct Configuration {
    /// `appl_…` (or `test_…`), for iPhone and Mac.
    pub apple: str = ""
    /// `goog_…` (or `test_…`), for Android.
    pub google: str = ""
    /// `rcb_…` (or `test_…`), for the web, which needs RevenueCat's own web billing.
    pub web: str = ""
    /// The app's own id of the person, where it has one already. "" is an id RevenueCat makes up.
    pub app_user_id: str = ""
}
```

### Period

Such as 3 and "month". `unit` is "day", "week", "month" or "year".

```blood
pub struct Period { pub count: i64, pub unit: str }
```

### revenuecat.Period.words

"3 days", "1 week".

```blood
pub fn Period.words(p: Period) -> str
```

### Product

`price` is written the way the store writes it.

```blood
pub struct Product {
    pub id: str, pub name: str, pub about: str, pub price: str
    /// How often a subscription is paid for, and `None` for a one-time purchase.
    pub period: Option<Period> = .None
    /// What the price comes to each month, for a period longer than a month, and "" for every other.
    pub monthly: str = ""
    /// How long it is free at first, if this person can still have that.
    pub trial: Option<Period> = .None
}
```

### Package

A product under a name such as "$$rc_monthly" that stays when the product changes. Give it to `purchase` as it came.

```blood
pub struct Package { pub id: str, pub offering: str, pub product: Product }
```

### Offering

```blood
pub struct Offering { pub id: str, pub about: str, pub available_packages: Vec<Package> }
```

### revenuecat.Offering.package

```blood
pub fn Offering.package(o: Offering, id: str) -> Option<Package>
```

### revenuecat.Offering.monthly

```blood
pub fn Offering.monthly(o: Offering) -> Option<Package>
```

### revenuecat.Offering.annual

```blood
pub fn Offering.annual(o: Offering) -> Option<Package>
```

### Offerings

What there is to sell. `current` is the offering the dashboard says to show.

```blood
pub struct Offerings { pub current: Option<Offering>, pub all: Vec<Offering> }
```

### revenuecat.Offerings.offering

```blood
pub fn Offerings.offering(o: Offerings, id: str) -> Option<Offering>
```

### Entitlement

Something the person has access to now.

```blood
pub struct Entitlement {
    pub id: str
    /// The product that gives it.
    pub product: str
    /// Seconds since 1970, and 0 for one that does not end.
    pub expiration_date: i64 = 0
    pub will_renew: bool = false
    /// In its free start.
    pub trial: bool = false
    /// The last payment did not go through. Ask the person to look at it: `manage_subscriptions`.
    pub billing_issue: bool = false
    pub sandbox: bool = false
}
```

### CustomerInfo

```blood
pub struct CustomerInfo {
    /// The first id this person had here.
    pub original_app_user_id: str
    pub active_entitlements: Vec<Entitlement>
    /// Product ids.
    pub active_subscriptions: Vec<str>
    pub all_purchased_product_ids: Vec<str>
    /// The last day of the longest one, in seconds since 1970, and 0 where there is none.
    pub latest_expiration_date: i64 = 0
    /// Where the person ends a subscription, and "" where there is nothing to end.
    pub management_url: str = ""
}
```

### revenuecat.CustomerInfo.entitlement

```blood
pub fn CustomerInfo.entitlement(c: CustomerInfo, id: str) -> Option<Entitlement>
```

### revenuecat.CustomerInfo.has

Whether the person has this entitlement now.

```blood
pub fn CustomerInfo.has(c: CustomerInfo, id: str) -> bool
```

### Event

```blood
pub enum Event {
    Offerings(Offerings)
    /// What the person has. It answers `customer_info`, `restore`, `log_in` and `log_out`, and comes by itself whenever it
    /// changes: a renewal, a purchase on another device, a yes from a parent.
    CustomerInfo(CustomerInfo)
    /// The product's id, and what the person has now.
    Purchased(str, CustomerInfo)
    Cancelled
    /// Someone else, such as a parent, has to say yes first. `CustomerInfo` comes by itself if they do.
    Waiting
    /// `their_code` is RevenueCat's own error number, such as "3", and "" where the fault is not theirs.
    Failed(native.Error)
}
```

### Attribute

Something the dashboard and your server learn about the person. "" takes it away. "$$email", "$$displayName" and the
other names that begin with `$$` are RevenueCat's.

```blood
pub struct Attribute { pub key: str, pub value: str }
```

### revenuecat.configure

At start, before anything else here. A key that is wrong shows in `Failed`, or at the first call that needs it.

```blood
pub fn configure<Msg>(mut c: ui.Cmds<Msg>, configuration: Configuration) -> u64
```

### revenuecat.offerings

What there is to sell, with prices, answered with `Offerings`.

```blood
pub fn offerings<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### revenuecat.purchase

Shows the store's payment sheet. Answered with `Purchased`, `Cancelled`, `Waiting` or `Failed`.

```blood
pub fn purchase<Msg>(mut c: ui.Cmds<Msg>, package: Package) -> u64
```

### revenuecat.restore

For a "Restore Purchases" button. May ask for the store's password. Answered with `CustomerInfo`.

```blood
pub fn restore<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### revenuecat.customer_info

What the person has, answered with `CustomerInfo`.

```blood
pub fn customer_info<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### revenuecat.log_in

Once the person has signed in to the app, with its id of them.

```blood
pub fn log_in<Msg>(mut c: ui.Cmds<Msg>, app_user_id: str) -> u64
```

### revenuecat.log_out

When they sign out: from here on an id RevenueCat makes up.

```blood
pub fn log_out<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### revenuecat.set_attributes

Puts these on the person, such as `revenuecat.Attribute { key: "$$email", value: "ada@example.com" }`.

```blood
pub fn set_attributes<Msg>(mut c: ui.Cmds<Msg>, attributes: [Attribute]) -> u64
```

### revenuecat.manage_subscriptions

Opens where the person changes or ends a subscription.

```blood
pub fn manage_subscriptions<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## revenuecat_ui

### revenuecat_ui.purchased

Bought on the paywall, and what the person has now.

```blood
pub fn purchased(entitlements: [str]) -> revenuecat_ui.Event
```

### revenuecat_ui.restored

Restored on the paywall. With no entitlements when there was nothing to restore.

```blood
pub fn restored(entitlements: [str] = []) -> revenuecat_ui.Event
```

### revenuecat_ui.cancelled

The paywall was closed without buying.

```blood
pub fn cancelled() -> revenuecat_ui.Event
```

### Event

```blood
pub enum Event {
    Purchased(revenuecat.CustomerInfo)
    /// The person pressed "Restore Purchases". They may have nothing: ask `info.has`.
    Restored(revenuecat.CustomerInfo)
    /// The person closed the paywall without buying.
    Cancelled
    /// The person has the entitlement already.
    NotPresented
    /// The Customer Center was closed.
    Closed
    /// `their_code` is RevenueCat's own error number. Their paywall has told the person itself.
    Failed(native.Error)
}
```

### revenuecat_ui.paywall

The paywall of the offering the dashboard says to show, or of the one named.

```blood
pub fn paywall<Msg>(mut c: ui.Cmds<Msg>, offering: str = "") -> u64
```

### revenuecat_ui.paywall_if_needed

The same, only for a person who does not have the entitlement.

```blood
pub fn paywall_if_needed<Msg>(mut c: ui.Cmds<Msg>, entitlement: str, offering: str = "") -> u64
```

### revenuecat_ui.customer_center

Where a person looks after what they bought: ends a subscription, asks for money back. iPhone, Mac and Android.

```blood
pub fn customer_center<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## review

### review.request

Asks for a review, if the system finds this a good moment.

```blood
pub fn request<Msg>(mut c: ui.Cmds<Msg>)
```

## scanner

### scanner.here

What `scanner.here` answers.

```blood
pub fn here(here: native.Here = .Yes) -> scanner.Event
```

### scanner.pages

The pages `scanner.scan` brought back.

```blood
pub fn pages(paths: Vec<str>) -> scanner.Event
```

### Event

```blood
pub enum Event {
    /// Whether this device can scan. A browser, a Mac and an Android phone without Google Play services cannot.
    Here(native.Here)
    /// One picture for each page, as paths in `files`. A closed scanner is `Failed` with `cancelled`.
    Pages(Vec<str>)
    Failed(native.Error)
}
```

### scanner.here

Ask before showing a button.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### scanner.scan

Opens the scanner. `most` is how many pages to take at the most, and 0 is as many as the person likes.

```blood
pub fn scan<Msg>(mut c: ui.Cmds<Msg>, most: i64) -> u64
```

## screen

### screen.here

What `screen.here` answers: a phone that can do everything, or nothing.

```blood
pub fn here(all: bool = true) -> screen.Event
```

### screen.screenshot

The person takes a screenshot while `screen.watch_capture` runs.

```blood
pub fn screenshot() -> screen.Event
```

### screen.recording

The screen starts or stops being recorded, while `screen.watch_capture` runs.

```blood
pub fn recording(on: bool) -> screen.Event
```

### screen.brightness

What `screen.brightness` finds.

```blood
pub fn brightness(level: f64) -> screen.Event
```

### Turn

Which ways the screen may turn. `Any` hands it back to the phone.

```blood
pub enum Turn { Any, Portrait, Landscape, LandscapeLeft, LandscapeRight }
```

### Ink

The color of the clock and the icons in a system bar. `Auto` follows the page under it, as it does by itself.

```blood
pub enum Ink { Auto, Light, Dark }
```

### Here

What this device can do, so that you can leave out what it cannot.

```blood
pub struct Here {
    /// `lock` works.
    pub turn: native.Here = .NoneHere
    /// `brightness` and `set_brightness` work.
    pub brightness: native.Here = .NoneHere
    /// `protect` keeps screenshots and recordings from showing the app.
    pub protect: native.Here = .NoneHere
    /// `watch_capture` hears of screenshots.
    pub screenshots: native.Here = .NoneHere
    /// `watch_capture` hears when the screen is recorded or shown elsewhere.
    pub recording: native.Here = .NoneHere
    /// `status_bar` works.
    pub status_bar: native.Here = .NoneHere
    /// `bottom_bar` works: Android's navigation bar, or an iPhone's home indicator.
    pub bottom_bar: native.Here = .NoneHere
}
```

### Event

```blood
pub enum Event {
    /// What `here` asked for.
    Here(Here)
    /// From 0, dark, to 1.
    Brightness(f64)
    /// The person took a screenshot.
    Screenshot
    /// The screen began or stopped being recorded or mirrored. Sent once when you start to watch.
    Recording(bool)
    Failed(native.Error)
}
```

### screen.ready

Takes the launch screen away, once what your app shows first is there. It stays until then only if `app.json` has
`"launch_hold"`, the most seconds it waits; without this call it goes when that time is up.

```blood
pub fn ready<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### screen.here

Asks what can be done here, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### screen.lock

Lets the screen turn only this way, turning it if it is held otherwise. A tablet, or a window that can be resized,
may not obey, and from Android 16 no large screen does, where `here` says `.NoneHere` for `turn`.

```blood
pub fn lock<Msg>(mut c: ui.Cmds<Msg>, turn: Turn) -> u64
```

### screen.brightness

How bright the screen is now, answered with `Brightness`.

```blood
pub fn brightness<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### screen.set_brightness

Sets how bright the screen is while your app is in front, from 0 to 1, for a ticket to scan, say. What the person had
comes back when the app goes away, and with `restore_brightness`.

```blood
pub fn set_brightness<Msg>(mut c: ui.Cmds<Msg>, level: f64) -> u64
```

### screen.restore_brightness

Gives the brightness back to the phone.

```blood
pub fn restore_brightness<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### screen.protect

Keeps the app out of screenshots, recordings and the app switcher while `on`.

```blood
pub fn protect<Msg>(mut c: ui.Cmds<Msg>, on: bool) -> u64
```

### screen.watch_capture

Sends `Screenshot` and `Recording` as they happen, until `unwatch`.

```blood
pub fn watch_capture<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### screen.status_bar

The bar with the clock: the color of its text, and whether it is there at all.

```blood
pub fn status_bar<Msg>(mut c: ui.Cmds<Msg>, ink: Ink, hidden: bool = false) -> u64
```

### screen.bottom_bar

The bar at the bottom: Android's navigation bar, with `ink` for its buttons, or an iPhone's home indicator, which
can only be hidden. A hidden one comes back with a swipe.

```blood
pub fn bottom_bar<Msg>(mut c: ui.Cmds<Msg>, ink: Ink, hidden: bool = false) -> u64
```

### screen.unwatch

Ends a `watch_capture`.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

## search

### Item

One thing to find. `at` is the address of its place, as `search.item` writes it; adding the same `at` again replaces
what was there. `words` are more words to find it by.

```blood
pub struct Item { pub at: str, pub title: str, pub text: str = "", pub words: Vec<str> = [] }
```

### Event

```blood
pub enum Event {
    /// Whether this phone can list the app's things.
    Here(native.Here)
    Failed(native.Error)
}
```

### search.item

The item that opens `place`: `search.item(Place.Recipe(3), "Pancakes", "Breakfast")`.

```blood
pub fn item<P: vein.Address>(place: P, title: str, text: str = "") -> Item
```

### search.here

Asks whether the phone can list the app's things, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### search.add

Puts these in the phone's search, beside what the app put there before. An Android launcher holds only the 11 newest
and searches only their titles.

```blood
pub fn add<Msg>(mut c: ui.Cmds<Msg>, items: [Item]) -> u64
```

### search.remove

Takes away the thing that opens `place`, when the app has deleted it.

```blood
pub fn remove<P: vein.Address, Msg>(mut c: ui.Cmds<Msg>, place: P) -> u64
```

### search.clear

Takes away everything the app put there, as when the person signs out.

```blood
pub fn clear<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## seats

### seats.all

These seats are there, each by its name and the address it opened last.

```blood
pub fn all(those: Vec<(str, str)>) -> seats.Event
```

### Seat

One of them.

```blood
pub struct Seat {
    pub name: str
    /// The address it opened last (`vein do open_address --seat NAME`), or "".
    pub at: str
    /// How large its view is, in points.
    pub width: i64 = 1280
    pub height: i64 = 800
    /// Something is being asked of it at this moment.
    pub busy: bool = false
}
```

### Those

All that are there, in the order they came.

```blood
pub struct Those { pub seats: Vec<seats.Seat> }
```

### Event

```blood
pub enum Event {
    @native.Events(newest: true)
    All(seats.Those)
    Failed(native.Error)
}
```

### seats.watch

Sends `All` now and at every change, until `unwatch`.

```blood
pub fn watch<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### seats.unwatch

Ends the `watch` that gave this number.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### Live

```blood
pub struct Live {
    /// A small picture of it, drawn anew each time something was done there, for a list of them.
    pub small: bool = false
    /// Its time goes on while it is looked at, as the window's does. Without this it stands still between what is done
    /// there, which is what whoever has that seat counts on: a fight they stopped to look at does not go on by itself.
    pub runs: bool = false
    pub fit: ui.Fit = .Contain
    /// Whoever looks has it in hand: the mouse, the wheel and the keys over the picture go to the seat, and its time goes on. What
    /// `vein do` asks to do there waits meanwhile and is done when this is false again; to look at it (`see`, `picture`) is answered
    /// as ever. Not for a small one, and with `.Contain`.
    pub held: bool = false
}
```

### seats.live

What the seat `name` sees, `size` points large. Every step of what is done there is drawn as it is done.

```blood
pub fn live<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size, name: str, spec: Live = Live {})
```

## secure

### Event

```blood
pub enum Event {
    /// `value` is `.None` when nothing is kept under `key`.
    Value { key: str, value: Option<str> }
    Kept(str)
    /// What `seed` asked for.
    Seed(Dice)
    Failed(native.Error)
}
```

### secure.put

Keeps `value` under `key`, where the system keeps secrets. Answered with `Kept`.

```blood
pub fn put<Msg>(mut c: ui.Cmds<Msg>, key: str, value: str) -> u64
```

### secure.get

What is kept under `key`, answered with `Value`. For a key that `put_locked` wrote it answers `Failed`.

```blood
pub fn get<Msg>(mut c: ui.Cmds<Msg>, key: str) -> u64
```

### secure.put_locked

Keeps `value` under `key` behind Face ID, Touch ID or a finger: only `get_locked` reads it, and the passcode does not.
Answered with `Kept`, and it asks the person nothing. A key holds one value: this and `put` replace each other.

The value stays on this phone, out of every backup, and is **gone for good** (`get_locked` answers `.None`) when:

- the passcode or screen lock is removed, on both;
- a face or finger is added, on both;
- a face or finger is removed, on an iPhone; on Android only when the last one is.

So keep nothing here that cannot be had again, by signing in for one. It needs `biometrics` in package.blood too, for
the words Face ID shows. It answers `Failed` with "unavailable" on a phone with no face or finger set up, in a
browser, and on a Mac unless Apple signed the app for it.

```blood
pub fn put_locked<Msg>(mut c: ui.Cmds<Msg>, key: str, value: str) -> u64
```

### secure.get_locked

Asks for the person's face or finger and answers `Value` with what `put_locked` kept. `reason` says why, and
completes "The app wants to…". A person who turns it down answers `Failed` with "cancelled".

```blood
pub fn get_locked<Msg>(mut c: ui.Cmds<Msg>, key: str, reason: str) -> u64
```

### secure.remove

Forgets what is kept under `key`.

```blood
pub fn remove<Msg>(mut c: ui.Cmds<Msg>, key: str)
```

### secure.seed

Asks the phone once for true randomness, answered with `Seed`. Keep the `Dice` in your app: it gives ids and
secrets at once from then on. A test makes its own with `Dice.new([1, 2, 3])`, and gets the same ones each time.

```blood
pub fn seed<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### Dice

Random ids and secrets that nobody can guess: SHA-256 over the phone's seed and a counter.

`seed` is what the phone gave. Keep it to yourself: with it, the ids and secrets can be worked out.

```blood
pub struct Dice { pub seed: Vec<u8> = [], priv turn: u64 = 0 }
```

### secure.Dice.new

```blood
pub fn Dice.new(seed: [u8]) -> Dice
```

### secure.Dice.unset

Dice before the phone has answered.

```blood
pub fn Dice.unset() -> Dice
```

### secure.Dice.ready

False until the phone has answered `seed`. Do not make secrets before.

```blood
pub fn Dice.ready(d: Dice) -> bool
```

### secure.Dice.roll

32 random bytes.

```blood
pub fn Dice.roll(mut d: Dice) -> [u8; 32]
```

### secure.Dice.secret

32 random bytes as text for a link or a header: 43 letters, digits, "-" and "_".

```blood
pub fn Dice.secret(mut d: Dice) -> str
```

### secure.Dice.uuid

A random id such as "3f0a9c52-6d1e-4b7a-9c11-0e5d2f8a7b64" (UUID version 4).

```blood
pub fn Dice.uuid(mut d: Dice) -> str
```

### secure.challenge

What a sign-in page is given of a secret, so that only the app that asked can use the answer (PKCE, S256).

```blood
pub fn challenge(secret: str) -> str
```

## sensors

### sensors.here

What `sensors.here` answers: a phone with every sensor, or none.

```blood
pub fn here(all: bool = true) -> sensors.Event
```

### sensors.reading

A reading of one of `sensors.sense`'s sensors.

```blood
pub fn reading(sensor: sensors.Sensor, x: f64, y: f64, z: f64) -> sensors.Event
```

### sensors.attitude

The angles from `sensors.watch_attitude`, in radians.

```blood
pub fn attitude(pitch: f64, roll: f64, yaw: f64) -> sensors.Event
```

### Sensor

```blood
pub enum Sensor {
    /// The pull on the phone, gravity included, in g. Lying on its back it reads z -1.
    Accelerometer
    /// How fast it turns around each axis, in radians a second.
    Gyroscope
    /// The magnetic field, in microteslas.
    Magnetometer
    /// The air's pressure. It comes as `Pressure`.
    Barometer
    /// How bright it is around the phone. It comes as `Light`. An iPhone does not tell apps.
    Light
}
```

### Here

Which of them this device has, so that you can leave out what it lacks.

```blood
pub struct Here {
    pub accelerometer: native.Here = .NoneHere, pub gyroscope: native.Here = .NoneHere, pub magnetometer: native.Here = .NoneHere, pub barometer: native.Here = .NoneHere, pub light: native.Here = .NoneHere
    /// `watch_steps` works. `.NotSetUp` in an Android app that does not name the permission for it.
    pub steps: native.Here = .NoneHere
    /// `steps_between` works.
    pub history: native.Here = .NoneHere
    /// `watch_attitude` works.
    pub angles: native.Here = .NoneHere
}
```

### Event

```blood
pub enum Event {
    /// `x`, `y`, `z` point where gravity pulls, 1.0 long. `push` is the movement without gravity, in g.
    Tilt { x: f64, y: f64, z: f64, push_x: f64, push_y: f64, push_z: f64 }
    /// From `watch_attitude`: how the phone is held, in radians. `pitch` is how far its top is tipped up: 0 flat on a
    /// table, half of π upright. `roll` is how far its right side is tipped down, up to π with its face down. `yaw` is
    /// how far it has been turned since you began, counterclockwise seen from above.
    Attitude { pitch: f64, roll: f64, yaw: f64 }
    /// Steps and meters since you started to watch.
    Steps { steps: i64, meters: f64 }
    /// From `sense`. `x` is to the right of the screen, `y` up it and `z` out of it.
    Reading { sensor: Sensor, x: f64, y: f64, z: f64 }
    /// `meters` is how much higher the phone is than when you began to watch, worked out from the pressure.
    Pressure { hpa: f64, meters: f64 }
    /// In lux: about 10 in a dim room, 10000 and more outdoors.
    Light(f64)
    /// What `steps_between` asked for.
    History { steps: i64, meters: f64 }
    /// What `here` asked for.
    Here(Here)
    /// From `access` and `ask`: whether the app may count steps, and in Safari read the sensors. Most sensors need no
    /// permission, so an Android app that does not name the one for steps is answered `.Allowed` too, for those
    /// sensors: that it can count no steps is `here`'s to say, with `.NotSetUp`, and `watch_steps` fails saying why. A device that
    /// counts no steps answers `.Allowed` as well, since there is no question to ask on it.
    Access(native.Access)
    Failed(native.Error)
}
```

### sensors.watch

Sends `Tilt` that many times a second, until `unwatch`.

```blood
pub fn watch<Msg>(mut c: ui.Cmds<Msg>, times_per_second: f64) -> u64
```

### sensors.watch_attitude

Sends `Attitude` that many times a second, until `unwatch`: the phone's angles, for a level or a view that
turns with it. Held near upright, `yaw` and `roll` turn about nearly the same line and can jump by half a turn; there,
`watch` and its gravity say more.

```blood
pub fn watch_attitude<Msg>(mut c: ui.Cmds<Msg>, times_per_second: f64) -> u64
```

### sensors.watch_steps

Sends `Steps`, those taken since now, as they are counted, until `unwatch`. An Android app names the permission for
it in app.json, `"android": { "permissions": ["ACTIVITY_RECOGNITION"] }`, or this answers `Failed`.

```blood
pub fn watch_steps<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### sensors.sense

Sends what `sensor` reads that many times a second, until `unwatch`.

```blood
pub fn sense<Msg>(mut c: ui.Cmds<Msg>, sensor: Sensor, times_per_second: f64) -> u64
```

### sensors.steps_between

The steps counted between two moments, in seconds since 1970, answered with `History`. An iPhone remembers a week.

```blood
pub fn steps_between<Msg>(mut c: ui.Cmds<Msg>, from: i64, to: i64) -> u64
```

### sensors.here

Asks which sensors there are, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### sensors.access

Whether the app may count steps (in Safari, read the sensors), without asking the person. Answered with `Access`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### sensors.ask

Asks for permission where the system still asks, and answers `Access` either way. In Safari, call it from a tap.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### sensors.unwatch

Ends a `watch`, `watch_attitude`, `watch_steps` or `sense`.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

## share

### Event

```blood
pub enum Event {
    /// Whether the person sent it. `with` names what they picked.
    Done { sent: bool, with: str }
    Failed(native.Error)
}
```

### share.text

Opens the share sheet with these words. Answered with `Done`.

```blood
pub fn text<Msg>(mut c: ui.Cmds<Msg>, words: str) -> u64
```

### share.link

Opens the share sheet with a link. Answered with `Done`.

```blood
pub fn link<Msg>(mut c: ui.Cmds<Msg>, url: str) -> u64
```

### share.file

A file written with `files`, by its path.

```blood
pub fn file<Msg>(mut c: ui.Cmds<Msg>, path: str) -> u64
```

### share.files

Several files at once, by their paths.

```blood
pub fn files<Msg>(mut c: ui.Cmds<Msg>, paths: Vec<str>) -> u64
```

## shortcuts

### Action

One line of the icon's list. `symbol` is an SF Symbol's name; Android shows the app's icon.

```blood
pub struct Action { pub id: str, pub title: str, pub subtitle: str = "", pub symbol: str = "" }
```

### Event

```blood
pub enum Event {
    /// Whether the icon can have quick actions here.
    Here(native.Here)
    /// The person picked the action with this id: on the icon, by asking Siri, or in Shortcuts.
    Chosen(str)
    Failed(native.Error)
}
```

### shortcuts.here

Asks whether the icon can have quick actions here, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### shortcuts.set

Puts these on the icon, in place of what was there. A phone shows the first four. An empty list takes them away.

```blood
pub fn set<Msg>(mut c: ui.Cmds<Msg>, actions: [Action]) -> u64
```

## sound

### sound.voices

What `sound.voices` answers: a voice for each name, all of them speaking English.

```blood
pub fn voices(names: Vec<str>) -> sound.Event
```

### Event

```blood
pub enum Event {
    /// It played or spoke to the end.
    Finished
    /// Where a playing sound is, in seconds. `level` is how loud it is, 0 to 1, where the phone says.
    @native.Events(newest: true)
    At { seconds: f64, length: f64, level: f64 }
    /// What `voices` asked for.
    Voices(Vec<Speaker>)
    Failed(native.Error)
}
```

### Speaker

A voice the device can read aloud with.

```blood
pub struct Speaker { pub id: str, pub name: str, pub language: str }
```

### Voice

How to read aloud. Say only what you want changed: `sound.Voice { rate: 1.3 }`.

```blood
pub struct Voice {
    /// The `id` of one of `voices`, or "" for the usual one of the language.
    pub id: str = ""
    /// A code such as "en-US", or "" for the phone's own.
    pub language: str = ""
    /// 1 is the usual speed, 0.5 half of it, 2 twice.
    pub rate: f64 = 1.0
    /// 1 is the voice's own, from 0.5, deeper, to 2.
    pub pitch: f64 = 1.0
    /// From 0 to 1.
    pub volume: f64 = 1.0
}
```

### sound.play

Plays a file and sends `At` ten times a second, until it has played or `cancel`. `volume` is from 0 to 1, of the
device's own. With `loops` it starts over at its end, until `cancel`.

```blood
pub fn play<Msg>(mut c: ui.Cmds<Msg>, path: str, volume: f64 = 1.0, loops: bool = false) -> u64
```

### sound.volume

Brings a sound that is playing, its `id` from `play`, to `to`, from 0 to 1, over `secs` seconds, or at once with 0.

```blood
pub fn volume<Msg>(mut c: ui.Cmds<Msg>, id: u64, to: f64, secs: f64 = 0.0)
```

### sound.speak

Reads `words` aloud, in the usual voice of the phone's language or the way `voice` says.

```blood
pub fn speak<Msg>(mut c: ui.Cmds<Msg>, words: str, voice: Voice = Voice {}) -> u64
```

### sound.cancel

Ends a `play` or a `speak` early.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>, id: u64)
```

### sound.voices

The voices to choose from, answered with `Voices`.

```blood
pub fn voices<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## sqlite

### Value

```blood
pub enum Value { Null, Int(i64), Num(f64), Text(str), Bytes(Vec<u8>) }
```

### Rows

What a statement answers. `changed` is how many rows it inserted, updated or deleted itself, not counting what a
trigger did, and 0 for any other statement. `last_id` is the id of the row inserted last since the app started.

```blood
pub struct Rows { pub columns: Vec<str>, pub rows: Vec<Vec<Value>>, pub changed: i64, pub last_id: i64 }
```

### Statement

One statement of a `batch`.

```blood
pub struct Statement { pub sql: str, pub values: Vec<Value> = [] }
```

### Event

```blood
pub enum Event { Rows(Rows), Failed(native.Error) }
```

### sqlite.run

Runs one statement on the app's database, in the order you ask. Values take the place of each `?`. Text with a
second statement in it is not run and answers `Failed`: SQLite would read the first and drop the rest.

```blood
pub fn run<Msg>(mut c: ui.Cmds<Msg>, sql: str, values: [Value]) -> u64
```

### sqlite.batch

Runs the statements in order, all or nothing: when one fails, or the app is killed in the middle, the database is as
it was. Answered with the `Rows` of the last one. The batch is a transaction itself, so it takes no BEGIN or COMMIT.

```blood
// A new database: `PRAGMA user_version` answered 0.
sqlite.batch(mut cmds, [
    sqlite.Statement { sql: "CREATE TABLE notes (id INTEGER PRIMARY KEY, words TEXT)" },
    sqlite.Statement { sql: "INSERT INTO notes (words) VALUES (?)", values: [.Text(s.draft)] },
    sqlite.Statement { sql: "PRAGMA user_version = 1" },
])
```

```blood
pub fn batch<Msg>(mut c: ui.Cmds<Msg>, statements: [Statement]) -> u64
```

### sqlite.Value.text

The value as text, a number, or empty when it is something else.

```blood
pub fn Value.text(v: Value) -> str
```

### sqlite.Value.int

```blood
pub fn Value.int(v: Value) -> i64
```

### sqlite.Value.num

```blood
pub fn Value.num(v: Value) -> f64
```

### sqlite.Rows.column

Where the column of this name stands, to ask `get` for it row by row. `columns.len()` when there is none.

```blood
let words = got.column("words")
for i in 0..got.rows.len() { s.notes.push(got.get(i, words).text()) }
```

```blood
pub fn Rows.column(r: Rows, name: str) -> u64
```

### sqlite.Rows.get

The value in this row and column, or `Null` when there is no such row or column.

```blood
pub fn Rows.get(r: Rows, row: u64, column: u64) -> Value
```

## store

### Product

`price` is written the way the person's country writes it. `period` is "day", "week", "month", "year" or "" for a one-time purchase.

```blood
pub struct Product {
    pub id: str, pub name: str, pub about: str, pub price: str, pub period: str
    /// What a year's price comes to each month, rounded down, and "" for every other period.
    pub monthly: str = ""
    /// How long it is free at first, if this person can still have that.
    pub trial: Option<Trial> = .None
}
```

### Trial

Such as 3 and "day".

```blood
pub struct Trial { pub count: i64, pub unit: str }
```

### store.Trial.words

"3 days", "1 week".

```blood
pub fn Trial.words(t: Trial) -> str
```

### Purchase

One payment for something that is used up.

```blood
pub struct Purchase {
    pub product: str
    /// The same each time this payment is told. Keep it with what you gave, and give it to `finish`.
    pub payment: str
    /// What a server checks the payment with: the App Store's signed words, or Play's purchase token.
    pub proof: str
    /// How many were paid for at once.
    pub count: i64 = 1
}
```

### Event

```blood
pub enum Event {
    Products(Vec<Product>)
    Bought(str)
    /// Someone else, such as a parent, has to approve it first. `Owned` follows if they do.
    Pending(str)
    /// Everything the person has now. Also sent when it changes outside the app.
    Owned(Vec<str>)
    /// Paid for and not used up. Told again at each `consumables` until it is finished.
    Paid(Purchase)
    /// `finish` is done with this payment.
    Finished(str)
    Failed(native.Error)
}
```

### store.products

What the store says of these products, their names and prices, answered with `Products`.

```blood
pub fn products<Msg>(mut c: ui.Cmds<Msg>, ids: [str]) -> u64
```

### store.buy

Shows the store's payment sheet. Answered with `Bought`, `Pending` or `Failed`, and with `Paid` in place of `Bought`
for what is used up.

```blood
pub fn buy<Msg>(mut c: ui.Cmds<Msg>, id: str) -> u64
```

### store.owned

Everything the person has now, answered with `Owned`.

```blood
pub fn owned<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### store.restore

For a "Restore Purchases" button. May ask for the App Store password.

```blood
pub fn restore<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### store.consumables

Names every product that is used up, at start and before any `buy` of one. Answered with `Owned`, which never lists
these, and with `Paid` for each payment that is not finished.

```blood
pub fn consumables<Msg>(mut c: ui.Cmds<Msg>, ids: [str]) -> u64
```

### store.finish

Uses up a payment, once what it paid for is given and saved. Answered with `Finished`, also for a payment that was
finished before, or with `Failed` and nothing changed.

```blood
pub fn finish<Msg>(mut c: ui.Cmds<Msg>, payment: str) -> u64
```

## stripe

### stripe.declined

A card the bank turned down, in Stripe's words and codes.

```blood
pub fn declined(their_code: str = "generic_decline") -> stripe.Event
```

### Intent

What the sheet is for, with the client secret your server got from Stripe.

```blood
pub enum Intent {
    /// A PaymentIntent's: money is taken now.
    Payment(str)
    /// A SetupIntent's: a way to pay is saved for later, and nothing is taken.
    Setup(str)
}
```

### Customer

A Stripe customer, so that the sheet offers what they saved and can save more.

```blood
pub struct Customer {
    /// "cus_…"
    pub id: str
    /// The client secret of a CustomerSession that your server made for this customer.
    pub session_client_secret: str
}
```

### PaymentSheet

What the sheet shows and takes.

```blood
pub struct PaymentSheet {
    /// "pk_test_…" or "pk_live_…". A secret key ("sk_…", "rk_…") is refused: it must never be in an app.
    pub publishable_key: str
    /// Your shop's name, as the person reads it on the sheet and in Apple Pay.
    pub merchant_display_name: str
    pub intent: Intent
    pub customer: Option<Customer> = .None
    /// Offers Apple Pay on an iPhone. `app.json` needs `"stripe": {"merchant_id": "merchant.com.you.app"}`.
    pub apple_pay: bool = false
    /// Offers Google Pay on Android. It is Google's test environment with a test key.
    pub google_pay: bool = false
    /// The country your Stripe account is in, such as "US". Apple Pay and Google Pay need it.
    pub merchant_country_code: str = ""
    /// Google Pay with a SetupIntent needs a currency, such as "usd": a SetupIntent has none of its own.
    pub currency_code: str = ""
    /// Also offers ways to pay that finish days later, such as bank debits.
    pub allows_delayed_payment_methods: bool = false
    /// The sheet takes its colors, corners and font from this: give it the theme your screens are drawn with.
    pub theme: vein.Theme = vein.Theme {}
}
```

### Event

What the app is told, once for each sheet.

```blood
pub enum Event {
    /// The person went through with it. The money, or the saved way to pay, can still be on its way: your server's
    /// webhook decides.
    Completed
    /// The person closed the sheet.
    Cancelled
    /// Stripe or the bank said no, or it never got that far. `words` are Stripe's own where Stripe answered. `code` is
    /// "missing", "unavailable" or "failed". `their_code` is the bank's reason where it gave one, such as
    /// "insufficient_funds", else Stripe's code, such as "card_declined", else Stripe's type; "" where Stripe said nothing.
    Failed(native.Error)
}
```

### Paint

The colors of one mode, as 0xAARRGGBB.

```blood
pub struct Paint {
    pub tint: u32
    pub on_tint: u32
    pub background: u32
    pub surface: u32
    pub border: u32
    pub divider: u32
    pub text: u32
    pub secondary: u32
    pub placeholder: u32
    pub danger: u32
}
```

### Look

What the sheet's looks are made of.

```blood
pub struct Look {
    pub light: Paint
    pub dark: Paint
    pub field_radius: f32
    pub button_radius: f32
    pub border: f32
    /// 0 for the system's font, 1 for the app's own, else `ui.ios.family_key` of a family's name.
    pub font: u32
}
```

### stripe.payment_sheet

Shows Stripe's payment sheet, and is answered once with an `Event`.

```blood
pub fn payment_sheet<Msg>(mut c: ui.Cmds<Msg>, sheet: PaymentSheet) -> u64
```

### stripe.wrong

What keeps a sheet from being shown at all, in words for whoever builds the app, or "".

```blood
pub fn wrong(publishable_key: str, intent: Intent, customer: Option<Customer>, wallets: bool, country: str) -> str
```

### stripe.look

The parts of a theme that Stripe's sheet can take.

```blood
pub fn look(theme: vein.Theme) -> Look
```

## tracking

### Event

```blood
pub enum Event {
    /// Whether there is a question to ask here. Only Apple has one.
    Here(native.Here)
    /// From `access` and `ask`.
    Access(native.Access)
    /// From `advertising_id`: "" unless the person allowed it.
    Id(str)
    Failed(native.Error)
}
```

### tracking.here

Asks whether there is a question to ask here, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### tracking.access

What has been answered so far, with `Access`. Nobody is asked.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### tracking.ask

Asks, the first time, and answers `Access`. Later it answers right away.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### tracking.advertising_id

The advertising id, answered with `Id`.

```blood
pub fn advertising_id<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## transfers

### transfers.transferred

A download or upload called `name` is done, with what the server answered.

```blood
pub fn transferred(name: str, status: i64 = 200, body: str = "", job: u64 = 0) -> transfers.Event
```

### transfers.transfer_failed

It did not work out: `code` is "unavailable", "failed" or "cancelled".

```blood
pub fn transfer_failed(name: str, code: str = "unavailable", job: u64 = 0) -> transfers.Event
```

### Transfer

```blood
pub struct Transfer {
    /// What you call it. It comes back with every answer, also after the app was closed in between.
    pub name: str
    pub url: str
    /// Where a download is written, or what is uploaded as it is, named as in `files`.
    pub file: str
    /// "GET" for a download and "POST" for an upload unless said otherwise.
    pub method: str = ""
    pub headers: Vec<http.Header> = []
    /// Waits for Wi-Fi, or another network that does not count what is sent.
    pub wifi_only: bool = false
}
```

### Event

```blood
pub enum Event {
    /// How far a transfer is, 0 to 1, while the app is on screen.
    Progress { name: str, value: f64 }
    /// A download is in its file, or an upload has its answer: `status` and `body` are the server's.
    Transferred { name: str, status: i64, body: Vec<u8>, job: u64 }
    /// "unavailable" when there was no answer, "failed" when the server refused a download or the phone had no room for
    /// it, "cancelled" when the person closed the app in a way that stops its transfers. Android wakes no app for a
    /// download that found no room: the app hears of it when it is next on screen.
    TransferFailed { name: str, error: native.Error, job: u64 }
    /// The names still under way, after `list`.
    Names(Vec<str>)
    Failed(native.Error)
}
```

### transfers.download

Hands a download to the phone, which carries on when the app is closed. One with the same name starts over.

```blood
pub fn download<Msg>(mut c: ui.Cmds<Msg>, t: Transfer) -> u64
```

### transfers.upload

The same for an upload. The file must stay until the answer is in. On Android 14 and newer one of 20 MB or more,
asked for while the app is on screen, is not cut off after ten minutes, and the phone shows it to the person.
A server may get one twice, so put an id in the headers that says so, such as `Idempotency-Key`.

```blood
pub fn upload<Msg>(mut c: ui.Cmds<Msg>, t: Transfer) -> u64
```

### transfers.cancel

Stops the download or upload of this name.

```blood
pub fn cancel<Msg>(mut c: ui.Cmds<Msg>, name: str) -> u64
```

### transfers.list

The names of the downloads and uploads still under way, answered with `Names`.

```blood
pub fn list<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

## trip

### trip.moved

Where the phone is after `trip.watch`.

```blood
pub fn moved(lat: f64, lon: f64, job: u64 = 1) -> trip.Event
```

### Watch

How `watch` watches where the phone is.

```blood
pub struct Watch {
    /// Says where the phone is whenever it has moved about this far.
    pub meters: f64 = 50.0
    /// Android shows a notification for as long as it watches. These are its words.
    pub title: str = "Using your location"
    pub body: str = ""
}
```

### Event

```blood
pub enum Event {
    /// Whether this device can watch: `.TurnedOff` where the phone's location is switched off.
    Here(native.Here)
    /// From `access` and `ask`. `.Partly` is only about where the phone is, not exactly.
    Access(native.Access)
    /// Where the phone is now, after `watch`.
    Moved { place: location.Place, job: u64 }
    Failed(native.Error)
}
```

### trip.here

Asks whether this device can watch where it goes, answered with `Here`.

```blood
pub fn here<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### trip.access

Whether the app may use the location, without asking the person. Answered with `Access`.

```blood
pub fn access<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### trip.ask

Asks for the location while the app is in use, and answers `Access`.

```blood
pub fn ask<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### trip.watch

Sends `Moved` as the phone moves, on screen or not, until `unwatch`. It takes a lot of battery. There is one trip at
a time: another `watch` takes its place.

```blood
pub fn watch<Msg>(mut c: ui.Cmds<Msg>, how: Watch = Watch {}) -> u64
```

### trip.unwatch

Ends the trip, also one begun before the app was last started.

```blood
pub fn unwatch<Msg>(mut c: ui.Cmds<Msg>)
```

## video

### Spec

```blood
pub struct Spec {
    pub playing: bool = false
    /// The system's own buttons, with full screen.
    pub controls: bool = true
    pub loops: bool = false
    pub muted: bool = false
    /// From 0 to 1, of the device's own. A browser on an iPhone keeps to the device's.
    pub volume: f64 = 1.0
    /// 1 is the usual speed, from 0.5 to 2.
    pub speed: f64 = 1.0
    /// Where to begin, in seconds. Read once, as the video is loaded, so an app may hand back what `Time` last said. To
    /// go somewhere else later, `seek`.
    pub from: f64 = 0.0
    /// Crops the video to fill its box.
    pub fill: bool = false
    /// Goes on when the app is left, on Android, an iPhone and an iPad in a small window over other apps. iOS wants
    /// `"plist": {"UIBackgroundModes": ["audio"]}` in app.json. Say it only of video people mean to keep watching.
    pub background: bool = false
}
```

### Event

```blood
pub enum Event {
    /// Ready to play, this many seconds long.
    Ready(f64)
    /// Now at this second. Comes twice a second while it plays, and when it is paused or moved.
    Time(f64)
    Ended
    Failed(native.Error)
}
```

### View

```blood
pub enum View {
    Player { name: str, source: str, playing: bool, controls: bool, loops: bool, muted: bool, volume: f64, speed: f64, from: f64, fill: bool, background: bool }
}
```

### video.seek

Jumps to this second of the video whose `view` has the key `name`.

```blood
pub fn seek<Msg>(mut c: ui.Cmds<Msg>, name: str, seconds: f64)
```

### video.view

`source` is a web address or a path as in `files`, such as "asset:intro.mp4". `key` is the name `seek` knows it by.

```blood
pub fn view<Msg>(mut v: ui.View<Msg>, key: str, source: str, spec: Spec, w: ui.Sizing, h: ui.Sizing, radius: f32, send: |Event| -> Option<Msg>)
```

### video.said

What the player said, for an app that hears a reply of its own.

```blood
pub fn said(mut r: native.Reply) -> Option<Event>
```

## web

### Event

What the web tells the app.

```blood
pub enum Event {
    /// The person closed the page of `open`.
    Closed
    /// The sign-in page sent them back to this link.
    Back(str)
    /// The answer to `return_address`.
    ReturnAddress(str)
    Failed(native.Error)
}
```

### web.open

Opens a page in the system's browser over the app: Safari's sheet, or a Custom Tab.

```blood
pub fn open<Msg>(mut c: ui.Cmds<Msg>, url: str) -> u64
```

### web.sign_in

Opens a sign-in page and waits for it to return to `scheme://…`. It shares the browser's cookies, so someone signed in
there stays so, unless `private`.

```blood
pub fn sign_in<Msg>(mut c: ui.Cmds<Msg>, url: str, scheme: str, private: bool = false) -> u64
```

### web.prepare

Call it in the tap when the address for `sign_in` has yet to be fetched: a browser lets a window open only right after
a tap, so on the web this opens it at once, blank, and the next `sign_in` sends it to the page. `native.stop` closes
it when no page is to come. In an app it does nothing.

```blood
pub fn prepare<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### web.finish

Closes the page `open` shows, which then answers `Closed`, or a sign-in under way, which then fails with
"cancelled". Does nothing where neither is up. On a Mac a page of `open` is Safari's, and stays.

```blood
pub fn finish<Msg>(mut c: ui.Cmds<Msg>)
```

### web.return_address

The address to give a sign-in server to come back to: `scheme://sign-in` in an app, and on the web the page
`back.html` beside this one. Answered with `ReturnAddress`.

```blood
pub fn return_address<Msg>(mut c: ui.Cmds<Msg>, scheme: str) -> u64
```

## webview

### Shown

How a browser comes up: over the whole window from below, as a sheet, or as a page from the side.

```blood
pub enum Shown { Cover, Sheet, Page }
```

### Browser

A browser and where it is. Keep one in your app and hand it every `BrowserTap`.

```blood
pub struct Browser {
    pub open: bool = false
    pub shown: Shown = .Cover
    /// What its pages may do.
    pub rules: Rules = Rules {}
    /// Tapping the address lets the person change it.
    pub edit_address: bool = false
    /// The address asked for.
    pub url: str = ""
    /// Where the page is now.
    pub page: Page = Page {}
    pub trouble: Option<Trouble> = .None
    /// Its bars are out of the way, as the page was scrolled down.
    pub tucked: bool = false
    menu: bool = false
    finding: bool = false
    editing: bool = false
    typed: str = ""
    elsewhere: bool = false
    /// Goes up with every opening, so that each is a new page with no history of the last.
    visit: u64 = 0
}
```

### BrowserTap

What happened in a browser. Give it to `Browser.follow`.

```blood
pub enum BrowserTap {
    Close
    Back
    Forward
    Reload
    Stop
    Retry
    Menu
    Chose(Option<u64>)
    Edit
    Typed(str)
    Go
    Next
    Done
    Page(Event)
}
```

### webview.Browser.open

Opens the browser at `url`. "example.com" is taken as "https://example.com".

```blood
pub fn Browser.open(mut b: Browser, url: str)
```

### webview.address

What someone typed, as an address.

```blood
pub fn address(words: str) -> str
```

### webview.Browser.address_now

Where the browser is: the page's address once one is there, else the one asked for.

```blood
pub fn Browser.address_now(b: Browser) -> str
```

### webview.Browser.name

The name the page inside is told things by.

```blood
pub fn Browser.name(b: Browser) -> str
```

### webview.Browser.follow

Does what was tapped, and takes in what the page tells.

```blood
.Browser(t) => s.browser.follow(t, mut cmds)
```

```blood
pub fn Browser.follow<Msg>(mut b: Browser, t: BrowserTap, mut cmds: ui.Cmds<Msg>)
```

### webview.browser

Draws the browser over the app. Call it once, in the screen; where does not matter.

```blood
webview.browser(mut v, e, s.browser) { move t => .Browser(t) }
```

```blood
pub fn browser<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: vein.Env, b: Browser, send: |move BrowserTap| -> Msg)
```

### Written

An element a test writes down.

```blood
pub struct Written { pub tag: str, pub element: webview.Element }
```

### Answer

What a test says a script answers, for every `.Run` whose script holds `holding`.

```blood
pub struct Answer { pub holding: str, pub words: str }
```

### Document

A page a test writes down.

```blood
pub struct Document { pub url: str, pub title: str, pub elements: Vec<Written>, pub answers: Vec<Answer> = [] }
```

### webview.page

The page at `url` with these elements, in the order they stand in.

```blood
pub fn page(url: str, title: str, elements: [Written]) -> Document
```

### webview.element

An element as its selector writes it, "a.more[href=https://example.com/]", with these words in it. It can be seen,
unless it is a script or has the attribute `hidden`.

```blood
pub fn element(selector: str, words: str) -> Written
```

### webview.Document.answering

The page, on which a `.Run` step whose script holds `holding` answers `words`, what its script would `return`. A script
that throws is faked as the whole answer: `p.fake("webview.perform", webview.Event.Failed(...))`.

```blood
pub fn Document.answering(d: Document, holding: str, words: str) -> Document
```

### webview.Document.found

What `webview.perform` or `read` with these steps would hear from the page.

```blood
pub fn Document.found(d: Document, steps: [webview.Step]) -> webview.Event
```

### Step

One thing to ask of a page, or to do on it. Where a step takes `css` and `words`, they say which elements are meant:
those the CSS selector finds (every element when it is ""), and with `words` only the innermost of them that hold the
most of these words, at least six in ten, the shortest first. The words of an element are its text, or its label,
placeholder or hint.

A step that acts waits until what it is for is there and can be seen. When the time of the whole call is up it answers
with nothing, and the steps after it still run.

```blood
pub enum Step {
    /// Every element meant, seen or not, as it is now.
    Find { css: str = "", words: str = "" }
    /// The page's main text, without its menus, header, footer and fields, as one element.
    Text
    /// Waits until an element meant is there, seen or not, and answers with all of them.
    Wait { css: str = "", words: str = "" }
    /// Taps the first one. After a tap that loads another page, `Wait` for something only the new one has.
    Click { css: str = "", words: str = "" }
    /// Puts `text` in the first field meant, or the field of a label meant.
    Type { css: str = "", words: str = "", text: str }
    /// Chooses the option of a list with this value or these words.
    Choose { css: str = "", words: str = "", option: str }
    /// Scrolls the first one into the middle of the page.
    Scroll { css: str = "", words: str = "" }
    /// Paints the words of every element meant, as with a marker pen. Marks add up until `Unmark`. Before iOS 17.2
    /// nothing is painted.
    Mark { css: str = "", words: str = "" }
    /// Takes every mark off.
    Unmark
    /// Runs `script`, the body of an `async` JavaScript function, for what the other steps cannot do, and answers with
    /// one element whose words are what it `return`s: a text as it is, anything else as JSON. It may `await`. A script
    /// that throws, has not answered when the time of the call is up, or answers more than 8 million letters fails the
    /// call. Never build it out of what a page or a person wrote.
    Run { script: str }
}
```

### Attribute

An attribute of an element. `href` and `src` come as whole addresses.

```blood
pub struct Attribute { pub name: str = "", pub value: str = "" }
```

### Element

One element of a page. Everything in it is a stranger's word.

```blood
pub struct Element {
    /// Its text as a person reads it. Of a script or a hidden element, all the text in it.
    pub words: str = ""
    /// What is in a field: what was typed, the chosen option's value, "on" for a ticked box. "" for a password.
    pub value: str = ""
    pub attributes: Vec<Attribute> = []
    /// Where it stands, in the page's points from the top left of what is seen of it.
    pub x: f64 = 0.0
    pub y: f64 = 0.0
    pub width: f64 = 0.0
    pub height: f64 = 0.0
    /// It has a size and is not hidden: a person could scroll to it and see it.
    pub seen: bool = false
}
```

### webview.Element.attribute

The value of the attribute `name`, or "".

```blood
pub fn Element.attribute(e: Element, name: str) -> str
```

### Found

What a page answered to the steps of `perform` or `read`.

```blood
pub struct Found {
    /// The address and title of the page that answered last.
    pub url: str = ""
    pub title: str = ""
    /// One list for each step, in the order they were asked.
    pub steps: Vec<Vec<Element>> = []
    /// Something was left out to keep the answer small: a list holds 200 elements and about half a million letters,
    /// and the words of one element 200,000. What a `.Run` script returns is never cut.
    pub cut: bool = false
}
```

### webview.Found.step

What the step `i` found, or nothing when there is no such step.

```blood
pub fn Found.step(f: Found, i: u64) -> Vec<Element>
```

### webview.Found.words

The words of the first element the step `i` found, or "".

```blood
pub fn Found.words(f: Found, i: u64) -> str
```

### webview.perform

Asks the page named `page`, a `webview.page`'s key or `Browser.name()`, and does the steps on it, in order. Answered
with `Found`, or with `Failed`: "missing" for no such page, "denied" where `Rules` refuse it, "unavailable" for
another site's page on the web. A step runs as soon as the page's markup is in: `.Wait` first for what a script puts
there later.

```blood
pub fn perform<Msg>(mut c: ui.Cmds<Msg>, page: str, steps: [Step], seconds: f64 = 10.0) -> u64
```

### webview.read

Loads `url` in a page nobody sees, does the steps on it, lets it go and answers as `perform` does. `rules` hold for it as
for a page on screen, and a link it may not follow is not followed and opens nothing. Given HTML instead of an
address, it reads that. `seconds` is for loading and steps together.

```blood
.Shared(link) => s.reading = webview.read(mut cmds, link, [.Find { css: "script[type='application/ld+json']" }, .Text])
```

```blood
pub fn read<Msg>(mut c: ui.Cmds<Msg>, url: str, steps: [Step], rules: Rules = Rules {}, seconds: f64 = 20.0) -> u64
```

### Cause

Why a page could not be shown.

```blood
pub enum Cause { Offline, NotFound, Certificate, Refused, Other }
```

### Trouble

A page that could not be shown: the `cause`, the system's `words` and the address it was.

```blood
pub struct Trouble { pub cause: Cause = .Other, pub words: str = "", pub url: str = "" }
```

### Page

Where a page is.

```blood
pub struct Page {
    pub url: str = ""
    pub title: str = ""
    /// How much of it has loaded, from 0 to 1. It is told in tenths.
    pub progress: f64 = 0.0
    pub loading: bool = false
    /// There is a page to go back to, or forward to.
    pub back: bool = false
    pub forward: bool = false
    /// All of it came over a connection nobody else can read or change.
    pub secure: bool = false
    /// Loading has gone on for ten seconds with little to show.
    pub slow: bool = false
    /// What the system's browser is called here, such as "Safari".
    pub browser: str = ""
}
```

### Rules

What a page may do. Plain data: the host follows it at every link.

```blood
pub struct Rules {
    /// The only hosts shown in the app, each with its subdomains: "example.com". Links to any other open in the system's
    /// browser. Empty shows every host.
    pub hosts: Vec<str> = []
    /// Nothing of the page is kept: no cookies, no storage, no cache.
    pub private: bool = false
    /// The page may ask for the camera and the microphone. The system still asks the person.
    pub camera: bool = false
    /// The page may ask where the phone is.
    pub location: bool = false
    /// A swipe from the edge of the page goes back and forward.
    pub swipes: bool = false
}
```

### Verdict

What to do with a link.

```blood
pub enum Verdict { Here, Out, Refused }
```

### webview.judge

What happens to a link under `rules`. A web address is shown `Here`, unless `rules.hosts` leaves it out. A link of
another kind, such as `tel:`, `mailto:` or an app's own, goes `Out` to the system. An address that could run code or
read a file of the app's is `Refused`.

The page's own links, redirects, forms and new windows are held to the same rules by the host code.

```blood
pub fn judge(rules: Rules, url: str) -> Verdict
```

### webview.scheme_of

"https" of "HTTPS://Example.com/a", or "" when the address starts with no scheme.

```blood
pub fn scheme_of(url: str) -> str
```

### webview.host_of

Who a web address is from: "evil.com" of "https://bank.com:pw@Evil.com.:8080/a?b". In small letters, without a port or
a closing dot, and in other scripts in its "xn--" form, so that no letter passes for another. This, and never a
page's own title, is who a page is from. "" for an address with no host.

```blood
pub fn host_of(url: str) -> str
```

### webview.host_name

A host as it is shown and compared: small letters, no closing dot, "xn--" for a part in another script.

```blood
pub fn host_name(host: str) -> str
```

### Do

What to tell a page inside a screen.

```blood
pub enum Do {
    Back
    Forward
    Reload
    Stop
    Go(str)
    /// Shows the next place the words stand.
    Find(str)
    Unfind
    /// Opens a web address, such as where the page is, in the system's own browser. Any other kind is left alone.
    Outside(str)
}
```

### Event

What a page tells the app.

```blood
pub enum Event {
    /// A page inside a screen: where it is now.
    Changed(Page)
    /// It could not be shown. The page before it stays, or the ground where there was none: say what happened.
    Broke(Trouble)
    /// Its main frame called `window.webkit.messageHandlers.app.postMessage(text)`. It is a stranger's word: any page
    /// that is shown can send anything, so check it as you would what someone typed.
    Said(str)
    /// It was scrolled down, or back up, far enough to put bars out of the way or bring them back.
    Scrolled(bool)
    /// A link left the app, by `Rules`.
    Left(str)
    /// It cannot be shown inside another page, so it opens in a tab of its own. Only on the web.
    Elsewhere(str)
    /// The answer to `perform` and `read`.
    Found(Found)
    /// A page could not be asked: "missing" for no such page, or one that did not load in time, "denied" where `Rules`
    /// refuse it, "unavailable" where the platform lets no app read it, "failed" otherwise.
    Failed(native.Error)
}
```

### View

What an app can put in a screen.

```blood
pub enum View {
    /// Until the page has drawn, what is behind it shows.
    /// `refused` is `native.never_opened_schemes()`, for the host to hold the page's own links to.
    Page { name: str, url: str, rules: Rules, refused: Vec<str> }
}
```

### webview.tell

Tells the page `name` to go back, reload, find words.

```blood
pub fn tell<Msg>(mut c: ui.Cmds<Msg>, name: str, what: Do)
```

### webview.page

A web page inside a screen, without bars. `source` is an address, or HTML when it starts with "<". `key` is also the
name `tell` knows it by.

```blood
pub fn page<Msg>(mut v: ui.View<Msg>, key: str, source: str, w: ui.Sizing, h: ui.Sizing, radius: f32, send: |Event| -> Option<Msg>)
```

## widgets

### Event

```blood
pub enum Event {
    /// What a widget keeps. It comes after `load`, and by itself when a button in the widget changed it.
    Data { kind: str, data: str }
    Started(str)
    /// Where a server sends changes for the Live Activity `name`, in hex. With `name` "" it is the one to start new ones
    /// with. It can change, so send it on each time it comes.
    ActivityToken { name: str, token: str }
    Failed(native.Error)
}
```

### widgets.publish

Hands `data` to the widgets of this kind and draws them again.

```blood
pub fn publish<Msg>(mut c: ui.Cmds<Msg>, kind: str, data: str)
```

### widgets.load

Asks what the widgets of this kind keep, and answers `Data`.

```blood
pub fn load<Msg>(mut c: ui.Cmds<Msg>, kind: str) -> u64
```

### widgets.share_picture

Puts a picture, named as in `files`, where `widget.View.image` finds it as `name`. Keep it small.

```blood
pub fn share_picture<Msg>(mut c: ui.Cmds<Msg>, name: str, path: str) -> u64
```

### Activity

A Live Activity: one tree for each place iOS may show it. Leave out what you do not need.

```blood
pub struct Activity {
    /// The card on the Lock Screen.
    pub lock: widget.View = widget.View.new()
    /// Around the camera: two halves, or one small dot when another app is there too.
    pub compact_leading: widget.View = widget.View.new()
    pub compact_trailing: widget.View = widget.View.new()
    pub minimal: widget.View = widget.View.new()
    /// After a long touch.
    pub leading: widget.View = widget.View.new()
    pub trailing: widget.View = widget.View.new()
    pub center: widget.View = widget.View.new()
    pub bottom: widget.View = widget.View.new()
    /// Lets a server change it by push, and sends `ActivityToken`. The app needs the `push` plugin.
    pub pushed: bool = false
    /// What it shows from a moment on, by itself, such as "Goal reached" in place of "Fasting for".
    pub later: Option<widgets.Later> = .None
}
```

### Later

The drawing a Live Activity changes to at the moment `at`, whether the app is open or not. The places are `Activity`'s
own, and every one is drawn anew: a place left out is empty from then on. Android changes within some minutes of it.

```blood
pub struct Later {
    pub at: f64
    pub lock: widget.View = widget.View.new()
    pub compact_leading: widget.View = widget.View.new()
    pub compact_trailing: widget.View = widget.View.new()
    pub minimal: widget.View = widget.View.new()
    pub leading: widget.View = widget.View.new()
    pub trailing: widget.View = widget.View.new()
    pub center: widget.View = widget.View.new()
    pub bottom: widget.View = widget.View.new()
}
```

### widgets.show_activity

Shows the activity `name`, or changes the one that is showing: a Live Activity on an iPhone, on Android a notification
that stays, with what the trees say. A Mac and the web have neither.

iOS takes 4 KB for an activity, its name and both drawings, packed. A larger one is not shown: the app is told
`Failed`, `vein dev` says it, and a test fails on it.

```blood
pub fn show_activity<Msg>(mut c: ui.Cmds<Msg>, name: str, a: Activity) -> u64
```

### widgets.start_tokens

Sends `ActivityToken` with the name "" for starting activities by push, on iOS 17.2 and later, and the token of each
one that a server starts.

```blood
pub fn start_tokens<Msg>(mut c: ui.Cmds<Msg>) -> u64
```

### widgets.content_state

What a server puts under "content-state" in a push that changes or starts an activity: the same packed drawings,
as text. With a `later` drawing, the push also needs `"stale-date"` at its moment.

```blood
pub fn content_state(a: Activity) -> str
```

### widgets.finish_activity

Takes it away after some seconds, or when iOS likes if negative.

```blood
pub fn finish_activity<Msg>(mut c: ui.Cmds<Msg>, name: str, seconds: f64)
```
