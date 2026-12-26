# Bad days

Item 6 of [finish-line.md](finish-line.md), on Android and on an iPhone. What counts: the app never closes or hangs, the event the docs
promise arrives, and what a person sees says what to do.

Ranked by how many apps meet each one:

1. No network, or one that drops halfway.
2. An update over an old version.
3. A permission refused, refused for good, or taken away.
4. The app put away and killed in the middle of an upload, a recording or a trip.
5. A call, or another app, taking the sound.
6. A full disk.

All six are below, first on Android. Tried in December 2026 on an Android 15 (API 35) emulator running the arm64 build,
with a small app made for this and with the Gallery. The [iPhone](#the-iphone) follows.

## No network, or one that drops

| Case | What happened | Fixed, or left and why |
| --- | --- | --- |
| `http` with no network, an unknown host, a server that stops answering | `failed`, with Java's words ("Failed to connect to /10.0.2.2:8765") | Fixed: `unavailable`, in words a person can act on |
| `http` cut halfway | `failed`, "unexpected end of stream". No half file is left after `save_to` | Fixed: `unavailable`, "The connection was lost. Try again." |
| `live` (`http.socket`) when the network goes | `Failed` arrives, with Java's words | Fixed: the same words as `http` |
| A socket whose other end is silently gone | Nothing arrives | Fixed on both phones: pinged every 25 seconds while the app is in front, and given up 20 seconds after a ping nobody answered. A browser cannot ping |
| A socket while the app is away | Android closes the app's connections some seconds after it is left, so it is `Failed` on the way back | As promised; said in the docs |
| A download with no network, and one cut halfway | Waits and then finishes; the cut one says "The download stopped." | As promised |
| An upload through a dropped network | Finishes. The server may get it twice | Left: a second try is how it survives. The docs say what to send so a server can tell |
| Progress of a transfer | None until the app had been away once; a download of unknown size stopped at its first tick | Fixed |
| A picture with no network | The placeholder stayed until the picture left the screen and came back | Fixed, on every platform: tried again after 2, 8 and 30 seconds and when the app comes back, not for a missing or broken one |
| A web page with no network | `Offline`; `reload` works. `webview.Browser` says "No connection". A bare `webview.page` showed Android's own error page, with the address on it, and told its title | Fixed: the page before it stays, or the ground, as on an iPhone |
| A web page cut halfway | `Other`, with a code | Fixed: `Offline` |
| A video with no network | `Failed`, "The video did not open." | Fixed: for a web address it says to check the connection |
| A map with no network | Pins on grey, without words | Left, as other maps do |
| Push registration with no network | "java.util.concurrent.ExecutionException: java.io.IOException: SERVICE_NOT_AVAILABLE" | Fixed: "Google cannot be reached. Check the connection and try again." |

## An update over 0.2.6

| Case | What happened | Fixed, or left and why |
| --- | --- | --- |
| Files, the database, permissions | Kept | As promised |
| An upload and a download still waiting | Both finish after the update, and their events arrive | As promised |
| A scheduled notification | Still arrives, up to 75 seconds late, as an inexact one may | As promised |
| What the manifest loses | Nothing; it gains one permission, `RUN_USER_INITIATED_JOBS` | As promised |
| A trip that was running, with location allowed in the background | It stopped, and nothing said so | Fixed: it goes on once the update is in, without the app being opened |
| A trip that was running, without it | It stops | Left: Android does not let an app start it from the background |

## Permissions

| Case | What happened | Fixed, or left and why |
| --- | --- | --- |
| Location, notifications, camera, microphone, calendar refused twice | The `denied` event arrives, and `access` says only the settings can change it | As promised |
| Contacts | The system's picker asks for nothing | As promised |
| Dictation and Bluetooth refused | `denied` | As promised |
| Live camera refused | "Camera access is off. You can turn it on in Settings." | As promised |
| Two permissions asked at once | The second was answered as refused without being shown | Fixed: one after the other |
| Refused, then allowed in the settings, then taken away | `access` still said only the settings could change it, though Android asked again | Fixed |
| "Only this time", or taken away in the settings while the app is away | Android closes the app's process; it starts again and may ask again | As promised |
| The words when notifications are off | "Call notify.ask first.", which is for the programmer | Fixed, on the iPhone and the web too |
| Other words ("The app may not use your location.") | They do not name the settings | Left: the app asks `access` and says it where it fits |

## Put away and killed in the middle

| Case | What happened | Fixed, or left and why |
| --- | --- | --- |
| An upload, the app away, its process killed | The job starts again by itself, finishes, and the event arrives | As promised |
| A recording, its process killed | The file is whole and plays. No `Recorded` arrives | As promised: the docs say to look with `files.list` |
| A recording, the app swiped away | The same | As promised |
| A trip, the process killed | It starts again by itself and places arrive | As promised |
| A video (`camera.record`), the app left | It went on unseen, and Android could take the camera at any moment: the file was then unplayable and no `Video` came | Fixed: it ends as the app is left, and `Video` follows. A link or a dialog over the app does not end it |
| The live camera, the app left and back | The picture stayed frozen, and `record` answered "The camera is not ready." | Fixed: it opens again |

## A call, or another app, taking the sound

| Case | What happened | Fixed, or left and why |
| --- | --- | --- |
| `player` when a call comes | Pauses, and goes on after | As promised |
| `player` when another app plays | Pauses, and stays paused | As promised |
| A recording when a call comes | It ends, and `Recorded` follows | As promised |
| Dictation when a call comes | It ends, and `Ended` follows | As promised |

## A full disk

The emulator's disk was filled to a few dozen kilobytes. Android then clears caches, so a small write may still go
through.

| Case | What happened | Fixed, or left and why |
| --- | --- | --- |
| `files.write`, `http` with `save_to` | `failed`, "write failed: ENOSPC (No space left on device)". The old file is kept | Fixed: "The phone has no room left. Free some space and try again." |
| `sqlite`, also reading | `failed`, "disk I/O error (code 4874 SQLITE_IOERR_SHMSIZE)". Nothing is lost | Fixed: the same words. Left: a database that cannot be opened cannot be read either |
| A download with `transfers` | Stood at 0% for ever: Android ends it and tells nobody | Fixed: `TransferFailed`. An app that is away hears of it when it is next opened |
| `recorder.start` | Recorded over the old file, threw the sound away and said `Recorded` | Fixed: refused before the old file is touched, and a recording that fills the phone ends and says why |
| `camera.record` | Not tried before the fix | Fixed: refused under 20 MB, and ends before the room is gone, with `Video` and `Failed`. Left: the video is in `tmp:`, the app's cache, which Android empties on a full phone, and did |
| `App.save` | The last state on disk is kept. The change is lost, and only the log says so | Left: telling the app takes a new event |
| The app started on a full disk | Starts, and shows what was saved | As promised |

## The Gallery

With no network and nothing allowed, on an Android 14 (API 34) emulator: every page under Lists was opened and every
control on the other four tabs pressed. The app neither closed nor stopped answering. The run's time limit ended it
before the controls inside the Lists pages, and before leaving the app and coming back.

The Gallery of 0.2.6, updated in place to this one, opens, its pages open and the camera permission is kept.

## The iPhone

The same small app on an iOS 27 simulator, in December 2026. The network was a server on the same Mac that cuts, stalls,
goes quiet or is stopped. A simulator shares the Mac's network, so airplane mode was not tried.

| Case | What happened | Fixed, or left and why |
| --- | --- | --- |
| `http` cut halfway, an unknown host, a server that stops answering or is not there | `unavailable`, in the system's words: "The network connection was lost.", "The request timed out." | As promised. Left: not Android's words, but they are plain and in the phone's language |
| A socket whose other end is silently gone, and one that answers | The first fails in under a minute, the second stays open | As promised |
| A socket whose server is stopped | `unavailable`, "The connection was lost. Try again." | Fixed: the same as on Android |
| A socket left for a minute, then back | No ping while away, and it stays open | As promised |
| A download or an upload, the app killed in the middle | Both finish, and the events arrive | As promised |
| A web page: no server, cut halfway, a link that fails | `Offline`; the page before it stays, or the ground | As on Android |
| A video from a web address that is not there | "The video did not open. Check the connection and try again." | Fixed |
| A video from a file that is not there | "The operation could not be completed" | Left: a file keeps the system's words |
| A picture while the server is down | Loads by itself once it is back | Fixed |
| Microphone, location, contacts, calendar and notifications refused | `denied`, and `access` says only the settings can change it | As promised |
| Two permissions asked at once | Both are shown, one after the other | As promised |
| An update over 0.2.6 with a download under way and a notification scheduled | Files, database and permissions kept, the download finishes, the notification arrives on time | As promised |
| A trip, the app killed | It goes on when the app is opened | As promised |
| A recording, the app left | It ends with `Recorded` and plays; with background recording it goes on | As promised |
| A recording, the app killed with no warning | The file did not play: an `.m4a` needs what is written at the end | Fixed: recorded as AAC with a header on every frame, and made into the `.m4a`, not encoded again, at the end or the next start. All but the last second or two is kept (`scripts/test/rewrap-test.sh`). Android's always played: the system writes it, not the app |
| A full disk | Not run: a simulator's disk is the Mac's | The words are tested (`scripts/test/room-test.sh`) |

## Not tried

What a real phone can show of this is in the list in [real-phones.md](real-phones.md).

- A real phone, and so: a real mobile network, airplane mode, a captive portal, a phone maker's own battery killer.
- On an iPhone: a call or an alarm, another app taking the sound, the camera and video, a full disk, the app swiped
  away (with a recording, or a transfer that iOS then cancels), a trip after a restart.
- The web, apart from the words changed there.
- Push that is delivered: the test app has no Firebase project of its own.
- Android 10 to 13 and 16.
- A video, `sound` and `speak` when a call comes; an alarm; headphones pulled out.
- A very slow network that does not drop, and a network that changes from Wi-Fi to mobile in the middle of a transfer.
