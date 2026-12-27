#import <CoreText/CoreText.h>
#import "BloodViewController.h"
#import "BloodApp.h"
#import "BloodReload.h"
#import "../../../native/ios/BloodHost.h"
#import "../../mac/ui_abi.h"
#import <QuartzCore/CAMetalLayer.h>
#include "BloodWork.inc"
#include "BloodStart.inc"

// HostEvent on the wire: points in sixteenths, time in monotonic ns.
enum { Tick = 1, Resize, Move, Down, Up, Scroll, Key };
// `ui.engine.EV_MODS` and `EV_KEY_UP`: the modifiers held changed, and a key came up.
enum { Mods = 14, KeyUp = 18 };
// `Moved`: the finger did more than tap.
enum { WantsFrame = 1, WantsKeyboard = 2, Snapshot = 4, Moved = 8, TookKey = 16, FeelsTick = 64, FeelsKnock = 128, HasBack = 1 << 24, FormGone = 1 << 29 };
@class BloodForm, BloodAsked, BloodField;
// An EV_PAN of Blood's gesture.blood, and its phases.
// Raw touches, which `ui.touch` in Blood makes presses, scrolls and pans of: see there for what the numbers mean.
enum { Pinch = 263, RawTouch = 264, Wheel = 265, SecondFinger = 1 << 8 };
enum { DownPhase, MovePhase, UpPhase, CancelPhase, HoverPhase, MouseBit = 8, Taken = 16, OtherButton = 32, MiddleButton = 64 };
enum { Notched = 1, Phased = 2, Begins = 4, Ends = 8 };
// `ui.touch.HELD`: Ctrl or Command down with a wheel.
enum { Held = 1 << 27 };
// `native.EV_WAKE`.
enum { Woken = 270 };
// `ui.EV_AWAY`.
enum { Away = 272 };
// `ui.EV_ADDRESS`, and `ui.AT_LINK` for what kind it is.
enum { Address = 267, AtLink = 4 };

#if BLOOD_SHARE
// The share screen is an extension, which has no UIApplication and is on screen for as long as it runs.
#define BLOOD_APP_STATE UIApplicationStateActive
#else
#define BLOOD_APP_STATE UIApplication.sharedApplication.applicationState
#endif

// The code built into the app, until a reload replaces it.
static BloodCode code = { blood_ios_open, blood_ios_close, blood_ios_event, blood_ios_snapshot, blood_ios_adopt,
#if BLOOD_RELOAD
    blood_hot_state, blood_hot_trap
#endif
};
@interface BloodSurface : UIView <UITextFieldDelegate>
- (void)fresh:(uint32_t)slot width:(uint32_t)w height:(uint32_t)h;
- (void)forget:(uint32_t)slot;
- (void)drew;
- (void)taken:(uint32_t)phase at:(CGPoint)p;
- (uint64_t)seenAt;
@property(nonatomic) uint64_t handle;
// The focused Blood field after the last frame, and the field the input session mirrors.
@property(nonatomic) uint64_t field, mirrored;
@property(nonatomic) NSString *fieldText;
// The inputs the last frame told of: the focused field's and its form's.
@property(nonatomic) NSArray<BloodAsked *> *fields;
@property(nonatomic) BloodForm *form;
@property(nonatomic, copy) void (^trapped)(NSString *);
@property(nonatomic) NSRange fieldSelection;
@property(nonatomic) BOOL mirroring;
// The keyboard was put away over a field that keeps its focus. A tap, or another field, brings it back.
@property(nonatomic) BOOL away;
@property(nonatomic) UiMetal *renderer;
@property(nonatomic) NSURL *snapshotURL;
@property(nonatomic) CADisplayLink *link;
@property(nonatomic) BOOL together; // This frame goes on screen with what UIKit moves.
@property(nonatomic) UITextField *input;
- (void)focusField:(uint64_t)node;
- (void)pressReturn:(BOOL)away;
@property(nonatomic) NSUInteger editorBytes;
@property(nonatomic) NSDictionary<NSNumber *, UIAccessibilityElement *> *elements;
/// The number of the last move of VoiceOver's cursor the app asked for, see pkg/ui/ext/a11y_take.blood.
@property(nonatomic) unsigned turn;
// A press that waits until the touch turns out not to be a scroll.
@property(nonatomic) BOOL held;
@property(nonatomic, weak) UITouch *finger;
@property(nonatomic, weak) UITouch *other; // a second one beside it
@property(nonatomic) uint32_t keys;        // held as they moved, where `ui.touch.KEYS` puts them
@property(nonatomic) BOOL suspended, stops, retry, inFlight;
@property(nonatomic) CGSize size;
// Its top is the keyboard's top. `covered` is how much of the bottom the keyboard hides in this frame, or 0 when that is
// no more than a tab bar, and `following` is until when the keyboard moves.
@property(nonatomic) UIView *edge;
@property(nonatomic) CGFloat covered;
@property(nonatomic) CFTimeInterval following;
@property(nonatomic) BOOL leaving;
@property(nonatomic) CGFloat scale;
// In a refresh, when the screen shows it, and the last time given to Blood.
@property(nonatomic) CFTimeInterval shows;
@property(nonatomic) uint64_t stamp;
@property(nonatomic) NSTimeInterval touched;
// When the last tick was, or 0 when it asked for no other. `BLOOD_TIMES` counts the refreshes in between.
@property(nonatomic) NSTimeInterval ticked;
// The pointer is a mouse's or a trackpad's.
@property(nonatomic) BOOL mouse;
// The finger's own time of the raw touch being sent, or 0, and what the last event was answered.
@property(nonatomic) uint64_t own;
@property(nonatomic) uint32_t asked;
@property(nonatomic) UISelectionFeedbackGenerator *ticks;
@property(nonatomic) UIImpactFeedbackGenerator *knocks;
- (BOOL)send:(uint32_t)kind mods:(uint32_t)mods a:(int32_t)a b:(int32_t)b text:(NSData *)text;
/// Whether what was last said to be held over the app would be taken (`BloodDrop.inc`).
- (BOOL)takesDrop;
// A link from outside that the app has not had yet.
@property(nonatomic) NSData *opened;
- (void)tellOpened;
// The screen that says Blood stopped. While it is there this run is never called again: nothing in it can be trusted.
@property(nonatomic) UIView *screen;
@end

#include "BloodFill.inc"
#include "BloodStopped.inc"
#include "BloodSaved.inc"

#include "BloodElement.inc"

// Active synchronous borrows keyed by Blood handle (main thread only).
// Never interpret a Blood integer as a native pointer.
static NSMapTable<NSNumber *, BloodSurface *> *activeSurfaces(void) {
    static NSMapTable<NSNumber *, BloodSurface *> *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        table = [NSMapTable strongToWeakObjectsMapTable];
    });
    return table;
}

static BloodSurface *surface(uint64_t h) {
    if (!h || !NSThread.isMainThread) return nil;
    BloodSurface *s = [activeSurfaces() objectForKey:@(h)];
    return s && s.inFlight && s.handle == h ? s : nil;
}

float blood_ui_measure_text(uint64_t h, const uint8_t *p, uint64_t n, float pt, uint64_t weight,
                            const uint8_t *family, uint64_t len) {
    return ui_metal_measure_text(surface(h).renderer, p, n, pt, (uint32_t)weight, family, len);
}

uint64_t blood_ui_font_metrics(uint64_t h, float size_pt, uint64_t face, float *out, uint64_t out_cap) {
    BloodSurface *s = surface(h);
    if (!s || !s.renderer || !out || out_cap < 4u || face > UINT32_MAX) return 0;
    float m[4] = { 0 };
    if (!ui_metal_font_metrics(s.renderer, size_pt, (uint32_t)face, m)) return 0;
    memcpy(out, m, sizeof m);
    return 4;
}

uint64_t blood_ui_toggle_fullscreen(uint64_t h) { (void)h; return 0; }

uint64_t blood_ui_present_frame(uint64_t h, const QuadInst *q, uint64_t nq, const TriInst *tri, uint64_t nt,
    const IconRun *icons, uint64_t ni, const TextRun *runs, uint64_t nr, const uint8_t *bytes, uint64_t nb,
    const StrokeInst *lines, uint64_t nl, const ImageInst *images, uint64_t nm, const ClipRect *clips, uint64_t nc,
    uint64_t flags, uint64_t sidebar) {
    BloodSurface *s = surface(h);
    // Known PresentArgs.flags: active 0x1, frame kind 0x6, offscreen 0x8, sync tx 0x10, work done 0xF00 (work.blood).
    const uint64_t known_flags = 1uLL | 6uLL | (uint64_t)UI_PRESENT_OFFSCREEN | (uint64_t)UI_PRESENT_SYNC_TX | 0xF00uLL;
    if (!s || (flags & ~known_flags) != 0uLL || sidebar || (nq | nt | ni | nr | nl | nc) > UINT32_MAX) return 0;
    bool offscreen = (flags & UI_PRESENT_OFFSCREEN) != 0uLL;
    // UIKit's own views move with the transaction, a refresh after a frame of Metal's by itself: with such a view on
    // screen the two go up together.
    bool sync_tx = ((flags & UI_PRESENT_SYNC_TX) != 0uLL || s.together) && [NSThread isMainThread];
    // Extend a solid root behind the safe area.
    if (!offscreen && nq && q[0].fill[3] == 1 && q[0].rect[2] >= s.size.width && q[0].rect[3] >= s.size.height) {
        CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        CGFloat rgba[] = {q[0].fill[0], q[0].fill[1], q[0].fill[2], 1};
        CGColorRef color = CGColorCreate(space, rgba);
        s.superview.backgroundColor = [UIColor colorWithCGColor:color];
        CGColorRelease(color);
        CGColorSpaceRelease(space);
    }
    [s drew];
    if (!offscreen) BENCH_WORK(flags);
    uint64_t dropped = ui_metal_dropped_frames(s.renderer);
    uint64_t us = ui_metal_render_frame(s.renderer, q, (uint32_t)nq, tri, (uint32_t)nt, icons, (uint32_t)ni,
        runs, (uint32_t)nr, bytes, nb, lines, (uint32_t)nl, images, (uint32_t)nm, clips, (uint32_t)nc,
        0, (sync_tx ? UI_METAL_FRAME_SYNC : 0u) | (offscreen ? UI_METAL_FRAME_OFFSCREEN : 0u));
    blood_drawing += us / 1000.0;
    if (sync_tx) ui_metal_trace_sync_tx(s.renderer, 8u, false, 0uLL);
    s.retry = ui_metal_dropped_frames(s.renderer) != dropped;
    return us;
}

// `op` 4 and 5 of ui_metal_door, with the file read (ext/mac/metal_door.inc): `len` is 0 for one that is not there.
uint64_t ui_metal_door_file(UiMetal *m, uint32_t op, uint64_t id, const char *name, const uint8_t *data, uint64_t len);

uint64_t blood_ui_door(uint64_t h, uint64_t op, uint64_t id, const uint8_t *data, uint64_t len) {
    BloodSurface *s = surface(h);
    if (!s) return 0;
    uint64_t saving = NSProcessInfo.processInfo.lowPowerModeEnabled ? 1uLL << 63 : 0uLL;
    if (op != 4 && op != 5) return ui_metal_door(s.renderer, (uint32_t)op, id, data, len) | saving;
    // A file of assets/ is read here, in the frame that first names it, and mapped rather than copied where it can be.
    NSString *name = [[NSString alloc] initWithBytes:data length:len encoding:NSUTF8StringEncoding] ?: @"";
    NSData *file = [NSData dataWithContentsOfURL:blood_asset_url(name) options:NSDataReadingMappedIfSafe error:nil];
    return ui_metal_door_file(s.renderer, (uint32_t)op, id, name.UTF8String, file.bytes, file.length) | saving;
}

static NSString *span(const uint8_t *p, uint64_t n, uint32_t start, uint32_t size) {
    if (!size || start > n || size > n - start) return nil;
    return [[NSString alloc] initWithBytes:p + start length:size encoding:NSUTF8StringEncoding];
}

uint64_t blood_ui_a11y_update(uint64_t h, const UiA11yNode *nodes, uint64_t count,
    const uint64_t *removed, uint64_t removedCount, const uint8_t *p, uint64_t n, uint64_t focus, uint64_t focusChanged) {
    (void)removed; (void)focus; (void)focusChanged;
    BloodSurface *s = surface(h);
    // ui.ios.Surface.frame submits the full clipped visible() snapshot, so removed IDs are already absent from nodes.
    if (!s || count > UINT32_MAX || (count && !nodes) || (removedCount && !removed) || (n && !p)) return 0;
    // After the tree come the inputs: the focused field's and its form's.
    BOOL editor = count && nodes[0].way == UINT32_MAX;
    s.field = 0;
    s.fieldText = nil;
    if (editor) {
        NSMutableArray<BloodAsked *> *asked = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
        for (uint64_t i = 0; i < count; i++) {
            BloodAsked *a = [BloodAsked new];
            a.node = nodes[i].id;
            a.frame = CGRectMake(nodes[i].x, nodes[i].y, nodes[i].w, nodes[i].h);
            a.text = span(p, n, nodes[i].value_at, nodes[i].value_len) ?: @"";
            a.label = span(p, n, nodes[i].label_at, nodes[i].label_len) ?: @"";
            a.keys = nodes[i].extra;
            [asked addObject:a];
            if (a.keys & 32768) { s.field = a.node; s.fieldText = a.text; }
        }
        s.fields = asked;
        return 1;
    }
    NSArray *prevOrdered = s.accessibilityElements;
    BOOL layoutChanged = prevOrdered == nil && count > 0;
    NSMutableArray *ordered = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
    NSMutableDictionary *next = [NSMutableDictionary dictionaryWithCapacity:(NSUInteger)count];
    BloodElement *to = nil;
    // What the element last made can do by name: its actions follow it.
    BloodElement *last = nil;
    NSMutableArray<UIAccessibilityCustomAction *> *offers = nil;
    for (uint64_t i = 0; i < count; i++) {
        const UiA11yNode *node = &nodes[i];
        if (node->role == UI_A11Y_ROLE_ACTION) {
            if (node->parent != last.node) continue;
            uint64_t acts = node->id;
            __weak BloodElement *on = last;
            [offers addObject:[[UIAccessibilityCustomAction alloc] initWithName:span(p, n, node->label_at, node->label_len) ?: @""
                actionHandler:^BOOL(UIAccessibilityCustomAction *action) { return [on press:acts]; }]];
            last.accessibilityCustomActions = offers;
            if (node->way) { last.outWay = node->way; last.outNode = acts; }
            continue;
        }
        NSNumber *key = @(node->id);
        BloodElement *existing = (BloodElement *)s.elements[key];
        BloodElement *e = existing ?: [[BloodElement alloc] initWithAccessibilityContainer:s];
        CGRect frame = CGRectMake(node->x, node->y, node->w, node->h);
        e.accessibilityCustomActions = nil;
        e.outWay = 0;
        last = e;
        offers = [NSMutableArray array];
        if (!layoutChanged && (!existing || ordered.count >= prevOrdered.count || prevOrdered[ordered.count] != e ||
            !CGRectEqualToRect(e.accessibilityFrameInContainerSpace, frame))) {
            layoutChanged = YES;
        }
        e.node = node->id;
        e.accessibilityLabel = span(p, n, node->label_at, node->label_len);
        e.accessibilityValue = span(p, n, node->value_at, node->value_len);
        // A field is to VoiceOver what its own input is, a secure one only if it is. One without is what the spare is.
        e.accessibilityTraits = a11yTraitsForNode(node, node->role == UI_A11Y_ROLE_TEXT_FIELD ? ([s.form inputOf:node->id] ?: s.form.spare).accessibilityTraits : 0);
        e.field = node->role == UI_A11Y_ROLE_TEXT_FIELD;
        e.way = node->way;
        e.pressable = node->role == UI_A11Y_ROLE_BUTTON || node->role == UI_A11Y_ROLE_SWITCH || node->role == UI_A11Y_ROLE_TEXT_FIELD || node->role >= UI_A11Y_ROLE_RADIO;
        e.onTop = (node->flags & UI_A11Y_FLAG_ON_TOP) != 0;
        // What can open says whether it is, from iOS 18 on.
        if (@available(iOS 18.0, *)) {
            e.accessibilityExpandedStatus = (node->extra & 3) == 2 ? UIAccessibilityExpandedStatusExpanded
                : (node->extra & 3) == 1 ? UIAccessibilityExpandedStatusCollapsed : UIAccessibilityExpandedStatusUnsupported;
        }
        e.accessibilityFrameInContainerSpace = frame;
        next[key] = e;
        [ordered addObject:e];
        // A sheet or a menu came up or went.
        unsigned turn = node->extra >> 8;
        if (turn && turn != s.turn) { s.turn = turn; to = e; }
    }
    layoutChanged = layoutChanged || prevOrdered.count != ordered.count;
    s.elements = next;
    s.accessibilityElements = ordered;
    if (layoutChanged || to) {
        // With an element, VoiceOver moves there.
        UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, to);
    }
    return 1;
}

uint64_t blood_ui_a11y_announce(uint64_t h, const uint8_t *p, uint64_t n, uint64_t polite) {
    BloodSurface *s = surface(h);
    if (!s || !p || !n || n > UINT32_MAX) return 0;
    NSString *msg = span(p, n, 0, (uint32_t)n);
    if (!msg.length) return 0;
    // Kind 2 is for whoever is building the app.
    if (polite == 2) { NSLog(@"Blood: %@", msg); return 1; }
    NSAttributedString *attr = [[NSAttributedString alloc]
        initWithString:msg
            attributes:@{UIAccessibilitySpeechAttributeQueueAnnouncement: @(polite != 0)}];
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, attr);
    return 1;
}

uint64_t blood_ui_set_ime_cursor(uint64_t h, const UiImeCursor *cursor, uint64_t count) {
    BloodSurface *s = surface(h);
    if (!s || count != 1 || !cursor) return 0;
    s.fieldSelection = NSMakeRange(cursor->sel_start, cursor->sel_end - cursor->sel_start);
    return 1;
}

// ui.ios.EV_SELECT, ui.ios.EV_TRAITS, native.EV_NATIVE, ui.ios.EV_PICTURE and ui.ios.EV_FAMILY
enum { Select = 256, Traits = 257, Native = 258, Picture = 259, Family = 262 };
enum { Later = 0x10000 }; // ui.ios.LATER

// The Swift half, in pkg/native/ios. It starts over whenever Blood's side does.
extern double blood_waited_for_screen;
static int blood_refreshes, blood_missed;
extern void blood_native_start(uint64_t host);

double blood_native_now(void) { return NSDate.date.timeIntervalSince1970; }
double blood_native_zone(void) { return NSTimeZone.localTimeZone.secondsFromGMT; }
uint32_t blood_native_over(void) { return 1; }

static BloodSurface *__weak shown;
#include "BloodLocale.inc"

UIView *blood_native_surface(void) { return shown; }
void blood_native_drag(uint32_t phase, CGPoint at) { [shown taken:phase at:at]; }
extern bool blood_native_covers(double x, double y);
extern bool blood_native_shows(void);

bool blood_native_deliver(uint64_t host, uint64_t id, const uint8_t *packet, size_t size) {
    BloodSurface *s = shown;
    if (!s || s.handle != host) return false;
    return [s send:Native mods:Later a:(int32_t)id b:(int32_t)(id >> 32) text:[NSData dataWithBytesNoCopy:(void *)packet length:size freeWhenDone:NO]];
}

bool blood_native_picture(uint64_t host, uint32_t slot, uint32_t width, uint32_t height, const uint8_t *pixels) {
    BloodSurface *s = shown;
    if (!s || s.handle != host || !s.renderer) return false;
    [s forget:slot];
    if (!pixels) { ui_metal_release_image(s.renderer, slot); return true; }
    return ui_metal_upload_image(s.renderer, slot, pixels, (uint64_t)width * height * 4, width, height) == slot;
}

bool blood_native_pictured(uint64_t host, uint32_t slot, int32_t width, int32_t height) {
    BloodSurface *s = shown;
    return s && s.handle == host && [s send:Picture mods:slot a:width b:height text:nil];
}

bool blood_native_frame(uint64_t host, uint32_t slot, CVPixelBufferRef frame) {
    BloodSurface *s = shown;
    if (!s || s.handle != host || !s.renderer || !ui_metal_set_frame(s.renderer, slot, frame)) return false;
    [s fresh:slot width:(uint32_t)CVPixelBufferGetWidth(frame) height:(uint32_t)CVPixelBufferGetHeight(frame)];
    return true;
}

static int32_t fixed(CGFloat x) { return (int32_t)lrint(x * 16); }

// The app with no view, for what starts it in the background: a push or a task that came due. The view takes it over.
static uint64_t unseen;
extern void blood_native_adopt(uint64_t host);

uint64_t blood_native_unseen(void) {
    BloodSurface *s = shown;
    if (s.handle) return s.handle;
    if (!unseen) {
        NSData *data = readSaved(BloodStateURL());
        stop_told = false;
        unseen = code.open(data.bytes, data.length);
        if (!unseen) NSLog(@"Cannot open Blood snapshot: %s", stopped() ?: "it makes no sense");
    }
    return unseen;
}

// An answer or event for an app that may not be on screen: `update` runs and nothing is drawn.
// 0: it cannot take it now. 1: done with it. 2: it asked the phone for more.
int blood_native_wake(uint64_t host, uint64_t id, const uint8_t *packet, size_t size) {
    BloodSurface *s = shown;
    uint64_t handle = s.handle ?: unseen;
    if (!handle || handle != host || s.inFlight || !NSThread.isMainThread) return 0;
    if (s.screen) return 1;
    s.inFlight = YES;
    uint32_t requests = (uint32_t)code.event(handle, Woken, 0, (int32_t)id, (int32_t)(id >> 32), s ? [s seenAt] : (uint64_t)(CACurrentMediaTime() * 1e9), false, packet, size);
    s.inFlight = NO;
    __weak BloodSurface *view = s;
    BOOL viewed = s != nil;
    void (^drop)(void) = ^{
        // With no view the run is dropped, and the view that comes opens another from what was saved.
        [view broke];
#if !BLOOD_RELOAD
        if (!viewed) unseen = 0;
#endif
    };
    if (stopped()) { drop(); return 1; }
    if (requests & Snapshot) {
        changedSaved(handle, s.snapshotURL ?: BloodStateURL(), drop);
        // An app woken with nothing on screen is stopped again when it has answered.
        if (BLOOD_APP_STATE != UIApplicationStateActive) finishSaved();
        // It may have stopped while it was asked for what to keep.
        if (stopped()) return 1;
    }
    return requests & 1 ? 2 : 1;
}

#if BLOOD_BENCH
@interface BloodSurface (Bench)
- (void)again;
@end
#include "BloodBench.inc"
#endif

#if TARGET_OS_MACCATALYST
// The Mac says whether VoiceOver is on in AppKit's workspace, which a Catalyst app reaches by name.
static id mac_workspace(void) { return [NSClassFromString(@"NSWorkspace") valueForKey:@"sharedWorkspace"]; }
// And AppKit's `NSEvent`, for the modifiers: see `hearModifiers`.
@protocol BloodEvents
+ (id)addLocalMonitorForEventsMatchingMask:(unsigned long long)mask handler:(id (^)(id))handler;
+ (void)removeMonitor:(id)monitor;
@end
#endif

// What the refresh timer calls in the view's place: it keeps what it calls. An extension takes a closed card's window
// down without telling the views in it, and its process stays for the next share, so each card's view, with the app and
// all it draws with, would stay too. `dealloc` stops the timer.
@interface BloodTicks : NSObject { @public __weak id view; }
@end
@implementation BloodTicks
- (id)forwardingTargetForSelector:(SEL)selector { return view; }
@end

@implementation BloodSurface {
    NSMutableDictionary<NSNumber *, NSNumber *> *_live; // the size of each moving picture, as Blood knows it
    NSMutableDictionary<NSNumber *, NSNumber *> *_grew; // and as it is now, where that differs
    uint32_t _fresh;           // a slot with a frame that is not on screen yet
    NSTimer *_due;             // wakes the screen's refreshes for the app's next timer
#if TARGET_OS_MACCATALYST
    BOOL _waited;              // the first picture has waited for what the window's buttons cover
    id _modifiers;             // AppKit's word of the modifiers, until the view goes
#endif
}
+ (Class)layerClass { return CAMetalLayer.class; }
- (BOOL)canBecomeFirstResponder { return YES; }
// A touch on a native view goes through the hole to it.
// What lies on top comes last (a tab bar covers the list below it), except what says it is on top and is read first.
- (id)accessibilityHitTest:(CGPoint)p withEvent:(UIEvent *)event {
    if (blood_native_covers(p.x, p.y)) return [super accessibilityHitTest:p withEvent:event];
    for (int top = 1; top >= 0; top--)
        for (BloodElement *e in self.accessibilityElements.reverseObjectEnumerator)
            if (e.onTop == (top == 1) && CGRectContainsPoint(e.accessibilityFrameInContainerSpace, p)) return e;
    return nil;
}
// VoiceOver's two-finger scrub leaves as Android's Back does: by what closes the thing on top, or else by the page's
// way back (`View.way_out`). With neither, as over a layer that is kept, it is left to the system.
- (BOOL)accessibilityPerformEscape {
    if (_asked & HasBack) return [self send:Key mods:0 a:UI_KEY_BACK b:0 text:nil];
    for (uint32_t way = 1; way <= 2; way++)
        for (BloodElement *e in self.accessibilityElements.reverseObjectEnumerator) {
            if (e.pressable && e.way == way
                && !(e.accessibilityTraits & UIAccessibilityTraitNotEnabled)) return [e accessibilityActivate];
            if (e.outWay == way) return [e press:e.outNode];
        }
    return NO;
}
// Whether something to press is there, by what a screen reader is told.
- (BOOL)pressableAt:(CGPoint)p {
    for (BloodElement *e in self.accessibilityElements)
        if (e.pressable && CGRectContainsPoint(e.accessibilityFrameInContainerSpace, p)) return YES;
    return NO;
}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)event { return [super pointInside:p withEvent:event] && !blood_native_covers(p.x, p.y); }

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    // While the phone turns the view changes size, and the last frame would be stretched to fit.
    self.contentMode = UIViewContentModeTopLeft;
    self.multipleTouchEnabled = YES;
    // Only the system input session lives here. Blood paints the entire field.
    _form = [[BloodForm alloc] initIn:self edited:@selector(edited:)];
    _input = _form.spare;
    [self registerForTraitChanges:@[UITraitUserInterfaceStyle.class, UITraitPreferredContentSizeCategory.class]
                       withAction:@selector(sendTraits)];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sendTraits) name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sendTraits) name:UIAccessibilityVoiceOverStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sendTraits) name:UIAccessibilitySwitchControlStatusDidChangeNotification object:nil];
    [self addGestureRecognizer:[[UIHoverGestureRecognizer alloc] initWithTarget:self action:@selector(hover:)]];
    // Trackpads scroll in small steps and mouse wheels in jumps. Neither is a touch.
    for (int wheel = 0; wheel < 2; wheel++) {
        UIPanGestureRecognizer *g = [[UIPanGestureRecognizer alloc] initWithTarget:self action:wheel ? @selector(wheel:) : @selector(trackpad:)];
        g.allowedScrollTypesMask = wheel ? UIScrollTypeMaskDiscrete : UIScrollTypeMaskContinuous;
        g.allowedTouchTypes = @[];
        [self addGestureRecognizer:g];
    }
    UIPinchGestureRecognizer *pinch = [[UIPinchGestureRecognizer alloc] initWithTarget:self action:@selector(trackpadPinch:)];
    pinch.allowedTouchTypes = @[];
    [self addGestureRecognizer:pinch];
    [self addInteraction:[[UIDropInteraction alloc] initWithDelegate:(id<UIDropInteractionDelegate>)self]];
    NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
    [nc addObserver:self selector:@selector(keyboardMoves:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [nc addObserver:self selector:@selector(putAway:) name:@"BloodKeyboardPutAway" object:nil];
    // Before all who tell the app that it is left, so that what it changes on hearing it is written at once.
    watchSaved();
    // Before `suspend:`, which stops events: keys that come up while another app is in front are never said.
    [nc addObserver:self selector:@selector(letKeysGo:) name:@"BloodLeft" object:nil];
#if TARGET_OS_MACCATALYST
    [mac_workspace() addObserver:self forKeyPath:@"voiceOverEnabled" options:0 context:NULL];
    [self hearModifiers];
    // A Mac window stays in view, and goes on moving, while another app is in front.
    [nc addObserver:self selector:@selector(suspend:) name:UISceneDidEnterBackgroundNotification object:nil];
    [nc addObserver:self selector:@selector(resume:) name:UISceneWillEnterForegroundNotification object:nil];
#else
    [nc addObserver:self selector:@selector(suspend:) name:@"BloodLeft" object:nil];
    // iOS ends an app that draws in the background.
    [nc addObserver:self selector:@selector(halt) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [nc addObserver:self selector:@selector(resume:) name:@"BloodBack" object:nil];
#endif
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [_link invalidate];
    _link = nil;
    if (!self.window) { [self suspend:nil]; return; }
    BloodTicks *ticks = [BloodTicks new];
    ticks->view = self;
    _link = [CADisplayLink displayLinkWithTarget:ticks selector:@selector(tick:)];
    _link.paused = YES;
    // As often as the screen can: 120 times a second on ProMotion. It only runs while something moves.
    float most = (float)self.window.screen.maximumFramesPerSecond;
    _link.preferredFrameRateRange = CAFrameRateRangeMake(MIN(80, most), most, most);
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    [self resume:nil];
    [self listen];
}

// Keys come here while nothing else is typed in.
- (void)listen { if (!_input.isFirstResponder) [self becomeFirstResponder]; }

#if TARGET_OS_MACCATALYST
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    dispatch_async(dispatch_get_main_queue(), ^{ [self sendTraits]; });
}
#endif

- (void)dealloc {
#if TARGET_OS_MACCATALYST
    [mac_workspace() removeObserver:self forKeyPath:@"voiceOverEnabled"];
    [(Class<BloodEvents>)NSClassFromString(@"NSEvent") removeMonitor:_modifiers];
#endif
    [_link invalidate];
    [_due invalidate];
    if (_handle && !_screen) { flushSaved(); code.close(_handle); }
    if (_renderer) ui_metal_destroy(_renderer);
}

// On a Mac the system has scenes of its own in the app, such as the list of suggestions over a text field. They say that
// they leave and come back as the window's does, and the app must not stop for them.
- (BOOL)isOfAnotherScene:(NSNotification *)notification {
    UIScene *own = self.window.windowScene;
    return own && [notification.object isKindOfClass:UIScene.class] && notification.object != own;
}

- (void)suspend:(NSNotification *)notification {
    if ([self isOfAnotherScene:notification]) return;
    // What was in view is gone for `View.on_visible`, while the app still hears of it.
    if ([notification.name isEqualToString:UISceneDidEnterBackgroundNotification]) [self send:Away mods:1 a:0 b:0 text:nil];
    // Takes the finger away and stops a page that is still gliding.
    [self touch:CancelPhase at:CGPointZero time:CACurrentMediaTime()];
    _finger = _other = nil;
    _link.paused = YES;
#if !TARGET_OS_MACCATALYST
    // Who tells the app that it is left, such as the `application` plugin, hears of it from the same notification, after
    // this view. The app still hears them, and draws: it is in front until this turn is over, and its picture for the app
    // switcher is taken later.
    if ([notification.name isEqualToString:@"BloodLeft"]) {
        _stops = YES;
        dispatch_async(dispatch_get_main_queue(), ^{ if (self.stops) [self halt]; });
        return;
    }
#endif
    [self halt];
}

// Nothing more is sent or drawn until `resume:`.
- (void)halt {
    _stops = NO;
    _suspended = YES;
    _link.paused = YES;
}

- (void)resume:(NSNotification *)notification {
    if ([self isOfAnotherScene:notification]) return;
    // An iPhone says it is active after the first picture too: nothing was taken away, so nothing is drawn again.
    if (notification && _handle && !_suspended && !_stops) return;
    _stops = _suspended = NO;
    // `Later`: the layout that follows draws.
    [self send:Away mods:Later a:0 b:0 text:nil];
    _size = CGSizeZero;
    [self setNeedsLayout];
    // Now, on the way back, or the display link may tick in between and draw a second time.
    if (_handle) [self layoutIfNeeded];
}

- (void)keyboardMoves:(NSNotification *)notification {
    double takes = [notification.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    _following = CACurrentMediaTime() + takes + 0.25;
    _leaving = [notification.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue].origin.y >= self.window.screen.bounds.size.height - 1;
    _link.paused = _suspended;
}

// The page ends where the keyboard is in this frame, and the keyboard slides over it. The view itself keeps its size:
// new screen buffers for every frame would be slow. A tab bar stays in place until the keyboard is over it. A keyboard
// that leaves uncovers a page that is whole already.
- (BOOL)fitKeyboard {
    CALayer *now = _edge.layer.presentationLayer ?: _edge.layer;
    CGFloat all = floor(self.bounds.size.height);
    CGFloat covered = _edge ? all - floor(MIN(all, MAX(0, now.frame.origin.y))) : 0;
    if (_leaving || covered <= self.safeAreaInsets.bottom + 62) covered = 0;
    if (covered == _covered) return NO;
    BOOL crossed = (covered > 0) != (_covered > 0);
    _covered = covered;
    _size.height = all - covered;
    if (crossed) [self sendTraits:4];
    [self send:Resize mods:0 a:fixed(_size.width) b:fixed(_size.height) text:nil];
    return YES;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize full = CGSizeMake(floor(self.bounds.size.width), floor(self.bounds.size.height));
    CGSize size = CGSizeMake(full.width, full.height - _covered);
    CGFloat scale = self.window.screen.scale;
    if (_screen || _suspended || !self.window || size.width < 1 || size.height < 1 || scale <= 0) return;
    if (_handle && _renderer && CGSizeEqualToSize(_size, size) && _scale == scale) return;
    _finger = _other = nil;
    if (!_handle) {
        // Started in the background, the app is not drawn until someone looks at it.
        if (BLOOD_APP_STATE == UIApplicationStateBackground) return;
        start_mark("window");
        if (unseen) {
            _handle = unseen;
            unseen = 0;
            shown = self;
            blood_native_adopt(_handle);
        } else {
            NSData *data = readSaved(_snapshotURL);
            stop_told = false;
            _handle = code.open(data.bytes, data.length);
            if (!_handle) { NSLog(@"Cannot open Blood snapshot: %s", stopped() ?: "it makes no sense"); [self broke]; return; }
            shown = self;
            blood_native_start(_handle);
        }
        start_mark("open");
    }
    if (!_renderer) {
        _renderer = ui_metal_create((__bridge void *)self.layer, full.width, full.height, scale, false);
        if (!_renderer) { NSLog(@"Cannot initialize Metal"); return; }
        [self registerFonts];
        start_mark("gpu");
    } else {
        ui_metal_resize(_renderer, full.width, full.height, scale);
    }
#if TARGET_OS_MACCATALYST
    // A window says what its three buttons cover only after its first commit, a moment later, and lays out again then:
    // the first picture waits for that, so that it is not drawn under them. One that says nothing (full screen) is drawn
    // a little later.
    if (!_waited && self.safeAreaInsets.top == 0) {
        _waited = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 200 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ [self setNeedsLayout]; });
        return;
    }
    _waited = YES;
#endif
    _size = size;
    _scale = scale;
    [self sendTraits:4];
    [self send:Resize mods:0 a:fixed(size.width) b:fixed(size.height) text:nil];
    start_drawn();
    [self tellOpened];
#if BLOOD_BENCH
    [BloodBench start:self];
#endif
}

// Four weights each of Apple's rounded, serif and monospaced designs, then the app's own fonts, each face with the
// file vein chose for it (BloodFaces in Info.plist). `vein.Design` counts on this order.
- (void)registerFonts {
    UIFontWeight weights[4] = { UIFontWeightRegular, UIFontWeightMedium, UIFontWeightSemibold, UIFontWeightBold };
    UIFontDescriptorSystemDesign designs[3] = { UIFontDescriptorSystemDesignRounded, UIFontDescriptorSystemDesignSerif, UIFontDescriptorSystemDesignMonospaced };
    for (uint32_t w = 0; w < 4; w++) {
        UIFontDescriptor *plain = [UIFont systemFontOfSize:17 weight:weights[w]].fontDescriptor;
        for (uint32_t d = 0; d < 3; d++) ui_metal_set_font(_renderer, 16 + d * 4 + w, (__bridge void *)([plain fontDescriptorWithDesign:designs[d]] ?: plain));
        // `ui.FACE_FIGURES`: the system's four weights with digits of one width.
        ui_metal_set_font(_renderer, 40 + w, (__bridge void *)plain);
        ui_metal_set_face_features(_renderer, 40 + w, (const uint8_t *)"tnum", 4);
    }
    NSMutableOrderedSet<NSString *> *unread = [NSMutableOrderedSet new];
    for (NSDictionary *face in [NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodFaces"]) {
        NSURL *url = [BloodResources() URLByAppendingPathComponent:face[@"file"]];
        NSArray *found = CFBridgingRelease(CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)url));
        UIFontDescriptor *font = found.firstObject;
        if (!font) { [unread addObject:face[@"file"]]; continue; }
        // A variable font is turned to the weight of the face. 'wght' is the axis's number.
        if ([face[@"variable"] boolValue]) font = [font fontDescriptorByAddingAttributes:@{ (__bridge NSString *)kCTFontVariationAttribute: @{ @(0x77676874): face[@"weight"] } }];
        // A family without an italic file leans.
        if ([face[@"slant"] boolValue]) {
            CGAffineTransform lean = CGAffineTransformMake(1, 0, 0.2, 1, 0, 0);
            font = [font fontDescriptorByAddingAttributes:@{ (__bridge NSString *)kCTFontMatrixAttribute: [NSData dataWithBytes:&lean length:sizeof lean] }];
        }
        uint32_t slot = [face[@"slot"] unsignedIntValue];
        ui_metal_set_font(_renderer, slot, (__bridge void *)font);
        // `ui.FACE_FAMILY_FIGURES`: a family's upright weights once more, with digits of one width.
        if (slot >= 64 && slot < 160 && (slot - 64) % 8 < 4) {
            ui_metal_set_font(_renderer, slot + 96, (__bridge void *)font);
            ui_metal_set_face_features(_renderer, slot + 96, (const uint8_t *)"tnum", 4);
        }
    }
    // `ui.FACE_WIDE`: SF Pro Expanded, whose two heavier cuts are one step heavier, as Apple sets titles.
    UIFontWeight wide[4] = { UIFontWeightRegular, UIFontWeightMedium, UIFontWeightBold, UIFontWeightHeavy };
    for (uint32_t w = 0; w < 4; w++) {
        UIFont *font = [UIFont systemFontOfSize:17 weight:wide[w] width:UIFontWidthExpanded];
        ui_metal_set_font(_renderer, 32 + w, (__bridge void *)font.fontDescriptor);
        // `ui.FACE_WIDE_FIGURES`: the same with digits of one width.
        ui_metal_set_font(_renderer, 36 + w, (__bridge void *)font.fontDescriptor);
        ui_metal_set_face_features(_renderer, 36 + w, (const uint8_t *)"tnum", 4);
    }
    if (!unread.count) return;
    NSString *words = [NSString stringWithFormat:@"Cannot read the font file %@. Its text is drawn in the system's font.", [unread.array componentsJoinedByString:@", "]];
    NSLog(@"Blood: %@", words);
#if BLOOD_RELOAD
    // On screen, where it cannot be missed.
    if (self.trapped) self.trapped(words);
#endif
}

#if BLOOD_RELOAD
// Runs new code on the state the old code left behind.
- (NSString *)swap:(BloodCode)next {
    // What waits is written by the code that made it.
    flushSaved();
    BloodExchange(code, next);
    uint32_t kept = _handle ? next.adopt(_handle) : 0;
    if (_handle && !kept) {
        // The app's fields changed shape: save with the old code and open with the new.
        BloodExchange(code, next);
        NSMutableData *data = [NSMutableData dataWithLength:1 << 20];
        uint64_t n = code.snapshot(_handle, data.mutableBytes, data.length);
        code.close(_handle);
        _handle = next.open(data.bytes, n <= data.length ? n : 0);
        if (!_handle) NSLog(@"Blood reload: cannot open: %s", next.trap());
    }
    code = next;
    if (kept != 2) blood_native_start(_handle);
    [self touch:CancelPhase at:CGPointZero time:CACurrentMediaTime()];
    _finger = _other = nil;
    [self sendTraits];
    [self send:Resize mods:0 a:fixed(_size.width) b:fixed(_size.height) text:nil];
    return kept == 2 ? @"state kept" : kept == 1 ? @"data kept, view state reset" : @"restarted from saved data";
}
#endif

- (void)sendTraits { [self sendTraits:0]; }

// Which font family of app.json has which number, so that `vein.family("Name")` finds its faces.
- (void)tellFamilies {
    NSArray<NSString *> *names = [NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodFamilies"];
    for (NSUInteger i = 0; i < names.count; i++) {
        // `ui.ios.family_key`: FNV-1a of the name.
        uint32_t key = 0x811C9DC5;
        const char *bytes = names[i].UTF8String;
        for (size_t k = 0; bytes[k]; k++) key = (key ^ (uint8_t)bytes[k]) * 0x01000193;
        [self send:Family mods:(uint32_t)i | Later a:(int32_t)(key & 0x7FFFFFFF) b:0 text:nil];
    }
}

// `more` is 4 when the size follows, so that both are drawn in one frame.
- (void)sendTraits:(uint32_t)more {
    CGFloat scale = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleBody] scaledValueForValue:100
                                                        compatibleWithTraitCollection:self.traitCollection] / 100;
    // Blood draws edge to edge, so it needs to know what the status bar and home indicator cover.
    UIEdgeInsets in = self.safeAreaInsets;
    uint32_t left = (uint32_t)lrint(in.left) & 0xFF, right = (uint32_t)lrint(in.right) & 0xFF;
    uint32_t top = (uint32_t)lrint(in.top) & 0xFFFF, bottom = _covered > 0 ? 0 : (uint32_t)lrint(in.bottom) & 0x7FFF;
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    BOOL keyboard = _covered > 0;
    [self tellFamilies];
    blood_tell_locale(self, _handle);
#if TARGET_OS_MACCATALYST
    uint32_t mouse = 16;
    BOOL voiceOver = [[mac_workspace() valueForKey:@"voiceOverEnabled"] boolValue];
#else
    uint32_t mouse = 0;
    BOOL voiceOver = UIAccessibilityIsVoiceOverRunning();
#endif
    uint32_t reader = voiceOver || UIAccessibilityIsSwitchControlRunning() ? 32 : 0;
    [self send:Traits mods:(uint32_t)dark | (uint32_t)keyboard << 1 | (uint32_t)UIAccessibilityIsReduceMotionEnabled() << 3 | mouse | reader | more | left << 8 | right << 16
             a:(int32_t)lrint(scale * 1000) b:(int32_t)(bottom << 16 | top) text:nil];
}

- (void)safeAreaInsetsDidChange {
    [super safeAreaInsetsDidChange];
#if TARGET_OS_MACCATALYST
    // Before the first picture there is no size to draw at: the layout that follows says both.
    if (CGSizeEqualToSize(_size, CGSizeZero)) return;
#endif
    [self sendTraits];
}

// When what is drawn now is seen, in nanoseconds: in a refresh, the moment the screen shows it. Everything that moves
// is placed for that moment, so it steps evenly however late in the refresh its turn comes. It never goes back.
- (uint64_t)seenAt {
    CFTimeInterval now = CACurrentMediaTime(), at = _shows > now && _shows < now + 0.1 ? _shows : now;
    _stamp = MAX(_stamp, (uint64_t)(at * 1e9));
    return _stamp;
}

// While nothing moves, the app's next timer is waited for with a timer of our own, not with the screen's refreshes.
// Suspended, it may pass: coming back draws, and what is due fires then.
- (void)wakeAfter:(uint32_t)ms {
    [_due invalidate];
    _due = nil;
    if (!ms || !_link.paused) return;
    __weak BloodSurface *weak = self;
    _due = [NSTimer timerWithTimeInterval:ms / 1000.0 repeats:NO block:^(NSTimer *timer) { [weak due]; }];
    [NSRunLoop.mainRunLoop addTimer:_due forMode:NSRunLoopCommonModes];
}

- (void)due { if (!_suspended) _link.paused = NO; }

- (void)tick:(CADisplayLink *)link {
    _shows = link.targetTimestamp;
    // Refreshes that went by without a tick although the last one asked for another.
    if (_ticked > 0) {
        int gone = (int)lround((link.timestamp - _ticked) / MAX(link.duration, 0.001)) - 1;
        blood_refreshes += 1 + MAX(gone, 0);
        blood_missed += MAX(gone, 0);
    }
    [self showFresh];
    [self tock:link];
    _shows = 0;
    _ticked = link.paused ? 0 : link.timestamp;
}
// A frame of a moving picture arrived. It goes on screen with the next refresh, together with everything else that moves.
- (void)fresh:(uint32_t)slot width:(uint32_t)w height:(uint32_t)h {
    if (!_live) { _live = [NSMutableDictionary dictionary]; _grew = [NSMutableDictionary dictionary]; }
    NSNumber *size = @((uint64_t)w << 32 | h);
    if (![_live[@(slot)] isEqual:size]) _grew[@(slot)] = size;
    _fresh = slot;
    if (!_suspended) _link.paused = NO;
}
- (void)forget:(uint32_t)slot {
    [_live removeObjectForKey:@(slot)];
    [_grew removeObjectForKey:@(slot)];
    if (_fresh == slot) _fresh = 0;
}
- (void)drew { _fresh = 0; }
- (void)showFresh {
    for (NSNumber *slot in _grew.allKeys) {
        NSNumber *size = _grew[slot];
        uint64_t wh = size.unsignedLongLongValue;
        if (![self send:Picture mods:slot.unsignedIntValue | Later a:(int32_t)(wh >> 32) b:(int32_t)(wh & UINT32_MAX) text:nil]) return;
        _live[slot] = size;
        [_grew removeObjectForKey:slot];
    }
    uint32_t slot = _fresh;
    _fresh = 0;
    uint64_t wh = slot ? _live[@(slot)].unsignedLongLongValue : 0;
    if (wh) [self send:Picture mods:slot | Later a:(int32_t)(wh >> 32) b:(int32_t)(wh & UINT32_MAX) text:nil];
}
// Kept until there is a screen to show it on: a cold start has none yet, and one in the background gets it back.
- (void)tellOpened {
    if (_opened && [self send:Address mods:0 a:0 b:AtLink text:_opened]) _opened = nil;
}
- (void)tock:(CADisplayLink *)link {
    if (_following > 0) {
        BOOL moved = [self fitKeyboard];
        if (link.timestamp > _following) _following = 0;
        if (moved) return;
    }
    [self send:_retry ? Resize : Tick mods:0 a:fixed(_size.width) b:fixed(_size.height) text:nil];
}

- (BOOL)takesDrop { return (_asked & (1 << 26)) != 0; }

- (BOOL)send:(uint32_t)kind mods:(uint32_t)mods a:(int32_t)a b:(int32_t)b text:(NSData *)text {
    if (_screen || _suspended || !_renderer || !_handle || _inFlight || !NSThread.isMainThread) return NO;
    uint64_t handle = _handle;
    NSNumber *key = @(handle);
    NSMapTable<NSNumber *, BloodSurface *> *active = activeSurfaces();
    if ([active objectForKey:key]) return NO;
    _inFlight = YES;
    [active setObject:self forKey:key];
    CFTimeInterval began = CACurrentMediaTime(), waited = blood_waited_for_screen;
    BENCH_BEGIN();
    _together = blood_native_shows();
    if (_together) [CATransaction begin];
    uint64_t answer = code.event(handle, kind, mods, a, b, _own ?: [self seenAt],
                                 UIAccessibilityIsReduceMotionEnabled(), text.bytes, text.length);
    uint32_t requests = (uint32_t)answer;
    if (_together) [CATransaction commit];
    waited = blood_waited_for_screen - waited;
    [self timed:CACurrentMediaTime() - began - waited waited:waited kind:kind];
    if ([active objectForKey:key] == self) [active removeObjectForKey:key];
    _inFlight = NO;
    const char *trap = stopped();
    if (trap) { NSLog(@"Blood frame failed: %s", trap); _link.paused = YES; [self broke]; return NO; }
    _asked = requests;
    _link.paused = !_retry && !(requests & WantsFrame) && !(_following > 0);
    if (_link.paused) _ticked = 0;
    [self wakeAfter:(uint32_t)(answer >> 32)];
    if (requests & FeelsTick) {
        if (!_ticks) _ticks = [UISelectionFeedbackGenerator new];
        [_ticks selectionChanged];
    }
    if (requests & FeelsKnock) {
        if (!_knocks) _knocks = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        [_knocks impactOccurred];
    }
    if (requests & Snapshot) {
        __weak BloodSurface *weak = self;
        changedSaved(_handle, _snapshotURL, ^{ [weak broke]; });
    }
    _editorBytes = requests >> 8 & 0xFFFF;
    BOOL tapped = kind == RawTouch && (mods & 7) == UpPhase && !(requests & Moved);
    if (!(requests & WantsKeyboard) || _mirrored != _field || tapped) _away = NO;
    if (requests & WantsKeyboard) {
        _mirroring = YES;
        [self mirror:kind == UI_EV_COMMIT || kind == UI_EV_PREEDIT];
        if (!_away && !_input.isFirstResponder && [_input becomeFirstResponder]) [self mirror:NO];
        _mirroring = NO;
    } else {
        if (_input.isFirstResponder) { [_input resignFirstResponder]; [self performSelector:@selector(listen) withObject:nil afterDelay:0]; }
        _mirrored = 0;
        // The form went and nothing is typed in: without its inputs, iPhone offers to keep the password.
        // One with the keyboard is another form's by now, which has already taken the old one's place.
        if (requests & FormGone && !_input.isFirstResponder) { [_form clear]; _input = _form.spare; }
    }
    return YES;
}

#if BLOOD_BENCH
// Draws the same page once more.
- (void)again { [self send:Resize mods:0 a:fixed(_size.width) b:fixed(_size.height) text:nil]; }
#endif

// Launched with `-BLOOD_TIMES 1`, logs how long events took: the app's draw, layout and drawing commands together.
// With 2, also every one over 4 ms, by the kind of event.
- (void)timed:(CFTimeInterval)took waited:(CFTimeInterval)waited kind:(uint32_t)kind {
#if BLOOD_BENCH
    bench_event(took, waited, kind, blood_drawing - waited * 1000, benchDid);
#endif
    static NSInteger on = -1;
    static int n;
    static double all[240], longest;
    if (on < 0) on = [NSUserDefaults.standardUserDefaults integerForKey:@"BLOOD_TIMES"];
    if (!on) return;
    if (on > 1 && took > 0.004) NSLog(@"Blood slow: event %u took %.1f ms, of which %.1f ms to draw", kind, took * 1000, blood_drawing - waited * 1000);
    blood_drawing = 0;
    static double late;
    if (_touched > 0 && kind == Tick) { late = MAX(late, (CACurrentMediaTime() - _touched) * 1000); _touched = 0; }
    longest = MAX(longest, waited * 1000);
    all[n++] = took * 1000;
    if (n < 240) return;
    n = 0;
    qsort_b(all, 240, sizeof(double), ^(const void *a, const void *b) { double d = *(const double *)a - *(const double *)b; return d < 0 ? -1 : d > 0; });
    NSLog(@"Blood times: median %.2f ms, 95%% under %.2f ms, longest %.2f ms. Longest wait for the screen %.2f ms, from touch to drawn %.2f ms. Missed %d of %d refreshes",
          all[120], all[228], all[239], longest, late, blood_missed, blood_refreshes);
    blood_missed = blood_refreshes = 0;
    longest = late = 0;
}

- (NSRange)selection {
    UITextRange *r = _input.selectedTextRange;
    if (!r) return NSMakeRange(_input.text.length, 0);
    return NSMakeRange((NSUInteger)[_input offsetFromPosition:_input.beginningOfDocument toPosition:r.start],
                       (NSUInteger)[_input offsetFromPosition:r.start toPosition:r.end]);
}

// Blood's field is the truth, except for the selection right after UIKit made an edit.
- (void)mirror:(BOOL)edited {
    if (!_fieldText) return;
    BOOL switched = _mirrored != _field;
    BloodField *now = [_form show:_fields focus:_field];
    if (now && now != _input) {
        BOOL typing = _input.isFirstResponder;
        _input = now;
        // From one input to the next, so that the keys stay up.
        if (typing) [_input becomeFirstResponder];
    }
    NSRange at = _fieldSelection;
    if (edited && !switched) {
        // The app may have filtered the edit: keep the caret's distance from the end.
        at = [self selection];
        NSUInteger tail = _input.text.length - NSMaxRange(at);
        if (![_input.text isEqualToString:_fieldText]) at = NSMakeRange(_fieldText.length > tail ? _fieldText.length - tail : 0, 0);
    }
    BOOL replaced = switched || ![_input.text isEqualToString:_fieldText];
    if (replaced) _input.text = _fieldText;
    _mirrored = _field;
    if (_input.markedTextRange || (!replaced && NSEqualRanges(at, [self selection]))) return;
    NSUInteger n = _fieldText.length, start = MIN(at.location, n), end = MIN(NSMaxRange(at), n);
    UITextPosition *a = [_input positionFromPosition:_input.beginningOfDocument offset:(NSInteger)start];
    UITextPosition *b = [_input positionFromPosition:_input.beginningOfDocument offset:(NSInteger)end];
    if (a && b) _input.selectedTextRange = [_input textRangeFromPosition:a toPosition:b];
}

- (void)textFieldDidChangeSelection:(UITextField *)field {
    // The text differs while UIKit is in the middle of an edit; edited: follows.
    if (field != _input || _mirroring || _inFlight || _mirrored != _field || ![field.text isEqualToString:_fieldText]) return;
    NSRange r = [self selection];
    if (!NSEqualRanges(r, _fieldSelection)) [self send:Select mods:0 a:(int32_t)r.location b:(int32_t)NSMaxRange(r) text:nil];
}

#include "BloodFingers.inc"
- (BOOL)accessibilityScroll:(UIAccessibilityScrollDirection)direction {
    if (direction != UIAccessibilityScrollDirectionDown && direction != UIAccessibilityScrollDirectionUp) return NO;
    [self send:Move mods:0 a:fixed(_size.width / 2) b:fixed(_size.height / 2) text:nil];
    CGFloat delta = _size.height / 3 * (direction == UIAccessibilityScrollDirectionDown ? -1 : 1);
    [self send:Scroll mods:(uint32_t)(_size.width / 2) << 16 | (uint32_t)(_size.height / 2) a:0 b:fixed(delta) text:nil];
    UIAccessibilityPostNotification(UIAccessibilityPageScrolledNotification, nil);
    return YES;
}
- (void)edited:(BloodField *)field {
    NSData *text = [field.text dataUsingEncoding:NSUTF8StringEncoding];
    // One that does not have the keyboard changes when iPhone fills the form in.
    if (field != _input) { [self send:UI_EV_COMMIT mods:1 /* ui.ios.FILL */ a:(int32_t)field.node b:(int32_t)(field.node >> 32) text:text]; return; }
    [self send:_input.markedTextRange ? UI_EV_PREEDIT : UI_EV_COMMIT mods:0 a:0 b:0 text:text];
    [self textFieldDidChangeSelection:_input];
}
- (void)focusField:(uint64_t)node { [self send:UI_EV_A11Y_ACTION mods:UI_A11Y_ACT_FOCUS a:(int32_t)node b:(int32_t)(node >> 32) text:nil]; }
// A key of the screen's keyboard is never held, so it comes up at once.
- (void)pressReturn:(BOOL)away {
    [self send:Key mods:away ? 64 /* ui.ios.PUT_AWAY */ : 0 a:UI_KEY_ENTER b:0 text:nil];
    [self send:KeyUp mods:0 a:UI_KEY_ENTER b:0 text:nil];
}
- (BOOL)textField:(UITextField *)field shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)replacement {
    NSString *value = [field.text stringByReplacingCharactersInRange:range withString:replacement];
    NSUInteger bytes = [value lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    BOOL fits = (bytes <= _editorBytes || bytes < [field.text lengthOfBytesUsingEncoding:NSUTF8StringEncoding]) &&
                [value rangeOfCharacterFromSet:NSCharacterSet.newlineCharacterSet].location == NSNotFound;
    // iPhone empties a password field that is typed in again. Blood's text stays, so what is typed is put in by hand.
    if (fits && field.secureTextEntry && !range.length && replacement.length == 1 && field.text.length) {
        field.text = value;
        UITextPosition *at = [field positionFromPosition:field.beginningOfDocument offset:(NSInteger)(range.location + replacement.length)];
        if (at) field.selectedTextRange = [field textRangeFromPosition:at toPosition:at];
        [self edited:(BloodField *)field];
        return NO;
    }
    return fits;
}
- (BOOL)textFieldShouldReturn:(UITextField *)field {
    if (!field.markedTextRange) [self pressReturn:NO];
    return NO;
}
#include "BloodKeys.inc"
@end

#include "BloodDrop.inc"

@implementation BloodViewController {
    NSURL *_url;
    __weak BloodSurface *_surface;
#if BLOOD_RELOAD && !BLOOD_GUEST
    BloodReload *_reload;
#endif
}
- (instancetype)initWithSnapshotURL:(NSURL *)url {
    if ((self = [super initWithNibName:nil bundle:nil])) _url = url;
    return self;
}
- (void)openLink:(NSURL *)url {
    [self loadViewIfNeeded];
    _surface.opened = [url.absoluteString dataUsingEncoding:NSUTF8StringEncoding];
    [_surface tellOpened];
}
// A line of the menu bar was chosen: its number is the hotkey's that does what it does.
- (void)bloodMenu:(UICommand *)command {
    [_surface send:UI_EV_HOTKEY mods:0 a:[command.propertyList intValue] b:0 text:nil];
}
// "Start again" on the screen of a stopped app: a new view, which opens Blood from what was saved.
- (void)bloodStartAgain {
    [_surface.screen removeFromSuperview];
    [_surface.edge removeFromSuperview];
    [_surface removeFromSuperview];
    [self addSurface];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.keyboardLayoutGuide.usesBottomSafeArea = NO;
#if TARGET_OS_MACCATALYST
    // A window is on screen a moment before its first picture: the launch screen's color or the system's, never black.
    self.view.backgroundColor = [UIColor colorNamed:@"LaunchGround"] ?: UIColor.systemBackgroundColor;
#endif
    [self addSurface];
    start_hold(self.view);
#if BLOOD_GUEST
    // Vein Go is always a build that can load code, so its "stopped" is a note, under the menu that has "Start again".
    void blood_guest_note(NSString *);  // BloodGuest.inc, below
    _surface.trapped = ^(NSString *words) { blood_guest_note(words); };
#elif BLOOD_RELOAD
    __weak BloodSurface *weak = _surface;
    BloodReload *reload = _reload = [[BloodReload alloc] initWithView:self.view swap:^(BloodCode next) { return [weak swap:next] ?: @"no view"; }];
    _surface.trapped = ^(NSString *words) { [reload note:words]; };
    // 280 is `drive.wire.EV_DRIVE`.
    reload.drive = ^BOOL(uint32_t number, NSData *line) { return [weak send:280 mods:0 a:(int32_t)number b:0 text:line]; };
    // 272 is `ui.EV_TELL`.
    reload.tell = ^BOOL(NSData *words) { return [weak send:272 mods:0 a:0 b:0 text:words]; };
#endif
}
- (void)addSurface {
    BloodSurface *surface = [[BloodSurface alloc] initWithFrame:CGRectZero];
    _surface = surface;
    surface.snapshotURL = _url;
    surface.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *edge = surface.edge = [UIView new];
    edge.userInteractionEnabled = NO;
    edge.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:edge];
    [self.view addSubview:surface];
    [NSLayoutConstraint activateConstraints:@[
        [surface.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [surface.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [surface.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [surface.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [edge.topAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor],
        [edge.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [edge.widthAnchor constraintEqualToConstant:1],
        [edge.heightAnchor constraintEqualToConstant:1]
    ]];
}
@end

#if BLOOD_GUEST
#include "BloodGuest.inc"
#endif
