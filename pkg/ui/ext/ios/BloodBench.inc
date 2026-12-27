// `vein measure`: a finger that follows a plan, and how long every frame took. Part of BloodViewController.m, and
// only in builds with BLOOD_BENCH=1. The finger enters where a real one does, so it measures what a person gets.

// Stands in for a UITouch. BloodSurface asks one only for these.
@interface BenchFinger : NSObject
@property(nonatomic) CGPoint at;
@property(nonatomic) NSTimeInterval timestamp;
@property(nonatomic) UITouchType type; // Direct, a finger.
@end
@implementation BenchFinger
- (CGPoint)locationInView:(UIView *)view { (void)view; return _at; }
@end

extern uint32_t ui_bench_leave, ui_bench_tell;
static double benchCPU, benchWait; // Milliseconds since the last refresh.

// The slowest events of a part, so that a hitch can be named. `after`: milliseconds since the finger left, or -1 while
// it is down. `picture`: how many pictures had been made since. `chip`: of `ms`, what went into encoding for the chip.
static struct { double ms, after, chip; unsigned picture, kind, did; } benchSlow[4];
static double benchLifted;
static unsigned benchPictures;
static void bench_event(double took, double waited, uint32_t kind, double chip, unsigned did) {
    benchCPU += took * 1000;
    benchWait += waited * 1000;
    if (did) benchPictures++;
    int least = 0;
    for (int i = 1; i < 4; i++) if (benchSlow[i].ms < benchSlow[least].ms) least = i;
    if (took * 1000 <= benchSlow[least].ms) return;
    benchSlow[least].ms = took * 1000;
    benchSlow[least].after = benchLifted > 0 ? MAX(0, (CACurrentMediaTime() - took - waited - benchLifted) * 1000) : -1;
    benchSlow[least].chip = MAX(chip, 0);
    benchSlow[least].picture = benchPictures;
    benchSlow[least].kind = kind;
    benchSlow[least].did = did;
}

// The app's scene delegate (pkg/native/ios/main.m), where a tapped link arrives.
@protocol BloodOpens
- (void)opened:(NSURL *)url;
@end

@interface BloodBench : NSObject
@end
@implementation BloodBench {
    BloodSurface *__weak _surface;
    CADisplayLink *_link;
    NSArray<NSArray *> *_plan;          // [[name, [step, …]], …]. A name of "" is not measured.
    NSUInteger _part, _step;
    BenchFinger *_finger;
    CGPoint _from, _by;
    NSTimeInterval _began, _lasts, _still, _held;
    NSMutableArray<NSNumber *> *_cpu, *_gpu, *_shown;
    double _waited;
    NSString *_opening, *_said;         // The link of "open", and what the screen said before it.
}
+ (void)start:(BloodSurface *)surface {
    static BloodBench *bench;
    NSString *plan = [NSUserDefaults.standardUserDefaults stringForKey:@"BLOOD_BENCH"];
    if (bench || !plan) return;
    NSData *data = [[NSData alloc] initWithBase64EncodedString:plan options:0];
    NSArray *parts = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
    if (![parts isKindOfClass:NSArray.class]) { fprintf(stderr, "BLOOD_BENCH: cannot read the plan\n"); exit(2); }
    bench = [BloodBench new];
    bench->_surface = surface;
    bench->_plan = parts;
    [bench clear];
#if !BLOOD_SHARE // A measuring build compiles the share screen too, which may not ask for this. Nothing measures it.
    UIApplication.sharedApplication.idleTimerDisabled = YES;
#endif
    __weak BloodBench *me = bench;
    ui_metal_watch_frames(surface.renderer, ^(double seconds) {
        dispatch_async(dispatch_get_main_queue(), ^{ BloodBench *b = me; if (b) [b->_gpu addObject:@(seconds * 1000)]; });
    }, ^(double at) {
        dispatch_async(dispatch_get_main_queue(), ^{ BloodBench *b = me; if (b && at > 0) [b->_shown addObject:@(at)]; });
    });
    bench->_link = [CADisplayLink displayLinkWithTarget:bench selector:@selector(tick:)];
    float most = (float)surface.window.screen.maximumFramesPerSecond;
    bench->_link.preferredFrameRateRange = CAFrameRateRangeMake(MIN(80, most), most, most);
    [bench->_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    // The first screen comes in, and shaders are built.
    bench->_began = CACurrentMediaTime();
    bench->_lasts = 1.5;
}
- (void)clear { _cpu = [NSMutableArray new]; _gpu = [NSMutableArray new]; _shown = [NSMutableArray new]; _waited = 0; memset(benchWork, 0, sizeof(benchWork)); memset(benchSlow, 0, sizeof(benchSlow)); }

- (void)tick:(CADisplayLink *)link {
    if (benchCPU > 0) [_cpu addObject:@(benchCPU)];
    _waited = MAX(_waited, benchWait);
    benchCPU = benchWait = 0;
    CFTimeInterval now = CACurrentMediaTime(), gone = now - _began;
    BloodSurface *s = _surface;
    if (!s) return;
    if (_finger) {
        // A carry holds still before it moves.
        if (gone < _held) return;
        gone -= _held;
        double part = _lasts > 0 ? MIN(gone / _lasts, 1) : 1;
        _finger.at = CGPointMake(_from.x + _by.x * part, _from.y + _by.y * part);
        NSSet *touches = [NSSet setWithObject:_finger];
        if (gone < _lasts) { _finger.timestamp = now; [s touchesMoved:touches withEvent:nil]; return; }
        if (gone < _lasts + _still) return;
        _finger.timestamp = now;
        benchLifted = now;
        benchPictures = 0;
        [s touchesEnded:touches withEvent:nil];
        _finger = nil;
        _began = now;
        _lasts = _held = 0;
    }
    if (gone < _lasts) return;
    if (_opening) {
        if ([[self said] isEqualToString:_said]) {
            fprintf(stderr, "BLOOD_BENCH: open %s led nowhere: the screen says what it said before. It is not a link of this app (\"links\" or \"domains\" in app.json), or the app has no page for it, or that page was already there.\n", _opening.UTF8String);
            exit(2);
        }
        _opening = _said = nil;
    }
    NSArray *part = _plan[_part];
    NSArray<NSString *> *steps = part[1];
    if (_step < steps.count) { [self take:steps[_step++]]; return; }
    if ([part[0] length]) [self report:part[0] link:link];
    [self clear];
    _step = 0;
    if (++_part < _plan.count) return;
    fprintf(stderr, "BLOOD_BENCH done\n");
    exit(0);
}

// "leave N" draws without a part, see ui_bench_leave, "tell" lists what the next picture holds, "open LINK" as if a link had been tapped, "wait MS", "tap LABEL", "drag X Y DX DY MS" which lets go in motion, and
// "pull LABEL DX DY MS", which stops first, and "carry LABEL DX DY MS", which also holds still for 0.6 s before it moves.
- (void)take:(NSString *)step {
    NSScanner *scan = [NSScanner scannerWithString:step];
    NSString *verb = nil;
    [scan scanUpToString:@" " intoString:&verb];
    _began = CACurrentMediaTime();
    _lasts = _still = _held = 0;
    if ([verb isEqualToString:@"wait"]) { double ms = 0; [scan scanDouble:&ms]; _lasts = ms / 1000; return; }
    if ([verb isEqualToString:@"open"]) {
        _opening = [[step substringFromIndex:scan.scanLocation] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        _said = [self said];
        [(id<BloodOpens>)_surface.window.windowScene.delegate opened:[NSURL URLWithString:_opening]];
        _lasts = 0.5; // The page comes in before anything is looked for on it.
        return;
    }
    if ([verb isEqualToString:@"leave"]) { int bits = 0; [scan scanInt:&bits]; ui_bench_leave = (uint32_t)bits; [_surface again]; return; }
    if ([verb isEqualToString:@"tell"]) { ui_bench_tell = 1; return; }
    double v[5] = { 0 };
    if ([verb isEqualToString:@"drag"]) {
        for (int i = 0; i < 5; i++) [scan scanDouble:&v[i]];
        _from = CGPointMake(v[0], v[1]);
    } else {
        NSString *label = [[step substringFromIndex:scan.scanLocation] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        if ([verb isEqualToString:@"pull"] || [verb isEqualToString:@"carry"]) {
            NSMutableArray<NSString *> *words = [[label componentsSeparatedByString:@" "] mutableCopy];
            for (int i = 4; i > 1; i--) { v[i] = words.lastObject.doubleValue; [words removeLastObject]; }
            label = [words componentsJoinedByString:@" "];
            _still = 0.1;
            if ([verb isEqualToString:@"carry"]) _held = 0.6;
        } else v[4] = 30;
        // Read in the tree: asking the view for its elements would make a reader of the bench, and be measured with the app.
        BloodSurface *surface = _surface;
        const UiA11yNode *found = [surface lastNode:^BOOL(const UiA11yNode *node) { return [[surface word:node->label_at length:node->label_len] isEqualToString:label]; }];
        if (!found) { fprintf(stderr, "BLOOD_BENCH: nothing on the screen is called %s\n", label.UTF8String); exit(2); }
        CGRect r = a11yFrame(found);
        _from = CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r));
    }
    _by = CGPointMake(v[2], v[3]);
    _lasts = v[4] / 1000;
    _finger = [BenchFinger new];
    _finger.at = _from;
    _finger.timestamp = _began;
    benchLifted = 0;
    [_surface touchesBegan:[NSSet setWithObject:(UITouch *)_finger] withEvent:nil];
}

// Every word and value a screen reader gets of the screen.
- (NSString *)said {
    NSMutableString *all = [NSMutableString new];
    BloodSurface *surface = _surface;
    [surface lastNode:^BOOL(const UiA11yNode *node) {
        [all appendFormat:@"%@ %@ %u\n", [surface word:node->label_at length:node->label_len], [surface word:node->value_at length:node->value_len], (unsigned)node->flags];
        return NO;
    }];
    return all;
}

static NSDictionary *spread(NSArray<NSNumber *> *all) {
    if (!all.count) return @{};
    NSArray<NSNumber *> *s = [all sortedArrayUsingSelector:@selector(compare:)];
    return @{ @"mid": s[s.count / 2], @"p95": s[MIN(s.count * 95 / 100, s.count - 1)], @"max": s.lastObject };
}
- (void)report:(NSString *)name link:(CADisplayLink *)link {
    // How long each picture stayed on the screen. One that stayed longer than 50 ms was the last before a rest.
    double refresh = link.targetTimestamp - link.timestamp;
    int kept = 0, late = 0, resting = 0;
    NSMutableArray<NSNumber *> *held = [NSMutableArray new];
    for (NSUInteger i = 1; i < _shown.count; i++) {
        double d = _shown[i].doubleValue - _shown[i - 1].doubleValue;
        if (d > 0.05) { resting++; continue; }
        [held addObject:@(d * 1000)];
        kept++;
        late += (int)MAX(lround(d / refresh) - 1, 0);
    }
    NSMutableArray<NSDictionary *> *slow = [NSMutableArray new];
    for (int i = 0; i < 4; i++) if (benchSlow[i].ms > 0)
        [slow addObject:@{ @"ms": @(benchSlow[i].ms), @"after": @(benchSlow[i].after), @"chip": @(benchSlow[i].chip),
                           @"picture": @(benchSlow[i].picture), @"event": @(benchSlow[i].kind), @"did": @(benchSlow[i].did) }];
    [slow sortUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"ms" ascending:NO]]];
    NSDictionary *all = @{ @"name": name, @"cpu": spread(_cpu), @"gpu": spread(_gpu), @"held": spread(held), @"frames": @(kept), @"late": @(late),
                           @"rests": @(resting), @"waited": @(_waited), @"refresh": @(refresh * 1000),
                           @"pictures": @(benchWork[0]), @"drew": @(benchWork[1]), @"changes": @(benchWork[2]), @"motions": @(benchWork[3]), @"fingers": @(benchWork[4]), @"layouts": @(benchWork[5]), @"slow": slow,
                           @"heat": @(NSProcessInfo.processInfo.thermalState), @"saver": @(NSProcessInfo.processInfo.lowPowerModeEnabled) };
    NSData *line = [NSJSONSerialization dataWithJSONObject:all options:0 error:NULL];
    fprintf(stderr, "BLOOD_BENCH %.*s\n", (int)line.length, (const char *)line.bytes);
}
@end
