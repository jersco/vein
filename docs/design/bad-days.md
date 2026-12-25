# Bad days

Item 6 of [finish-line.md](finish-line.md), on Android. What counts: the app never closes or hangs, the event the docs
promise arrives, and what a person sees says what to do.

Ranked by how many apps meet each one:

1. No network, or one that drops halfway.
2. An update over an old version.
3. A permission refused, refused for good, or taken away.
4. The app put away and killed in the middle of an upload, a recording or a trip.
5. A call, or another app, taking the sound.
6. A full disk.

The first three are below. The other three are not done.

Tried in December 2026 on an Android 15 (API 35) emulator running the arm64 build, with a small app made for this and
with the Gallery.

## No network, or one that drops

| Case | What happened | Fixed, or left and why |
| --- | --- | --- |
| `http` with no network, an unknown host, a server that stops answering | `failed`, with Java's words ("Failed to connect to /10.0.2.2:8765") | Fixed: `unavailable`, in words a person can act on |
| `http` cut halfway | `failed`, "unexpected end of stream". No half file is left after `save_to` | Fixed: `unavailable`, "The connection was lost. Try again." |
| `live` (`http.socket`) when the network goes | `Failed` arrives, with Java's words | Fixed: the same words as `http` |
| A socket whose other end is silently gone | Nothing arrives | Left: the iPhone and the web do the same. It needs a ping, which is new |
| A download with no network, and one cut halfway | Waits and then finishes; the cut one says "The download stopped." | As promised |
| An upload through a dropped network | Finishes. The server may get it twice | Left: a second try is how it survives |
| Progress of a transfer | None until the app had been away once; a download of unknown size stopped at its first tick | Fixed |
| A picture with no network | The placeholder stays until the picture leaves the screen and comes back | Left: a retry is new behaviour, and Flutter and Expo wait the same way |
| A web page with no network | `Offline`; `reload` works. `webview.Browser` says "No connection". A bare `webview.page` shows Android's own error page | As promised |
| A web page cut halfway | `Other`, with a code | Fixed: `Offline` |
| A video with no network | `Failed`, "The video did not open." | Left: Android's player does not say why, and asking whether there is a network takes one more permission. The words do not say what to do |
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

## The Gallery

With no network and nothing allowed, on an Android 14 (API 34) emulator: every page under Lists was opened and every
control on the other four tabs pressed. The app neither closed nor stopped answering. The run's time limit ended it
before the controls inside the Lists pages, and before leaving the app and coming back.

The Gallery of 0.2.6, updated in place to this one, opens, its pages open and the camera permission is kept.

## Not tried

- A real phone, and so: a real mobile network, a captive portal, a phone maker's own battery killer.
- The iPhone and the web, apart from the words changed on both.
- Push that is delivered: the test app has no Firebase project of its own.
- Android 10 to 13 and 16.
- A very slow network that does not drop, and a network that changes from Wi-Fi to mobile in the middle of a transfer.
- A fix for silent sockets.
