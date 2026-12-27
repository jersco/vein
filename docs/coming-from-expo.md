# Coming from Expo

Your calls, beside ours. [native-features.md](native-features.md) goes through Expo's packages one by one and says what
works on which platform, and [device.md](device.md) says how each plugin behaves. Every line of Blood on this page is
compiled by Vein's own checks.

## Three rules

1. **Answers arrive in `heard`.** Nothing returns a promise and nothing is awaited. A call returns at once, and what the
   phone says comes later as a message, to `heard` and then `update`.
2. **A cancel is a `Failed` that says so.** When the person closes a picker or a sheet, `error.cancelled()` is true.
   Say nothing to them then.
3. **Times are seconds**, never milliseconds: a moment is seconds since 1970. A time that is thousands of years off is
   refused, in words that say why.

All three in one:

<!-- in: gallery/from_expo_start.blood -->
```blood
pub enum Msg { Find, Location(location.Event) }
pub struct App { place: str = "", problem: str = "" }

pub fn App.update(mut s: App, msg: Msg, mut cmds: ui.Cmds<Msg>) {
    match msg {
        .Find => { let _ = location.once(mut cmds) }
        .Location(.At(p)) => s.place = "${p.lat}, ${p.lon}"
        .Location(.Failed(e)) => if !e.cancelled() { s.problem = e.words.clone() }
        _ => ()
    }
}

pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if location.heard(mut r) is .Some(e) { return .Some(.Location(e.clone())) }
    .None
}
```

Add a plugin with `vein add location` where you would `npx expo install expo-location`. A plugin adds its permissions
and its native code, and an app that does not add it carries nothing of it. In the lines below `cmds` is what `update`
is given.

## Notifications

`expo-notifications`: `vein add notify`.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: requestPermissionsAsync()
let _ = notify.ask(mut cmds)
let tea = notify.Note { id: "tea", title: "Tea", body: "It is ready" }
// Expo: scheduleNotificationAsync({ content, trigger: { type: TIME_INTERVAL, seconds: 180 } })
let _ = notify.after(mut cmds, tea, 180.0)
// Expo: trigger: { type: DATE, date: new Date(1798779600000) }       seconds here, not milliseconds
let _ = notify.at(mut cmds, tea, 1_798_779_600.0)
// Expo: trigger: { type: DAILY, hour: 9, minute: 0 }
let _ = notify.daily(mut cmds, tea, 9, 0)
// Expo: trigger: { type: WEEKLY, weekday: 2, hour: 9, minute: 0 }    2 is Monday there
let _ = notify.every(mut cmds, tea, .Week { day: .Mon, hour: 9, minute: 0 })
// Expo: trigger: { type: MONTHLY, day: 1, hour: 9, minute: 0 }
let _ = notify.every(mut cmds, tea, .Month { day: 1, hour: 9, minute: 0 })
// Expo: trigger: { type: TIME_INTERVAL, seconds: 3600, repeats: true }
let _ = notify.every(mut cmds, tea, .Seconds(3600.0))
// Expo: cancelScheduledNotificationAsync(id), cancelAllScheduledNotificationsAsync()
notify.cancel(mut cmds, "tea")
notify.cancel_all(mut cmds)
```

A note shows also while your app is in front: there is no handler to set. What Expo's listeners tell comes to `update`:

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: addNotificationReceivedListener, addNotificationResponseReceivedListener
.Notify(.Arrived { title, data, .. }) => s.said = "$title $data"
.Notify(.Tapped { data, .. }) => s.link = data.clone()
// Expo: getDevicePushTokenAsync()
.Go => { let _ = push.register(mut cmds) }
.Push(.Token { service, token }) => s.token = "$service $token"
.Push(.Message { data, job, .. }) => { s.said = data.clone(); if job > 0 { native.done(mut cmds, job) } }
```

**There is no push service of ours in between.** Expo's push token works with Expo's server. Ours is the phone's own,
Apple's or Google's, as `getDevicePushTokenAsync` gives it, and your server sends to them itself
([how](device.md#messages-from-a-server)). There is no yearly note: plan the next one with `at`.

## Where the phone is

`expo-location`: `vein add location`, `geofence`, `trip`.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: requestForegroundPermissionsAsync()
let _ = location.ask(mut cmds)
// Expo: getLastKnownPositionAsync()
let _ = location.last(mut cmds)
// Expo: getCurrentPositionAsync()                                    Balanced there and here
let _ = location.once(mut cmds)
// Expo: getCurrentPositionAsync({ accuracy: Accuracy.High })
let _ = location.once(mut cmds, .High)
// Expo: watchPositionAsync({ distanceInterval: 10 }, callback)
s.watching = location.watch(mut cmds, 10.0)
// Expo: subscription.remove()
location.unwatch(mut cmds, s.watching)
// Expo: startGeofencingAsync(task, [{ identifier: 'home', latitude, longitude, radius: 150 }])
let _ = geofence.add(mut cmds, geofence.Fence { id: "home", lat: 52.52, lon: 13.405, radius: 150.0 })
// Expo: startLocationUpdatesAsync(task)                               also while the app is away
let _ = trip.watch(mut cmds)
```

<!-- in: gallery/from_expo.blood -->
```blood
.Location(.At(p)) => s.place = "${p.lat}, ${p.lon}"
.Fence(.Crossed { id, inside, job }) => { s.said = "$id $inside"; native.done(mut cmds, job) }
```

`once` and `watch` ask the person by themselves the first time. [More](device.md#where-the-phone-is).

## Pages, links and signing in

`expo-web-browser`, `expo-auth-session`, `expo-linking`: `vein add web`, `application`.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: openBrowserAsync(url)
let _ = web.open(mut cmds, "https://example.com/account")
// Expo: dismissBrowser()
web.finish(mut cmds)
// Expo: openAuthSessionAsync(url, 'myapp://…')
let _ = web.sign_in(mut cmds, "https://example.com/sign-in", "myapp")
// Expo: Linking.openURL(url), Linking.canOpenURL(url), Linking.openSettings()
let _ = application.open(mut cmds, "tel:+15550100")
let _ = application.can_open(mut cmds, "tel:+15550100")
application.open_settings(mut cmds)
```

<!-- in: gallery/from_expo.blood -->
```blood
.Web(.Back(link)) => s.link = link.clone()
```

`sign_in` shares the browser's cookies unless you pass `true` as a fourth word, and returns only to a scheme of your
app's, not to an `https` address. A link that opens your app is heard by every app as `native.Life.Opened(link)`, with
no plugin. For a sign-in server of your own there is a [recipe with PKCE](device.md#your-own-sign-in-server); there is no
`useAuthRequest`.

## The phone itself

`expo-device`, `expo-application`, `expo-localization`, `expo-battery`, `expo-network`, `expo-keep-awake`,
`expo-screen-orientation`: `vein add device`, `application`, `screen`.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: Device.modelName, Device.osVersion                           `model_id` is Device.modelId
let _ = device.about(mut cmds)
// Expo: Application.applicationName, nativeApplicationVersion, nativeBuildVersion
let _ = application.about(mut cmds)
// Expo: getLocales(), getCalendars()
let _ = application.locale(mut cmds)
// Expo: useBatteryLevel(), useNetworkState(), Network.getIpAddressAsync()
let _ = device.watch_battery(mut cmds)
let _ = device.watch_network(mut cmds)
let _ = device.network_address(mut cmds)
// Expo: activateKeepAwakeAsync(), deactivateKeepAwake()
application.stay_awake(mut cmds, true)
// Expo: ScreenOrientation.lockAsync(OrientationLock.LANDSCAPE)
let _ = screen.lock(mut cmds, .Landscape)
```

<!-- in: gallery/from_expo.blood -->
```blood
.Device(.Battery { level, .. }) => s.level = level
```

## Sensors

`expo-sensors`: `vein add sensors`.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: Accelerometer.setUpdateInterval(100); Accelerometer.addListener(…)     10 a second here, not 100 ms
s.watching = sensors.sense(mut cmds, .Accelerometer, 10.0)
// Expo: DeviceMotion.addListener(…)                                  gravity, and the push without it, in g
let _ = sensors.watch(mut cmds, 10.0)
// Expo: Pedometer.watchStepCount(…)
let _ = sensors.watch_steps(mut cmds)
// Expo: Pedometer.getStepCountAsync(start, end)                      seconds since 1970
let _ = sensors.steps_between(mut cmds, 1_798_675_200, 1_798_761_600)
// Expo: subscription.remove()
sensors.unwatch(mut cmds, s.watching)
```

<!-- in: gallery/from_expo.blood -->
```blood
.Sensors(.Reading { x, .. }) => s.x = x
.Sensors(.Steps { steps, .. }) => s.steps = steps
```

The number is how often a second, where `setUpdateInterval` takes the milliseconds in between. A push is in g, where
`DeviceMotion` gives meters a second each second. Android keeps no history of steps.

## Apple, requests, sharing and mail

`expo-apple-authentication`, `fetch`, `expo-sharing`, `expo-document-picker`, `expo-mail-composer`,
`expo-store-review`: `vein add appleid`, `http`, `share`, `files`, `compose`, `review`.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: AppleAuthentication.signInAsync({ requestedScopes: [FULL_NAME, EMAIL] })
let _ = appleid.sign_in(mut cmds, appleid.Wanted {})
// Expo: fetch(url)
let _ = http.get(mut cmds, "https://example.com/items")
// Expo: Sharing.shareAsync(uri)
let _ = share.file(mut cmds, "report.pdf")
// Expo: DocumentPicker.getDocumentAsync({ type: 'application/pdf' })
let _ = files.pick(mut cmds, ["application/pdf"], false)
// Expo: MailComposer.composeAsync({ recipients, subject, body })
let _ = compose.mail(mut cmds, compose.Mail { to: ["ada@example.com"], subject: "Hello", body: "Hi" })
// Expo: StoreReview.requestReview()
review.request(mut cmds)
```

<!-- in: gallery/from_expo.blood -->
```blood
.Apple(.SignedIn(person)) => s.token = person.token.clone()
.Http(.Got(res)) => if res.ok() { s.said = res.text() }
```

Apple's sheet asks for the name and the email unless you say otherwise, where Expo's asks for neither unless told. There
is no ready-made button: draw yours after Apple's rules.

## Data and files

`expo-file-system`, `expo-sqlite`, `expo-secure-store`, `expo-clipboard`, `expo-calendar`, `expo-contacts`,
`expo-local-authentication`: `vein add files`, `sqlite`, `secure`, `clipboard`, `calendar`, `contacts`, `biometrics`.
[device.md](device.md) shows each.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: new File(Paths.document, 'note.txt').write('Milk'), .text()     a path with no word before it is the app's Documents
let _ = files.write_text(mut cmds, "note.txt", "Milk")
let _ = files.read_text(mut cmds, "note.txt")
// Expo: file.exists, file.size, file.modificationTime
let _ = files.info(mut cmds, "note.txt")
// Expo: file.copy(other), file.move(other), file.delete()             `tmp:` is Paths.cache
let _ = files.copy(mut cmds, "note.txt", "tmp:note.txt")
let _ = files.rename(mut cmds, "note.txt", "old/note.txt")
let _ = files.remove(mut cmds, "old/note.txt")
// Expo: db.getAllAsync('SELECT * FROM notes WHERE id > ?', 5)          the one database opens by itself
let _ = sqlite.run(mut cmds, "SELECT * FROM notes WHERE id > ?", [.Int(5)])
// Expo: db.withTransactionAsync(async () => { … })
let _ = sqlite.batch(mut cmds, [
    sqlite.Statement { sql: "CREATE TABLE notes (id INTEGER PRIMARY KEY, words TEXT)" },
    sqlite.Statement { sql: "INSERT INTO notes (words) VALUES (?)", values: [.Text("Milk")] },
])
// Expo: SecureStore.setItemAsync('token', 'abc'), getItemAsync('token')
let _ = secure.put(mut cmds, "token", "abc")
let _ = secure.get(mut cmds, "token")
// Expo: the same two with { requireAuthentication: true, authenticationPrompt }
let _ = secure.put_locked(mut cmds, "token", "abc")
let _ = secure.get_locked(mut cmds, "token", "sign you in")
// Expo: Clipboard.setStringAsync('Milk'), getStringAsync()
clipboard.copy(mut cmds, "Milk")
let _ = clipboard.paste(mut cmds)
```

Each is answered in `App.update`:

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: for (const note of rows) …
.Sqlite(.Rows(rows)) => { let words = rows.column("words"); for i in 0..rows.rows.len() { s.said.push(rows.get(i, words).text()) } }
.Files(.Text { text, .. }) => s.said = text.clone()
.Secure(.Value { value, .. }) => s.token = value.clone() ?? ""
.Contacts(.Picked(who)) => s.said = who.name.clone()
```

Every app has one database, and a statement at a time is run on it, in the order you ask. A locked secret needs
`biometrics` beside `secure`, and is gone when a face or finger is added.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: Calendar.createEventAsync(calendarId, { title, startDate, endDate, alarms })      seconds since 1970
let _ = calendar.add(mut cmds, calendar.Appointment { title: "Dentist", from, to: from + 3600.0, alarms: [30] })
// Expo: Calendar.getEventsAsync(calendarIds, startDate, endDate)
let _ = calendar.agenda(mut cmds, from, from + 86400.0)
// Expo: Calendar.updateEventAsync(id, details), deleteEventAsync(id)
let _ = calendar.change(mut cmds, calendar.Appointment { id: "7", title: "Dentist, later", from: from + 3600.0, to: from + 7200.0 })
let _ = calendar.remove(mut cmds, "7")
// Expo: Contacts.presentContactPickerAsync(), getContactsAsync()
let _ = contacts.pick(mut cmds)
let _ = contacts.all(mut cmds)
// Expo: LocalAuthentication.authenticateAsync({ promptMessage })
let _ = biometrics.confirm(mut cmds, "show your notes")
// Expo: authenticateAsync({ promptMessage, disableDeviceFallback: true, cancelLabel: 'Not now' })
let _ = biometrics.confirm_with(mut cmds, biometrics.Prompt { reason: "show your notes", passcode: false, cancel: "Not now" })
```

An appointment goes into the calendar the person uses for new ones, and a repeating one cannot be changed yet. A contact
from an older Android has the one number that was tapped, unless the app may read them all.

## Pictures, sound and paper

`expo-image-picker`, `expo-camera`, `expo-audio`, `expo-video`, `expo-haptics`, `expo-print`: `vein add photos`,
`camera`, `sound`, `player`, `recorder`, `video`, `haptics`, `printing`.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: launchImageLibraryAsync({ allowsMultipleSelection: true, selectionLimit: 3, mediaTypes: ['videos'] })
let _ = photos.pick(mut cmds, 3, .Videos)
// Expo: launchCameraAsync()
let _ = camera.take(mut cmds)
// Expo: cameraRef.current.takePictureAsync()
camera.shoot(mut cmds)
// Expo: createAudioPlayer(url), player.play()
s.playing = player.play(mut cmds, player.Track { source: "https://example.com/talk.mp3" })
// Expo: player.pause(), player.play() again, player.seekTo(30)
player.pause(mut cmds, s.playing)
player.resume(mut cmds, s.playing)
player.seek(mut cmds, s.playing, 30.0)
// Expo: audioRecorder.record(), audioRecorder.stop()
let _ = recorder.start(mut cmds, "note.m4a")
recorder.finish(mut cmds)
// Expo: videoPlayer.currentTime = 30                                  "film" is the key of its `video.view`
video.seek(mut cmds, "film", 30.0)
// Expo: impactAsync(), selectionAsync(), notificationAsync(NotificationFeedbackType.Success)
haptics.tap(mut cmds)
haptics.tick(mut cmds)
haptics.outcome(mut cmds, .Success)
// Expo: printAsync({ html }), printToFileAsync({ html })
let _ = printing.page(mut cmds, "<h1>Receipt</h1>")
let _ = printing.pdf(mut cmds, "<h1>Receipt</h1>", "receipt.pdf")
```

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: <CameraView enableTorch flash="auto" zoom={0.1}>              zoom is 0 to 1 there, times as large here
fn lens(mut v: ui.View<Msg>) {
    camera.live(mut v, "camera", ui.Size { w: 300.0, h: 400.0 }, camera.Live { torch: true, flash: .Auto, zoom: 2.0 })
}
```

A short sound of your own is `sound.play`; `player` is for what goes on with the screen locked. What each does on each
platform is in [device.md](device.md).

## Accounts, payments and analytics

Each has a page with its own calls beside Expo's: [`betterauth`](betterauth.md#coming-from-expo) for accounts,
[`stripe`](stripe.md#coming-from-expo) for payments, [`revenuecat`](revenuecat.md#coming-from-expo) for subscriptions,
[`posthog`](posthog.md#coming-from-expo) for events, flags and crashes.

## `useState`

State is the fields of `App`, and a setter is a message. `draw` shows the state; `on` changes it; the screen follows.

<!-- in: gallery/from_expo.blood -->
```blood
pub struct Counter { count: u64 = 0 }
pub enum Press { Tapped }

// Expo: const [count, setCount] = useState(0)
//       <Button title={`Taps: ${count}`} onPress={() => setCount(count + 1)} />
pub fn Counter.draw(s: Counter, mut v: ui.View<Press>, e: vein.Env) {
    vein.button(mut v, e, "tap", "Taps: ${s.count}", .Tapped)
}

pub fn Counter.on(mut s: Counter, msg: Press) {
    match msg { .Tapped => s.count += 1 }
}
```

There are no hooks, no effects and no dependency lists. What an effect would do when something changes, `on` does where
it changes it.

## Keeping it (`AsyncStorage`)

Write `save` and `load`, set `dirty`, and the rest is done ([when it is written](start.md#when-it-is-written)):

<!-- in: gallery/from_expo.blood -->
```blood
@derive(std.Json)
pub struct Kept { taps: u64 = 0 }
pub struct Saved { kept: Kept = Kept {}, dirty: bool = false }
pub fn Saved.save(s: Saved) -> str { std.json.encode(s.kept) }
pub fn Saved.load(data: str) -> Saved { Saved { kept: std.json.decode<Kept>(data) ?? Kept {} } }
```

## Screens (`expo-router`)

No files that are routes: the screens are what `draw` draws, and where the person is, is state.

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: <Tabs>, and in each tab <Stack>; router.push('/item/3'), router.back()
fn screens(s: App, mut v: ui.View<Msg>, e: vein.Env) {
    let tabs = [vein.Tab { words: "Home", symbol: "house" }, vein.Tab { words: "Settings", symbol: "gear" }]
    vein.tab_view(mut v, e, "tabs", tabs, s.tab, { i => .Tab(i) }) { mut v =>
        vein.navigation_stack(mut v, e, "home", s.path, .Back, { mut v => vein.row(mut v, e, "open", vein.Row { title: "Item 3", tap: .Some(.Open(3)), ends: .Arrow }) }) { mut v, level =>
            vein.navigation(mut v, e, "item", vein.Bar { title: "Item ${s.path.at(level) ?? 0}", back: true }, { _t => .Back }) { mut _v => }
        }
    }
}

fn move_about(mut s: App, msg: Msg) {
    match msg {
        .Tab(i) => s.tab = i
        .Open(id) => s.path.push(id)
        .Back => s.path.pop()
        _ => ()
    }
}
```

For the web's address bar there is [`vein.addresses`](components.md#addresses).

## Lists (`FlatList`)

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: <FlatList data={people} keyExtractor={(p) => p.id} renderItem={({ item }) => <Text>{item.name}</Text>} />
fn people(s: App, mut v: ui.View<Msg>, e: vein.Env) {
    vein.list(mut v, e, "people", vein.ListSpec { count: s.people.len(), empty: "Nobody Yet" }, { i => s.people[i].id }, { _x => .Go }) { mut v, r =>
        if r.part is .Row { vein.cell(mut v, e, "row", vein.Cell {}) { mut v => vein.span(mut v, e, "name", s.people[r.row].name, .Body, .Primary) } }
    }
}
```

Only the rows on screen are drawn. Swipe actions, reordering and sections are the same list
([lists.md](lists.md)). For a dozen rows, `vein.section` and a `for` are enough.

## Styles (`StyleSheet`)

Components come with a look, so most apps write no styles. Layout is said with parts:

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: <View style={styles.card}>, const styles = StyleSheet.create({ card: {...} })
fn card(mut v: ui.View<Msg>, e: vein.Env) {
    vein.card(mut v, e, "today", vein.CardSpec { title: "Today" }) { mut v =>
        vein.beside(mut v, e, "protein", .Near) { mut v =>
            vein.span(mut v, e, "name", "Protein", .Body, .Primary)
            vein.spacer(mut v)
            vein.span(mut v, e, "amount", "92 of 140 g", .Body, .Secondary)
        }
    }
}
```

and the look in one theme ([styling.md](styling.md)):

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: StyleSheet and a theme of your own: one place for colors, sizes and springs
fn look() -> vein.Theme { vein.Theme { colors: vein.Colors { tint: vein.same(0xdc2626u32) } } }
```

## Animations (Reanimated)

Components move on springs by themselves, and rows move to their places when your data changes. For your own:

<!-- in: gallery/from_expo.blood -->
```blood
// Expo: useSharedValue, withSpring, useAnimatedStyle; entering={FadeIn}
fn moving(s: App, mut v: ui.View<Msg>, e: vein.Env) {
    let p = vein.animate(mut v, "fill", if s.on { 1.0 } else { 0.0 }, e.theme.motion.settle)
    vein.span(mut v, e, "much", "${(p.x * 100.0).to_i64()}%", .Body, .Primary)
    vein.appear(mut v, e, "more", s.on, vein.Appear { pose: .Some(vein.fade) }) { mut v => vein.span(mut v, e, "hello", "Hello", .Body, .Primary) }
}
```

No worklets and no second thread to write for. A finger's movement is a number too
([gestures](components.md#gestures-of-your-own)).

## Expo Go, EAS and updates

| Expo | Vein |
|---|---|
| `npx expo start`, Fast Refresh | `vein dev`: a save shows in the running app |
| Expo Go | `vein go`, for an iPhone and a simulator. Not for Android yet |
| Development builds | Every `vein dev` builds your own app, with your own Swift and Kotlin in it |
| EAS Build | `vein build`, on your own computer. An iPhone app needs a Mac |
| EAS Submit | `vein build ios` makes the archive; you hand it to Apple with Xcode's tools |
| EAS Update | Nothing |

## Where Expo is ahead

- **New code without the store.** EAS Update can; a Vein app on a phone changes only through the store. (The web is new
  on every visit.)
- **Many more kits.** React Native has thousands of libraries, and many companies publish one for their service. Vein has
  its own plugins, and for the rest you write [a plugin](plugins.md) in Swift, Kotlin and JavaScript.
- **Cloud builds**, a push service, and Expo Go on Android.
