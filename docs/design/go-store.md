# Could Vein Go be in the App Store? Running the web build

Looked into December 2026. The idea: Go runs a project's WebAssembly (what `vein build web` makes), draws it with our
Metal painter and calls our plugins. **Recommendation: build the native Go first and do not build this yet.** Speed is
usable but not as good; Apple's rules are the thing that decides it, and only Apple can say.

## What it costs

The Gallery's web build, on an Apple silicon Mac that was busy, without the painting itself. A frame has 8.3 ms at 120 Hz.

| | JavaScriptCore in an app (no JIT) | WebKit (JIT) |
|---|---|---|
| Compile and first frame | 50–90 ms | page ready in 0.2–0.4 s |
| Scrolling 100,000 rows, median / p90 / worst | 9–11 / 14–18 / 46–64 ms | 0.3 ms median |
| Dragging a sheet, median / p90 / worst | 2.5 / 7 / 16 ms | 0.07 ms median |
| Other screens, median | 2–7 ms | 0.2 ms or less |
| Going to the long list | 0.4–0.45 s | 0.03 s |
| Memory | 17 MB of wasm, 72 MB process | 143 MB web process and 63 MB host |

- **JavaScriptCore by itself** can be given the native text measure it asks for up to 110 times a frame. A long list misses
  120 Hz and fits 60.
- **A hidden WKWebView** is fast enough (0.7 ms a frame there and back with the draw list; worst 40–62 ms), but has no call
  into native code that answers at once, so text would be measured by the web view and painted by us, and the two can differ.
- **From a save to the screen** the build takes as long as the native one: 9–13 s for wasm, 8–9 s for Android arm64, one
  word changed in the Gallery. The development wasm is 17 MB; loading it on a phone is not measured.
- **Not measured:** any iPhone. That JavaScriptCore on a real iPhone has WebAssembly at all is not verified: WebKit's
  source keeps its wasm interpreter on without JIT, and Lockdown Mode turns wasm off.

## What it cannot run

A project's own Swift, Kotlin or C++; another maker's plugin with native code; anything that needs its own `Info.plist` or
entitlements. The same limits as the native Go, and native code is out altogether.

## Apple's words

[Guideline 2.5.2](https://developer.apple.com/app-store/review/guidelines/#2.5.2) (page updated 16 October 2026):
"Apps should be self-contained in their bundles, and may not read or write data outside the designated container area, nor
may they download, install, or execute code which introduces or changes features or functionality of the app, including
other apps." Its exception is for apps that teach programming, with all source shown and editable.

[Guideline 4.7](https://developer.apple.com/app-store/review/guidelines/#4.7)
allows software not in the binary, "specifically HTML5 and JavaScript mini apps and mini games, streaming games, chatbots,
and plug-ins". Under it: 4.7.2, "Your app may not extend or expose native platform APIs or technologies to the software
without prior permission from Apple"; 4.7.3, no sharing of permissions "without explicit user consent in each instance";
4.7.4, "an index of software and metadata available in your app", with universal links to all of it.

[Developer Program License Agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/)
3.3.1 B: "an Application may not download or install executable code. Interpreted code may be downloaded to an Application
but only so long as such code: (a) does not change the primary purpose of the Application by providing features or
functionality that are inconsistent with the intended and advertised purpose of the Application (b) does not bypass
signing, sandbox, or other security features of the OS; and (c) for Applications distributed on the App Store, does not
create a store or storefront for other Applications."

## Certain, and not

**Certain from the text:** downloaded native code is out. If Go comes under 4.7, giving a project our plugins and our painter
needs Apple's permission beforehand, and 4.7.4 asks for an index that a tool for your own unpublished projects cannot give.
**Only a review would tell:** whether WebAssembly counts as interpreted code; whether 4.7 covers it, since it names HTML5 and
JavaScript; whether a developer's tool "changes features or functionality of the app". Expo, with far more weight than we
have, [wrote in May 2026](https://expo.dev/changelog/expo-go-and-app-store-may-2026) that its Expo Go update was still
waiting for Apple's approval.

## Before deciding

1. On the owner's iPhone: whether `typeof WebAssembly` in a `JSContext` is there, and the same timings.
2. If it is there, the owner may ask Apple about 4.7.2 with a description of Go. Without that permission the speed does not
   matter. Nothing has been sent to Apple.

## Google Play

Vein Go names Health permissions, so `vein build` stops its Play bundle until `apps/go/app.json` names a
`privacy_policy`. It gets the address when Go goes to a store: that is the owner's step.
