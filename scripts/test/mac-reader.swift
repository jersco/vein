// What a Mac app tells a screen reader, read from outside as VoiceOver reads it, and used as it uses it. From BloodApp:
//   ./vein build gallery mac && swift scripts/test/mac-reader.swift build/mac/Gallery.app
// The app starts behind the others and is closed at the end. The process that runs this needs Accessibility permission.
// VoiceOver is not turned on and nothing of the Mac is changed. The words are those the reader tests see on the same pages.
import AppKit
import ApplicationServices

func get(_ e: AXUIElement, _ name: String) -> AnyObject? {
    var value: AnyObject?
    return AXUIElementCopyAttributeValue(e, name as CFString, &value) == .success ? value : nil
}
func text(_ e: AXUIElement, _ name: String) -> String { get(e, name) as? String ?? (get(e, name) as? NSNumber)?.stringValue ?? "" }
func flag(_ e: AXUIElement, _ name: String) -> Bool { (get(e, name) as? NSNumber)?.boolValue ?? false }
func actions(_ e: AXUIElement) -> [String] {
    var names: CFArray?
    return AXUIElementCopyActionNames(e, &names) == .success ? names as? [String] ?? [] : []
}

/// One thing of the tree: "button Large", with what else a reader would say of it.
struct Thing {
    let element: AXUIElement
    var role: String {
        switch text(element, "AXRole") {
        case "AXButton": return "button"
        case "AXHeading": return "heading"
        case "AXStaticText": return "text"
        case "AXCheckBox": return "switch"
        case "AXSlider": return "slider"
        case "AXTextField": return "field"
        case "AXTextArea": return "area"
        case let other: return other
        }
    }
    var words: String { text(element, "AXDescription") }
    var value: String { text(element, "AXValue") }
    var said: String { "\(role) \(words)" }
}

guard CommandLine.arguments.count == 2 else { print("mac-reader.swift APP"); exit(2) }
let bundle = URL(fileURLWithPath: CommandLine.arguments[1]).standardizedFileURL
guard AXIsProcessTrusted() else { print("✗ mac-reader: this process has no Accessibility permission, so nothing was read"); exit(1) }

let behind = NSWorkspace.OpenConfiguration()
behind.activates = false
behind.createsNewApplicationInstance = true
var app: NSRunningApplication?
NSWorkspace.shared.openApplication(at: bundle, configuration: behind) { running, error in
    if let error { print("✗ mac-reader: \(error.localizedDescription)"); exit(1) }
    app = running
}

/// Waits, with the run loop turning, until `done` or ten seconds are over.
@discardableResult func wait(_ done: () -> Bool) -> Bool {
    let end = Date().addingTimeInterval(10)
    while !done() {
        if Date() > end { return false }
        RunLoop.current.run(until: Date().addingTimeInterval(0.1))
    }
    return true
}
guard wait({ app != nil }), let app else { print("✗ mac-reader: the app did not start"); exit(1) }
let pid = app.processIdentifier
let root = AXUIElementCreateApplication(pid)

func walk(_ e: AXUIElement, _ into: inout [Thing]) {
    into.append(Thing(element: e))
    for child in get(e, "AXChildren") as? [AXUIElement] ?? [] { walk(child, &into) }
}
func tree() -> [Thing] {
    var all: [Thing] = []
    for window in get(root, "AXWindows") as? [AXUIElement] ?? [] { walk(window, &all) }
    return all
}
func thing(_ said: String) -> Thing? { tree().first { $0.said == said } }

func fail(_ what: String) -> Never {
    print("✗ mac-reader: \(what)")
    // Without a window there is nothing to read: whose fault that is.
    var windows: AnyObject?
    let asked = AXUIElementCopyAttributeValue(root, "AXWindows" as CFString, &windows)
    if (windows as? [AXUIElement] ?? []).isEmpty {
        let shown = (CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []).filter { $0[kCGWindowOwnerPID as String] as? pid_t == pid }
        print("    It has no window to read: error \(asked.rawValue), \(app.isTerminated ? "the app has stopped" : "the app runs"), started: \(app.isFinishedLaunching), \(shown.count) windows to the system")
    }
    for t in tree() { print("    \(t.said)" + (t.value.isEmpty ? "" : " = \(t.value.prefix(60))")) }
    app.forceTerminate()
    exit(1)
}
func check(_ what: String, _ done: () -> Bool) { if wait(done) { print("✓ \(what)") } else { fail(what) } }

/// The page has these, in this order, with other things between them or not.
func says(_ page: String, _ expected: [String]) {
    var missing = ""
    let found = wait {
        var rest = tree().map(\.said)[...]
        for one in expected {
            guard let at = rest.firstIndex(of: one) else { missing = one; return false }
            rest = rest[(at + 1)...]
        }
        return true
    }
    if found { print("✓ \(page): \(expected.count) things, said as on an iPhone") } else { fail("\(page) does not say “\(missing)” where it should") }
}

/// Does what a reader does to the thing: "AXPress", "AXIncrement".
func act(_ said: String, _ action: String = "AXPress") {
    guard wait({ thing(said) != nil }), let t = thing(said) else { fail("there is no \(said)") }
    let done = AXUIElementPerformAction(t.element, action as CFString)
    if done != .success { fail("\(action) on \(said): error \(done.rawValue)") }
}
func open(_ link: String) {
    NSWorkspace.shared.open([URL(string: link)!], withApplicationAt: bundle, configuration: {
        let c = NSWorkspace.OpenConfiguration()
        c.activates = false
        return c
    }())
}
func type(_ words: String) {
    for unit in words.utf16 {
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: down)!
            var one = unit
            event.keyboardSetUnicodeString(stringLength: 1, unicodeString: &one)
            event.postToPid(pid)
            usleep(20000)
        }
    }
}
/// A key of a keyboard, to the app alone.
func key(_ code: CGKeyCode) {
    for down in [true, false] {
        CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!.postToPid(pid)
        usleep(20000)
    }
}
/// Where the caret is, or what is selected.
func selected(_ e: AXUIElement) -> (Int, Int) {
    var range = CFRange()
    guard let value = get(e, "AXSelectedTextRange") else { return (-1, -1) }
    AXValueGetValue(value as! AXValue, .cfRange, &range)
    return (range.location, range.length)
}

// Nothing has asked the app yet, and it makes nothing of its tree before something does. A reader that comes late is told
// the page as it is now, not as it was.
RunLoop.current.run(until: Date().addingTimeInterval(3))
open("bloodgallery://lists/Table")
RunLoop.current.run(until: Date().addingTimeInterval(2))
check("a reader that comes late is told the page as it is now") { thing("heading Table") != nil }

// Controls. A tab pressed twice goes to its first page, whatever was saved.
guard wait({ thing("button Controls") != nil }) else { fail("no tree: the app shows no tab bar") }
act("button Controls")
act("button Controls")
says("Controls", ["heading Controls", "heading Buttons", "button Prominent", "button Bordered", "button Plain", "button Delete",
    "button Disabled", "button Large", "text Taps", "heading Values", "switch Wi-Fi", "switch Bluetooth", "slider Volume",
    "button Day", "button Week", "button Month"])
check("Disabled is not to be pressed") { thing("button Disabled").map { !flag($0.element, "AXEnabled") } ?? false }
check("one of Day, Week and Month is selected") { ["Day", "Week", "Month"].filter { thing("button \($0)").map { flag($0.element, "AXSelected") } ?? false }.count == 1 }

func taps() -> Int? {
    let all = tree()
    guard let at = all.firstIndex(where: { $0.said == "text Taps" }), at + 1 < all.count else { return nil }
    return Int(all[at + 1].words)
}
guard let before = taps() else { fail("no number beside Taps") }
act("button Large")
check("a press on Large counts a tap") { taps() == before + 1 }

let wifi = thing("switch Wi-Fi")?.value ?? ""
check("Wi-Fi says on or off") { wifi == "0" || wifi == "1" }
act("switch Wi-Fi")
check("a press turns Wi-Fi over") { thing("switch Wi-Fi")?.value == (wifi == "1" ? "0" : "1") }
act("switch Wi-Fi")

func volume() -> Int? { thing("slider Volume").flatMap { Int($0.value.dropLast()) } }
guard let loud = volume() else { fail("Volume says no percentage") }
let way = loud < 100 ? ("AXIncrement", 1) : ("AXDecrement", -1)
act("slider Volume", way.0)
check("the slider moves by a step") { volume().map { ($0 - loud) * way.1 > 0 } ?? false }

// Lists, and its search field.
act("button Lists")
act("button Lists")
says("Lists", ["heading Lists", "field Search fruit", "button Scan a barcode", "heading Navigation", "button Pictures",
    "button 100,000 rows", "button A wall", "button A shader", "button General", "button Privacy, 3", "text Inbox", "text 12"])
// Only what is on the screen is in the tree, so a reader gets further by asking for a page.
func height(_ said: String) -> CGFloat? {
    guard let t = thing(said), let value = get(t.element, "AXPosition") else { return nil }
    var at = CGPoint.zero
    AXValueGetValue(value as! AXValue, .cgPoint, &at)
    return at.y
}
guard let top = height("button Pictures") else { fail("Pictures is nowhere") }
act("button Pictures", "AXScrollDownByPage")
check("a page down scrolls") { (height("button Pictures") ?? -.infinity) < top - 100 }
if let shown = tree().first(where: { $0.role == "button" && $0.words == "Order" }) { AXUIElementPerformAction(shown.element, "AXScrollUpByPage" as CFString) }
check("and a page up comes back") { height("button Pictures").map { abs($0 - top) < 2 } ?? false }
act("field Search fruit")
RunLoop.current.run(until: Date().addingTimeInterval(1))
type("pear")
check("the field typed in says its words") { thing("field Search fruit")?.value == "pear" }
check("and has the reader's focus") { thing("field Search fruit").map { flag($0.element, "AXFocused") } ?? false }
check("and says where the caret is") { thing("field Search fruit").map { selected($0.element) == (4, 0) } ?? false }
var two = CFRange(location: 0, length: 2)
if let field = thing("field Search fruit") { AXUIElementSetAttributeValue(field.element, "AXSelectedTextRange" as CFString, AXValueCreate(.cfRange, &two)!) }
check("a reader selects in it") { thing("field Search fruit").map { text($0.element, "AXSelectedText") == "pe" } ?? false }
type("x")
check("and typing replaces what was selected") { thing("field Search fruit")?.value == "xar" }

// Table.
open("bloodgallery://lists/Table")
let row = "Client: Northwind Traders, Amount: 525.04, Due: Jul 6, State: Late, Contact: Ada Okafor, Number: INV-4001"
says("Table", ["button Back", "heading Table", "button Sideways", "button List", "button Select all", "button Client", "button Amount",
    "button \(row)", "button Select Northwind Traders"])

// What a row offers, and what a page says of its own accord.
open("bloodgallery://lists/Mail")
check("a mail offers to be read, deleted and flagged") {
    tree().contains { t in
        let offers = actions(t.element)
        return ["Read", "Delete", "Flag"].allSatisfy { name in offers.contains { $0.hasPrefix("Name:\(name)\n") } }
    }
}

// Keys come to the app while nothing is typed in.
act("button Overlays")
act("button Overlays")
act("button Show sheet")
check("a sheet opens") { thing("heading New Task") != nil }
RunLoop.current.run(until: Date().addingTimeInterval(1))
key(53) // Escape
check("and the Escape key closes it") { thing("heading New Task") == nil }

var heard: [String] = []
var observer: AXObserver?
AXObserverCreateWithInfoCallback(pid, { _, _, _, info, into in
    if let words = (info as? [String: Any])?["AXAnnouncementKey"] as? String { into!.assumingMemoryBound(to: [String].self).pointee.append(words) }
}, &observer)
open("bloodgallery://lists/Questions")
guard wait({ thing("heading Questions") != nil }) else { fail("the Questions page did not open") }
withUnsafeMutablePointer(to: &heard) { into in
    AXObserverAddNotification(observer!, root, "AXAnnouncementRequested" as CFString, into)
    CFRunLoopAddSource(CFRunLoopGetCurrent(), AXObserverGetRunLoopSource(observer!), .defaultMode)
    act("button Walk through them")
    check("a step is announced") { into.pointee.contains { $0.hasPrefix("Step 1 of 3") } }
}

app.forceTerminate()
print("✓ mac-reader: all passed")
