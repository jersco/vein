# Words

One word for one thing, in code, docs and reviews.

| Word | What it is |
|---|---|
| **App** | What someone writes: its data, `draw`, and `on` for each message |
| **Host** | The native part that opens the screen on one platform: iPhone and Mac, Android, web. It passes on what happened and shows frames. It decides nothing |
| **Painter** | Android's: decides what is drawn on an Android screen, in what order and with which letters. There is one, in C++ with no graphics chip in it |
| **Backend** | Draws the painter's frame with one graphics API: OpenGL ES or Vulkan. In code a `Gpu` |
| **Raw touch** | A finger or mouse going down, moving, going up or being taken away, with its place and its own time. All a host says about it |
| **Touch** | The part that turns raw touches into a press, a scroll, a drag, a hold or a fling. There is one, for every host and for the test phone |
| **App loop** | What one event does, from start to end: settings, touch, answers, messages, `draw`, frame, requests to the host. There is one, for every host and for the test phone |
| **Test phone** | A host without a screen, that a test drives |
| **Drive** | The part of an app that an agent sees and uses it through, in `vein dev` builds only: `pkg/drive`, `vein do` |
| **Place** | Where a `vein dev` session keeps the app up to date: a device or this Mac, the web server with its browsers, or a phone running Vein Go |
| **Vein Go** | The app that runs a project from `vein dev` on a phone, without building it there |
| **Locale** | How the owner of the phone writes numbers and dates: their habit. The words around them are in the app's language |
| **Sentence** | What the code says in English, written out in `e.say`, `e.fill` or `e.count`: a translation is found by it |
| **Words file** | `words/<lang>.json`: the sentences of an app or a package in one other language |
| **Engine** | `pkg/ui`: layout, text, input, springs, painting, screen readers |
| **Move** | Something the engine carries to its place by itself, without `draw`: a spring, a slide, a turn |
| **Behavior** | What a component does, without how it looks |
| **Overlay** | What lies over the page for a while: sheet, alert, dialog, menu. One behavior for all: opening, leaving, where it hangs, how it is dismissed, focus |
| **Token** | A color, size, corner, font or spring with a name. The look is all of them together |
| **Component** | A behavior and tokens put together: what an app uses |
| **Plugin** | Something an app can add: a feature of the device such as the camera, somebody's service, or components. One folder with its declaration, its Blood side, one adapter for each platform and one for tests. Those in `pkg/plugins` are ours and can do nothing that a stranger's cannot |
| **Declaration** | A plugin's calls and events, written once as two Blood enums. The typed side for each platform is made from it |
| **Here** | Whether this device can do something, and if not why: `native.Here`, answering `here()` |
| **Access** | Whether the app may do it: `native.Access`, answering `access()` and `ask()`. `ask` is what asks the person |
| **Host contract** | The numbers a host and Blood share: kinds of events, flags, roles. Written once in Blood, made for the hosts |
