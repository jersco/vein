// Seats: more than one looks at a `vein dev` app at the same time. The window is the person's. Each other one, by a name
// of its own, has the whole app once more in the same process: its own state, its own page and size, its own clock, drawn
// by a renderer without a window. What the app is made of, code and files, is there once. `vein do --seat NAME` speaks to
// one, which nothing in the window shows. Part of BloodViewController.m, on a Mac.
//
// A seat nobody asks anything of and nobody watches does nothing: its clock stands. While it is asked, the clock takes
// even steps, one for each turn of the main thread, so that the window goes on being drawn in between. While it waits for
// something from outside, a server or a picture, they come no faster than real time: `waits`.
//
// Watching one (`seats.live`) shows what is done there as it is done. It does not move its clock, unless whoever watches
// asks for that. The person can take it in hand (`blood_seat_take`): its own view then lies in the window, clear, over the
// picture of it, and hears the mouse and the keys as the window's does. Until it is given back, what `vein do` asks to do there
// waits for that, and what only looks is answered. A film of one (`vein do film`) is its clock in even steps, however long each takes to draw.

#if BLOOD_RELOAD && TARGET_OS_MACCATALYST && !BLOOD_GUEST
#import <AVFoundation/AVFoundation.h>

// The Swift half of a seat, with plugins of its own (pkg/native/ios/Plugin.swift): `was` is the handle it had, or 0, and
// `host` the one it has now, 0 when it goes. How many pictures it still waits for, and that with every other call.
extern void blood_native_seat(uint64_t was, uint64_t host);
extern int blood_native_loading(uint64_t host);
extern int blood_native_waits(uint64_t host);
bool ui_metal_apart(UiMetal *m, CVPixelBufferRef into, void (^done)(bool whole));

static const uint64_t SeatStep = NSEC_PER_SEC / 30;
static const CGFloat SeatDots = 2; // drawn this much finer than the pictures of it are
static const double SeatStays = 30 * 60; // seconds after its last request; what it saved stays

@interface BloodSeat : BloodSurface
@property(nonatomic, copy) NSString *name;
// The requests of `vein do` it has not answered.
@property(nonatomic) NSMutableSet<NSNumber *> *asks;
// Those of them that wait for something at real time, and those that came while it is on its way back, with their lines.
@property(nonatomic) NSMutableSet<NSNumber *> *paced;
@property(nonatomic) NSMutableArray<NSArray *> *later;
@property(nonatomic) CFTimeInterval next; // when its next step is due, by the clock of the Mac
@property(nonatomic) BOOL turning, draws, drawn, films, resting;
@property(nonatomic) BOOL handed;    // its person has it in hand
@property(nonatomic) NSMutableArray<NSArray *> *wants; // the requests that wait until it is given back: number, head, line and kind
@property(nonatomic) int64_t lag;    // how far its clock is behind the Mac's while it goes on
@property(nonatomic, copy) NSString *at; // the address it opened last
@property(nonatomic) int back;            // the steps it still takes to get back there, when it has started again
@property(nonatomic) NSData *opens;       // that address, until the app has taken it
@property(nonatomic) NSData *saved;       // what it saved when new code made it start again, until somebody needs it
@property(nonatomic) BOOL newer; // other code runs here than when it was last looked at
@property(nonatomic) uint64_t host;  // the handle the Swift half knows
@property(nonatomic) double born;    // the wall clock when its own began
@property(nonatomic) id last;        // the last small picture of it, for who comes to watch while it cannot be drawn
@property(nonatomic) double made;    // when it was named first: what the list of them goes by
@property(nonatomic) double used;    // when it was last asked something or watched, by the clock of the Mac
@property(nonatomic) int64_t worked; // when somebody last asked something of it, in seconds since 1970
@end

static NSMutableDictionary<NSString *, BloodSeat *> *seats;
static NSMutableDictionary<NSString *, NSString *> *seat_left; // the addresses of those that went

// Somebody who watches a seat: see `blood_seat_watch`.
@interface BloodWatch : NSObject
@property(nonatomic, copy) NSString *name;
@property(nonatomic) BOOL small, runs;
@property(nonatomic, copy) void (^frame)(CVPixelBufferRef);
@end
@implementation BloodWatch
@end
static NSMutableArray<BloodWatch *> *watches;
static NSString *seat_ask(NSString *head, uint32_t number, NSData *line, NSString *kind);
// The answer to a request, from here and not from the app.
static void seat_says(NSNumber *number, NSString *words) {
    [NSNotificationCenter.defaultCenter postNotificationName:@"BloodDrive" object:nil userInfo:@{ @"id": number, @"name": @"@drive", @"args": [words dataUsingEncoding:NSUTF8StringEncoding] }];
}
static BOOL seat_watched(NSString *name, BOOL small) {
    for (BloodWatch *w in watches) if (w.small == small && [w.name isEqualToString:name]) return YES;
    return NO;
}

// Tells whoever lists the seats, once for all that changed in this turn.
static void seats_news(void) {
    static BOOL told;
    if (told) return;
    told = YES;
    dispatch_async(dispatch_get_main_queue(), ^{ told = NO; [NSNotificationCenter.defaultCenter postNotificationName:@"BloodSeats" object:nil]; });
}

@implementation BloodSeat
- (BOOL)apart { return YES; }
- (uint64_t)seenAt { return self.stamp; }
- (void)wakeAfter:(uint32_t)ms {}
- (void)told:(NSData *)tree words:(NSData *)words {}
// In the window it is as large as ever, and its place there shows it smaller or larger.
- (void)didMoveToWindow { if (self.window) [self listen]; }
- (void)layoutSubviews {}
- (void)safeAreaInsetsDidChange {}
- (UIEdgeInsets)safeAreaInsets { return UIEdgeInsetsZero; }
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)event { return CGRectContainsPoint(self.bounds, p); }
- (uint64_t)heard:(NSTimeInterval)time { return (uint64_t)MAX((int64_t)(time * 1e9) - _lag, 0); }
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesEnded:touches withEvent:event];
    if (_handed) [self listen];
}
// The keys that are down are up, for what comes up elsewhere is never said.
- (void)letsGo {
    [self send:Mods mods:0 a:0 b:0 text:nil];
    [self send:KeyUp mods:0 a:0 b:0 text:nil];
}
// Another app shows it and hears the mouse and the keys for it (BloodBeside.inc): in hand, with no view of its own in a window.
- (void)lends { _handed = YES; }
- (void)take {
    if (_handed) return;
    _handed = YES;
    if (!self.form) [self hears];
    self.layer.opaque = NO;
    self.bounds = (CGRect){ .size = self.size };
    [self hearModifiers];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(letsGo) name:@"BloodLeft" object:nil];
}
// Whoever works here goes on with what they asked for meanwhile.
- (void)give {
    if (!_handed) return;
    if (self.finger) [self touchesCancelled:[NSSet setWithObject:self.finger] withEvent:nil];
    [self touch:HoverPhase at:CGPointMake(-1, -1) time:CACurrentMediaTime()];
    [self letsGo];
    _handed = NO;
    [self leaveModifiers];
    [NSNotificationCenter.defaultCenter removeObserver:self name:@"BloodLeft" object:nil];
    [self removeFromSuperview];
    [shown listen];
    NSArray<NSArray *> *wants = _wants;
    _wants = nil;
    for (NSArray *one in wants) {
        NSString *why = seat_ask(one[1], [one[0] unsignedIntValue], one[2], one[3]);
        if (why) seat_says(one[0], [@"no|" stringByAppendingString:why]);
    }
}
// A request that waits until it is given back. The command that asked waits a minute, so it hears before that why.
- (void)wants:(uint32_t)number head:(NSString *)head line:(NSData *)line kind:(NSString *)kind {
    if (!_wants) _wants = [NSMutableArray new];
    [_wants addObject:@[@(number), head, line, kind]];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 45 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if (![self forgets:@(number)]) return;
        seat_says(@(number), @"no|The person beside you has this seat in hand. It can be looked at (see, find, picture), and does what you ask once it is given back: ask again, or go on in a seat of another name.");
    });
}
- (BOOL)forgets:(NSNumber *)number {
    for (NSArray *one in _wants) if ([one[0] isEqual:number]) { [_wants removeObjectIdenticalTo:one]; return YES; }
    return NO;
}
// One refresh of the screen while its clock goes on. By the Mac's clock, so that a late refresh makes one longer step and
// not a slower world; what it was asked meanwhile may have taken it further, and it goes on from there.
- (void)flows:(CFTimeInterval)to {
    int64_t ns = (int64_t)(to * 1e9) - _lag - (int64_t)self.stamp;
    const int64_t most = NSEC_PER_SEC / 20, step = MIN(MAX(ns, 0), most);
    _lag += ns - step;
    [self stepDrawn:(uint64_t)step];
}
- (UITraitCollection *)traitCollection { return shown.traitCollection ?: [super traitCollection]; }
- (void)started { blood_native_seat(_host, self.handle); _host = self.handle; }
- (void)begin:(BOOL)fresh {
    [super begin:fresh];
    _newer = YES;
    // Who watches it sees what the new code draws.
    if (seat_watched(_name, YES) || seat_watched(_name, NO)) [self rests];
}
// What an app makes again for new code, it does in the draws after it. They take none of its time.
- (void)stands {
    for (int i = _newer ? 5 : 1; i > 0; i--) [self step:0];
    _newer = NO;
}
- (BOOL)skips {
    if (_draws) _drawn = YES;
    return !_draws;
}
- (BOOL)send:(uint32_t)kind mods:(uint32_t)mods a:(int32_t)a b:(int32_t)b text:(NSData *)text {
    blood_wall = _born + self.stamp / 1e9;
    BOOL took = [super send:kind mods:mods a:a b:b text:text];
    blood_wall = 0;
    return took;
}

// Opens it at its size, or gives it another. Nil, or why it cannot be.
- (NSString *)opened:(CGSize)size {
    BOOL anew = NO;
    if (self.handle && self.renderer && CGSizeEqualToSize(size, self.size)) return nil;
    if (!self.handle) {
        self.stamp = NSEC_PER_SEC;
        _born = NSDate.date.timeIntervalSince1970;
        NSData *data = _saved ?: readSaved(self.snapshotURL);
        _saved = nil;
        self.handle = code.open(data.bytes, data.length);
        if (!self.handle) return [NSString stringWithFormat:@"The seat cannot be opened: %s", stopped() ?: "what it saved makes no sense"];
        [self started];
        anew = YES;
    }
    if (!self.renderer) {
        self.renderer = ui_metal_create(NULL, (uint32_t)size.width, (uint32_t)size.height, SeatDots, true);
        if (!self.renderer) return @"There is no renderer for the seat.";
        [self registerFonts];
    } else ui_metal_resize(self.renderer, (uint32_t)size.width, (uint32_t)size.height, SeatDots);
    self.size = size;
    self.scale = SeatDots;
    [self sendTraits:4];
    [self send:Resize mods:0 a:fixed(size.width) b:fixed(size.height) text:nil];
    if (anew) [self returns];
    return nil;
}
// New code cannot go on with what it held. To start takes a while, during which the window would stand: that waits until
// it is asked something again. Who watches it sees it come back at once.
- (BOOL)waitsWith:(NSData *)saved {
    _saved = saved;
    [_asks removeAllObjects];
    [_paced removeAllObjects];
    [_later removeAllObjects];
    _back = 0;
    dispatch_async(dispatch_get_main_queue(), ^{ if (seat_watched(self.name, NO)) [self opened:self.size]; });
    return YES;
}

// Its clock goes on by one step.
- (void)step:(uint64_t)ns {
    if (!self.handle) return;
    self.stamp += ns;
    [self showFresh];
    [self send:Tick mods:0 a:fixed(self.size.width) b:fixed(self.size.height) text:nil];
}

// Draws the page as it is now. Whether there is a picture of it.
- (BOOL)draw {
    if (!self.handle) return NO;
    _drawn = NO;
    _draws = YES;
    [self send:Resize mods:0 a:fixed(self.size.width) b:fixed(self.size.height) text:nil];
    _draws = NO;
    return _drawn && !self.retry;
}

// One step of the clock, drawn, and shown to who watches.
- (BOOL)stepDrawn:(uint64_t)ns {
    _drawn = NO;
    _draws = YES;
    [self step:ns];
    _draws = NO;
    // Nothing on it had changed: the picture there is still holds, unless it is of before.
    BOOL there = (_drawn && !self.retry) || [self draw];
    if (there) [self share];
    return there;
}

// Gives the last picture to who watches.
- (void)share {
    for (int small = 0; small < 2; small++) {
        if (!seat_watched(_name, small)) continue;
        const int level = small ? 3 : 0;
        CVPixelBufferRef into = seat_buffer((size_t)(self.size.width * SeatDots) >> level, (size_t)(self.size.height * SeatDots) >> level);
        NSString *name = _name;
        if (into) ui_metal_apart(self.renderer, into, ^(bool whole) {
            if (whole && small) self.last = (__bridge id)into;
            if (whole) for (BloodWatch *w in [watches copy]) if (w.small == small && [w.name isEqualToString:name]) w.frame(into);
        });
        CVPixelBufferRelease(into);
    }
}
// Something was done here. Once nothing is asked for a moment, who watches gets how it stands now.
- (void)rests {
    if (_resting) return;
    _resting = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 150 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        self.resting = NO;
        if (self.asks.count || self.films) { [self rests]; return; }
        seats_news();
        if (self.newer) [self stands];
        if ((seat_watched(self.name, YES) || seat_watched(self.name, NO)) && [self draw]) [self share];
    });
}

// Nobody has used it for long: it goes, and is made again from what it saved and goes back to its address when it is named again.
- (void)idles {
    _used = CACurrentMediaTime();
    __weak BloodSeat *weak = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((SeatStays + 1) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        BloodSeat *s = weak;
        if (!s || seats[s.name] != s || CACurrentMediaTime() - s.used < SeatStays) return;
        if (s.asks.count || s.films || s.back || seat_watched(s.name, NO)) { [s idles]; return; }
        if (!seat_left) seat_left = [NSMutableDictionary new];
        seat_left[s.name] = s.at;
        blood_native_seat(s.host, 0);
        [seats removeObjectForKey:s.name];
        seats_news();
    });
}

// It goes back to what it was asked to look at. The first steps let the app put back what it saved, and the rest are for the page of the address to come to rest.
- (void)returns {
    if (!_at.length) return;
    _opens = [_at dataUsingEncoding:NSUTF8StringEncoding];
    _back = 60;
    [self turns];
}
- (void)turns {
    if (_turning) return;
    _turning = YES;
    _next = CACurrentMediaTime();
    dispatch_async(dispatch_get_main_queue(), ^{ [self turn]; });
}
- (void)turn {
    if (_back > 0 && --_back < 45 && _opens && [self send:Address mods:0 a:0 b:[_at hasPrefix:@"/"] ? AtPath : AtLink text:_opens]) _opens = nil;
    while (!_back && _later.count) {
        NSArray *first = _later.firstObject;
        [_later removeObjectAtIndex:0];
        if (![self takes:first[0] line:first[1]])
            seat_says(first[0], @"no|The seat cannot take a request now.");
    }
    if (!_asks.count && !_back) { _turning = NO; [self rests]; return; }
    if (seat_watched(_name, NO)) [self stepDrawn:SeatStep]; else [self step:SeatStep];
    const CFTimeInterval now = CACurrentMediaTime();
    // Behind by a little, because a step took long, it catches up.
    _next = self.waits ? MAX(_next + (double)SeatStep / NSEC_PER_SEC, now - 0.25) : now;
    if (_next <= now) dispatch_async(dispatch_get_main_queue(), ^{ [self turn]; });
    else dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((_next - now) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self turn]; });
}
// Whether its seconds have to be real ones: something from outside is to come, or somebody asked to wait for that.
- (BOOL)waits { return _paced.count || blood_native_waits(self.handle) > 0; }
- (BOOL)takes:(NSNumber *)number line:(NSData *)line {
    if ([self send:280 /* drive.wire.EV_DRIVE */ mods:0 a:number.intValue b:0 text:line]) return YES;
    [self over:number];
    return NO;
}
- (BOOL)asked:(uint32_t)number line:(NSData *)line paced:(BOOL)paced {
    if (!_asks.count) seats_news();
    _worked = (int64_t)NSDate.date.timeIntervalSince1970;
    [_asks addObject:@(number)];
    if (paced) [_paced addObject:@(number)];
    // On its way back it is not where whoever asks believes it to be.
    if (_back) [_later addObject:@[@(number), line]];
    else if (![self takes:@(number) line:line]) return NO;
    [self turns];
    return YES;
}
// A request was answered, or nobody waits for its answer any more.
- (void)over:(NSNumber *)number {
    [self forgets:number];
    [_asks removeObject:number];
    [_paced removeObject:number];
    [_later filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSArray *one, NSDictionary *_) { return ![one[0] isEqual:number]; }]];
}

static NSURL *seat_folder(void);
static NSData *seat_png(CVPixelBufferRef from, CGRect box);
static CVPixelBufferRef seat_buffer(size_t w, size_t h) CF_RETURNS_RETAINED {
    // One is taken again once nobody shows it any more.
    static NSMutableDictionary<NSString *, id> *pools;
    if (!pools) pools = [NSMutableDictionary new];
    NSString *size = [NSString stringWithFormat:@"%zux%zu", w, h];
    if (!pools[size]) {
        CVPixelBufferPoolRef pool = NULL;
        NSDictionary *how = @{ (id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA), (id)kCVPixelBufferWidthKey: @(w), (id)kCVPixelBufferHeightKey: @(h),
                               (id)kCVPixelBufferIOSurfacePropertiesKey: @{}, (id)kCVPixelBufferMetalCompatibilityKey: @YES };
        CVPixelBufferPoolCreate(NULL, NULL, (__bridge CFDictionaryRef)how, &pool);
        pools[size] = CFBridgingRelease(pool);
    }
    CVPixelBufferRef made = NULL;
    if (pools[size]) CVPixelBufferPoolCreatePixelBuffer(NULL, (__bridge CVPixelBufferPoolRef)pools[size], &made);
    return made;
}

// Runs `then` once every picture on its page is there: what its last frame asked for is only being asked for now. At
// `end`, by the clock of the Mac, it runs all the same: a server may never answer.
- (void)loadedBy:(CFTimeInterval)end waited:(BOOL)waited then:(void (^)(void))then {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, waited ? 5 * NSEC_PER_MSEC : 0), dispatch_get_main_queue(), ^{
        const BOOL late = CACurrentMediaTime() >= end;
        if (!late && blood_native_loading(self.handle) > 0) { [self loadedBy:end waited:YES then:then]; return; }
        // The first of them can be what the page needs to ask for others.
        if (!late && waited) { [self step:0]; [self loadedBy:end waited:NO then:then]; return; }
        then();
    });
}
- (void)loadedThen:(void (^)(void))then { [self loadedBy:CACurrentMediaTime() + 10 waited:NO then:then]; }

// The answer to a request for a picture of `box`, in points: a dot to a point.
- (void)picture:(CGRect)box answer:(void (^)(NSString *))answer {
    [self stands];
    [self loadedThen:^{ [self pictured:box answer:answer]; }];
}
- (void)pictured:(CGRect)box answer:(void (^)(NSString *))answer {
    CVPixelBufferRef into = [self draw] ? seat_buffer((size_t)self.size.width, (size_t)self.size.height) : NULL;
    bool goes = into && ui_metal_apart(self.renderer, into, ^(bool whole) {
        if (!whole) { answer(@"no|The seat could not be drawn."); return; }
        CVPixelBufferRetain(into);
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            NSData *png = seat_png(into, box);
            CVPixelBufferRelease(into);
            answer(png ? [@"png|" stringByAppendingString:[png base64EncodedStringWithOptions:0]] : @"no|The picture could not be written.");
        });
    });
    CVPixelBufferRelease(into);
    if (!goes) { const char *why = stopped(); answer(why ? [NSString stringWithFormat:@"no|The app stopped: %s", why] : @"no|The seat could not be drawn."); }
}

// Films `secs` of its clock, `fps` pictures to each of them, into a file of its own in the app's folder, and answers with its path.
- (void)film:(double)secs fps:(int)fps answer:(void (^)(NSString *))answer {
    _worked = (int64_t)NSDate.date.timeIntervalSince1970;
    NSURL *file = [seat_folder() URLByAppendingPathComponent:[NSString stringWithFormat:@"%@.%@.mp4", _name, NSUUID.UUID.UUIDString]];
    const size_t w = (size_t)self.size.width, h = (size_t)self.size.height;
    AVAssetWriter *writer = [AVAssetWriter assetWriterWithURL:file fileType:AVFileTypeMPEG4 error:nil];
    AVAssetWriterInput *input = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:@{
        AVVideoCodecKey: AVVideoCodecTypeH264, AVVideoWidthKey: @(w), AVVideoHeightKey: @(h),
        AVVideoColorPropertiesKey: @{ AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2 },
        AVVideoCompressionPropertiesKey: @{ AVVideoAverageBitRateKey: @((double)(w * h) * fps * 0.3), AVVideoExpectedSourceFrameRateKey: @(fps), AVVideoMaxKeyFrameIntervalKey: @(fps) } }];
    AVAssetWriterInputPixelBufferAdaptor *into = [AVAssetWriterInputPixelBufferAdaptor assetWriterInputPixelBufferAdaptorWithAssetWriterInput:input sourcePixelBufferAttributes:nil];
    if (!writer || ![writer canAddInput:input]) { answer(@"no|A film of this size cannot be written."); return; }
    [writer addInput:input];
    if (![writer startWriting]) { answer([@"no|The film cannot be written: " stringByAppendingString:writer.error.localizedDescription ?: @"?"]); return; }
    [writer startSessionAtSourceTime:kCMTimeZero];
    _films = YES;
    seats_news();
    [self stands];
    [self loadedThen:^{ [self filmed:0 of:MAX(1, (int)lround(secs * fps)) fps:fps from:self.stamp input:into writer:writer answer:answer]; }];
}
- (void)filmed:(int)n of:(int)all fps:(int)fps from:(uint64_t)from input:(AVAssetWriterInputPixelBufferAdaptor *)into writer:(AVAssetWriter *)writer answer:(void (^)(NSString *))answer {
    void (^over)(NSString *) = ^(NSString *words) { self.films = NO; [self idles]; [self rests]; answer(words); };
    if (n == all) {
        [into.assetWriterInput markAsFinished];
        [writer finishWritingWithCompletionHandler:^{
            BOOL whole = writer.status == AVAssetWriterStatusCompleted;
            dispatch_async(dispatch_get_main_queue(), ^{ over(whole ? [@"ok|" stringByAppendingString:writer.outputURL.path] : @"no|The film could not be finished."); });
        }];
        return;
    }
    if (!into.assetWriterInput.readyForMoreMediaData && writer.status == AVAssetWriterStatusWriting) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ [self filmed:n of:all fps:fps from:from input:into writer:writer answer:answer]; });
        return;
    }
    // Counted from the start, so that the steps add up to the seconds asked for.
    uint64_t to = from + (uint64_t)n * NSEC_PER_SEC / (uint64_t)fps;
    CVPixelBufferRef frame = [self stepDrawn:to - self.stamp] ? seat_buffer((size_t)self.size.width, (size_t)self.size.height) : NULL;
    bool goes = frame && ui_metal_apart(self.renderer, frame, ^(bool whole) {
        if (whole && [into appendPixelBuffer:frame withPresentationTime:CMTimeMake(n, fps)]) { [self filmed:n + 1 of:all fps:fps from:from input:into writer:writer answer:answer]; return; }
        [writer cancelWriting];
        over(@"no|A picture of the film could not be taken.");
    });
    CVPixelBufferRelease(frame);
    if (goes) return;
    [writer cancelWriting];
    const char *why = stopped();
    over(why ? [NSString stringWithFormat:@"no|The app stopped: %s", why] : @"no|The seat could not be drawn.");
}

static NSData *seat_png(CVPixelBufferRef from, CGRect box) {
    CVPixelBufferLockBaseAddress(from, kCVPixelBufferLock_ReadOnly);
    size_t w = CVPixelBufferGetWidth(from), h = CVPixelBufferGetHeight(from);
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef over = CGBitmapContextCreate(CVPixelBufferGetBaseAddress(from), w, h, 8, CVPixelBufferGetBytesPerRow(from), space,
                                              (uint32_t)kCGImageAlphaNoneSkipFirst | (uint32_t)kCGBitmapByteOrder32Little);
    CGImageRef all = over ? CGBitmapContextCreateImage(over) : NULL;
    CGRect part = CGRectIntersection(CGRectIntegral(box), CGRectMake(0, 0, w, h));
    CGImageRef one = all && !CGRectIsEmpty(part) ? CGImageCreateWithImageInRect(all, part) : NULL;
    NSData *png = one ? UIImagePNGRepresentation([UIImage imageWithCGImage:one]) : nil;
    CGImageRelease(one);
    CGImageRelease(all);
    CGContextRelease(over);
    CGColorSpaceRelease(space);
    CVPixelBufferUnlockBaseAddress(from, kCVPixelBufferLock_ReadOnly);
    return png;
}
@end

// The seat that answers request `number`, or nil when it is the window's.
static BloodSeat *seat_asked(uint32_t number) {
    for (BloodSeat *s in seats.allValues) if ([s.asks containsObject:@(number)]) return s;
    return nil;
}

// Where seats keep what they save, and their films until those are fetched. One nobody fetched goes at the next start.
static NSURL *seat_folder(void) {
    static NSURL *folder;
    if (folder) return folder;
    NSFileManager *files = NSFileManager.defaultManager;
    folder = [BloodStateURL().URLByDeletingLastPathComponent URLByAppendingPathComponent:@"apart" isDirectory:YES];
    [files createDirectoryAtURL:folder withIntermediateDirectories:YES attributes:nil error:nil];
    for (NSURL *one in [files contentsOfDirectoryAtURL:folder includingPropertiesForKeys:nil options:0 error:nil]) if ([one.pathExtension isEqualToString:@"mp4"]) [files removeItemAtURL:one error:nil];
    return folder;
}

// The seat a request is for, made when it is named first: `head` is its name and its size, as in `look 1280x800`, with
// `0x0` for the one it has, and then the address it is asked to open, if that is what is asked. Or why there is none.
static BloodSeat *seat_named(NSString *head, NSString **why) {
    NSArray<NSString *> *parts = [head componentsSeparatedByString:@" "];
    NSString *name = parts.firstObject;
    NSCharacterSet *odd = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789-"].invertedSet;
    if (!name.length || name.length > 24 || [name rangeOfCharacterFromSet:odd].length) { *why = @"A seat's name is small letters, digits and -, 24 at most."; return nil; }
    unsigned w = 0, h = 0;
    if (parts.count > 1 && sscanf(parts[1].UTF8String, "%ux%u", &w, &h) != 2) { *why = @"After a seat's name comes its size, such as 1280x800."; return nil; }
    if ((w || h) && (w < 64 || h < 64 || w > 4096 || h > 4096)) { *why = @"A seat is 64 to 4096 points wide and high."; return nil; }
    if (!shown.handle && !blood_unseen()) { *why = @"The app has no window yet."; return nil; }
    BloodSeat *s = seats[name];
    if (!s) {
        s = [[BloodSeat alloc] initWithFrame:CGRectZero];
        s.name = name;
        s.made = CACurrentMediaTime();
        if (parts.count < 3) s.at = seat_left[name];
        s.asks = [NSMutableSet new];
        s.paced = [NSMutableSet new];
        s.later = [NSMutableArray new];
        s.snapshotURL = [seat_folder() URLByAppendingPathComponent:name];
    }
    if (s.films) { *why = @"This seat is being filmed. Ask again when the film is there."; return nil; }
    *why = [s opened:w ? CGSizeMake(w, h) : s.size.width > 0 ? s.size : CGSizeMake(1280, 800)];
    if (*why) return nil;
    if (!seats) seats = [NSMutableDictionary new];
    if (!seats[name]) seats_news();
    seats[name] = s;
    [s idles];
    if (parts.count > 2) s.at = [[parts subarrayWithRange:NSMakeRange(2, parts.count - 2)] componentsJoinedByString:@" "];
    return s;
}
static NSString *seat_ask(NSString *head, uint32_t number, NSData *line, NSString *kind) {
    NSString *why = nil;
    BloodSeat *in = seats[[head componentsSeparatedByString:@" "].firstObject];
    // Its size and its address too are the business of whoever has it in hand.
    if (in.handed && ![kind isEqualToString:@"looks"]) { [in wants:number head:head line:line kind:kind]; return nil; }
    if (in.handed) return [in asked:number line:line paced:NO] ? nil : @"The seat cannot take a request now.";
    BloodSeat *s = seat_named(head, &why);
    return !s ? why : [s asked:number line:line paced:[kind isEqualToString:@"paced"]] ? nil : @"The seat cannot take a request now.";
}
static void seat_film(NSString *head, double secs, int fps, void (^answer)(NSString *)) {
    NSString *why = nil;
    BloodSeat *s = seat_named(head, &why);
    if (s.handed) answer(@"no|The person beside you has this seat in hand. Film a seat of another name, or ask again.");
    else if (!s) answer([@"no|" stringByAppendingString:why]);
    else if (s.back) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ seat_film(head, secs, fps, answer); });
    else if (s.asks.count) answer(@"no|The seat is still doing something else.");
    else if ((int)s.size.width % 2 || (int)s.size.height % 2) answer(@"no|A film is an even number of points wide and high.");
    else [s film:secs fps:fps answer:answer];
}

NSArray<NSDictionary<NSString *, id> *> *blood_seats(void) {
    NSMutableArray *all = [NSMutableArray new];
    for (BloodSeat *s in [seats.allValues sortedArrayUsingComparator:^(BloodSeat *a, BloodSeat *b) { return [@(a.made) compare:@(b.made)]; }])
        [all addObject:@{ @"name": s.name, @"at": s.at ?: @"", @"width": @((int)s.size.width), @"height": @((int)s.size.height), @"busy": @(s.asks.count > 0 || s.films), @"worked": @(s.worked) }];
    return all;
}

// The clocks of the seats that go on while they are watched, one step for each refresh of the screen.
@interface BloodSeatClock : NSObject
@end
@implementation BloodSeatClock
static CADisplayLink *seat_clock;
+ (void)tick:(CADisplayLink *)link {
    for (BloodSeat *s in seats.allValues) {
        BOOL runs = s.handed;
        for (BloodWatch *w in watches) runs = runs || (w.runs && [w.name isEqualToString:s.name]);
        if (runs && !s.asks.count && !s.back && !s.films) [s flows:link.targetTimestamp];
    }
}
+ (void)look {
    BOOL runs = NO;
    for (BloodWatch *w in watches) runs = runs || w.runs;
    for (BloodSeat *s in seats.allValues) runs = runs || s.handed;
    if (runs && !seat_clock) {
        seat_clock = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
        // 30 a second: watched seats are pictures in another app, and every one is rendered
        // whole, on this thread, waiting for the GPU. At 60, several seats saturate the app
        // and each picture comes late and unevenly; 30 is smooth to watch and leaves the app its thread.
        seat_clock.preferredFrameRateRange = CAFrameRateRangeMake(30, 30, 30);
        [seat_clock addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }
    seat_clock.paused = !runs;
}
@end

id blood_seat_watch(NSString *name, bool small, bool runs, void (^frame)(CVPixelBufferRef)) {
    BloodWatch *w = [BloodWatch new];
    w.name = name;
    w.small = small;
    w.runs = runs;
    w.frame = frame;
    if (!watches) watches = [NSMutableArray new];
    [watches addObject:w];
    [BloodSeatClock look];
    // How it stands now, or stood when it was last drawn. While something is asked of it the next step shows that.
    dispatch_async(dispatch_get_main_queue(), ^{ BloodSeat *s = seats[name]; if (s && small && s.last && [watches containsObject:w]) w.frame((__bridge CVPixelBufferRef)s.last); if (s && !small && !s.handle) [s opened:s.size]; if (s && !s.asks.count && !s.back && !s.films && (!s.handle || [s draw])) [s share]; });
    return w;
}
void blood_seat_unwatch(id watching) {
    [watches removeObjectIdenticalTo:watching];
    [BloodSeatClock look];
}

UIView *blood_seat_take(NSString *name) {
    BloodSeat *s = seats[name];
    if (!s || [s opened:s.size.width > 0 ? s.size : CGSizeMake(1280, 800)]) return nil;
    [s take];
    [BloodSeatClock look];
    return s;
}
void blood_seat_give(NSString *name) {
    [seats[name] give];
    [BloodSeatClock look];
}

static NSArray<BloodSurface *> *seats_open(void) { return seats.allValues ?: @[]; }

// Shapes in assets/ were changed: whoever draws from one has it anew, the window and every seat. How many of them somebody
// draws from. One that cannot be read, or is empty, stays as it was.
extern void blood_asset_fresh(NSString *name, NSString *path);
bool ui_metal_door_again(UiMetal *m, const char *name, const uint8_t *data, uint64_t len);
static int seats_shapes(NSString *lines) {
    NSMutableSet<BloodSurface *> *on = [NSMutableSet new];
    int held = 0;
    NSArray<BloodSurface *> *all = shown ? [@[shown] arrayByAddingObjectsFromArray:seats_open()] : seats_open();
    for (NSString *line in [lines componentsSeparatedByString:@"\n"]) {
        NSArray<NSString *> *parts = [line componentsSeparatedByString:@"\t"];
        if (parts.count != 2) continue;
        NSData *file = [NSData dataWithContentsOfFile:parts[1]];
        if (!file.length) continue;
        blood_asset_fresh(parts[0], parts[1]);
        BOOL any = NO;
        for (BloodSurface *s in all) if (ui_metal_door_again(s.renderer, parts[0].UTF8String, file.bytes, file.length)) { any = YES; [on addObject:s]; }
        held += any;
    }
    for (BloodSurface *s in on) {
        if (!s.apart) [s send:Resize mods:0 a:fixed(s.size.width) b:fixed(s.size.height) text:nil];
        else [(BloodSeat *)s rests];
    }
    return held;
}

static void seats_join(BloodReload *reload) {
    reload.shapes = ^int(NSString *lines) { return seats_shapes(lines); };
    reload.seat = ^NSString *(NSString *head, uint32_t number, NSData *line, NSString *kind) { return seat_ask(head, number, line, kind); };
    reload.film = ^(NSString *head, double secs, int fps, void (^answer)(NSString *)) { seat_film(head, secs, fps, answer); };
    reload.over = ^(uint32_t number) { for (BloodSeat *s in seats.allValues) [s over:@(number)]; };
    reload.picture = ^BOOL(uint32_t number, CGRect box, void (^answer)(NSString *)) {
        BloodSeat *s = seat_asked(number);
        [s picture:box answer:answer];
        return s != nil;
    };
}
static BloodSurface *seen_by(uint64_t host) {
    if (host && shown.handle == host) return shown;
    for (BloodSeat *s in seats.allValues) if (host && s.handle == host) return s;
    return nil;
}
#else
NSArray<NSDictionary<NSString *, id> *> *blood_seats(void) { return @[]; }
id blood_seat_watch(NSString *name, bool small, bool runs, void (^frame)(CVPixelBufferRef)) { return frame; }
void blood_seat_unwatch(id watching) {}
UIView *blood_seat_take(NSString *name) { return nil; }
void blood_seat_give(NSString *name) {}
static BloodSurface *seen_by(uint64_t host) { return host && shown.handle == host ? shown : nil; }
static NSArray<BloodSurface *> *seats_open(void) { return @[]; }
#if BLOOD_RELOAD && !BLOOD_GUEST
static BloodSurface *seat_asked(uint32_t number) { return nil; }
static void seats_join(BloodReload *reload) {}
#endif
#endif
