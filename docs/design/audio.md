# One owner of the audio session

For the lead to read before anything is built. An iPhone app has one audio session, and every plugin that makes or
hears sound sets it by itself: the last one wins. Read from the code on 25 December; nothing here was tried on a phone.

## Who asks for what today

| Who | iPhone: category | Gives it back | Android |
|---|---|---|---|
| `sound.play` | `.playback`, mixes | never | plays, asks no focus |
| `sound.speak` | `.playback`, ducks others | **never** | speaks, asks no focus |
| `player` | `.playback`, alone | when it ends | takes focus, stops others |
| `recorder` | `.playAndRecord` | **never** | microphone, asks no focus |
| `dictation` | `.record` | when it ends | the phone's recognizer |
| `camera` video | AVFoundation sets `.playAndRecord` by itself | never | microphone, asks no focus |
| `video` | `.playback`, only with `background`; else the default | never | plays, asks no focus |
| `webview`, the web | the page's and the browser's own | theirs | theirs |

Below, a meditation stands for a voice over music, both the app's.

## What goes wrong now

On an iPhone (Apple's pages for the session and its options; the collisions follow from the code):

1. After `sound.speak`, the person's music stays quiet until the app ends: ducking ends only when the session is given
   back, and nothing does.
2. After a recording, their music does not come back, for the same reason.
3. `sound.play` or `speak` while `player` plays makes the session a mixing one: the lock screen loses the track, and
   other apps' music can start over it.
4. Dictation while `player` plays silences it (`.record` allows no sound) and its end gives the session back from
   under it. The app still hears `playing: true`.
5. `sound.play` while recording changes to a category with no microphone, which can end the recording.
6. `player.cancel` during a recording or a dictation stops them (giving back a session stops what runs).
7. A `video` after dictation can be silent, and a muted one in a fresh app may stop the person's music (to try).
8. A phone call: only `player` listens for it.

On Android: speech and recordings do not quiet or stop anyone's music, so a recording has the music in it; `player`
pauses for a call and never goes on by itself, while an iPhone does; `video` plays over everything and goes on when
headphones are pulled.

## The shape

One owner in `pkg/native`, one file a platform. A plugin does not touch the session or ask for focus: it **holds** a
need while it has one and gives it up after. The owner works out the session from all that is held.

| Held | For | iPhone | Android focus | Others' music |
|---|---|---|---|---|
| `effect` | `sound.play` | `.playback`, mixes | none | goes on |
| `speech` | `sound.speak` | `.playback`, ducks | may duck | quieter, then back |
| `media` | `player`, a video with sound | `.playback`, alone | gain | stops |
| `microphone` | `recorder`, `dictation`, filming | `.playAndRecord` | transient | stops, then back |
| nothing | a muted video too | given back, `.ambient` | given up | as it was |

Between the app's own, the owner tells the holder, so that each event stays true:

- `speech` over `media`: the media turns itself down, then up. A meditation's voice over its music, with no new call.
- `microphone`: media pauses (its `At` says so) and goes on after.
- One microphone at a time: the second is refused, "It is recording already."
- A call or an alarm: media pauses and goes on if the phone says so; a recording and a dictation end and keep what
  they heard. Only that word, or the person pressing play, ends a call: a click or words read during it change nothing
  for media.
- Another app takes the sound for good, or headphones are pulled: media stops until the person says play. Sound lost
  to another app does not count meanwhile, so that a click does not take it back.

All of this is decided in `AudioRules`, which knows nothing of the phone; `scripts/test/audio-test.sh` runs the same
sequences of events on both platforms. What only a phone shows is listed in [real-phones.md](real-phones.md).

No public call is added or changed. Each plugin loses its session and focus code.

## To decide

1. `sound.play` sounds with the silent switch on, as today. Expo leaves that to the app. Keep it?
2. A call during a recording ends it with what there is. Or pause and go on?
3. Android would now stop others' music while the app records or listens. I would take it: an iPhone already does.

## Order

The owner with `player` and `sound` (faults 1 and 3), then `recorder` and `dictation` (2, 4, 5, 6), then `video` and
`camera`. A test can only check that it builds; the sound itself
needs an iPhone and an Android phone, with music playing and a call coming in.

## Bluetooth headphones while recording

An iPhone's recording session (`.playAndRecord`) takes no Bluetooth device unless asked to. So the plan for the
microphone, which `recorder`, `dictation` and filming share, asks for two things and leaves the third:

| Option | Headphones play | Who records | Cost | Asked for |
|---|---|---|---|---|
| `.allowBluetoothA2DP` | yes, as always | the phone | none | yes |
| `.bluetoothHighQualityRecording` (iOS 26) | yes, as always | AirPods that can; else ignored | a little delay | yes, not on a Mac, which has none |
| `.allowBluetoothHFP` | **in phone-call quality** | any headset | all sound is poor while recording | **never** |

The third would make the app's own music and the person's sound like a phone call for as long as a recording runs, which
a meditation or a workout that listens would show at once. An app that needs another headset's microphone would ask for
it by a word of its own on `recorder.record`, when one does. What headphones do by this is Apple's header's word
(`AVAudioSessionTypes.h`): no phone has shown it yet ([real-phones.md](real-phones.md)).

## Tried

On an Android emulator, 25 December: a call pauses the track and it goes on after; a click during the call leaves it
paused; a recording and a dictation end at a call and keep what there is, and neither starts during one. Google's
recognizer holds the audio focus above the app's own, so a call is not heard there while it listens: `dictation` asks the
phone's audio mode every half second instead.

On an iPhone simulator: `player` and `recorder` only. Recording pauses the track, and it plays on after. No call,
headphones, dictation, video or camera there.
