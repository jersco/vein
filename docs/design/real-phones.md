# One evening on real phones (a plan, not done)

Simulators and emulators cannot show what a phone does with a battery, a mobile network, a camera, a radio or a
notification that arrives while the app is closed. This is the order to try those in, on one iPhone and one Android phone,
with the Gallery. It has never been done: signing for and installing on a phone, in step 2, is new too.

## Before

1. Charge both. iPhone: turn on Developer Mode. Android: turn on USB debugging. If you have them, bring a Bluetooth
   heart-rate strap or another low-energy gadget, and an NFC sticker.
2. In `gallery/app.json` add `"receives": ["text", "link", "image"]`. Plug both in, run `./vein devices`, then
   `./vein run gallery phone --register` and `./vein run gallery android`. `--register` puts the app's identifiers into
   your Apple team, so this is for the owner of that account to run. Record both screens.

## The evening

3. Device tab: **Phone**, **Battery** and **Network** are filled, the battery with a percentage. Turn Wi-Fi off and on.
   Under **This device** tap all five rows. **Mobile network** says 4G or 5G; only Android names the carrier.
4. **Where am I?**, then **Find the Tower of London**.
5. **Notify me**, leave the app, tap the notification. **Quick actions**, then hold the app's icon. **Put pages in
   search**, then search the phone for one of them.
6. Share a link from the browser, and a photo from Photos, into the Gallery.
7. **Record a video**. Then Lists › Native views › **Live camera**: record. **Photo library**: allow some photos, then
   all; favorite and delete the video you just took.
8. **Pick a contact**, **Read all contacts**, **Add to calendar**, **Add a reminder**. Copy a picture in another app, then
   **Paste a picture**.
9. Add the Water widget, swipe the app away, press the widget's button. iPhone: add the Water control to Control Center.
10. Lists › Native views › **Bluetooth**: find the gadget, connect, read it. **NFC tags**: write a link, read it back. An
    iPhone needs a paid Apple team for this, with the `nfc` line taken out of `entitlements` in `gallery/app.json`.
11. **Ask the phone's model**, **Unlock**, **Keep a secret**, and on the iPhone **Ask to track**.
12. Turn on VoiceOver or TalkBack and go down the Device tab.
13. **Run now and then**, leave the app in the background. The next day the line reads "The phone ran the app".
14. **Android, words from the app while the keyboard composes**: tried by no check, since the emulator's keyboard
    composes nothing. Lists › **Editor**: in the note, type a word so that the keyboard underlines it and tap **B**.
    The word turns bold once, nothing is doubled or lost, and typing goes on after it.
15. **Android 10** is tried by no check, so use a phone that has it for this evening if there is one: the oldest emulator
    that runs arm64 apps on GitHub is Android 11, and Blood 0.0.22 makes Android code for arm64 only (`--target
    x86_64-linux-android` is refused), so an x86_64 image of Android 10 has nothing to run.
16. **Android, what painting costs.** No emulator says: it has no graphics chip. With the phone plugged in,
    `VEIN_INSIDE=compare ./vein measure gallery android` times OpenGL ES and Vulkan (`./vein measure gallery android` alone
    is just those two), and each again with large rectangles painted **whole** instead of in five pieces
    ([android-painter.md](android-painter.md#the-plain-inside-of-a-large-rectangle)). Keep the whole table. The split
    earns its place when "Until a frame is handed over" is lower with it than without; a wait for a free buffer is in that
    number, so below the screen's own 8 or 16 ms it says nothing, and then "Processor time of a frame" says what it costs.
17. **Android, how a long list scrolls**: [bench/results.md](../../bench/results.md#start-memory-and-scrolling) has only an
    emulator's numbers. `sh bench/scripts/phone.sh`, from the framework folder with the phone plugged in and unlocked,
    puts the measured list on it, flicks it and prints for OpenGL ES and Vulkan Blood's part of a frame, the painter's
    processor time and the time until the frame is handed over; the last less the one before it is the wait for the
    graphics chip.

## Vein Go: five minutes

None of this has been on a real phone. Have the phone on the computer's Wi-Fi, unlocked and on its cable, and a project
of your own: `vein new toy`, then `cd toy`.

### iPhone

Developer Mode on, and your Apple account in Xcode › Settings › Accounts. The first build takes some minutes.

1. `vein go phone` → "Vein Go is on …", a code to scan and six digits. If it stops, it says why and what to do.
2. "No provisioning profile": `vein go phone --register` (this registers Vein Go with your Apple team).
3. In Vein Go, **Scan a code**, allow the camera → "Trust this computer?" with the terminal's six digits.
4. **Trust**, and allow the local network if it asks → the project's **Today** screen within seconds.
5. In `app.blood`, change `"Done today"` to `"Finished today"` and save → the phone shows it, without a tap.
6. **•••** › **Back to Vein Go** → the launcher, with the project under **Recent**.
7. **Forget** the computer and confirm → it leaves the list; scanning the code asks to trust it again.

With more time:

8. Note how long the scan takes to reach the screen over Wi-Fi, and how long a save takes.
9. A project with `transfers` or `trip`: **Back to Vein Go** stops the download, and takes the location mark away.
10. A web view on the first screen is there when the project opens, and after **Start again**.
11. Sign in there, **Forget** and trust again at once, sign in → still signed in after Vein Go is closed and opened.

### Android phone

Vein Go is not made for Android yet, so this tries the project itself. USB debugging on. Run `vein setup android` once.

1. `vein devices` → the phone is in the list (allow USB debugging on the phone if it asks).
2. `vein dev android` → builds, installs and opens **Today**. The first build takes longer.
3. Type a task and tap **Add** → it is in the list.
4. In `app.blood`, change `"Done today"` to `"Finished today"` and save → the phone shows it, the task still there.
5. Delete a `}` and save → the terminal and the app say what is wrong, and the app goes on. Put it back.

## Not in this evening

- Push from a server, and purchases: both need accounts. What to try of purchases is [below](#purchases-what-is-used-up-and-bought-again).
- `application.stay_awake`, `application.drag_hides_keyboard`, `application.open_settings` and the "Something went
  wrong." screen: the Gallery has no button for them. A small app of your own that calls them takes a few minutes more.

Write down what each step really did, with the phone and its system version, and fix what differs from the docs.

## Purchases: what is used up and bought again

Tried only with practice products and against stand-ins for the stores, never with a store's own. Test accounts pay
nothing, and only the owner of the Play Console and App Store Connect accounts can make them. Use a small app of your
own, with one consumable product made in each console: at start it calls `store.consumables`, it has a **Buy** and a
**Finish** button, and it shows every event of `store` with its `payment`.

### Android (a licence tester)

In Play Console, add your Google account as a licence tester and upload the app to the internal test track once. Play
takes back a purchase that a tester leaves unfinished for three minutes, so do steps 2 to 4 within that.

1. **Buy**, then **Finish** → `Paid` with a `payment`, then `Finished` with the same one.
2. **Buy** again → the payment sheet again and a new `payment`: what was finished can be bought again.
3. Do not press **Finish**. **Buy** once more → `Paid` with the `payment` of step 2 again, and nothing new is charged.
4. Swipe the app away and open it → `Paid` with that `payment` again, before you press anything. **Finish** it.
5. Buy with the slow test card that approves → `Pending`, and after some minutes `Paid`.

### iPhone (a sandbox account)

In App Store Connect, make a sandbox account. Run the app from Xcode: after the first **Buy**, the phone asks for it, or
takes it under Settings > Developer.

1. **Buy**, then **Finish** → `Paid` with a `payment`, then `Finished` with the same one.
2. **Buy** again → the payment sheet again and a new `payment`.
3. Do not press **Finish**. **Buy** once more → write down what you see: `Paid` with the same `payment` is expected,
   and no check has seen what StoreKit answers here.
4. Swipe the app away and open it → `Paid` with that `payment`, before you press anything. **Finish** it, open the app
   again → nothing is told.
5. With Ask to Buy on for the sandbox account, **Buy** → `Pending`; approve it with the app closed, open it → `Paid`.

## Sound and trips

Seen on the emulator or in no place at all, and not part of the evening above. Take a line off when somebody has seen it,
and say on which phone.

### iPhone: sound

- Bluetooth headphones on, another app's music playing: record with `recorder`, and listen with `dictation`. The music
  stops as for any recording, the app's own sounds stay in the headphones at full quality, and after it the music comes
  back. Play the recording: the phone's microphone made it, or the AirPods' where they can record in full quality
  (iOS 26). Nothing should ever sound like a phone call.
- A call during music: it pauses, and goes on after. A call during a recording or a dictation: they end and keep what
  there is. An alarm, the same.
- A click (`sound.play`) during a call: the app's track stays quiet.
- Another music app takes over: the app's track stops and stays stopped. A click then does not stop the other app.
- `sound.speak` over another app's music: quieter, then back. Over the app's own track: the same.
- After a recording and after a dictation, the other app's music comes back.
- `player.play` asked for during a call: there may be no word that the call is over, and the track waits for a press.
- The silent switch on: `sound.play`, `speak` and `player` are all heard.
- Headphones pulled: the track stops, and a recording started and ended after that does not start it again.
- The lock screen keeps the track while `sound.play` or `speak` sounds over it.
- Dictation without the `measurement` mode it had: whether it hears as well as before.
- A muted `video` in an app just opened leaves the person's music playing. Unmuted by its own buttons, it stops it.
- A camera video with sound: the track pauses and goes on, a call ends the video, and it sounds as good as before (the
  session is in its default mode now, not the one the camera chose).

### Android: sound

- The same, a call and a second music app above all.
- Ducking by ear: whether the other app turns down or stops for `sound.speak`.
- `player.play` asked for during a call: whether it waits and then begins by itself.
- Dictation on a phone with another recognizer than the emulator's: that it listens on while the recognizer holds
  focus, and that a call ends it.
- A camera video with sound and a call: the video is whole.

### Trip

- iPhone: the app ended by the system, and swiped away: whether the trip goes on.
- iPhone: a trip started with location switched off: whether it reports once it is on.
- Android: a restart of the phone with location allowed at all times.

## Android: fences and large uploads

With an app of your own that has `geofence`, `transfers` and `notify`.

1. **A crossing at all.** Add a fence of 200 meters around where you are, close the app, walk out and back in: `Crossed`
   arrives, some minutes late. No emulator shows this well: GitHub's (Android 12 and 14) reported none, and ours only
   while the test app kept a `location.watch` running.
2. **After location was off.** Switch location off and on with the app closed, then cross again. The app watches the
   location setting and registers the fences again, which an emulator does show; that Google then really reports them,
   and whether it sends `GEOFENCE_NOT_AVAILABLE` itself (no emulator did: the receiver was tried with that error sent by
   hand), only a phone can.
3. **A large upload.** Upload more than 20 MB over mobile data and leave the app: the notification shows how far it is
   and it ends well past ten minutes. Then another, and press **Stop** for the app in the list of running apps: opened
   again, `transfers.list` answers it "cancelled".

## Android 13 or older: passkeys

With an app of yours that has `passkeys` and a site that names it ([links](../links.md#3-put-the-two-files-on-the-site)),
on a phone signed in to Google: make a passkey, close the app, sign in with it. Google's sheet should come up both times,
and close without a word from the app when you go back. The app lists no permission for the fingerprint reader: if the
sheet or the app complains about one, that is a finding.

## Android: before Vulkan is the default

Gallery draws with OpenGL ES unless something asks for Vulkan ([android-painter.md](android-painter.md)). These five
steps, on an Android phone set up as above, decide whether `"auto"` becomes what an app gets when it says nothing.

1. In `BloodApp`, run `VEIN_PAINTER=auto ./vein dev gallery android`, and in a second terminal
   `./vein logs Painting`. **Must be seen:** `Painting with Vulkan on <chip>`. A line that says
   `Painting with OpenGL ES, because ...` means this phone is not given Vulkan: send that line and stop.
2. Go through the pages: scroll, text, pictures, turn the phone, leave with Home and come back, lock and unlock, swipe
   the app away and open it again. **Must be seen:** the same picture as after `VEIN_PAINTER=opengl`, no black or frozen
   screen, and after opening it again still `Painting with Vulkan`.
3. Open Lists › Native views › Live camera and allow the camera. **Must be seen:** a live picture, the right way up and in
   the right colors, also after turning the phone and after leaving and coming back.
4. Open Lists › Video. **Must be seen:** it plays, the right way up and in the right colors, also after leaving and coming
   back. After steps 3 and 4 run `./vein logs Painting` again: no line says that it went over to OpenGL ES.
5. Stop `vein dev`, leave the phone unlocked and run `./vein measure gallery android`. It starts the app and scrolls, once
   with each. **Send back:** the table (first frame, frame time mid/p95, memory) and the lines under it, the phone's
   model and Android version, and whatever in steps 1 to 4 was not as written. Then `VEIN_PAINTER=app ./vein run gallery
   android` gives the choice back to app.json.

With all of it seen, and Vulkan's numbers no worse than OpenGL ES's, `DEFAULT_PAINTER` in
`pkg/ui/android/host/choose.h` becomes `"auto"`.

## Forms

- Saved password, iPhone and Android: in an app with a domain of yours, sign in, take the offer to save, sign in again.
- Code from a message: Lists › Sign up, then text the phone a code. It is offered over the keys and fills in.
- Card (an app of your own, `.CardNumber`, `.CardExpiry`, `.CardCode`): the phone offers a saved card or its camera.
- VoiceOver and TalkBack, Lists › Sign in: no typed letter of the password is said; the eye says "Show" or "Hide".
- Hardware keyboard, both: Return on Email goes on, on Password signs in; on the button, empty, typing lands in Email.
