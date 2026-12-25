# Widgets, controls and Live Activities

A widget on the Home Screen is not the app: the phone draws it when it likes, mostly while the app is not running. So a
widget here is a Blood function that turns some text into a tree. The iPhone shows the tree with SwiftUI, Android with
its own widget views. The same code does for both.

`vein new notes --widget` makes an app that has one, and `vein add widget` adds one to an app you have. `gallery/widget/`
has two.

1. The widget is in `widget/widget.blood`, a package of its own. It draws with `widget`. The app itself talks to it
   with the plugin `widgets` (`vein add widgets`).
2. `app.json` lists it:

   ```json
   "widgets": {
     "water": { "name": "Water", "about": "Counts glasses of water.", "sizes": ["small", "circular"] }
   }
   ```

   Sizes: `small`, `medium`, `large`, on the Lock Screen `circular`, `rectangular`, `inline`, and `control`: see
   [Controls](#controls).
3. Write it:

   ```blood
   pub fn draw(mut v: widget.View, c: widget.Context) {
       v.column(widget.Stack { gap: 6.0 }) { mut v =>
           v.symbol("drop.fill", 22.0, .Tint)
           v.text(c.data, widget.Font { size: 28.0, weight: .Bold })
           v.button("drink") { mut v => v.text("Drink", widget.Font {}) }
       }
   }

   /// Runs when a button is tapped, without opening the app. Returns the widget's new data.
   pub fn tap(c: widget.Context, action: str) -> str { ... }
   ```

`pkg/widget/widget.blood` lists everything a widget can draw: stacks, text, symbols, rings, bars, charts, pictures,
running clocks, buttons and links.

## Data

A widget has one string, `c.data`. Its format is up to you.

- The app sends it with `widgets.publish(mut cmds, "water", "3")`. The widget draws again.
- A button changes it through `tap`. The app then hears `widgets.Event.Data`.
- `widgets.load` asks for it, for example when the app starts.
- A picture goes with `widgets.share_picture(mut cmds, "cover", "tmp:a.jpg")`, and `v.image("cover", 8.0)` shows it.

`v.refresh_after(30.0)` asks the phone to draw again after 30 minutes. It decides when: iOS allows about 40 to 70 a day.

## Controls

A kind with `control` among its sizes is also a button or a switch outside the app: in Control Center from iOS 18 on,
and in Android's Quick Settings. A touch runs your `tap`, without opening the app.

```json
"widgets": {
  "water": { "name": "Water", "sizes": ["small", "control"] },
  "lamp": { "name": "Bedroom", "sizes": ["control"], "switch": true }
}
```

```blood
pub fn draw(mut v: widget.View, c: widget.Context) {
    if c.size == .Control {
        if c.kind == "lamp" { v.control("turn", "lightbulb.fill", "Lamp", .Some(c.data == "on")) }
        else { v.control("drink", "drop.fill", "${c.data} glasses") }
        return
    }
    v.text(c.data, widget.Font {})
}
```

`v.control` takes the action for `tap`, a symbol, and words that show beside the name from `app.json`; a screen reader
says both. With nothing after them it is a button, which is never lit. A kind with `"switch": true` gives a fourth
argument, whether it is on. After a touch `tap` returns the new data and the control is drawn from it.

A control can show nothing else. `vein test` checks every control of `app.json`, and names the kind that draws more,
draws nothing, or does not match its `"switch"`.

The person adds it: on an iPhone by holding down in Control Center and choosing Add a Control, on Android by editing
Quick Settings. A kind with `control` alone makes no Home Screen widget. Before iOS 18 and on a Mac there are none. A
button and a switch have been tapped on an Android 15 emulator with the app stopped. The iPhone's controls were only
built, not run on a phone or a simulator.

## On Android

`vein build android` makes the same kinds of widget from the same code and the same `app.json`. What differs:

- Only the Home Screen sizes, `small`, `medium` and `large`. A kind with none of them is not offered.
- A symbol is the drawing Android has for it, as in the app. Fonts are the phone's, and `.Rounded` is the plain one.
- A button also draws the app's other widgets again. `v.refresh_after` is at least 5 minutes, and waits until the phone
  is awake.
- Before Android 12 the colors of text and symbols follow light and dark only when the widget is next drawn.
- There is no sample picture in the widget list.
- A Live Activity is a notification: see [below](#as-an-android-notification).

## Live Activities

Put `"live_activities": true` in `app.json`. There is nothing to write in the widget folder: the app sends the trees.

```blood
let lock = widget.View.new()
lock.text("Running", widget.Font { weight: .Bold })
lock.clock(started, widget.Font { design: .Rounded })
let _ = widgets.show_activity(mut cmds, "run", widgets.Activity { lock })
```

Call it again to change what shows, and `widgets.finish_activity` to take it away. `workout` in `gallery/device.blood` fills
in the Dynamic Island as well.

A server can change one while the app is closed. Set `pushed: true`, add the `push` plugin, and keep the token that
`widgets.Event.ActivityToken { name, token }` brings. The server posts to APNs for the topic
`<bundle>.push-type.liveactivity`, with `apns-push-type: liveactivity`:

```json
{ "aps": { "timestamp": 1798000000, "event": "update", "content-state": { "parts": { "lock": "…" } } } }
```

What goes in `content-state` is `widgets.content_state(activity)` for the same trees you would show, so a Blood server can
make it, or the app can make the states ahead and send them up. `"event": "end"` takes the activity away. To start one by
push (iOS 17.2), ask `widgets.start_tokens` and add `"attributes-type": "BloodActivity"`,
`"attributes": { "name": "run" }` and an `alert`.

### As an Android notification

The same calls show a notification that stays until you end it. On Android 16 it is a Live Update: at the top, with a
chip in the status bar. Android draws those itself, so it does not show your views. It reads them:

| In the notification | Comes from |
|---|---|
| Title, then the line under it | The first words of `lock`, then its other words |
| Progress | The first `bar` or `ring` of `lock` |
| A running clock | The first `clock` of `lock` |
| Small icon | The symbol in `compact_leading` or `minimal` |
| Words in the chip | The first words of `compact_trailing`. Without them a clock shows there |
| What a tap opens | `v.opens` in `lock` |

Where `lock` has no words, clock or progress, the places of the Dynamic Island's long touch are read instead. Colors,
backgrounds, pictures and the layout are the iPhone's only, so put what matters in words.

The build asks for the permissions when `app.json` has `"live_activities": true`. The first `show_activity` asks the
person to allow notifications, and answers `denied` if they say no. `pushed` does nothing: there is no token, and a
server cannot change one by itself.

So far the notification has run on an Android 15 emulator: it showed after the person allowed notifications, a tap
opened the app, and ending it removed it. It has not run on a phone, or on Android 16, so no Live Update has been seen.

## On a real iPhone

The app and its widgets share data through an App Group, which your Apple team has to allow. Without it the build
still works, and `vein dev` says what it left out. `vein dev phone --register` registers it.
