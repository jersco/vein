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

`v.clock(moment, …)` counts by itself: down to a moment that is ahead when it is drawn, where it stops at 0:00, and up
from one that has passed. An iPhone widget that draws again after the moment counts up from it, so draw something else
then. Android has no timer that stops. A widget is drawn again at the moment, and a notification loses its clock then,
by an alarm that Android may run late by up to three quarters of the time that was left when it was set (on an emulator
a clock set 40 seconds ahead was taken away 31 seconds late), and later on a sleeping phone. Until then the clock goes
on below zero.

So does a bar made with `v.bar_between(from, to, 6.0, .Tint)` move by itself: empty at `from`, full at `to`, for a
timer, a delivery or a parking meter. On Android the bar does not move by itself: it is as full as it should be each
time the widget or the notification is drawn, so `v.refresh_after` moves it in a widget.

## Data

A widget has one string, `c.data`. Its format is up to you.

- The app sends it with `widgets.publish(mut cmds, "water", "3")`. The widget draws again.
- A button changes it through `tap`. The app then hears `widgets.Event.Data`.
- `widgets.load` asks for it, for example when the app starts.
- A picture goes with `widgets.share_picture(mut cmds, "cover", "tmp:a.jpg")`, and `v.image("cover", 8.0)` shows it.

`v.refresh_after(30.0)` asks the phone to draw again after 30 minutes. It decides when: iOS allows about 40 to 70 a day.

## Controls

A kind with `control` among its sizes is also a button or a switch outside the app: in Control Center, on the Lock Screen
and on the Action button from iOS 18 on, and in Android's Quick Settings. A touch runs your `tap` without opening the
app; a button can open the app instead.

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

A button that opens the app says where with `v.opens`, the word a widget's link has:

```blood
pub fn draw(mut v: widget.View, c: widget.Context) {
    v.control("", "camera.fill", "Snap a meal")
    v.opens("meals://add/camera")
}
```

A touch opens the app at that address, also from the Lock Screen once the phone is unlocked, and runs no `tap`. The app
hears it as any link (`vein.addresses`, or `native.Life.Opened`). A switch cannot open the app. On an iPhone this needs
iOS 18.2: on 18.0 and 18.1 a touch of such a control does nothing.

A control can show nothing else. `vein test` checks every control of `app.json`, and names the kind that draws more,
draws nothing, or does not match its `"switch"`.

The person adds it: on an iPhone by holding down in Control Center and choosing Add a Control, on Android by editing
Quick Settings. A kind with `control` alone makes no Home Screen widget. Before iOS 18 and on a Mac there are none.

A button, a switch and a button that opens the app have been tried on an Android 15 emulator and in Control Center on an
iOS 27 simulator, not on a phone. The Lock Screen and the Action button were not tried.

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

Put `"live_activities": true` in `app.json`. The app sends the trees, but the iPhone draws them in the widgets' program,
so the app needs its widget package all the same: `vein add widget` makes one, and `vein check` says when it is missing.

```blood
let lock = widget.View.new()
lock.text("Running", widget.Font { weight: .Bold })
lock.clock(started, widget.Font { design: .Rounded })
let _ = widgets.show_activity(mut cmds, "run", widgets.Activity { lock })
```

Call it again to change what shows, and `widgets.finish_activity` to take it away. `workout` in `gallery/device.blood` fills
in the Dynamic Island as well.

### From a moment on

What was sent stays as it was drawn, however long the app is closed. `later` is one drawing for one moment after that,
with the same places:

```blood
let over = widgets.Later { at: end }
over.lock.text("Time is up", widget.Font {})
activity.later = .Some(over)
```

The iPhone takes the moment as the activity's stale date and draws `later` once it is stale. Android changes the
notification with an alarm that needs no permission and may be some minutes late; a notification the person swiped away
stays away. Every place of `later` is drawn anew, so a place you leave out is empty from then on. Showing the activity
again replaces both drawings. It has been seen on an iPhone Simulator and an Android 15 emulator, on no phone yet.

iOS draws `later` no sooner than two minutes after the last change to the activity. Until then it shows what was sent,
in which only `clock` and `bar_between` move: for a wait of under two minutes, put a clock that counts down to its end.
The app cannot hurry this, with a notification or anything else: it is not running then.

iOS takes 4096 bytes for an activity, both drawings together, which travel compressed: what a drawing says twice costs
little. One that is still too large is not shown. `widgets.Event.Failed` says its size, `vein dev` says it too, and a
test that shows it fails, unless its phone is `forgiving`.

In a test, `p.activity("run")` is what the Lock Screen reads at that moment: words, clocks and how full the bars are.
`p.away(mut app, 3600.0)` passes the time with the app closed.

A server can change one while the app is closed. Set `pushed: true`, add the `push` plugin, and keep the token that
`widgets.Event.ActivityToken { name, token }` brings. The server posts to APNs for the topic
`<bundle>.push-type.liveactivity`, with `apns-push-type: liveactivity`:

```json
{ "aps": { "timestamp": 1798000000, "event": "update", "content-state": { "z": "…" } } }
```

What goes in `content-state` is `widgets.content_state(activity)` for the same trees you would show, so a Blood server can
make it, or the app can make the states ahead and send them up. With a `later` drawing the push also needs
`"stale-date"` at its moment. `"event": "end"` takes the activity away. To start one by
push (iOS 17.2), ask `widgets.start_tokens` and add `"attributes-type": "BloodActivity"`,
`"attributes": { "name": "run" }` and an `alert`.

### As an Android notification

The same calls show a notification that stays until you end it. On Android 16 it is a Live Update: at the top, with a
chip in the status bar. Android draws those itself, so it does not show your views. It reads them:

| In the notification | Comes from |
|---|---|
| Title, then the line under it | The first words of `lock`, then its other words |
| Progress | The first `bar`, `bar_between` or `ring` of `lock`, as full as it was when drawn |
| A running clock | The first `clock` of `lock`. One that counts down is taken away at its moment |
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

The app, its widgets and its share screen pass data through an App Group: `group.` and the app's `bundle`. Apple has to
have registered that group for your team and given it to each of them. Until then the app builds and runs with everything
else it asks for, but widgets do not see its data and what is shared does not reach it. `vein` says so, with the group's
name.

Apple documents no way to register an App Group from the command line, so this part is yours, once, as the Account Holder
or an Admin of the team:

1. `vein dev phone --register`, so that your team knows the app and its extensions.
2. Open the `.xcodeproj` in your project's folder. For the app's target, and the ones that end in `Widgets` and `Share`:
   under Signing & Capabilities choose your team, and tick the group under App Groups (+ adds it).
3. `vein dev phone --register` again, which fetches the new profiles.

In place of step 2, on developer.apple.com, under Certificates, Identifiers & Profiles > Identifiers: + > App Groups
registers the group. Then, on each of the app's identifiers (your `bundle`, and the same with `.widgets` and `.share`):
App Groups > Configure, tick the group and save.
