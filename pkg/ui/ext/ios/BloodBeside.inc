// Another app beside this one: what a seat of it draws is shown here, and the mouse and the keys go there. Both are apps
// of `vein dev` on this Mac, each a program of its own, so one that stops takes nothing of the other with it. Part of
// BloodViewController.m, after BloodSeats.inc.
//
// An app of `vein dev` listens on a Mach port whose name is made of its run's token, which only this user can read
// (`.vein/drive`, cli/do.blood). Whoever shows it says the token with everything and names a seat. Pictures come as
// IOSurfaces, so nothing is copied by the processor: BloodSeats.inc draws into one, and the port of it goes across. One that
// cannot be taken at once is left out, so a slow studio never holds up a game. When either side goes, the system says so.

//
// Whoever is shown is always an app of `vein dev`. Whoever shows one may be a finished app too, when it says so
// ("shows_apps": true in app.json, BLOOD_BESIDE here), as Vein Desktop does.

#if (BLOOD_RELOAD || BLOOD_BESIDE) && TARGET_OS_MACCATALYST && !BLOOD_GUEST
#import <CommonCrypto/CommonDigest.h>
#include <mach/mach.h>

extern kern_return_t bootstrap_look_up(mach_port_t, const char *, mach_port_t *);
extern kern_return_t bootstrap_check_in(mach_port_t, const char *, mach_port_t *);

// Raised when a message changes. Two that differ do not talk, and say so.
enum { BesideVersion = 1 };
enum { BesideOpen = 1, BesideEvent, BesideClose, BesideFrame, BesideRefused, BesideSeats };
// With BesideLooks no seat is shown: only who is at work there is told.
enum { BesideSmall = 1, BesideRuns = 2, BesideHeld = 4, BesideLooks = 8 };
enum { BesideText = 4096 };

// One message, either way. `port` is where to answer with an open, and the picture with a frame.
typedef struct {
    mach_msg_header_t head;
    mach_msg_body_t body;
    mach_msg_port_descriptor_t port;
    uint32_t version, verb, flags, size;
    uint64_t who, own;
    uint32_t kind, mods;
    int32_t a, b;
    char token[64];
    uint8_t text[BesideText];
} BesideWords;
typedef struct { BesideWords words; mach_msg_max_trailer_t end; } BesideHeard;

static NSString *beside_name(NSString *token) {
    NSData *of = [[@"beside " stringByAppendingString:token] dataUsingEncoding:NSUTF8StringEncoding];
    unsigned char sum[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(of.bytes, (CC_LONG)of.length, sum);
    NSMutableString *name = [@"dev.vein.beside." mutableCopy];
    for (int i = 0; i < 16; i++) [name appendFormat:@"%02x", sum[i]];
    return name;
}

// Sends `m`, with `port` in it when there is one, which goes with it. Never waits. NO when it was not taken.
static BOOL beside_send(mach_port_t to, BesideWords *m, mach_port_t port, mach_msg_type_name_t how) {
    m->version = BesideVersion;
    m->head.msgh_bits = MACH_MSGH_BITS_SET(MACH_MSG_TYPE_COPY_SEND, 0, 0, port ? MACH_MSGH_BITS_COMPLEX : 0);
    m->head.msgh_size = sizeof *m;
    m->head.msgh_remote_port = to;
    m->body.msgh_descriptor_count = port ? 1 : 0;
    m->port = (mach_msg_port_descriptor_t){ .name = port, .disposition = how, .type = MACH_MSG_PORT_DESCRIPTOR };
    kern_return_t k = mach_msg(&m->head, MACH_SEND_MSG | MACH_SEND_TIMEOUT, sizeof *m, 0, MACH_PORT_NULL, 0, MACH_PORT_NULL);
    if (k != KERN_SUCCESS && port && how == MACH_MSG_TYPE_MOVE_SEND) mach_port_deallocate(mach_task_self(), port);
    return k == KERN_SUCCESS;
}

// Hears what comes to `port`, on the main thread, until the source is cancelled. What is left of a message is let go.
static dispatch_source_t beside_hear(mach_port_t port, void (^heard)(BesideWords *m)) {
    dispatch_source_t in = dispatch_source_create(DISPATCH_SOURCE_TYPE_MACH_RECV, port, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(in, ^{
        BesideHeard *m = malloc(sizeof *m);
        for (int n = 0; m && n < 64; n++) {
            memset(&m->words, 0, offsetof(BesideWords, text));
            const mach_msg_option_t how = MACH_RCV_MSG | MACH_RCV_TIMEOUT | MACH_RCV_TRAILER_TYPE(MACH_MSG_TRAILER_FORMAT_0) | MACH_RCV_TRAILER_ELEMENTS(MACH_RCV_TRAILER_AUDIT);
            if (mach_msg(&m->words.head, how, 0, sizeof *m, port, 0, MACH_PORT_NULL) != KERN_SUCCESS) break;
            // Only a program of this user's is heard, and only a message as this file writes them.
            mach_msg_audit_trailer_t *from = (void *)((uint8_t *)m + round_msg(m->words.head.msgh_size));
            const BOOL ours = m->words.head.msgh_size == sizeof(BesideWords) && from->msgh_audit.val[1] == geteuid() /* its effective user; `audit_token_to_euid` is not for Catalyst */;
            const BOOL carries = m->words.head.msgh_bits & MACH_MSGH_BITS_COMPLEX;
            if (ours && m->words.size <= BesideText && (!carries || (m->words.body.msgh_descriptor_count == 1 && m->words.port.type == MACH_MSG_PORT_DESCRIPTOR))) {
                if (!carries) m->words.port.name = MACH_PORT_NULL;
                heard(&m->words);
            }
            mach_msg_destroy(&m->words.head);
        }
        free(m);
    });
    dispatch_source_set_cancel_handler(in, ^{ mach_port_mod_refs(mach_task_self(), port, MACH_PORT_RIGHT_RECEIVE, -1); });
    dispatch_resume(in);
    return in;
}

// Runs `gone` once nobody listens behind `port` any more, and gives the port back when the source is cancelled.
static dispatch_source_t beside_until(mach_port_t port, void (^gone)(void)) {
    dispatch_source_t end = dispatch_source_create(DISPATCH_SOURCE_TYPE_MACH_SEND, port, DISPATCH_MACH_SEND_DEAD, dispatch_get_main_queue());
    dispatch_source_set_event_handler(end, gone);
    dispatch_source_set_cancel_handler(end, ^{ mach_port_deallocate(mach_task_self(), port); });
    dispatch_resume(end);
    return end;
}

// MARK: The app that is shown

#if BLOOD_RELOAD

@implementation BloodSeat (Beside)
// What a key says, "É" for one, goes into the field that is typed in. NO when there is none, and the key is only a key.
- (BOOL)types:(NSData *)text {
    NSString *words = text ? [[NSString alloc] initWithData:text encoding:NSUTF8StringEncoding] : nil, *was = self.fieldText;
    if (!words.length || !was || !(self.asked & WantsKeyboard)) return NO;
    const NSUInteger from = MIN(self.fieldSelection.location, was.length), to = MIN(NSMaxRange(self.fieldSelection), was.length);
    [self send:UI_EV_COMMIT mods:0 a:0 b:0 text:[[was stringByReplacingCharactersInRange:NSMakeRange(from, to - from) withString:words] dataUsingEncoding:NSUTF8StringEncoding]];
    const int32_t caret = (int32_t)MIN(from + words.length, self.fieldText.length);
    [self send:Select mods:0 a:caret b:caret text:nil];
    return YES;
}
@end

// Somebody who shows a seat of this app.
@interface BesideGuest : NSObject
@property(nonatomic) uint64_t who;
@property(nonatomic) mach_port_t to;
@property(nonatomic) dispatch_source_t end;
@property(nonatomic) id watching;
@property(nonatomic, copy) NSString *seat;
@property(nonatomic) BOOL held;
// The last pictures sent: the other side takes hold of one only when it hears of it.
@property(nonatomic) NSMutableArray *sent;
@end
@implementation BesideGuest
@end

static NSMutableDictionary<NSNumber *, BesideGuest *> *guests;
static id<NSObject> beside_awake;

static void beside_hand(NSString *name, BOOL held) {
    BloodSeat *s = seats[name];
    if (held) [s lends]; else [s give];
    [BloodSeatClock look];
}
static BOOL beside_hands(NSString *seat) {
    for (BesideGuest *g in guests.allValues) if (g.held && [g.seat isEqualToString:seat]) return YES;
    return NO;
}
static void beside_leaves(BesideGuest *g) {
    if (!g || guests[@(g.who)] != g) return;
    [guests removeObjectForKey:@(g.who)];
    if (g.watching) blood_seat_unwatch(g.watching);
    if (g.held && !beside_hands(g.seat)) beside_hand(g.seat, NO);
    if (g.end) dispatch_source_cancel(g.end);
    BOOL shown = NO;
    for (BesideGuest *other in guests.allValues) shown = shown || other.watching;
    if (!shown && beside_awake) { [NSProcessInfo.processInfo endActivity:beside_awake]; beside_awake = nil; }
}
static void beside_refuse(mach_port_t to, uint64_t who, NSString *why) {
    BesideWords m = { .verb = BesideRefused, .who = who };
    NSData *words = [why dataUsingEncoding:NSUTF8StringEncoding];
    m.size = (uint32_t)MIN(words.length, BesideText);
    memcpy(m.text, words.bytes, m.size);
    beside_send(to, &m, MACH_PORT_NULL, 0);
}

// Who is at work in this app: a line for each seat, its name and then the address it opened last, and behind a 0x1f when
// somebody last asked something of it, which one built before that was there does not say.
static void beside_seats(BesideGuest *g) {
    NSMutableData *all = [NSMutableData new];
    for (NSDictionary *s in blood_seats()) {
        NSData *line = [[NSString stringWithFormat:@"%@ %@\x1f%@\n", s[@"name"], [s[@"at"] stringByReplacingOccurrencesOfString:@"\n" withString:@" "], s[@"worked"]] dataUsingEncoding:NSUTF8StringEncoding];
        if (all.length + line.length <= BesideText) [all appendData:line];
    }
    BesideWords m = { .verb = BesideSeats, .who = g.who, .size = (uint32_t)all.length };
    memcpy(m.text, all.bytes, all.length);
    beside_send(g.to, &m, MACH_PORT_NULL, 0);
}

static void beside_comes(BesideWords *m) {
    BesideGuest *g = guests[@(m->who)];
    if (!g) {
        g = [BesideGuest new];
        g.who = m->who;
        g.sent = [NSMutableArray new];
        // Its right to answer is kept: the message no longer has it.
        g.to = m->port.name;
        m->port.name = MACH_PORT_NULL;
        if (!g.to) return;
        if (!guests) guests = [NSMutableDictionary new];
        guests[@(g.who)] = g;
        __weak BesideGuest *weak = g;
        g.end = beside_until(g.to, ^{ beside_leaves(weak); });
    }
    if (m->flags & BesideLooks) { beside_seats(g); return; }
    // A program with no window in front is slowed down by the Mac, unless it says that somebody looks at it.
    if (!beside_awake) beside_awake = [NSProcessInfo.processInfo beginActivityWithOptions:NSActivityUserInitiatedAllowingIdleSystemSleep | NSActivityLatencyCritical reason:@"Shown in another app"];
    NSString *head = [[NSString alloc] initWithBytes:m->text length:m->size encoding:NSUTF8StringEncoding] ?: @"", *why = nil;
    NSString *name = [head componentsSeparatedByString:@" "].firstObject;
    const BOOL there = seats[name].handle && !seats[name].back;
    BloodSeat *s = seat_named(head, &why);
    if (!s) { beside_refuse(g.to, g.who, why); beside_leaves(g); return; }
    const BOOL held = m->flags & BesideHeld, had = g.held;
    NSString *before = g.seat;
    g.seat = name;
    g.held = held;
    if (had && !beside_hands(before)) beside_hand(before, NO);
    // It is asked to go somewhere. One that has only just begun puts back what it saved before that.
    if ([head componentsSeparatedByString:@" "].count > 2 && !(there && [s send:Address mods:0 a:0 b:[s.at hasPrefix:@"/"] ? AtPath : AtLink text:[s.at dataUsingEncoding:NSUTF8StringEncoding]])) [s returns];
    if (held) beside_hand(name, YES);
    if (g.watching) blood_seat_unwatch(g.watching);
    __weak BesideGuest *weak = g;
    g.watching = blood_seat_watch(name, m->flags & BesideSmall, m->flags & BesideRuns, ^(CVPixelBufferRef frame) {
        BesideGuest *on = weak;
        IOSurfaceRef of = CVPixelBufferGetIOSurface(frame);
        mach_port_t port = on && of ? IOSurfaceCreateMachPort(of) : MACH_PORT_NULL;
        if (!port) return;
        BesideWords f = { .verb = BesideFrame, .who = on.who, .own = clock_gettime_nsec_np(CLOCK_UPTIME_RAW) };
        beside_send(on.to, &f, port, MACH_MSG_TYPE_MOVE_SEND);
        [on.sent addObject:(__bridge id)frame];
        if (on.sent.count > 2) [on.sent removeObjectAtIndex:0];
    });
    beside_seats(g);
}

// Opens the door of this run. Once, and for as long as the program runs.
static void beside_open(void) {
    static dispatch_source_t door;
    NSString *token = [[NSUserDefaults.standardUserDefaults stringForKey:@"BLOOD_HOT"] componentsSeparatedByString:@":"].lastObject;
    if (door || token.length < 16 || token.length >= sizeof ((BesideWords *)0)->token) return;
    mach_port_t port = MACH_PORT_NULL;
    kern_return_t k = bootstrap_check_in(bootstrap_port, beside_name(token).UTF8String, &port);
    if (k != KERN_SUCCESS) { NSLog(@"Blood: no other app can show this one here (%d).", k); return; }
    // Keys that come up must not get lost while the app is busy with a long picture.
    mach_port_limits_t most = { .mpl_qlimit = MACH_PORT_QLIMIT_LARGE };
    mach_port_set_attributes(mach_task_self(), port, MACH_PORT_LIMITS_INFO, (mach_port_info_t)&most, MACH_PORT_LIMITS_INFO_COUNT);
    [NSNotificationCenter.defaultCenter addObserverForName:@"BloodSeats" object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *_) { for (BesideGuest *g in guests.allValues) beside_seats(g); }];
    door = beside_hear(port, ^(BesideWords *m) {
        const mach_port_t to = m->port.name;
        if (m->version != BesideVersion) {
            if (m->verb == BesideOpen && to) beside_refuse(to, m->who, @"This app was built by another Vein than the one that shows it. Start both again with the same.");
            return;
        }
        if (strnlen(m->token, sizeof m->token) != token.length || timingsafe_bcmp(m->token, token.UTF8String, token.length)) return;
        if (m->verb == BesideOpen) { beside_comes(m); return; }
        BesideGuest *g = guests[@(m->who)];
        if (m->verb == BesideClose) { beside_leaves(g); return; }
        BloodSeat *s = seats[g.seat];
        if (m->verb != BesideEvent || !g.held || !s.handle) return;
        s.own = m->own ? [s heard:m->own / 1e9] : 0;
        NSData *text = m->size ? [NSData dataWithBytes:m->text length:m->size] : nil;
        if (m->kind != Key) [s send:m->kind mods:m->mods a:m->a b:m->b text:text];
        else if (![s types:text] && m->a) [s send:Key mods:m->mods a:m->a b:m->b text:nil];
        s.own = 0;
    });
}

#endif

// MARK: The app that shows it

@class BesideView;
@interface BesideShow : NSObject
// `asked`: the address in what was asked last. `atWork`: who is at work there, as `beside_seats` writes it.
@property(nonatomic, copy) NSString *file, *head, *token, *said, *asked, *atWork;
@property(nonatomic) uint32_t flags;
@property(nonatomic) uint64_t who;
@property(nonatomic) mach_port_t to;
@property(nonatomic) dispatch_source_t in, end;
@property(nonatomic) mach_port_t back;
@property(nonatomic) BOOL over;
@property(nonatomic, copy) void (^frame)(CVPixelBufferRef);
@end

static NSHashTable<BesideShow *> *besides;
// Where each was asked to go, and in which run of it: only a new one is sent there again, and one that went on is left as it is.
static NSMutableDictionary<NSString *, NSArray<NSString *> *> *beside_went;

@implementation BesideShow {
    uint64_t _since, _last;
    int _count;
    double _late, _latest, _gap;
}
- (void)says:(NSString *)words {
    if ([_said isEqualToString:words]) return;
    _said = words;
    [NSNotificationCenter.defaultCenter postNotificationName:@"BloodBeside" object:nil userInfo:self.state];
}
- (NSDictionary<NSString *, NSString *> *)state {
    return @{ @"file": _file, @"seat": [_head componentsSeparatedByString:@" "].firstObject, @"why": _said ?: @"", @"atWork": _atWork ?: @"" };
}
- (BOOL)send:(BesideWords *)m port:(mach_port_t)port how:(mach_msg_type_name_t)how {
    if (!_to || !_token) return NO;
    m->who = _who;
    strlcpy(m->token, _token.UTF8String, sizeof m->token);
    return beside_send(_to, m, port, how);
}
// Asks the app, which runs or comes to run, for what its seat draws. It is looked for again until this is over: `vein dev`
// starts it anew when its native part changes, with another token.
- (void)opens {
    if (_over || _to) return;
    NSData *file = [NSData dataWithContentsOfFile:_file];
    NSDictionary *link = file ? [NSJSONSerialization JSONObjectWithData:file options:0 error:nil] : nil;
    NSString *token = [link isKindOfClass:NSDictionary.class] ? link[@"token"] : nil;
    mach_port_t to = MACH_PORT_NULL;
    if ([token isKindOfClass:NSString.class] && token.length && bootstrap_look_up(bootstrap_port, beside_name(token).UTF8String, &to) == KERN_SUCCESS) {
        _token = token;
        _to = to;
        __weak BesideShow *weak = self;
        _end = beside_until(to, ^{ [weak lost]; });
        [self asks:[self anew]];
        return;
    }
    [self says:@"It does not run."];
    [self again];
}
- (NSString *)place { return [NSString stringWithFormat:@"%@ %@", [_head componentsSeparatedByString:@" "].firstObject, _file]; }
- (void)goes:(NSString *)address {
    if (!beside_went) beside_went = [NSMutableDictionary new];
    beside_went[self.place] = @[address, _token ?: @""];
    if (_to) [self asks:address];
}
// The address this run of the app has not heard of yet.
- (NSString *)anew {
    NSArray<NSString *> *went = beside_went[self.place];
    if (!went || [went[1] isEqualToString:_token]) return nil;
    beside_went[self.place] = @[went[0], _token];
    return went[0];
}
- (void)again {
    __weak BesideShow *weak = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 2), dispatch_get_main_queue(), ^{ [weak opens]; });
}
// With the address it is to go to, when that is what is asked.
- (void)asks:(NSString *)at {
    _asked = at;
    BesideWords m = { .verb = BesideOpen, .flags = _flags };
    NSData *head = [at.length ? [NSString stringWithFormat:@"%@ %@", _head, at] : _head dataUsingEncoding:NSUTF8StringEncoding];
    m.size = (uint32_t)MIN(head.length, BesideText);
    memcpy(m.text, head.bytes, m.size);
    [self send:&m port:_back how:MACH_MSG_TYPE_MAKE_SEND];
}
- (void)lost {
    if (!_to) return;
    dispatch_source_cancel(_end);
    _end = nil;
    _to = MACH_PORT_NULL;
    _atWork = nil;
    // What comes next is a new run, also when `vein dev` gives it the same token.
    NSArray<NSString *> *went = beside_went[self.place];
    if (went) beside_went[self.place] = @[went[0], @""];
    [self says:@"It does not run."];
    if (!_over) [self again];
}
- (void)starts {
    if (mach_port_allocate(mach_task_self(), MACH_PORT_RIGHT_RECEIVE, &_back) != KERN_SUCCESS) return;
    // One picture on its way and one that waits: any more would only be late.
    mach_port_limits_t most = { .mpl_qlimit = 2 };
    mach_port_set_attributes(mach_task_self(), _back, MACH_PORT_LIMITS_INFO, (mach_port_info_t)&most, MACH_PORT_LIMITS_INFO_COUNT);
    arc4random_buf(&_who, sizeof _who);
    __weak BesideShow *weak = self;
    _in = beside_hear(_back, ^(BesideWords *m) {
        BesideShow *on = weak;
        if (!on || on.over || m->who != on.who) return;
        if (m->verb == BesideRefused) {
            [on says:[[NSString alloc] initWithBytes:m->text length:m->size encoding:NSUTF8StringEncoding] ?: @"It cannot be shown."];
            // Its window may be about to open.
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ if (weak.to && !weak.over) [weak asks:weak.asked]; });
            return;
        }
        if (m->verb == BesideSeats) {
            NSString *now = [[NSString alloc] initWithBytes:m->text length:m->size encoding:NSUTF8StringEncoding];
            if (!now || [now isEqualToString:on.atWork]) return;
            on.atWork = now;
            if (on.flags & BesideLooks) on.said = @"";
            if (on.said) [NSNotificationCenter.defaultCenter postNotificationName:@"BloodBeside" object:nil userInfo:on.state];
            return;
        }
        IOSurfaceRef of = m->verb == BesideFrame && m->port.name ? IOSurfaceLookupFromMachPort(m->port.name) : NULL;
        if (!of) return;
        [on timed:m->own];
        CVPixelBufferRef frame = NULL;
        if (CVPixelBufferCreateWithIOSurface(NULL, of, NULL, &frame) == kCVReturnSuccess) { [on says:@""]; on.frame(frame); }
        CVPixelBufferRelease(frame);
        CFRelease(of);
    });
    [self opens];
}
// Started with `-BLOOD_TIMES 1` it logs how many pictures came and how long after they were drawn there.
- (void)timed:(uint64_t)drawn {
    static NSInteger on = -1;
    if (on < 0) on = [NSUserDefaults.standardUserDefaults integerForKey:@"BLOOD_TIMES"];
    if (!on) return;
    const uint64_t now = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
    const double late = (now - drawn) / 1e6;
    if (!_since) _since = now;
    if (_last) _gap = MAX(_gap, (now - _last) / 1e6);
    _last = now;
    _late += late;
    _latest = MAX(_latest, late);
    if (++_count < 300) return;
    NSLog(@"Blood beside: %.1f pictures a second, %.2f ms after they were drawn, at most %.2f ms; longest gap %.1f ms", _count / ((now - _since) / 1e9), _late / _count, _latest, _gap);
    _count = 0;
    _since = now;
    _late = _latest = _gap = 0;
}
- (void)ends {
    if (_over) return;
    _over = YES;
    BesideWords m = { .verb = BesideClose };
    [self send:&m port:MACH_PORT_NULL how:0];
    if (_end) dispatch_source_cancel(_end);
    if (_in) dispatch_source_cancel(_in);
    _to = MACH_PORT_NULL;
}
- (void)holds:(BOOL)held {
    const uint32_t flags = held ? _flags | BesideHeld | BesideRuns : _flags & ~BesideHeld;
    if (flags == _flags) return;
    _flags = flags;
    if (_to) [self asks:nil];
}
@end

// The mouse and the keys over the picture: as the window's own view hears them, and then said to the other app. Several may be
// there at once. The mouse is heard by the one it is over, and the keys go to one: the one pressed last, or the one the mouse
// came over last while nothing is typed in the window itself.
@interface BesideView : BloodSurface
@property(nonatomic, weak) BesideShow *show;
@end
static __weak BesideView *keyed;
@implementation BesideView
- (BOOL)apart { return YES; }
- (void)didMoveToWindow {}
- (void)takesKeys {
    BesideView *before = keyed;
    if (before != self) {
        [before letsGo];
        [before leaveModifiers];
        keyed = self;
        [self hearModifiers];
    }
    [self listen];
}
- (void)hover:(UIHoverGestureRecognizer *)recognizer {
    if (recognizer.state == UIGestureRecognizerStateBegan && !shown.input.isFirstResponder) [self takesKeys];
    [super hover:recognizer];
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self takesKeys];
    if (_show) {
        NSMutableDictionary *pressed = [_show.state mutableCopy];
        pressed[@"pressed"] = @"1";
        [NSNotificationCenter.defaultCenter postNotificationName:@"BloodBeside" object:nil userInfo:pressed];
    }
    [super touchesBegan:touches withEvent:event];
}
- (void)layoutSubviews {}
- (void)safeAreaInsetsDidChange {}
- (UIEdgeInsets)safeAreaInsets { return UIEdgeInsetsZero; }
- (void)sendTraits:(uint32_t)more {}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)event { return CGRectContainsPoint(self.bounds, p); }
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesEnded:touches withEvent:event];
    [self listen];
}
- (BOOL)send:(uint32_t)kind mods:(uint32_t)mods a:(int32_t)a b:(int32_t)b text:(NSData *)text {
    if (!_show.to || text.length > BesideText) return NO;
    BesideWords m = { .verb = BesideEvent, .kind = kind, .mods = mods, .a = a, .b = b, .own = self.own, .size = (uint32_t)text.length };
    memcpy(m.text, text.bytes, text.length);
    return [_show send:&m port:MACH_PORT_NULL how:0];
}
// A key goes across with what it says: only the other app knows whether that is typed or a key of the game's.
- (void)pressesBegan:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    UIKey *key = presses.anyObject.key;
    const BOOL says = key.characters.length && !(key.modifierFlags & (UIKeyModifierCommand | UIKeyModifierControl))
        && [key.characters rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location == NSNotFound && ![key.characters hasPrefix:@"UIKey"]
        && !([key.characters characterAtIndex:0] >= 0xF700 && [key.characters characterAtIndex:0] <= 0xF8FF);
    if (!says) { [super pressesBegan:presses withEvent:event]; return; }
    [self send:Key mods:modsOf(key.modifierFlags) a:[self code:key] b:placeOf(key) text:[key.characters dataUsingEncoding:NSUTF8StringEncoding]];
}
// What is down comes up: the keys that do so elsewhere are never said.
- (void)letsGo {
    [self send:Mods mods:0 a:0 b:0 text:nil];
    [self send:KeyUp mods:0 a:0 b:0 text:nil];
}
@end

id blood_beside_watch(NSString *file, NSString *seat, CGSize size, bool small, bool runs, void (^frame)(CVPixelBufferRef)) {
    BesideShow *s = [BesideShow new];
    s.file = file;
    s.head = [NSString stringWithFormat:@"%@ %dx%d", seat, (int)size.width, (int)size.height];
    s.flags = (small ? BesideSmall : 0) | (runs ? BesideRuns : 0);
    s.frame = frame;
    if (!besides) besides = [NSHashTable weakObjectsHashTable];
    [besides addObject:s];
    [s starts];
    return s;
}
void blood_beside_unwatch(id watching) { [(BesideShow *)watching ends]; }
void blood_beside_look(NSArray<NSString *> *files) {
    static NSMutableDictionary<NSString *, BesideShow *> *looked;
    if (!looked) looked = [NSMutableDictionary new];
    for (NSString *file in looked.allKeys) if (![files containsObject:file]) { [looked[file] ends]; [looked removeObjectForKey:file]; }
    for (NSString *file in files) {
        if (looked[file]) continue;
        BesideShow *s = [BesideShow new];
        s.file = file;
        s.head = @"";
        s.flags = BesideLooks;
        s.frame = ^(CVPixelBufferRef _) {};
        if (!besides) besides = [NSHashTable weakObjectsHashTable];
        [besides addObject:s];
        looked[file] = s;
        [s starts];
    }
}
// How each that is shown stands: what "BloodBeside" says of it.
NSArray<NSDictionary<NSString *, NSString *> *> *blood_besides(void) {
    NSMutableArray *all = [NSMutableArray new];
    for (BesideShow *s in besides) if (!s.over && s.said) [all addObject:s.state];
    return all;
}

static BesideShow *beside_shown(NSString *file, NSString *seat) {
    for (BesideShow *s in besides) if (!s.over && !(s.flags & (BesideSmall | BesideLooks)) && [s.file isEqualToString:file] && [s.head hasPrefix:[seat stringByAppendingString:@" "]]) return s;
    return nil;
}
bool blood_beside_go(NSString *file, NSString *seat, NSString *address) {
    BesideShow *s = beside_shown(file, seat);
    if (!s || address.length > 1024) return false;
    [s goes:address];
    return true;
}
UIView *blood_beside_take(NSString *file, NSString *seat) {
    BesideShow *s = beside_shown(file, seat);
    if (!s) return nil;
    unsigned w = 0, h = 0;
    sscanf([s.head componentsSeparatedByString:@" "].lastObject.UTF8String, "%ux%u", &w, &h);
    BesideView *v = [[BesideView alloc] initWithFrame:CGRectMake(0, 0, w, h)];
    v.show = s;
    [v hears];
    [NSNotificationCenter.defaultCenter addObserver:v selector:@selector(letsGo) name:@"BloodLeft" object:nil];
    [s holds:YES];
    return v;
}
void blood_beside_give(UIView *view) {
    BesideView *v = (BesideView *)view;
    if (v.finger) [v touchesCancelled:[NSSet setWithObject:v.finger] withEvent:nil];
    [v letsGo];
    const BOOL had = keyed == v;
    [v leaveModifiers];
    if (had) keyed = nil;
    [NSNotificationCenter.defaultCenter removeObserver:v];
    [v removeFromSuperview];
    [v.show holds:NO];
    if (had) [shown listen];
}
#else
id blood_beside_watch(NSString *file, NSString *seat, CGSize size, bool small, bool runs, void (^frame)(CVPixelBufferRef)) { return frame; }
void blood_beside_unwatch(id watching) {}
void blood_beside_look(NSArray<NSString *> *files) {}
NSArray<NSDictionary<NSString *, NSString *> *> *blood_besides(void) { return @[]; }
bool blood_beside_go(NSString *file, NSString *seat, NSString *address) { return false; }
UIView *blood_beside_take(NSString *file, NSString *seat) { return nil; }
void blood_beside_give(UIView *view) {}
#endif
