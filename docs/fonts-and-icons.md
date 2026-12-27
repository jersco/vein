# Fonts and icons

Text is in the system's own font and icons are the system's own, unless you say otherwise.

## System fonts

| Design | iPhone and Mac | Android | Web |
|---|---|---|---|
| `.System` | San Francisco | the phone's font: Roboto, or what its maker or owner chose | the visitor's system font |
| `.Rounded` | SF Pro Rounded | the phone's font (Android has no rounded one) | the system's rounded font, where there is one |
| `.Serif` | New York | the phone's serif | a system serif |
| `.Mono` | SF Mono | the phone's monospaced | a system monospaced |
| `.Wide` | SF Pro Expanded | the phone's font, widened, or its letters stretched | wide on Apple's devices |

A design goes to the whole theme, to titles only, or to one text:

```blood
let all = vein.Theme { text: vein.Type { design: .Rounded } }
let titles = vein.Theme { text: vein.Type { headings: .Serif } }

let st = v.style(ui.Style { font: e.font_in(.Mono, .Body), color: .Some(e.color(.Primary)) })
v.text("code", "0123456789", st)
```

Sizes follow the text size that the person chose in their phone's settings, as long as you take fonts from `e`.
`ui.FACE_TABULAR_MONO` draws digits that are all as wide as each other, for numbers that change in place.

## Your own fonts

Put the files in `assets/` and list them in `app.json`:

```json
{
  "fonts": [
    "assets/fonts/Inter.ttf",
    "assets/fonts/Caveat-Regular.otf",
    { "file": "assets/fonts/Brand.woff2", "family": "Brand", "weight": 700 }
  ]
}
```

Then use a family by its name, anywhere:

```blood
let theme = vein.Theme { text: vein.Type { design: vein.family("Inter"), headings: vein.family("Caveat") } }

let st = v.style(ui.Style { font: e.font_in(vein.family("Brand"), .Title), color: .Some(e.color(.Primary)) })
v.text("name", "Acme", st)
```

- `.ttf` and `.otf` files work everywhere. Their family, weight and slant are read from the file. A variable font gives
  every weight it has from one file.
- `.woff2` files are for the web only, which takes them before a `.ttf` of the same face. List the `.ttf` too for the
  phones. A `.woff2` needs its `"family"` here, because it is packed and cannot be read.
- `"weight"` and `"italic"` change what a file says about itself.
- `"font": "Inter"` also works: it is the family of `design: .Custom`. Without it, `.Custom` is the first one listed.
- A family without an italic file is leaned for italic text. A weight it lacks gets the nearest one.

A file that is not there, a family that no file has, or a name in `vein.family("...")` that is not listed stops the build
and says which. On the web the fonts load before the first frame, so nothing flashes or moves.

Should a device still fail to read a font file, the app runs on in the system's font and logs the file's name. A
dev session also says so on screen.

## Italic and letter spacing

Every `ui.Font` can lean and can be spaced, in points added after each letter:

```blood
let note = e.font(.Body).italic()
let label = e.font(.Footnote).tracked(0.8)
```

Measuring and line breaking count the spacing. Text fields do not use it.

## Icons

Every component that shows an icon takes its name. The usual names are SF Symbols', as at
[developer.apple.com/sf-symbols](https://developer.apple.com/sf-symbols/):

```blood
vein.image(mut v, e, "like", "heart.fill", 20.0, .Tint)
// As large as fits a box, like `.resizable().scaledToFit()`.
vein.image_in(mut v, e, "big", "heart.fill", ui.Size { w: 24.0, h: 22.0 }, ui.FACE_MEDIUM, .Tint)
vein.label(mut v, e, "alerts", "Alerts", "bell")
```

| | A plain name such as `"bell"` |
|---|---|
| iPhone and Mac | Apple's SF Symbol |
| Android | the [Material Symbol](https://fonts.google.com/icons) that goes with it, put into the app for you |
| Web | your drawing for it. A few marks that components need are built in |

Apple's licence allows SF Symbols on Apple's systems only, so they are never copied anywhere else.

### Icons for the web

The web ships with no icon set. Get one for all the names your app uses:

```sh
vein icons add phosphor --for-web     # or: material
```

That writes SVG files into `assets/symbols/web/`, and the set's licence into `assets/licenses/`. Or draw your own:
`assets/symbols/<name>.svg` is used on the web and on Android, and `assets/symbols/web/<name>.svg` on the web alone.
`<name>.bold.svg` beside it is used with heavy text.

The built-in marks are the chevrons, check, cross, plus, minus, ellipsis, search, info and warning signs, circle, star,
picture and an empty tray. So a list, a stepper or a sheet never shows an empty place.

### The same icon everywhere

A name with a set is a file of your app, and every platform draws it, iPhone and Mac included:

```sh
vein icons add lucide coffee rocket
```

```blood
vein.label(mut v, e, "coffee", "Coffee", "lucide:coffee")
```

`vein icons add` knows `lucide`, `phosphor` and `material`. For any other set, or your own drawings, put SVG files in
`assets/icons/<set>/` yourself and write `"<set>:<file name>"`.

### A different one for each

```blood
let like = vein.Icon { apple: "hand.thumbsup.fill", android: "thumb_up.fill", web: "lucide:thumbs-up" }
vein.image(mut v, e, "like", like.name(), 20.0, .Tint)
```

Leave `android` or `web` out to treat `apple`'s name the usual way there. `android` also takes a Material Symbols name,
with `.fill` for the filled one.

Where an icon's name goes, the same can be written in one text, `apple|android` or `apple|android|web`:

```blood
vein.icon_button(mut v, e, "leave", "Leave", "rectangle.portrait.and.arrow.forward|logout", .Leave)
```

### Right to left

Where a view reads right to left, an icon whose name ends in `.backward`, `.forward`, `.leading` or `.trailing` is
drawn mirrored, on every platform, as SwiftUI does: `chevron.backward` points right there, and so does the back button
you draw with it, and `sidebar.leading` shows its sidebar at the right. `.left`
and `.right` are sides of the screen and stay as they are, as do a set's icons (`"lucide:arrow-left"`) and your
pictures. So write `chevron.backward` where you mean back and `chevron.forward` where you mean on. Of a different name
for each platform, Apple's decides for all of them; draw your own as it looks left to right.

### Which ones are missing

An icon with nothing to draw it is an empty box. `vein check`, `vein build` and `vein dev` say it, with the file and
line where it is written, the platform and what to write instead. `vein check` gives one line for each name, and gathers
what only the web lacks into one line for the app. `vein icons` lists where every drawing comes from:

```sh
vein icons
```

The tool finds names by reading your code. An icon goes wherever a parameter or a field is called `symbol` or ends in
`_symbol`, your own functions included, so call yours that:

```blood
fn chip<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, symbol: str) { vein.image(mut v, e, key, symbol, 16.0, .Tint) }
```

A name that your code puts together while it runs cannot be read there. The running app says it once in its console, and
it has to be listed in `"symbols"` in `app.json`:

```json
{ "symbols": ["battery.25percent", "battery.100percent"] }
```

### SVG files

An icon takes the color of the place it is in, so the file's colors are left out. Paths and basic shapes work, filled or
stroked. Transforms, masks, text and styles in `<style>` do not: the build says so, and your drawing app can flatten them.

## Licences

`assets/licenses/*.txt` goes into the app, and so does that of a package that brings files: on the web into
`licenses.txt`, on Android into its licences file, and on iPhone and Mac with the assets. `vein icons add` writes it for the sets it fetches. Add the licence of each font there too.

Lucide is ISC, Phosphor MIT, Material Symbols Apache 2.0. Each download is pinned to one version and checked.
