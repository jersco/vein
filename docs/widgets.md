# Widgets and Live Activities

iOS runs a widget in a small process of its own and keeps only a picture of it. So a widget here is a Blood function
that turns some text into a tree. SwiftUI shows the tree. The app does not have to be running.

`vein new notes --widget` makes an app that has one, and `vein add widget` adds one to an app you have. `gallery/widget/`
has two.

1. The widget is in `widget/widget.blood`, a package of its own.
2. `app.json` lists it:

   ```json
   "widgets": {
     "water": { "name": "Water", "about": "Counts glasses of water.", "sizes": ["small", "circular"] }
   }
   ```

   Sizes: `small`, `medium`, `large`, and on the Lock Screen `circular`, `rectangular`, `inline`.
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

- The app sends it with `home.publish(mut cmds, "water", "3")`. The widget draws again.
- A button changes it through `tap`. The app then hears `home.Event.Data`.
- `home.load` asks for it, for example when the app starts.

`v.refresh_after(30.0)` asks iOS to draw again after 30 minutes. iOS decides when, and allows about 40 to 70 a day.

## Live Activities

Put `"live_activities": true` in `app.json`. There is nothing to write in the widget folder: the app sends the trees.

```blood
let lock = widget.View.new()
lock.text("Running", widget.Font { weight: .Bold })
lock.clock(started, widget.Font { design: .Rounded })
let _ = home.show_activity(mut cmds, "run", home.Activity { lock })
```

Call it again to change what shows, and `home.end_activity` to take it away. `workout` in `gallery/device.blood` fills
in the Dynamic Island as well.

A server can change one while the app is closed. Set `pushed: true`, add the `push` module, and keep the token that
`home.Event.ActivityToken { name, token }` brings. The server posts to APNs for the topic
`<bundle>.push-type.liveactivity`, with `apns-push-type: liveactivity`:

```json
{ "aps": { "timestamp": 1798000000, "event": "update", "content-state": { "parts": { "lock": "…" } } } }
```

What goes in `content-state` is `home.content_state(activity)` for the same trees you would show, so a Blood server can
make it, or the app can make the states ahead and send them up. `"event": "end"` takes the activity away. To start one by
push (iOS 17.2), ask `home.start_tokens` and add `"attributes-type": "BloodActivity"`,
`"attributes": { "name": "run" }` and an `alert`.

## On a real phone

The app and its widgets share data through an App Group, which your Apple team has to allow. Without it the build
still works, and `vein dev` says what it left out. `vein dev phone --register` registers it.
