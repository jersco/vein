# One evening on real phones (a plan, not done)

Simulators and emulators cannot show what a phone does with a battery, a mobile network, a camera, a radio or a
notification that arrives while the app is closed. This is the order to try those in, on one iPhone and one Android phone,
with the Gallery. It has never been done: signing for and installing on a phone, in step 2, is new too.

It is one list. Steps 3 to 55 need only the Gallery; those after them need an app of your own or an account, and can wait
for another evening. What simulators, emulators and browsers showed is in
[finish-line.md](finish-line.md#1-the-rest-of-expos-list) and [bad-days.md](bad-days.md).

## Before

1. Charge both. iPhone: turn on Developer Mode. Android: turn on USB debugging. Bring Bluetooth headphones and wired
   ones, a second phone to call with, and, if you have them, a Bluetooth heart-rate strap or another low-energy gadget
   and an NFC sticker.
2. In `gallery/app.json` add `"receives": ["text", "link", "image"]`. Plug both in, run `./vein devices`, then
   `./vein run gallery phone --register` and `./vein run gallery android`. `--register` puts the app's identifiers into
   your Apple team, so this is for the owner of that account to run. Record both screens.

## The Device tab, top to bottom

3. **Phone**, **Battery** and **Network** → filled, the battery with a percentage. Turn Wi-Fi off and on → **Network**
   follows.
4. **Allow Health**, turn on **Let the Gallery write**, **Add 500 steps** → **Steps today** goes up. Android needs
   Health Connect. **Keep a test meal** → Health shows "Gallery test meal" with 420 kcal and protein; **Make the meal
   bigger** → still one meal; **Remove the test meal** → gone. Turn on **Wake me for new steps and weights**, go to the
   Home Screen, add a weight in Health, come back → a **News** row says so. Only a real phone shows when Health wakes an
   app that is not running, and that a locked iPhone reads nothing until it is unlocked. Delete the 500
   steps in Health afterwards.
5. Add the Water widget to the Home Screen, swipe the app away, press the widget's button → it counts, and **Glasses of
   water** shows the number when the app is opened. **Start a Live Activity** → a clock on the lock screen; Android shows
   a notification (no Live Update has been seen on Android 16). Swipe the app away and lock the phone at once: on the
   iPhone the red bar fills by itself, and after the minute "Warming up" is "Warmed up". On Android the words change
   within some minutes. Neither has been seen yet. **End it** takes it away.
6. iPhone: hold down in Control Center › **Add a Control** › the Gallery's Water; on Android add the tile in Quick
   Settings. Press it with the app swiped away → it counts. The iPhone's controls have only been built.
7. **Where am I?** and **Where was I last?** → where you are. **Find the Tower of London** → about 51.508,
   -0.076.
8. **Follow me**, then **Record a walk, also with the app away**: walk with the phone locked → **Last seen** has moved.
   **Tell me at a place** → "Watching Apple Park"; a crossing needs a fence of your own (step 58).
9. **Notify me**, leave the app, tap the notification → the app opens. **Every Monday at 9** → it arrives on Monday.
10. **Run now and then**, leave the app in the background. The next day the row reads "The phone ran the app".
11. **Quick actions**, then hold the app's icon → **Notify me**. **Put pages in search**, then search the phone for one
    of them → a tap opens the app there. Android: drag one of them to the Home Screen.
12. Share a link from the browser, and a photo from Photos, into the Gallery, once with the app open and once swiped away
    → **Shared to the app** shows the link, then "1 file". On the iPhone the row fills when you next open the app.
13. **Ask the phone's model** → words, on a phone that has one (Apple Intelligence, or Gemini Nano). Elsewhere it says
    why not.
14. **Unlock**, **Unlock without the code**, **Keep a secret**, **Lock one behind your face** → the face or finger is
    asked for, and the row says how it went.
15. **Pick a file**, **Pick a photo** → its name and size, the picture. **Download a page, app open or not**, then swipe
    the app away and open it → the row says it is done.
16. **Speak** and **Read it slowly** → heard. **Listen**, say a sentence, **Stop listening** → the words are beside it.
17. **Tilt**, **Feel a tap** → numbers that follow the phone; a tap is felt.
18. **Ask for a review** → an iPhone build from Xcode shows Apple's box. Android shows nothing unless the app came from
    Google Play (an internal test track will do).
19. **Turn it sideways**, **Dim**, **Hide the system bars** → the screen does each and goes back. **No screenshots** → a
    screenshot and a recording show nothing of the app. **Watch for screenshots**, take one → the row says so.
20. Every row under **Sensors**. **Pitch, roll, yaw** flat on a table → about 0° 0°; tip the top up → pitch rises; tip the
    right side down → roll rises. No iPhone has shown this row: the simulator has no sensors.
21. **Record a note**, **Stop and keep it**, **Play the note** → your voice. **Play a tune**, leave the app, lock → it
    plays on, with buttons on the lock screen.
22. Under **This device** tap all five rows. **Mobile network** says 4G or 5G; only Android names the carrier.
23. **Words in a picture**: **Read the sample**, then pick a photo of a printed page and **Read the photo** → its lines.
24. **Pick pictures or videos**, **Turn the photo**, **Crop the photo**, **Save it to Photos**, **Scan a document**,
    **Pick a Live Photo** (iPhone), **Write an email**, **Write a message**, **Print a page**, **Make a PDF** → each
    opens the system's own screen, and what comes back shows beside the row.
25. **Take a photo**, **Record a video** → the camera app, and the file's size comes back. No simulator has a camera.
26. **Note an event**, **Note an error** → after some seconds **Came back** says so. iPhone: **Ask to track** → Apple's
    question.
27. **Pick a contact**, **Read all contacts**, **Add to calendar**, **Add a reminder** → each in the phone's own apps.
    Copy a picture in another app, then **Paste a picture**; **Copy the picked photo** and paste it elsewhere.
28. Turn on VoiceOver or TalkBack and go down the Device tab → every row is said, with its value.

## The Lists tab

29. **Live camera**: allow, switch to the front, light, zoom, **Record a video**, stop → a live picture the right way up,
    and "The video is made". **Camera**: hold it to a QR code, a bar code and a UPC-E (the short code of a drink can) → what they say, the UPC-E as 8 digits; **Take photo**.
30. **Photo library**: **Show my pictures**, allow some, then all → only those, then every one. Tap the video you just
    took, **Mark as a favorite**, **Keep a copy in an album**, **Delete it** → the phone asks before it deletes, and
    Photos agrees with what the app says. Android 10 has no favorites.
31. **Map**, **Web page**, **Browser**, **Video** → each draws and answers to a finger; the video plays the right way up.
32. **Bluetooth**: find the gadget, connect, read it. **NFC tags**: write a link, read it back. An iPhone needs a paid
    Apple team for this, with the `nfc` line taken out of `entitlements` in `gallery/app.json`.
33. **Sign up**, then text the phone a code → it is offered over the keys and fills in. **Sign in** with VoiceOver or
    TalkBack → no typed letter of the password is said; the eye says "Show" or "Hide". With a hardware keyboard: Return
    on Email goes on, on Password signs in; on the button, empty, typing lands in Email.
34. Android, **Editor**, words from the app while the keyboard composes (no check can: the emulator's keyboard composes
    nothing): in the note, type a word so that the keyboard underlines it and tap **B** → the word turns bold once,
    nothing is doubled or lost, and typing goes on after it.

## Calls and other sound

35. Another app's music playing, Bluetooth headphones on: **Record a note**, and later **Listen** → the music stops, and
    comes back after. Play the note: the phone's microphone made it, or the AirPods' where they record in full quality
    (iOS 26). Nothing sounds like a phone call.
36. **Play a tune** and call the phone → it pauses, and goes on after. Call during **Record a note** and during
    **Listen** → they end and keep what there is. An alarm does the same.
37. Start another music app over the tune → the tune stops and stays stopped. **Speak** over that music → it turns down,
    then back up; over the tune the same, and the lock screen keeps the tune.
38. Pull the headphones out under the tune → it stops, and a recording started and ended after that does not start it
    again. iPhone with the silent switch on → **Speak** and the tune are still heard.
39. **Play a tune**, then **Live camera** › **Record a video** → the tune pauses and goes on after, and the video sounds
    right. Call the phone during a video → it ends on an iPhone, and on both the video is whole. In an app with a muted
    `video`, just opened, the person's music goes on; unmuted by its own buttons, it stops.
40. During a call: a click (`sound.play`) leaves the app's track quiet, and `player.play` asked for then may wait and
    begin by itself, or wait for a press: write down which.
41. Dictation on an iPhone, and on an Android phone with another recognizer than the emulator's → it hears as well as
    other apps do, listens on while it holds the sound, and a call ends it.

## Put away, no network, a full phone

42. **Record a note** and leave the app → iPhone ends it and **Play the note** plays what there was; Android goes on and
    hears only silence. Again, and swipe the app away → the file still plays.
43. **Record a walk**, lock, walk, swipe the app away, walk on; on the iPhone also let the system end it → write down
    whether it goes on. Start a walk with location switched off, then switch it on: does it report? Restart the Android
    phone with location allowed at all times → the walk goes on.
44. Airplane mode, then **Fetch a page**, **Open a socket**, **Where am I?** → each row says what is wrong, in words a
    person can act on, and nothing hangs. Turn it off → they work on the next tap.
45. **Open a socket** and go from Wi-Fi to mobile, then into a lift or a tunnel → "The connection was lost. Try again."
    within a minute. Then a very slow network that does not drop, and a hotel's or a café's sign-in page.
46. Android, a phone maker's battery killer: **Record a walk**, screen off for an hour → **Last seen** is still moving.
47. Fill the phone, then **Write a file**, **Record a note**, **Live camera** › record → "The phone has no room left.
    Free some space and try again.", the old file kept; a video ends before the room is gone. An iPhone has never been
    tried full.

## Android: drawing

48. **What painting costs.** No emulator says: it has no graphics chip. With the phone plugged in,
    `VEIN_INSIDE=compare ./vein measure gallery android` times OpenGL ES and Vulkan (`./vein measure gallery android` alone
    is just those two), and each again with large rectangles painted **whole** instead of in five pieces
    ([android-painter.md](android-painter.md#the-plain-inside-of-a-large-rectangle)). Keep the whole table. The split
    earns its place when "Until a frame is handed over" is lower with it than without; a wait for a free buffer is in that
    number, so below the screen's own 8 or 16 ms it says nothing, and then "Processor time of a frame" says what it costs.
49. **How a long list scrolls**: [bench/results.md](../../bench/results.md#start-memory-and-scrolling) has only an
    emulator's numbers. `sh bench/scripts/phone.sh`, from the framework folder with the phone plugged in and unlocked,
    puts the measured list on it, flicks it and prints for OpenGL ES and Vulkan Blood's part of a frame, the painter's
    processor time and the time until the frame is handed over; the last less the one before it is the wait for the
    graphics chip.
50. **Android 10** is tried by no check, so use a phone that has it if there is one: the oldest emulator that runs arm64
    apps on GitHub is Android 11, and Blood 0.0.22 makes Android code for arm64 only (`--target x86_64-linux-android` is
    refused), so an x86_64 image of Android 10 has nothing to run.

### Before Vulkan is the default

Gallery draws with OpenGL ES unless something asks for Vulkan ([android-painter.md](android-painter.md)). Steps 51 to 55
decide whether `"auto"` becomes what an app gets when it says nothing.

51. In `BloodApp`, run `VEIN_PAINTER=auto ./vein dev gallery android`, and in a second terminal
    `./vein logs Painting`. **Must be seen:** `Painting with Vulkan on <chip>`. A line that says
    `Painting with OpenGL ES, because ...` means this phone is not given Vulkan: send that line and stop.
52. Go through the pages: scroll, text, pictures, turn the phone, leave with Home and come back, lock and unlock, swipe
    the app away and open it again. **Must be seen:** the same picture as after `VEIN_PAINTER=opengl`, no black or frozen
    screen, and after opening it again still `Painting with Vulkan`.
53. Open Lists › **Live camera** and allow the camera. **Must be seen:** a live picture, the right way up and in the right
    colors, also after turning the phone and after leaving and coming back.
54. Open Lists › **Video**. **Must be seen:** it plays, the right way up and in the right colors, also after leaving and
    coming back. After steps 53 and 54 run `./vein logs Painting` again: no line says that it went over to OpenGL ES.
55. Stop `vein dev`, leave the phone unlocked and run `./vein measure gallery android`. It starts the app and scrolls,
    once with each. **Send back:** the table (first frame, frame time mid/p95, memory) and the lines under it, the
    phone's model and Android version, and whatever in steps 51 to 54 was not as written. Then
    `VEIN_PAINTER=app ./vein run gallery android` gives the choice back to app.json.

With all of it seen, and Vulkan's numbers no worse than OpenGL ES's, `DEFAULT_PAINTER` in
`pkg/ui/ext/android/host/choose.h` becomes `"auto"`.

## With an app of your own

The Gallery has no button or no setting for these.

56. **Small window.** `video.view` with `background: true` in its `video.Spec`, and on iOS
    `"plist": {"UIBackgroundModes": ["audio"]}`. Play it and swipe home → the video goes on in a small window on both.
    Closing the window pauses it. No iPhone has shown the window: the simulator has none.
57. **Recording while away**: `"background_recording": true` in app.json, record, lock the phone → it goes on and the
    file has it all. Then have the system end the app while it records → all but the last second or two plays.
58. **A fence** (`geofence`, `notify`): 200 meters around where you are, close the app, walk out and back in →
    `Crossed`, some minutes late. No emulator shows this well: GitHub's (Android 12 and 14) reported none, and ours only
    while the test app kept a `location.watch` running. Then switch location off and on with the app closed and cross
    again: the app registers the fences again, which an emulator does show; that Google then reports them, and whether it
    sends `GEOFENCE_NOT_AVAILABLE` itself (no emulator did: the receiver was tried with that error sent by hand), only a
    phone can.
59. **A large upload** (`transfers`): more than 20 MB over mobile data, leave the app → Android's notification shows how
    far it is and it ends well past ten minutes. Then another, and press **Stop** for the app in the list of running
    apps: opened again, `transfers.list` answers it "cancelled". Swipe an iPhone app away mid-upload → iOS cancels it.
60. `application.stay_awake`, `application.drag_hides_keyboard`, `application.open_settings` and the "Something went
    wrong." screen: a few minutes with an app that calls them.
111. A text field in a row of a long `vein.list`: tap it, scroll it far out of sight with a finger, type a word, scroll
     back → the keyboard stays up all the while, and the word is in the field.

## With accounts and sites

61. **Push** that is delivered, to an app closed and open: the Gallery's **Register for push** with your paid Apple team
    and the `aps-environment` line taken out of `entitlements`, your Firebase project on Android, then send one from your
    server. An iPhone message that wakes a closed app without a tap has not been tried.
62. **Sign in with Apple**: the Gallery's row, with a paid team and the `applesignin` line taken out of `entitlements`.
63. **Passkeys**, with an app of yours that has `passkeys` and a site that names it
    ([links](../links.md#3-put-the-two-files-on-the-site)): make one, close the app, sign in with it. On Android 13 or
    older, signed in to Google, Google's sheet should come up both times and close without a word when you go back. The
    app lists no permission for the fingerprint reader: a complaint about one is a finding.
64. **Forms with a domain of yours**: saved password on both (sign in, take the offer to save, sign in again); a saved
    card or its camera for `.CardNumber`, `.CardExpiry` and `.CardCode`; Safari's own fill-in on the web. A link from
    your site opens the app.
65. **Sharing into the web app**: the web build on an https address of yours, installed from Chrome on the Android phone,
    then a link and a photo shared to it from another app → they arrive as in step 12. No installed web app has been
    chosen in a system's share sheet.
66. **Stripe, RevenueCat, PostHog, Better Auth, attest**: each with its own account ([Stripe](../stripe.md),
    [RevenueCat](../revenuecat.md), [PostHog](../posthog.md), [Better Auth](../betterauth.md)). No real payment has been
    tried.

### Purchases: what is used up and bought again

Tried only with practice products and against stand-ins for the stores, never with a store's own. Test accounts pay
nothing, and only the owner of the Play Console and App Store Connect accounts can make them. Use a small app of your
own, with one consumable product made in each console: at start it calls `store.consumables`, it has a **Buy** and a
**Finish** button, and it shows every event of `store` with its `payment`.

#### Android (a license tester)

In Play Console, add your Google account as a license tester and upload the app to the internal test track once. Play
takes back a purchase that a tester leaves unfinished for three minutes, so do steps 68 to 70 within that.

67. **Buy**, then **Finish** → `Paid` with a `payment`, then `Finished` with the same one.
68. **Buy** again → the payment sheet again and a new `payment`: what was finished can be bought again.
69. Do not press **Finish**. **Buy** once more → `Paid` with the `payment` of step 68 again, and nothing new is charged.
70. Swipe the app away and open it → `Paid` with that `payment` again, before you press anything. **Finish** it.
71. Buy with the slow test card that approves → `Pending`, and after some minutes `Paid`.

#### iPhone (a sandbox account)

In App Store Connect, make a sandbox account. Run the app from Xcode: after the first **Buy**, the phone asks for it, or
takes it under Settings > Developer.

72. **Buy**, then **Finish** → `Paid` with a `payment`, then `Finished` with the same one.
73. **Buy** again → the payment sheet again and a new `payment`.
74. Do not press **Finish**. **Buy** once more → write down what you see: `Paid` with the same `payment` is expected,
    and no check has seen what StoreKit answers here.
75. Swipe the app away and open it → `Paid` with that `payment`, before you press anything. **Finish** it, open the app
    again → nothing is told.
76. With Ask to Buy on for the sandbox account, **Buy** → `Pending`; approve it with the app closed, open it → `Paid`.

## Vein Go: five minutes

None of this has been on a real phone. Have the phone on the computer's Wi-Fi, unlocked and on its cable, and a project
of your own: `vein new toy`, then `cd toy`.

### iPhone

Developer Mode on, and your Apple account in Xcode › Settings › Accounts. The first build takes some minutes.

77. `vein go phone` → "Vein Go is on …", a code to scan and six digits. If it stops, it says why and what to do.
78. "No provisioning profile": `vein go phone --register` (this registers Vein Go with your Apple team).
79. In Vein Go, **Scan a code**, allow the camera → "Trust this computer?" with the terminal's six digits.
80. **Trust**, and allow the local network if it asks → the project's **Today** screen within seconds.
81. In `app.blood`, change `"Done today"` to `"Finished today"` and save → the phone shows it, without a tap.
82. **•••** › **Back to Vein Go** → the launcher, with the project under **Recent**.
83. **Forget** the computer and confirm → it leaves the list; scanning the code asks to trust it again.

With more time:

84. Note how long the scan takes to reach the screen over Wi-Fi, and how long a save takes.
85. A project with `transfers` or `trip`: **Back to Vein Go** stops the download, and takes the location mark away.
86. A web view on the first screen is there when the project opens, and after **Start again**.
87. Sign in there, **Forget** and trust again at once, sign in → still signed in after Vein Go is closed and opened.

### Android phone

Vein Go is not made for Android yet, so this tries the project itself. USB debugging on. Run `vein setup android` once.

88. `vein devices` → the phone is in the list (allow USB debugging on the phone if it asks).
89. `vein dev android` → builds, installs and opens **Today**. The first build takes longer.
90. Type a task and tap **Add** → it is in the list.
91. In `app.blood`, change `"Done today"` to `"Finished today"` and save → the phone shows it, the task still there.
92. Delete a `}` and save → the terminal and the app say what is wrong, and the app goes on. Put it back.

## With a screen reader

Steps 93 to 101 need only the Gallery, with VoiceOver on the iPhone and TalkBack on the Android phone. No simulator and
no emulator of ours speaks, so where the cursor goes and what is heard has only been read from the tree the phone is
given. Swipe right to go on.

The first time, open the Gallery and scroll down Lists › **100,000 rows** before you turn VoiceOver on: an iPhone app makes
what is read only once something asks, so the first thing heard must be a row that is on the screen. The same with Voice
Control's "show names" and, with a keyboard, Full Keyboard Access.

93. Lists › **Rows**, from the top → "Back, button", "Rows, heading", then the page. Set VoiceOver's rotor, or TalkBack's
    reading control, to headings → "Item rows", then "A row of your own".
94. Overlays › **Show sheet** → the cursor goes to "New Task, heading" by itself. **Cancel** → it is on "Show sheet"
    again. **Show menu** → "Copy", **Show alert** → "Delete task?", and closing each brings it back to its button.
95. Lists › **Rows**: the row "Porridge with berries, 08:10, …, button", then "Log again", then "Delete": what a row can
    do comes after it. Lists › **Inbox**: "Ada 1, Notes on the engine, button", its actions, then the next row, and
    "Ada 1" is not said again by itself.
96. Lists › **Charts** → "Share price", "120, 1 of 90", and under **Steps** "Mon: 6,200". Controls tab: swipe up and down
    on **Volume** (TalkBack: its volume keys) → the new value is said; the same on Lists › **Wheels**.
97. Lists › **Markdown**, the code → "python", "Copy, button", then one swipe a line: "def pace(minutes, km):".
98. The Lists tab, the week of days → each says its whole date, such as "Wednesday, December 23, 2026", and today says
    "Today".
99. Lists › **Sign in**: type in **Email**, swipe away and back → what was typed is said. **Password** says no letter.
100. Android: with TalkBack, touch just above or below **Back** in a page's bar → it is found. Lists › **Video**, touch
     the picture → "Video", not "unlabelled".
101. In Safari or Chrome with a screen reader, on the web build's Overlays page: press **Show sheet** → it reads
     "New Task"; Escape → it is on "Show sheet" again, and the keys still work.
102. Android, an app with a note due in ten minutes and exact alarms not allowed: allow them through `notify.ask_exact`,
     close the app and turn the screen off → the note that was already waiting comes on its minute, not later.
103. Device › Media: **Read the sample's code** → what it says and "QR" or its kind. Choose a photo of a packet, a ticket
     or a screenshot of a QR code, then **Read the photo's codes** → every code in it with its kind; a photo without one
     says "No code". Once with the photo taken sideways.

Write down what each step really did, with the phone and its system version, and fix what differs from the docs.

## What a service does on the main thread

Read from the plugins' source and not measured: each of these asks the system on the thread that draws. Nothing is to
change before there is a number. Take them on a phone, with Instruments' Time Profiler on the main thread and Android
Studio's profiler.

104. `secure`: Keychain reads and writes (`SecItemCopyMatching`, `SecItemAdd`), among them what is read as an app starts.
105. `widgets`: ActivityKit's list of running activities, and WidgetKit's reload of the timelines.
106. `health`: whether a kind may be written (`authorizationStatus(for:)`).
107. `background`: a task submitted or cancelled (`BGTaskScheduler`).
108. `geofence` and `location`: `CLLocationManager`'s permission and the regions it watches.
109. `shortcuts`: setting `shortcutItems`, which the system allows nowhere else.
110. Android's `notify`: the calls into `NotificationManager` and `AlarmManager`.
