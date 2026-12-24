#import <CoreText/CoreText.h>
#import "BloodViewController.h"
#import "BloodApp.h"
#import "BloodReload.h"
#import "../../native/ios/BloodHost.h"
#import "../mac/ui_abi.h"
#import <QuartzCore/CAMetalLayer.h>

// HostEvent on the wire: points in sixteenths, time in monotonic ns.
enum { Tick = 1, Resize, Move, Down, Up, Scroll, Key };
enum { WantsFrame = 1, WantsKeyboard = 2, Snapshot = 4, Dragging = 8, PastEnd = 16, Panning = 32, FeelsTick = 64, FeelsKnock = 128 };
// An EV_PAN of Blood's gesture.blood, and its phases.
enum { Pan = 260, PanBegin = 0, PanMove, PanEnd, PanCancel, PanHold };
// `native.EV_WAKE`.
enum { Woken = 270 };

// The code built into the app, until a reload replaces it.
static BloodCode code = { blood_ios_open, blood_ios_close, blood_ios_event, blood_ios_snapshot, blood_ios_adopt,
#if BLOOD_RELOAD
    blood_hot_state, blood_hot_trap
#endif
};
// Why Blood stopped, or NULL.
static const char *stopped(void) {
#if BLOOD_RELOAD
    return code.trap();
#else
    return blood_last_trap_code() ? blood_last_trap_msg() : NULL;
#endif
}

@interface BloodSurface : UIView <UITextFieldDelegate>
- (void)fresh:(uint32_t)slot width:(uint32_t)w height:(uint32_t)h;
- (void)forget:(uint32_t)slot;
- (void)drew;
- (uint64_t)seenAt;
@property(nonatomic) uint64_t handle;
// The focused Blood field after the last frame, and the field the input session mirrors.
@property(nonatomic) uint64_t field, mirrored;
@property(nonatomic) NSString *fieldText;
// Which keyboard the focused field asks for, as ui.Keyboard counts them.
@property(nonatomic) uint16_t fieldKeyboard;
@property(nonatomic, copy) void (^trapped)(NSString *);
@property(nonatomic) NSRange fieldSelection;
@property(nonatomic) BOOL mirroring;
@property(nonatomic) UiMetal *renderer;
@property(nonatomic) NSURL *snapshotURL;
@property(nonatomic) CADisplayLink *link;
@property(nonatomic) BOOL together; // This frame goes on screen with what UIKit moves.
@property(nonatomic) UITextField *input;
@property(nonatomic) NSUInteger editorBytes;
@property(nonatomic) NSDictionary<NSNumber *, UIAccessibilityElement *> *elements;
// A press that waits until the touch turns out not to be a scroll.
@property(nonatomic) BOOL held;
@property(nonatomic, weak) UITouch *finger;
@property(nonatomic) CGPoint origin, previous;
@property(nonatomic) BOOL dragging, suspended, retry, inFlight;
@property(nonatomic) CGSize size;
// Its top is the keyboard's top. `covered` is how much of the bottom the keyboard hides in this frame, or 0 when that is
// no more than a tab bar, and `following` is until when the keyboard moves.
@property(nonatomic) UIView *edge;
@property(nonatomic) CGFloat covered;
@property(nonatomic) CFTimeInterval following;
@property(nonatomic) BOOL leaving;
@property(nonatomic) CGFloat scale;
// `grabbed`: the pressed control has an on_drag route. `sliding`: it keeps this touch.
@property(nonatomic) BOOL grabbed, sliding;
// The finger moved since the last frame, and when the touch now being drawn happened.
@property(nonatomic) BOOL moving;
// In a refresh, when the screen shows it, and the last time given to Blood.
@property(nonatomic) CFTimeInterval shows;
@property(nonatomic) uint64_t stamp;
@property(nonatomic) NSTimeInterval touched;
// When the last tick was, or 0 when it asked for no other. `BLOOD_TIMES` counts the refreshes in between.
@property(nonatomic) NSTimeInterval ticked;
// Momentum after a flick, in points per second. `caught`: this touch stopped a moving list.
@property(nonatomic) CGFloat sampled, coast, remainder;
@property(nonatomic) NSTimeInterval moved, coasted;
@property(nonatomic) BOOL caught, pastEnd;
// A mouse or trackpad presses. `wheeling`: two fingers on a trackpad slide something sideways.
@property(nonatomic) BOOL mouse, wheeling;
// `panning`: Blood's last answer. `pans`: this touch is a pan.
@property(nonatomic) BOOL panning, pans;
@property(nonatomic, copy) void (^clockMoved)(void);
@property(nonatomic, readonly) uint8_t clock;
@property(nonatomic) UISelectionFeedbackGenerator *ticks;
@property(nonatomic) UIImpactFeedbackGenerator *knocks;
- (BOOL)send:(uint32_t)kind mods:(uint32_t)mods a:(int32_t)a b:(int32_t)b text:(NSData *)text;
@end

// Writes down what the app wants kept.
static void save(uint64_t handle, NSURL *url) {
    NSMutableData *data = [NSMutableData dataWithLength:8192];
    uint64_t n = code.snapshot(handle, data.mutableBytes, data.length);
    if (n > data.length) {
        data.length = n;
        n = code.snapshot(handle, data.mutableBytes, data.length);
    }
    NSError *error = nil;
    // Nothing to keep is written down too, or what an app cleared would come back. Not so when Blood stopped.
    BOOL whole = n <= data.length && (n || !stopped());
    if (whole) data.length = n;
    if (!whole || ![data writeToURL:url options:NSDataWritingAtomic error:&error])
        NSLog(@"Cannot save Blood snapshot: %@", error);
}

@interface BloodElement : UIAccessibilityElement
@property(nonatomic) uint64_t node;
@property(nonatomic) BOOL field;
@property(nonatomic) BOOL onTop; // read ahead of what it covers
@property(nonatomic) BOOL pressable; // a button, a switch or a field
@end

// `field`: what the system's own text field is to VoiceOver.
static UIAccessibilityTraits a11yTraitsForNode(const UiA11yNode *node, UIAccessibilityTraits field) {
    UIAccessibilityTraits traits = UIAccessibilityTraitStaticText;
    if (node->flags & UI_A11Y_FLAG_ADJUSTABLE) traits = UIAccessibilityTraitAdjustable;
    else if (node->role == UI_A11Y_ROLE_TEXT_FIELD) traits = field;
    else if (node->role == UI_A11Y_ROLE_BUTTON || node->role == UI_A11Y_ROLE_SWITCH) {
        traits = UIAccessibilityTraitButton;
        if (node->role == UI_A11Y_ROLE_SWITCH) {
            if (@available(iOS 17.0, *)) {
                traits |= UIAccessibilityTraitToggleButton;
            }
        }
    }
    if (node->role == UI_A11Y_ROLE_HEADING) traits |= UIAccessibilityTraitHeader;
    if (node->flags & UI_A11Y_FLAG_DISABLED) traits |= UIAccessibilityTraitNotEnabled;
    if (node->flags & (UI_A11Y_FLAG_SELECTED | UI_A11Y_FLAG_CHECKED)) traits |= UIAccessibilityTraitSelected;
    return traits;
}

@implementation BloodElement
- (BOOL)act:(uint32_t)what {
    if (self.accessibilityTraits & UIAccessibilityTraitNotEnabled) return NO;
    BloodSurface *surface = self.accessibilityContainer;
    if (surface.elements[@(_node)] != self) return NO;
    return [surface send:UI_EV_A11Y_ACTION mods:what a:(int32_t)_node b:(int32_t)(_node >> 32) text:nil];
}
- (BOOL)accessibilityActivate {
    if (_field) return [self act:UI_A11Y_ACT_FOCUS];
    return self.accessibilityTraits & UIAccessibilityTraitButton ? [self act:UI_A11Y_ACT_PRESS] : NO;
}
- (void)accessibilityIncrement { [self act:UI_A11Y_ACT_MORE]; }
- (void)accessibilityDecrement { [self act:UI_A11Y_ACT_LESS]; }
@end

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

// Milliseconds the event under way spent on drawing, for `BLOOD_TIMES`.
static double blood_drawing;

uint64_t blood_ui_present_frame(uint64_t h, const QuadInst *q, uint64_t nq, const TriInst *tri, uint64_t nt,
    const IconRun *icons, uint64_t ni, const TextRun *runs, uint64_t nr, const uint8_t *bytes, uint64_t nb,
    const StrokeInst *lines, uint64_t nl, const ImageInst *images, uint64_t nm, const ClipRect *clips, uint64_t nc,
    uint64_t flags, uint64_t sidebar) {
    BloodSurface *s = surface(h);
    // Accept known PresentArgs.flags bits: active (0x1), frame kind (0x6), offscreen (0x8), sync tx (0x10).
    const uint64_t known_flags = 1uLL | 6uLL | (uint64_t)UI_PRESENT_OFFSCREEN | (uint64_t)UI_PRESENT_SYNC_TX;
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
    uint64_t dropped = ui_metal_dropped_frames(s.renderer);
    uint64_t us = ui_metal_render_frame(s.renderer, q, (uint32_t)nq, tri, (uint32_t)nt, icons, (uint32_t)ni,
        runs, (uint32_t)nr, bytes, nb, lines, (uint32_t)nl, images, (uint32_t)nm, clips, (uint32_t)nc,
        0, (sync_tx ? UI_METAL_FRAME_SYNC : 0u) | (offscreen ? UI_METAL_FRAME_OFFSCREEN : 0u));
    blood_drawing += us / 1000.0;
    if (sync_tx) ui_metal_trace_sync_tx(s.renderer, 8u, false, 0uLL);
    s.retry = ui_metal_dropped_frames(s.renderer) != dropped;
    return us;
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
    // The focused field for the input session: a lone text field without an area, after the tree.
    BOOL editor = count == 1 && nodes[0].role == UI_A11Y_ROLE_TEXT_FIELD && !nodes[0].w && !nodes[0].h;
    s.field = editor ? nodes[0].id : 0;
    s.fieldText = editor ? (span(p, n, nodes[0].value_at, nodes[0].value_len) ?: @"") : nil;
    s.fieldKeyboard = editor ? nodes[0].reserved : 0;
    if (editor) return 1;
    NSArray *prevOrdered = s.accessibilityElements;
    BOOL layoutChanged = (prevOrdered == nil && count > 0) || (prevOrdered.count != count);
    NSMutableArray *ordered = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
    NSMutableDictionary *next = [NSMutableDictionary dictionaryWithCapacity:(NSUInteger)count];
    for (uint64_t i = 0; i < count; i++) {
        const UiA11yNode *node = &nodes[i];
        NSNumber *key = @(node->id);
        BloodElement *existing = (BloodElement *)s.elements[key];
        BloodElement *e = existing ?: [[BloodElement alloc] initWithAccessibilityContainer:s];
        CGRect frame = CGRectMake(node->x, node->y, node->w, node->h);
        if (!layoutChanged && (!existing || prevOrdered[(NSUInteger)i] != e ||
            !CGRectEqualToRect(e.accessibilityFrameInContainerSpace, frame))) {
            layoutChanged = YES;
        }
        e.node = node->id;
        e.accessibilityLabel = span(p, n, node->label_at, node->label_len);
        e.accessibilityValue = span(p, n, node->value_at, node->value_len);
        e.accessibilityTraits = a11yTraitsForNode(node, node->role == UI_A11Y_ROLE_TEXT_FIELD ? s.input.accessibilityTraits : 0);
        e.field = node->role == UI_A11Y_ROLE_TEXT_FIELD;
        e.pressable = node->role == UI_A11Y_ROLE_BUTTON || node->role == UI_A11Y_ROLE_SWITCH || node->role == UI_A11Y_ROLE_TEXT_FIELD;
        e.onTop = (node->flags & UI_A11Y_FLAG_ON_TOP) != 0;
        e.accessibilityFrameInContainerSpace = frame;
        next[key] = e;
        [ordered addObject:e];
    }
    s.elements = next;
    s.accessibilityElements = ordered;
    if (layoutChanged) {
        UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, nil);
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

// ui.ios.EV_SELECT, ui.ios.EV_TRAITS, native.EV_NATIVE, ui.ios.EV_PICTURE, ui.ios.EV_GLASS and ui.ios.EV_FAMILY
enum { Select = 256, Traits = 257, Native = 258, Picture = 259, GlassSeen = 261, Family = 262 };
enum { GlassSlots = 64 };
enum { Later = 0x10000 }; // ui.ios.LATER

// The Swift half, in pkg/native/ios. It starts over whenever Blood's side does.
extern double blood_waited_for_screen;
static int blood_refreshes, blood_missed;
extern void blood_native_start(uint64_t host);

double blood_native_now(void) { return NSDate.date.timeIntervalSince1970; }
double blood_native_zone(void) { return NSTimeZone.localTimeZone.secondsFromGMT; }
uint32_t blood_native_over(void) { return 1; }

static BloodSurface *__weak shown;

UIView *blood_native_surface(void) { return shown; }
void blood_native_scroll(CGPoint at, CGFloat dy) {
    [shown send:Scroll mods:(uint32_t)MAX(0, at.x) << 16 | (uint32_t)MAX(0, at.y) a:0 b:(int32_t)lrint(dy * 16) text:nil];
}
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
        NSData *data = [NSData dataWithContentsOfURL:BloodStateURL()];
        unseen = code.open(data.bytes, data.length);
        if (!unseen) NSLog(@"Cannot open Blood snapshot: %s", blood_last_trap_msg());
    }
    return unseen;
}

// An answer or event for an app that may not be on screen: `update` runs and nothing is drawn.
// 0: it cannot take it now. 1: done with it. 2: it asked the phone for more.
int blood_native_wake(uint64_t host, uint64_t id, const uint8_t *packet, size_t size) {
    BloodSurface *s = shown;
    uint64_t handle = s.handle ?: unseen;
    if (!handle || handle != host || s.inFlight || !NSThread.isMainThread) return 0;
    s.inFlight = YES;
    uint32_t requests = code.event(handle, Woken, 0, (int32_t)id, (int32_t)(id >> 32), s ? [s seenAt] : (uint64_t)(CACurrentMediaTime() * 1e9), false, packet, size);
    s.inFlight = NO;
    if (requests & Snapshot) save(handle, s.snapshotURL ?: BloodStateURL());
    return requests & 1 ? 2 : 1;
}

#if BLOOD_BENCH
@interface BloodSurface (Bench)
- (void)again;
@end
#include "BloodBench.inc"
#endif

@implementation BloodSurface {
    uint8_t _told[GlassSlots]; // what Blood knows about the glass in each slot
    CGFloat _speeds[3];        // of the finger, in points a second, newest first
    NSMutableDictionary<NSNumber *, NSNumber *> *_live; // the size of each moving picture, as Blood knows it
    NSMutableDictionary<NSNumber *, NSNumber *> *_grew; // and as it is now, where that differs
    uint32_t _fresh;           // a slot with a frame that is not on screen yet
    uint8_t _clock;            // whether the clock is on something light (1) or dark (2)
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
    // Only the system input session lives here. Blood paints the entire field.
    _input = [[UITextField alloc] initWithFrame:CGRectZero];
    _input.autocorrectionType = UITextAutocorrectionTypeNo;
    _input.isAccessibilityElement = NO;
    _input.autocapitalizationType = UITextAutocapitalizationTypeSentences;
    _input.returnKeyType = UIReturnKeyDone;
    _input.delegate = self;
    [self addSubview:_input];
    [self registerForTraitChanges:@[UITraitUserInterfaceStyle.class, UITraitPreferredContentSizeCategory.class]
                       withAction:@selector(sendTraits)];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sendTraits) name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    [self addGestureRecognizer:[[UIHoverGestureRecognizer alloc] initWithTarget:self action:@selector(hover:)]];
    // Trackpads scroll in small steps and mouse wheels in jumps. Neither is a touch.
    for (int wheel = 0; wheel < 2; wheel++) {
        UIPanGestureRecognizer *g = [[UIPanGestureRecognizer alloc] initWithTarget:self action:wheel ? @selector(wheel:) : @selector(trackpad:)];
        g.allowedScrollTypesMask = wheel ? UIScrollTypeMaskDiscrete : UIScrollTypeMaskContinuous;
        g.allowedTouchTypes = @[];
        [self addGestureRecognizer:g];
    }
    NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
    [nc addObserver:self selector:@selector(edited:) name:UITextFieldTextDidChangeNotification object:_input];
    [nc addObserver:self selector:@selector(keyboardMoves:) name:UIKeyboardWillChangeFrameNotification object:nil];
#if TARGET_OS_MACCATALYST
    // A Mac window stays in view, and goes on moving, while another app is in front.
    [nc addObserver:self selector:@selector(suspend:) name:UISceneDidEnterBackgroundNotification object:nil];
    [nc addObserver:self selector:@selector(resume:) name:UISceneWillEnterForegroundNotification object:nil];
#else
    [nc addObserver:self selector:@selector(suspend:) name:UIApplicationWillResignActiveNotification object:nil];
    [nc addObserver:self selector:@selector(resume:) name:UIApplicationDidBecomeActiveNotification object:nil];
#endif
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [_link invalidate];
    _link = nil;
    if (!self.window) { [self suspend:nil]; return; }
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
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

- (void)dealloc {
    if (_handle) code.close(_handle);
    if (_renderer) ui_metal_destroy(_renderer);
}

- (void)suspend:(NSNotification *)notification {
    (void)notification;
    _finger = nil;
    _coast = 0;
    _suspended = YES;
    _link.paused = YES;
}

- (void)resume:(NSNotification *)notification {
    (void)notification;
    _suspended = NO;
    _size = CGSizeZero;
    [self setNeedsLayout];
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
    if (_suspended || !self.window || size.width < 1 || size.height < 1 || scale <= 0) return;
    if (_handle && _renderer && CGSizeEqualToSize(_size, size) && _scale == scale) return;
    _finger = nil;
    if (!_handle) {
        // Started in the background, the app is not drawn until someone looks at it.
        if (UIApplication.sharedApplication.applicationState == UIApplicationStateBackground) return;
        if (unseen) {
            _handle = unseen;
            unseen = 0;
            shown = self;
            blood_native_adopt(_handle);
        } else {
            NSData *data = [NSData dataWithContentsOfURL:_snapshotURL];
            _handle = code.open(data.bytes, data.length);
            if (!_handle) { NSLog(@"Cannot open Blood snapshot: %s", blood_last_trap_msg()); return; }
            shown = self;
            blood_native_start(_handle);
        }
    }
    if (!_renderer) {
        _renderer = ui_metal_create((__bridge void *)self.layer, full.width, full.height, scale, false);
        if (!_renderer) { NSLog(@"Cannot initialize Metal"); return; }
        [self registerFonts];
        __weak BloodSurface *weak = self;
        ui_metal_watch_glass(_renderer, ^{ dispatch_async(dispatch_get_main_queue(), ^{ [weak tellGlass]; }); });
    } else {
        ui_metal_resize(_renderer, full.width, full.height, scale);
    }
    _size = size;
    _scale = scale;
    [self sendTraits:4];
    [self send:Resize mods:0 a:fixed(size.width) b:fixed(size.height) text:nil];
    [self tellGlass];
#if BLOOD_BENCH
    [BloodBench start:self];
#endif
}

// Four weights each of Apple's rounded, serif and monospaced designs, then the app's own fonts, each face with the
// file vein chose for it (BloodFaces in Info.plist). `sui.Design` counts on this order.
- (void)registerFonts {
    UIFontWeight weights[4] = { UIFontWeightRegular, UIFontWeightMedium, UIFontWeightSemibold, UIFontWeightBold };
    UIFontDescriptorSystemDesign designs[3] = { UIFontDescriptorSystemDesignRounded, UIFontDescriptorSystemDesignSerif, UIFontDescriptorSystemDesignMonospaced };
    for (uint32_t w = 0; w < 4; w++) {
        UIFontDescriptor *plain = [UIFont systemFontOfSize:17 weight:weights[w]].fontDescriptor;
        for (uint32_t d = 0; d < 3; d++) ui_metal_set_font(_renderer, 16 + d * 4 + w, (__bridge void *)([plain fontDescriptorWithDesign:designs[d]] ?: plain));
    }
    NSMutableOrderedSet<NSString *> *unread = [NSMutableOrderedSet new];
    for (NSDictionary *face in [NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodFaces"]) {
        NSURL *url = [NSBundle.mainBundle.resourceURL URLByAppendingPathComponent:face[@"file"]];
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
        ui_metal_set_font(_renderer, [face[@"slot"] unsignedIntValue], (__bridge void *)font);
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
    _finger = nil;
    _coast = 0;
    memset(_told, 0, sizeof _told);
    [self sendTraits];
    [self send:Resize mods:0 a:fixed(_size.width) b:fixed(_size.height) text:nil];
    [self tellGlass];
    return kept == 2 ? @"state kept" : kept == 1 ? @"data kept, view state reset" : @"restarted from saved data";
}
#endif

- (void)sendTraits { [self sendTraits:0]; }

// Tells Blood how bright it is behind glass, where that changed. A slot that could not be told is tried again after the next frame.
- (void)tellGlass {
    for (uint32_t slot = 1; slot < GlassSlots; slot++) {
        uint8_t seen = ui_metal_glass(_renderer, slot);
        if (seen && seen != _told[slot] && [self send:GlassSeen mods:slot a:(((seen >> 2) + 1) << 1) | ((seen & 3) == 2) b:0 text:nil]) _told[slot] = seen;
    }
    uint8_t clock = ui_metal_glass_clock(_renderer);
    if (clock == _clock) return;
    _clock = clock;
    if (self.clockMoved) self.clockMoved();
}
- (uint8_t)clock { return _clock; }

// Which font family of app.json has which number, so that `sui.family("Name")` finds its faces.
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
    if (_renderer) ui_metal_glass_night(_renderer, dark);
    [self tellFamilies];
#if TARGET_OS_MACCATALYST
    uint32_t mouse = 16;
#else
    uint32_t mouse = 0;
#endif
    [self send:Traits mods:(uint32_t)dark | (uint32_t)keyboard << 1 | (uint32_t)UIAccessibilityIsReduceMotionEnabled() << 3 | mouse | more | left << 8 | right << 16
             a:(int32_t)lrint(scale * 1000) b:(int32_t)(bottom << 16 | top) text:nil];
}

- (void)safeAreaInsetsDidChange {
    [super safeAreaInsetsDidChange];
    [self sendTraits];
}

- (void)scroll:(CGFloat)dy {
    dy += _remainder;
    int32_t b = fixed(dy);
    _remainder = dy - b / 16.0;
    uint32_t x = (uint32_t)MAX(0, _origin.x), y = (uint32_t)MAX(0, _origin.y);
    [self send:Scroll mods:x << 16 | (y & 0xFFFF) a:0 b:b text:nil];
}

// Touch has no hover: leave nothing highlighted once the finger is up and the list is still. A mouse stays where it is.
- (void)leave { if (_mouse) [self send:Move mods:0 a:fixed(_previous.x) b:fixed(_previous.y) text:nil]; else [self send:Move mods:0 a:fixed(-1) b:fixed(-1) text:nil]; }

// When what is drawn now is seen, in nanoseconds: in a refresh, the moment the screen shows it. Everything that moves
// is placed for that moment, so it steps evenly however late in the refresh its turn comes. It never goes back.
- (uint64_t)seenAt {
    CFTimeInterval now = CACurrentMediaTime(), at = _shows > now && _shows < now + 0.1 ? _shows : now;
    _stamp = MAX(_stamp, (uint64_t)(at * 1e9));
    return _stamp;
}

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
- (void)tock:(CADisplayLink *)link {
    if (_following > 0) {
        BOOL moved = [self fitKeyboard];
        if (link.timestamp > _following) _following = 0;
        if (moved) return;
    }
    // The finger's last place is all this refresh needs, and drawing it draws everything else that moves.
    if (_moving) { [self follow]; return; }
    if (_coast) {
        CFTimeInterval dt = MIN(MAX(link.timestamp - _coasted, 0), 0.05);
        _coasted = link.timestamp;
        // UIScrollView's normal deceleration rate, per millisecond.
        _coast *= pow(UIScrollViewDecelerationRateNormal, dt * 1000);
        if (_pastEnd) _coast *= 0.6;
        [self scroll:_coast * dt];
        if (fabs(_coast) < 10) { _coast = 0; [self leave]; }
        else _link.paused = NO;
        return;
    }
    [self send:_retry ? Resize : Tick mods:0 a:fixed(_size.width) b:fixed(_size.height) text:nil];
}

- (BOOL)send:(uint32_t)kind mods:(uint32_t)mods a:(int32_t)a b:(int32_t)b text:(NSData *)text {
    if (_suspended || !_renderer || !_handle || _inFlight || !NSThread.isMainThread) return NO;
    uint64_t handle = _handle;
    NSNumber *key = @(handle);
    NSMapTable<NSNumber *, BloodSurface *> *active = activeSurfaces();
    if ([active objectForKey:key]) return NO;
    _inFlight = YES;
    [active setObject:self forKey:key];
    CFTimeInterval began = CACurrentMediaTime(), waited = blood_waited_for_screen;
    _together = blood_native_shows();
    if (_together) [CATransaction begin];
    uint32_t requests = code.event(handle, kind, mods, a, b, [self seenAt],
                                   UIAccessibilityIsReduceMotionEnabled(), text.bytes, text.length);
    if (_together) [CATransaction commit];
    waited = blood_waited_for_screen - waited;
    [self timed:CACurrentMediaTime() - began - waited waited:waited kind:kind];
    // Closing the keyboard resizes the surface, which cancels a press. Close it on the release.
    if (kind == Down && _input.isFirstResponder) requests |= WantsKeyboard;
    if ([active objectForKey:key] == self) [active removeObjectForKey:key];
    _inFlight = NO;
    const char *trap = stopped();
#if BLOOD_RELOAD
    // Shown on screen, because the next save can fix it.
    if (trap && self.trapped) self.trapped(@(trap));
#endif
    if (trap) { NSLog(@"Blood frame failed: %s", trap); _link.paused = YES; return NO; }
    // A list that glides on needs every frame, whatever else was sent in between.
    _link.paused = !_retry && !(requests & WantsFrame) && !(_following > 0) && !_moving && _coast == 0;
    if (_link.paused) _ticked = 0;
    _grabbed = (requests & Dragging) != 0;
    _pastEnd = (requests & PastEnd) != 0;
    _panning = (requests & Panning) != 0;
    if (requests & FeelsTick) [_ticks selectionChanged];
    if (requests & FeelsKnock) [_knocks impactOccurred];
    if (requests & Snapshot) save(_handle, _snapshotURL);
    _editorBytes = requests >> 8;
    if (requests & WantsKeyboard) {
        _mirroring = YES;
        [self mirror:kind == UI_EV_COMMIT || kind == UI_EV_PREEDIT];
        if (!_input.isFirstResponder && [_input becomeFirstResponder]) [self mirror:NO];
        _mirroring = NO;
    } else if (_input.isFirstResponder || _input.hasText) {
        if (_input.isFirstResponder) { [_input resignFirstResponder]; [self performSelector:@selector(listen) withObject:nil afterDelay:0]; }
        _input.text = @"";
        _mirrored = 0;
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
    bench_event(took, waited);
#endif
    static NSInteger on = -1;
    static int n;
    static double all[240], longest;
    if (on < 0) on = [NSUserDefaults.standardUserDefaults integerForKey:@"BLOOD_TIMES"];
    if (!on) return;
    if (on > 1 && took > 0.004) NSLog(@"Blood slow: event %u took %.1f ms, of which %.1f ms to draw", kind, took * 1000, blood_drawing - waited * 1000);
    blood_drawing = 0;
    static double late;
    if (_touched > 0) { late = MAX(late, (CACurrentMediaTime() - _touched) * 1000); _touched = 0; }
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

- (void)keyboard {
    static const UIKeyboardType kinds[] = { UIKeyboardTypeDefault, UIKeyboardTypeNumberPad, UIKeyboardTypeDecimalPad,
        UIKeyboardTypeEmailAddress, UIKeyboardTypeURL, UIKeyboardTypePhonePad };
    UIKeyboardType kind = _fieldKeyboard < 6 ? kinds[_fieldKeyboard] : UIKeyboardTypeDefault;
    if (_input.keyboardType == kind) return;
    _input.keyboardType = kind;
    BOOL plain = kind == UIKeyboardTypeEmailAddress || kind == UIKeyboardTypeURL;
    _input.autocapitalizationType = plain ? UITextAutocapitalizationTypeNone : UITextAutocapitalizationTypeSentences;
    if (_input.isFirstResponder) [_input reloadInputViews];
}

// Blood's field is the truth, except for the selection right after UIKit made an edit.
- (void)mirror:(BOOL)edited {
    if (!_fieldText) return;
    BOOL switched = _mirrored != _field;
    NSRange at = _fieldSelection;
    if (edited && !switched) {
        // The app may have filtered the edit: keep the caret's distance from the end.
        at = [self selection];
        NSUInteger tail = _input.text.length - NSMaxRange(at);
        if (![_input.text isEqualToString:_fieldText]) at = NSMakeRange(_fieldText.length > tail ? _fieldText.length - tail : 0, 0);
    }
    [self keyboard];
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
    if (_mirroring || _inFlight || _mirrored != _field || ![field.text isEqualToString:_fieldText]) return;
    NSRange r = [self selection];
    if (!NSEqualRanges(r, _fieldSelection)) [self send:Select mods:0 a:(int32_t)r.location b:(int32_t)NSMaxRange(r) text:nil];
}

- (void)point:(uint32_t)kind at:(CGPoint)p {
    // While editing, a press waits: outside the field it would take the focus and close the keyboard.
    if (kind == Down) {
        _held = _input.isFirstResponder;
        if (_held) return;
    } else if (_held) {
        _held = NO;
        // A scroll goes to what is under the pointer, so it needs the position without the press.
        if (_finger) [self send:kind == UI_EV_BLUR ? Move : Down mods:0 a:fixed(_origin.x) b:fixed(_origin.y) text:nil];
    }
    [self send:kind mods:0 a:fixed(p.x) b:fixed(p.y) text:nil];
}
- (void)hover:(UIHoverGestureRecognizer *)recognizer {
    if (_finger || _wheeling) return;
    CGPoint p = [recognizer locationInView:self];
    if (_mouse) _previous = p;
    [self point:Move at:recognizer.state == UIGestureRecognizerStateEnded ? CGPointMake(-1, -1) : p];
}
// Up and down scrolls what is under the pointer and glides on. Sideways it moves what a finger would: a swiped row, a carousel, the page to go back.
- (void)trackpad:(UIPanGestureRecognizer *)g {
    if (_finger) return;
    CGPoint by = [g translationInView:self], at = [g locationInView:self];
    if (g.state == UIGestureRecognizerStateBegan) {
        _coast = _remainder = 0;
        _origin = at;
        _wheeling = NO;
        if (fabs(by.x) > fabs(by.y)) _wheeling = [self pan:PanBegin at:CGPointMake(at.x + by.x, at.y + by.y)];
        // Going back starts at the screen's edge for a finger, and anywhere for two on a trackpad.
        if (!_wheeling && by.x > fabs(by.y)) { _origin.x = 1; _wheeling = [self pan:PanBegin at:CGPointMake(1 + by.x, at.y)]; }
        if (_wheeling) return;
    }
    if (_wheeling) {
        BOOL over = g.state != UIGestureRecognizerStateBegan && g.state != UIGestureRecognizerStateChanged;
        [self pan:over ? g.state == UIGestureRecognizerStateEnded ? PanEnd : PanCancel : PanMove at:CGPointMake(_origin.x + by.x, _origin.y)];
        if (over) { _wheeling = _pans = NO; [self point:Move at:at]; }
        return;
    }
    _origin = at;
    [g setTranslation:CGPointZero inView:self];
    if (by.y) [self scroll:by.y];
    if (g.state != UIGestureRecognizerStateEnded) return;
    CGFloat v = [g velocityInView:self].y;
    if (fabs(v) > 60) [self glide:v];
}
// A notch of the wheel is a small push, so the page slides instead of jumping.
- (void)wheel:(UIPanGestureRecognizer *)g {
    if (_finger) return;
    _origin = [g locationInView:self];
    CGFloat by = [g translationInView:self].y;
    [g setTranslation:CGPointZero inView:self];
    // At the normal deceleration rate, a speed of v goes v / 2 points far.
    if (by) [self glide:(_coast * by > 0 ? _coast : 0) + by * 2];
}
- (void)glide:(CGFloat)v {
    _coast = MAX(-12000, MIN(12000, v));
    // From the frame that showed the finger last, so that the first step is as long as the rest.
    _coasted = _ticked > 0 ? _ticked : CACurrentMediaTime();
    _link.paused = _suspended;
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    _finger = touches.anyObject;
    _mouse = _finger.type == UITouchTypeIndirectPointer;
#if TARGET_OS_MACCATALYST
    _mouse = YES;
#endif
    _origin = _previous = [_finger locationInView:self];
    _dragging = _sliding = _pans = _moving = NO;
    _remainder = 0;
    _sampled = _origin.y;
    memset(_speeds, 0, sizeof _speeds);
    [self unrest];
    [self performSelector:@selector(rest) withObject:nil afterDelay:0.42 inModes:@[NSRunLoopCommonModes]];
    _moved = _finger.timestamp;
    // A finger on a moving list stops it, and does not press what is under it. A click means what it points at.
    _caught = !_mouse && _coast != 0;
    _coast = 0;
    if (!_caught) [self point:Down at:_origin];
}
// Tells Blood that the finger may be panning. Blood answers with Panning when something under it wants that.
- (BOOL)pan:(uint32_t)phase at:(CGPoint)p {
    uint32_t x = (uint32_t)MAX(0, MIN(_origin.x, 0x3FFF)), y = (uint32_t)MAX(0, MIN(_origin.y, 0x3FFF));
    [self send:Pan mods:phase << 28 | x << 14 | y a:fixed(p.x) b:fixed(p.y) text:nil];
    if (phase == PanBegin || phase == PanHold) _pans = _panning;
    if (_pans) _held = NO;
    return _pans;
}
- (void)rest {
    if (!_finger || _dragging || _sliding || _pans || _caught) return;
    if (!_knocks) _knocks = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    if ([self pan:PanHold at:_previous]) [_knocks impactOccurred];
}
- (void)unrest { [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(rest) object:nil]; }
// Remembers how fast the finger went, newest first.
- (void)sample:(CGFloat)y at:(NSTimeInterval)time {
    NSTimeInterval dt = time - _moved;
    if (dt <= 0) return;
    _speeds[2] = _speeds[1];
    _speeds[1] = _speeds[0];
    _speeds[0] = (y - _sampled) / dt;
    _sampled = y;
    _moved = time;
}
// How fast UIScrollView lets go of a page. The weights were found by comparing it with the touches it got: they are
// UIPanGestureRecognizer's own, smoothed once more. The place where the finger is lifted does not count.
- (CGFloat)letGo {
    CGFloat now = 0.2 * _speeds[0] + 0.8 * _speeds[1], before = 0.2 * _speeds[1] + 0.8 * _speeds[2];
    return 0.25 * now + 0.75 * before;
}
- (void)track:(UITouch *)touch {
    CGPoint p = [touch locationInView:self];
    if (_pans) { _previous = p; [self pan:PanMove at:p]; return; }
    if (_sliding) { [self point:Move at:p]; return; }
    if (!_dragging && hypot(p.x - _origin.x, p.y - _origin.y) > 7) {
        // A sideways drag belongs to the control under the finger, an up or down drag to the list.
        if (_grabbed && fabs(p.x - _origin.x) > fabs(p.y - _origin.y)) {
            _sliding = YES;
            [self point:Move at:p];
            return;
        }
        [self unrest];
        if (!_ticks) _ticks = [UISelectionFeedbackGenerator new];
        if ([self pan:PanBegin at:p]) return;
        // A mouse has a wheel to scroll with. Held down, it only presses.
        if (_mouse) { _sliding = YES; [self point:Move at:p]; return; }
        _dragging = YES;
        _previous = p;
        if (!_caught) [self point:UI_EV_BLUR at:_origin];
    }
    if (_dragging) {
        // EV_SCROLL uses content-motion sign (+b moves content down, matching AppKit scrollingDeltaY).
        CGFloat dy = p.y - _previous.y;
        _previous = p;
        if (dy) [self scroll:dy];
    }
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    if (!_finger || ![touches containsObject:_finger]) return;
    // Drawn by the next tick, once for each time the screen refreshes. Drawing here as well would use up the frames
    // Metal has to give, and then wait for one.
    _moving = YES;
    _link.paused = NO;
}
- (void)follow {
    if (!_moving) return;
    _moving = NO;
    if (!_finger) return;
    _touched = _finger.timestamp;
    CGPoint p = [_finger locationInView:self];
    // Sideways is not a scroll.
    if (_held && fabs(p.x - _origin.x) > MAX(7, fabs(p.y - _origin.y))) [self point:Move at:_origin];
    [self sample:p.y at:_touched];
    [self track:_finger];
    // A finger that keeps moving wants the next one too.
    _link.paused = NO;
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    if (!_finger || ![touches containsObject:_finger]) return;
    _moving = NO;
    NSTimeInterval still = _finger.timestamp - _moved;
    CGPoint end = [_finger locationInView:self];
    [self unrest];
    if (_pans) {
        [self pan:PanEnd at:end];
        _pans = NO;
        _finger = nil;
        _previous = end;
        [self leave];
        return;
    }
    if (_sliding || !_dragging || end.y != _previous.y) [self track:_finger];
    // A tap beside a native text view closes its keyboard, unless it is on something to press: a button keeps it.
    if (!_dragging && !_input.isFirstResponder && ![self pressableAt:end]) [self.window endEditing:YES];
    if (!_dragging && !_caught) [self point:Up at:end];
    _finger = nil;
    if (_mouse) _previous = end;
    // Resting the finger before lifting it stops the list.
    if (_dragging && still < 0.06 && fabs([self letGo]) > 30) {
        [self glide:[self letGo]];
    } else [self leave];
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)touches; (void)event;
    _moving = NO;
    [self unrest];
    if (_pans) [self pan:PanCancel at:_previous];
    _pans = NO;
    _finger = nil;
    if (!_caught) [self point:UI_EV_BLUR at:_origin];
    [self leave];
}
- (BOOL)accessibilityScroll:(UIAccessibilityScrollDirection)direction {
    if (direction != UIAccessibilityScrollDirectionDown && direction != UIAccessibilityScrollDirectionUp) return NO;
    [self point:Move at:CGPointMake(_size.width / 2, _size.height / 2)];
    CGFloat delta = _size.height / 3 * (direction == UIAccessibilityScrollDirectionDown ? -1 : 1);
    [self send:Scroll mods:(uint32_t)(_size.width / 2) << 16 | (uint32_t)(_size.height / 2) a:0 b:fixed(delta) text:nil];
    UIAccessibilityPostNotification(UIAccessibilityPageScrolledNotification, nil);
    return YES;
}
- (void)edited:(NSNotification *)notification {
    (void)notification;
    NSData *text = [_input.text dataUsingEncoding:NSUTF8StringEncoding];
    [self send:_input.markedTextRange ? UI_EV_PREEDIT : UI_EV_COMMIT mods:0 a:0 b:0 text:text];
    [self textFieldDidChangeSelection:_input];
}
- (BOOL)textField:(UITextField *)field shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)replacement {
    NSString *value = [field.text stringByReplacingCharactersInRange:range withString:replacement];
    NSUInteger bytes = [value lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    return (bytes <= _editorBytes || bytes < [field.text lengthOfBytesUsingEncoding:NSUTF8StringEncoding]) &&
           [value rangeOfCharacterFromSet:NSCharacterSet.newlineCharacterSet].location == NSNotFound;
}
- (BOOL)textFieldShouldReturn:(UITextField *)field {
    if (!field.markedTextRange) [self send:Key mods:0 a:UI_KEY_ENTER b:0 text:nil];
    return NO;
}
- (void)pressesBegan:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    UIKey *key = presses.anyObject.key;
    int code = key ? [self code:key] : 0;
    UIKeyModifierFlags held = key.modifierFlags;
    if (code) {
        [self send:Key mods:(held & UIKeyModifierCommand ? UI_MOD_CMD : 0) | (held & UIKeyModifierShift ? UI_MOD_SHIFT : 0) |
             (held & UIKeyModifierAlternate ? UI_MOD_OPT : 0) | (held & UIKeyModifierControl ? UI_MOD_CTRL : 0) a:code b:0 text:nil];
    } else [super pressesBegan:presses withEvent:event];
}
// While typing, the arrows and letters belong to the text.
- (int)code:(UIKey *)key {
    BOOL typing = _input.isFirstResponder;
    switch (key.keyCode) {
        case UIKeyboardHIDUsageKeyboardEscape: return UI_KEY_ESCAPE;
        case UIKeyboardHIDUsageKeyboardTab: return UI_KEY_TAB;
        case UIKeyboardHIDUsageKeyboardReturnOrEnter: return UI_KEY_ENTER;
        case UIKeyboardHIDUsageKeyboardUpArrow: return typing ? 0 : UI_KEY_UP;
        case UIKeyboardHIDUsageKeyboardDownArrow: return typing ? 0 : UI_KEY_DOWN;
        case UIKeyboardHIDUsageKeyboardLeftArrow: return typing ? 0 : UI_KEY_LEFT;
        case UIKeyboardHIDUsageKeyboardRightArrow: return typing ? 0 : UI_KEY_RIGHT;
        case UIKeyboardHIDUsageKeyboardHome: return typing ? 0 : UI_KEY_HOME;
        case UIKeyboardHIDUsageKeyboardEnd: return typing ? 0 : UI_KEY_END;
        case UIKeyboardHIDUsageKeyboardPageUp: return UI_KEY_PAGE_UP;
        case UIKeyboardHIDUsageKeyboardPageDown: return UI_KEY_PAGE_DOWN;
        default: break;
    }
    // Shortcuts of the app's own, such as Cmd-N. The menus take theirs first.
    NSString *c = key.charactersIgnoringModifiers.lowercaseString;
    BOOL shortcut = key.modifierFlags & (UIKeyModifierCommand | UIKeyModifierControl);
    return c.length == 1 && [c characterAtIndex:0] < 0x7F && (shortcut || !typing) ? [c characterAtIndex:0] : 0;
}
@end

@implementation BloodViewController {
    NSURL *_url;
    __weak BloodSurface *_surface;
#if BLOOD_RELOAD
    BloodReload *_reload;
#endif
}
- (instancetype)initWithSnapshotURL:(NSURL *)url {
    if ((self = [super initWithNibName:nil bundle:nil])) _url = url;
    return self;
}
// The clock goes with the page under it, like glass does.
- (UIStatusBarStyle)preferredStatusBarStyle {
    uint8_t on = _surface.clock;
    return on == 2 ? UIStatusBarStyleLightContent : on == 1 ? UIStatusBarStyleDarkContent : UIStatusBarStyleDefault;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    BloodSurface *surface = [[BloodSurface alloc] initWithFrame:CGRectZero];
    _surface = surface;
    __weak BloodViewController *me = self;
    surface.clockMoved = ^{ [UIView animateWithDuration:0.3 animations:^{ [me setNeedsStatusBarAppearanceUpdate]; }]; };
    surface.snapshotURL = _url;
    surface.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *edge = surface.edge = [UIView new];
    edge.userInteractionEnabled = NO;
    edge.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:edge];
    [self.view addSubview:surface];
    self.view.keyboardLayoutGuide.usesBottomSafeArea = NO;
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
#if BLOOD_RELOAD
    __weak BloodSurface *weak = surface;
    BloodReload *reload = _reload = [[BloodReload alloc] initWithView:self.view swap:^(BloodCode next) { return [weak swap:next] ?: @"no view"; }];
    surface.trapped = ^(NSString *words) { [reload note:words]; };
#endif
}
@end
