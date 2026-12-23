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

extern uint32_t ui_bench_leave, ui_bench_tell, ui_bench_count[4];
static double benchCPU, benchWait; // Milliseconds since the last refresh.
static void bench_event(double took, double waited) { benchCPU += took * 1000; benchWait += waited * 1000; }

@interface BloodBench : NSObject
@end
@implementation BloodBench {
    BloodSurface *__weak _surface;
    CADisplayLink *_link;
    NSArray<NSArray *> *_plan;          // [[name, [step, …]], …]. A name of "" is not measured.
    NSUInteger _part, _step;
    BenchFinger *_finger;
    CGPoint _from, _by;
    NSTimeInterval _began, _lasts, _still;
    NSMutableArray<NSNumber *> *_cpu, *_gpu, *_shown;
    double _waited;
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
    UIApplication.sharedApplication.idleTimerDisabled = YES;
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
- (void)clear { _cpu = [NSMutableArray new]; _gpu = [NSMutableArray new]; _shown = [NSMutableArray new]; _waited = 0; memset(ui_bench_count, 0, sizeof(ui_bench_count)); }

- (void)tick:(CADisplayLink *)link {
    if (benchCPU > 0) [_cpu addObject:@(benchCPU)];
    _waited = MAX(_waited, benchWait);
    benchCPU = benchWait = 0;
    CFTimeInterval now = CACurrentMediaTime(), gone = now - _began;
    BloodSurface *s = _surface;
    if (!s) return;
    if (_finger) {
        double part = _lasts > 0 ? MIN(gone / _lasts, 1) : 1;
        _finger.at = CGPointMake(_from.x + _by.x * part, _from.y + _by.y * part);
        NSSet *touches = [NSSet setWithObject:_finger];
        if (gone < _lasts) { _finger.timestamp = now; [s touchesMoved:touches withEvent:nil]; return; }
        if (gone < _lasts + _still) return;
        [s touchesEnded:touches withEvent:nil];
        _finger = nil;
        _began = now;
        _lasts = 0;
    }
    if (gone < _lasts) return;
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
// "pull LABEL DX DY MS", which stops first.
- (void)take:(NSString *)step {
    NSScanner *scan = [NSScanner scannerWithString:step];
    NSString *verb = nil;
    [scan scanUpToString:@" " intoString:&verb];
    _began = CACurrentMediaTime();
    _lasts = _still = 0;
    if ([verb isEqualToString:@"wait"]) { double ms = 0; [scan scanDouble:&ms]; _lasts = ms / 1000; return; }
    if ([verb isEqualToString:@"open"]) {
        NSString *link = [[step substringFromIndex:scan.scanLocation] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        [NSNotificationCenter.defaultCenter postNotificationName:@"BloodOpenURL" object:[NSURL URLWithString:link]];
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
        if ([verb isEqualToString:@"pull"]) {
            NSMutableArray<NSString *> *words = [[label componentsSeparatedByString:@" "] mutableCopy];
            for (int i = 4; i > 1; i--) { v[i] = words.lastObject.doubleValue; [words removeLastObject]; }
            label = [words componentsJoinedByString:@" "];
            _still = 0.1;
        } else v[4] = 30;
        UIAccessibilityElement *found = nil;
        for (UIAccessibilityElement *e in _surface.accessibilityElements) if ([e.accessibilityLabel isEqualToString:label]) found = e;
        if (!found) { fprintf(stderr, "BLOOD_BENCH: nothing on the screen is called %s\n", label.UTF8String); exit(2); }
        CGRect r = found.accessibilityFrameInContainerSpace;
        _from = CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r));
    }
    _by = CGPointMake(v[2], v[3]);
    _lasts = v[4] / 1000;
    _finger = [BenchFinger new];
    _finger.at = _from;
    _finger.timestamp = _began;
    [_surface touchesBegan:[NSSet setWithObject:(UITouch *)_finger] withEvent:nil];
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
    double pictures = MAX(ui_bench_count[0], 1u);
    NSDictionary *all = @{ @"name": name, @"passes": @(ui_bench_count[1] / pictures), @"glass": @(ui_bench_count[2] / pictures), @"blurred": @(ui_bench_count[3] / pictures), @"cpu": spread(_cpu), @"gpu": spread(_gpu), @"held": spread(held), @"frames": @(kept), @"late": @(late),
                           @"rests": @(resting), @"waited": @(_waited), @"refresh": @(refresh * 1000),
                           @"heat": @(NSProcessInfo.processInfo.thermalState), @"saver": @(NSProcessInfo.processInfo.lowPowerModeEnabled) };
    NSData *line = [NSJSONSerialization dataWithJSONObject:all options:0 error:NULL];
    fprintf(stderr, "BLOOD_BENCH %.*s\n", (int)line.length, (const char *)line.bytes);
}
@end
