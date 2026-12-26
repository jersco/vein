# Calling the phone straight from Blood: what NativeScript does, and what Vein should take

Research, 26 December 2026. Nothing in the framework changed.

## The answer

**Do not build bindings.** NativeScript's gain is that an app is written in one friendly language with every
platform API in it. Blood can reach many of the same APIs, but not in a way a stranger would find easier than Swift
and Kotlin. Part of it a fetched plugin may not do at all.

**One thing is worth building**, and it is not a bridge: [check a plugin's Swift and Kotlin in `vein check`](#what-to-do).
It gives authors the quick, typed feedback that makes NativeScript pleasant.

## How NativeScript types every platform API

No plugin code is needed for a platform API, because the list of all APIs is made when the app is built and read while
it runs.

**iPhone**

1. A build step runs a generator written on clang's library over the SDK's headers and the app's own
   ([build step][ios-build]).
2. It writes a compact binary list of every class, method, protocol, function and struct into the app, and
   TypeScript types from the same pass ([metadata docs][metadata-ios]).
3. At run time a name is looked up in that list when it is first used ([MetadataBuilder.mm][ios-lazy]).
4. A call builds a C call description with libffi and calls it ([FFICall.cpp][ios-cif], [Interop.mm][ios-call]).
5. A block or delegate method is a libffi closure ([Interop.mm][ios-closure]). A subclass or protocol class is made
   at run time from a JavaScript class ([subclassing docs][ios-sub]).
6. **Swift only reaches JavaScript through Objective-C**: the author writes `@objc` or `@objcMembers`
   ([Swift docs][ios-swift]). The generator reads Swift's generated `-Swift.h` headers ([Parser.cpp][ios-parser]).

**Android**

1. A build step reads the bytecode of `android.jar` and of every `.jar` and `.aar`, and writes a binary tree with
   the JNI signature of each public method and field ([metadata docs][metadata-android]).
2. The runtime calls through JNI by those signatures.
3. A Java class is needed for every JavaScript class that extends one. A generator makes it at build time when it can
   read the class in the bundle. Otherwise the runtime makes it while the app runs ([Android subclassing][sbg]).
4. TypeScript types come from a second generator that reads the jars ([dts generator][dts]).

**What it costs**

| | |
| --- | --- |
| App size | Android's runtime library is 25 MB for arm64 (in the 9.2.0 package). iPhone's runtime is 13.6 MB and a list of the whole SDK 9.6 MB ([release 9.2.1][release]). Apps can leave APIs out with allow and deny lists, per app and plugin ([filtering][filtering]). |
| Start-up | A JavaScript engine starts. The docs say a larger API list can slow start and lookups ([filtering][filtering]). I did not measure it. |
| Each call | Look-up, conversion of values, libffi or JNI. I did not measure it. |
| Main thread | JavaScript runs on the UI thread, so slow work stalls the screen. Workers are separate and talk in messages ([threading docs][threads]). |
| Threads | On iPhone a callback from another thread locks the JavaScript engine on that thread ([ArgConverter.mm][ios-lock]). On Android it is posted to the JavaScript thread and the caller waits, unless an option is set ([Runtime.java][and-post]). |
| Crashes | Two garbage collectors. The docs say objects can disappear while in use, depending on when collection runs, mostly seen on other people's phones ([object lifetime][lifetime]). |
| Swift-only APIs | Not reachable without a Swift wrapper. |
| New OS versions | The list is made from the SDK on the build machine, so new APIs appear with a new SDK. A call to a method the phone does not have throws ([API levels][apilevel]). |

## What others do

| | Who writes native code | How it is typed |
| --- | --- | --- |
| React Native TurboModules | the author, by hand | generated from a typed JavaScript spec ([docs][rn]) |
| Expo Modules | the author, by hand, in Swift and Kotlin | a small description inside the Swift or Kotlin ([docs][expo]) |
| Flutter Pigeon | the author, by hand | generated from typed Dart ([docs][pigeon]) |
| Flutter ffigen, jnigen, swiftgen | nobody, for what they cover | generated from headers and jars; swiftgen says it is experimental ([ffigen][ffigen], [jnigen][jnigen], [swiftgen][swiftgen]) |
| Kotlin/Native | nobody, for Objective-C | read from headers, still in beta; pure Swift modules are not supported ([docs][kn]) |
| .NET for Android | nobody, plus hand fixes | generated from jars, corrected in a metadata file ([docs][net-and]) |
| .NET for iOS | the author writes the interface, a tool can draft it | [docs][net-ios] |

Vein is already like Pigeon and TurboModules: a plugin says its calls once in Blood, and the Swift, Kotlin and
JavaScript side is written from that. NativeScript and the generators in the Flutter row are the other kind.

## Could it work in Blood?

Blood 0.0.23 has the low-level parts: `extern service` with `@objc("selector")`, blocks, C callbacks, exports, and
two packages of its own, `objc` (handles, reference counts, classes made at run time) and `jni` (marked early).

### What I tried

Throwaway programs, outside the repository. `objc` and `jni` are copied into each program, because fetched ones are
refused (see below). Times are from a busy Mac, at low priority, so read them as rough.

**Objective-C, on a Mac**

- A 24-byte struct and a rectangle of four doubles came back right.
- A block given to an array, and a delegate class for `NSXMLParser` made at run time, both built and ran.
- A send took 2.6 ns. A plain C call took 1.1 ns.
- An index out of range killed the program. `objc` has a guard for that, and every generated call would need it.

**Java, on a desktop Java machine**

- Blood found a class, called it, read a string back, and saw and cleared an exception.
- A wrong signature compiled and was refused only when it ran.
- A `Runnable` on a new Java thread called back into Blood. The class for it had to be written and compiled first.
- Blood to Java took 179 ns a call, Java to Blood 17 to 19 ns.
- Java's strict checker (`-Xcheck:jni`) warned on every call: nothing looks for an exception unless the code does.
- The calling code also compiled to arm64 Android object files, through Blood's intermediate code and Xcode's clang,
  as this Mac has no NDK. It was not linked into an app or run on Android.

Nothing was run on an iPhone or a simulator, so battery and haptics from Blood are untried there.

**Today's bridge**, timed in a release build of a small Vein app on a Mac, its window hidden: a plugin whose Swift
only answers, asked 5,000 times in a row, the next call from `update` on hearing the last. **35 to 66 µs for a
round trip,** averaged over each thousand. A screen draws every 8 to 17 ms, so a few calls cost nothing anybody sees. Bindings would not make an
app feel faster. They would help only code that asks thousands of times a
second.

### What stands in the way

- **A fetched package may not use `std.Unsafe`.** Fetched the ordinary way (`source: .Blood`), `blood build` refused
  Blood's own packages: `jni` (14 definitions, among them making a string), and the function of `objc` that adds a
  delegate method. They build when copied into the program itself ([jni README][jni-readme]). A plugin added from git
  with `vein add` is a fetched package (read from the code, not tried). This alone would stop strangers from writing
  such plugins.
- **Nothing checks a declaration against the SDK.** A wrong `@objc` signature compiles and reads the wrong
  registers. A generator would have to be the guard, and be right.
- **Java classes.** A callback that is an interface can be served at run time. An abstract class
  (`BroadcastReceiver`, `BluetoothGattCallback`, `BiometricPrompt.AuthenticationCallback`) or a component in the
  manifest (`Service`, `ContentProvider`) needs a class in the APK. 18 of our plugins have one.
- **Gaps in `jni`:** no calls that return float or double, no reading a Java string (go through `getBytes`), no
  `RegisterNatives`.
- **Exported constants.** I found nothing in `blood guide ffi` for reading one, such as
  `CTRadioAccessTechnologyNR`. It would take a symbol lookup and a raw read.
- **No async.** A block copies what it captures and may run on another thread. Every "call, then answer" becomes a
  hand-made state machine.
- **Swift-only APIs.** Below, counted from the iOS 27 SDK's Swift symbol graphs.

| Framework | Types | With an Objective-C name | Swift only |
| --- | --: | --: | --: |
| ActivityKit (Live Activities) | 25 | 0 | 25 |
| WidgetKit | 57 | 0 | 57 |
| FoundationModels (on-device AI) | 157 | 0 | 157 |
| StoreKit | 143 | 49 | 94 |
| VisionKit (scanner) | 22 | 5 | 17 |
| AuthenticationServices | 187 | 108 | 79 |
| HealthKit | 248 | 198 | 50 |
| CoreBluetooth | 39 | 37 | 2 |
| CoreMotion | 56 | 56 | 0 |

The newer the framework, the less of it Objective-C can see.

## Our 61 plugins

58 have Swift (8,003 lines) and 57 have Kotlin (8,836 lines). JavaScript (3,626 lines) is for the web and would not
change. I sorted each half by reading its imports and the classes it extends, not by rewriting it, so read the piles
as an upper bound.

| Pile | Swift | Kotlin |
| --- | --- | --- |
| **Could move to Blood**: calls, completions, delegates made at run time | 40 plugins, 4,597 lines (57%) | 31 plugins, 3,303 lines (37%) |
| **Needs a Java class at build time**, or a subclass with structs | 1 plugin, 124 lines (2%) | 18 plugins, 2,910 lines (33%) |
| **A native view** | 5 plugins, 1,217 lines (15%) | 6 plugins, 1,736 lines (20%) |
| **Stays**: Swift-only or suspend-only API, or a Swift or Kotlin library | 10 plugins, 1,438 lines (18%) | 2 plugins, 887 lines (10%) |
| **Stays**: its own process or target | 2 plugins, 627 lines (8%) | |

- Swift that stays: `ai`, `application`, `dictation`, `revenuecat`, `revenuecat_ui`, `review`, `scanner`, `store`,
  `stripe`, `widgets`; the views `camera`, `livephoto`, `maps`, `video`, `webview`; `receive` and `report`.
- Kotlin that needs a class: `application`, `background`, `biometrics`, `ble`, `device`, `geofence`, `notify`,
  `player`, `printing`, `push`, `recorder`, `report`, `secure`, `share`, `sound`, `transfers`, `trip`, `widgets`.
- Kotlin views or screens: `camera`, `maps`, `revenuecat_ui`, `stripe`, `video`, `webview`. Stays: `ai`, `health`.

**"Could move" is not "would disappear".** The logic in those lines (states, errors, permissions, converting values)
stays. It would be written again in Blood against Apple's and Google's names, with reference counts by hand and no
`await`.

## What an author writes

`cellular` today. 33 lines of native code (shown without imports, comments and the Mac branch) and 23 lines of Blood
that apps see:

```swift
final class CellularPlugin: Plugin, CellularCalls {
    func about() async throws -> CellularEvent {
        let generation: String = switch CTTelephonyNetworkInfo().serviceCurrentRadioAccessTechnology?.values.first {
        case nil: ""
        case CTRadioAccessTechnologyNR, CTRadioAccessTechnologyNRNSA: "5G"
        case CTRadioAccessTechnologyLTE: "4G"
        case CTRadioAccessTechnologyGPRS, CTRadioAccessTechnologyEdge, CTRadioAccessTechnologyCDMA1x: "2G"
        default: "3G"
        }
        return .about(CellularAbout(generation: generation, carrier: ""))
    }
}
```

```kotlin
class CellularPlugin : Plugin(), CellularCalls {
    override suspend fun about(): CellularEvent {
        val phone = context.getSystemService(android.telephony.TelephonyManager::class.java)
        val type = try { phone?.dataNetworkType ?: 0 } catch (_: SecurityException) { 0 }
        val generation = when (type) {
            0 -> ""; 20 -> "5G"; 13, 19 -> "4G"; 1, 2, 4, 7, 11, 16 -> "2G"; else -> "3G"
        }
        return CellularEvent.About(CellularAbout(generation, phone?.networkOperatorName ?: ""))
    }
}
```

The same with generated bindings. **This is a sketch: none of it exists or compiles.**

```
fn about_apple() -> cellular.Event {
    let info = apple.CTTelephonyNetworkInfo.new()              // released by hand
    let by_service = info.serviceCurrentRadioAccessTechnology() // an NSDictionary, or nil
    let kind = by_service.map { d => apple.string(d.allValues().firstObject()) } ?? ""
    // the CTRadioAccessTechnology… constants cannot be read: compare the text they hold
    .About(cellular.About { generation: generation(kind), carrier: "" })
}

fn about_android(context: android.Context) -> cellular.Event fails { android.Thrown } {
    let phone = context.getSystemService(android.TelephonyManager.class)?   // may be null, may throw
    let kind = phone.map { p => p.getDataNetworkType() ?? 0 } ?? 0
    let carrier = phone.map { p => android.string(p.getNetworkOperatorName()) } ?? ""
    .About(cellular.About { generation: generation_of(kind), carrier })
}
```

It is one language and about as long. The author still has to know `CTTelephonyNetworkInfo` and `TelephonyManager`,
and now also who releases what. Swift's compiler finds the mistakes above; here the generator would have to.

**Would stay the same either way:** the three enums apps see, tests with `p.fake` and `p.says`, the web's
`x.js`, the permission words (`here`, `access`, `ask`), and `plugin.json`.

## What to do

**Build nothing for bindings.** Keep the typed enums and hand-written Swift and Kotlin.

**First step worth building: `vein check` also checks a plugin's Swift and Kotlin.** Today a mistake in them shows
only at a build ([plugins guide](../plugins.md)). `swiftc -typecheck` and `kotlinc` over the plugin and the side
`vein` writes, with the errors pointing at the author's lines.

- **Size:** a few hundred lines in `cli/`, a guess.
- **Risk:** it needs the same SDK paths, flags and libraries a build does, and could drift from it.
- **Stop if:** measured first, by hand, it is not at least three times faster than a second `vein build sim` after a
  one-line change.

**Ideas from NativeScript not to borrow:** a list of the whole SDK in the app (size), classes made while the app
runs (crashes show late), and keeping two memory managers in step.

**Look again if** Blood lets a fetched package use raw pointers safely, gets `await` or closures that may change
what they capture, and can read C constants; or if Vein itself starts calling platform APIs from Blood (today no `.blood`
file in `pkg` or `cli` declares an Objective-C call). Then the small version is: a generator that writes declarations for only the APIs
named, and checks each against the SDK's headers. Objective-C first; no delegates in the first cut.

[ios-build]: https://github.com/NativeScript/ios/blob/5d09f56ef75c63a5401292c7b53226f17d16c435/metadata-generator/build-step-metadata-generator.py
[ios-cif]: https://github.com/NativeScript/ios/blob/5d09f56ef75c63a5401292c7b53226f17d16c435/NativeScript/runtime/FFICall.cpp#L370
[ios-call]: https://github.com/NativeScript/ios/blob/5d09f56ef75c63a5401292c7b53226f17d16c435/NativeScript/runtime/Interop.mm#L2080
[ios-closure]: https://github.com/NativeScript/ios/blob/5d09f56ef75c63a5401292c7b53226f17d16c435/NativeScript/runtime/Interop.mm#L205
[ios-lock]: https://github.com/NativeScript/ios/blob/5d09f56ef75c63a5401292c7b53226f17d16c435/NativeScript/runtime/ArgConverter.mm#L429
[ios-parser]: https://github.com/NativeScript/ios/blob/5d09f56ef75c63a5401292c7b53226f17d16c435/metadata-generator/src/HeadersParser/Parser.cpp#L128
[and-post]: https://github.com/NativeScript/android/blob/9be27f9061f9a75708f23ce31f1d70cc2ae7fe19/test-app/runtime/src/main/java/com/tns/Runtime.java#L1865-L1900
[dts]: https://github.com/NativeScript/android-dts-generator/blob/8b612c71cb04eaab668b0dc71e2b22a8dfad337e/README.md
[metadata-ios]: https://github.com/NativeScript/docs/blob/6af988607381e99a1972baf009a4a8e5db5c793c/content/guide/metadata.md#L133-L135
[metadata-android]: https://github.com/NativeScript/docs/blob/6af988607381e99a1972baf009a4a8e5db5c793c/content/guide/metadata.md#L89-L91
[filtering]: https://github.com/NativeScript/docs/blob/6af988607381e99a1972baf009a4a8e5db5c793c/content/guide/metadata.md#L11-L60
[apilevel]: https://github.com/NativeScript/docs/blob/6af988607381e99a1972baf009a4a8e5db5c793c/content/guide/metadata.md#L96-L121
[ios-lazy]: https://github.com/NativeScript/ios/blob/5d09f56ef75c63a5401292c7b53226f17d16c435/NativeScript/runtime/MetadataBuilder.mm#L458
[ios-sub]: https://github.com/NativeScript/docs/blob/6af988607381e99a1972baf009a4a8e5db5c793c/content/guide/extending-classes-and-conforming-to-protocols-ios.md
[ios-swift]: https://github.com/NativeScript/docs/blob/6af988607381e99a1972baf009a4a8e5db5c793c/content/guide/native-code/ios.md#L24-L58
[sbg]: https://github.com/NativeScript/docs/blob/6af988607381e99a1972baf009a4a8e5db5c793c/content/guide/extending-classes-and-implementing-interfaces-android.md#L685-L687
[threads]: https://github.com/NativeScript/docs/blob/6af988607381e99a1972baf009a4a8e5db5c793c/content/guide/multithreading.md#L9-L11
[lifetime]: https://github.com/NativeScript/docs/blob/6af988607381e99a1972baf009a4a8e5db5c793c/content/guide/object-lifetime.md#L22-L27
[release]: https://github.com/NativeScript/ios/releases/tag/v9.2.1
[rn]: https://reactnative.dev/docs/turbo-native-modules-introduction
[expo]: https://docs.expo.dev/modules/overview/
[pigeon]: https://pub.dev/packages/pigeon
[ffigen]: https://pub.dev/packages/ffigen
[jnigen]: https://pub.dev/packages/jnigen
[swiftgen]: https://pub.dev/packages/swiftgen
[kn]: https://kotlinlang.org/docs/native-objc-interop.html
[net-and]: https://learn.microsoft.com/en-us/dotnet/android/binding-libs/customizing-bindings/java-bindings-metadata
[net-ios]: https://learn.microsoft.com/en-us/previous-versions/xamarin/cross-platform/macios/binding/overview
[jni-readme]: https://github.com/anomalyco/blood/blob/f3fc22cb0beab5bef698feaf274a7d472deb61af/pkg/jni/README.md
