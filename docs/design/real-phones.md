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

## Vein Go

None of this has been on a real iPhone. Its owner runs it, with a project of their own open in a terminal.

14. `vein go phone`. Note what it says, and whether it is right, at each thing that can stand in the way: no signing
    team, the phone locked, Developer Mode off, the certificate not yet trusted.
15. Scan the code. The six digits are the terminal's. Save a change: note how long until it is on the screen, and again
    for the scan itself, over Wi-Fi.
16. In a project that uses `transfers`, start a long download, then press **Back to Vein Go**: it stops. The same with
    `trip` while walking: the location mark goes away. Neither can be said by the fakes of `vein test`.
17. In a project with a web view on its first screen, the page is there when the project opens and after **Start
    again**. Sign in, **Forget** the computer and trust it again at once: what you then sign in to
    stays after Vein Go is closed and opened.

## Not in this evening

- Push from a server, and purchases: both need accounts, and purchases can cost money.
- `application.stay_awake`, `application.drag_hides_keyboard`, `application.open_settings` and the "Something went
  wrong." screen: the Gallery has no button for them. A small app of your own that calls them takes a few minutes more.

Write down what each step really did, with the phone and its system version, and fix what differs from the docs.
