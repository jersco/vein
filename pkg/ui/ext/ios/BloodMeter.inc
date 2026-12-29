// `application.frame_meter`: how quickly the pictures come, over the app. Part of BloodViewController.m. The system draws
// it, twice a second, and the app does not hear of it: what is measured is the app as it is without it. It stands at
// the lower left, above where an app's own foot stands, so it never lies over what an app puts at the top.

static BOOL meterOn;
static double meterRested, meterStill; // When the screen's refreshes were last left alone, 0 while they are not, and how long they were since the last picture.
static double meterTook, meterMost; // Seconds the app took since the meter was last drawn, and the longest at once.

@interface BloodMeter : UIView
@end
@implementation BloodMeter {
    float _gaps[80];    // Milliseconds between one picture and the next, the newest at `_at - 1`.
    unsigned _at, _seen;
    double _last, _sum, _chip;
    float _longest;
    NSTimer *_timer;
    NSString *_words;
}
- (instancetype)initOver:(UIView *)view of:(UiMetal *)renderer {
    if (!(self = [super initWithFrame:CGRectMake(8, view.bounds.size.height - view.safeAreaInsets.bottom - 154, 172, 50)])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.opaque = NO;
    self.layer.cornerRadius = 6;
    self.layer.masksToBounds = YES;
    self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.45];
    [view addSubview:self];
    __weak BloodMeter *me = self;
    ui_metal_watch_frames(renderer, ^(double seconds) {
        double at = CACurrentMediaTime();
        dispatch_async(dispatch_get_main_queue(), ^{
            BloodMeter *m = me;
            if (!m) return;
            m->_chip = MAX(m->_chip, seconds);
#if TARGET_OS_SIMULATOR
            // It does not say when a picture is shown: when it was done is near enough.
            [m picture:at];
#else
            (void)at;
#endif
        });
    }, ^(double at) {
        dispatch_async(dispatch_get_main_queue(), ^{ if (at > 0) [me picture:at]; });
    });
    _timer = [NSTimer timerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t) { BloodMeter *m = me; if (m) [m tell]; else [t invalidate]; }];
    [NSRunLoop.mainRunLoop addTimer:_timer forMode:NSRunLoopCommonModes];
    [self tell];
    return self;
}
- (void)picture:(double)at {
    double gap = (at - _last) * 1000;
    if (gap <= 0) return;
    _last = at;
    // Nobody asked for a picture in between, as with a world that is painted 20 times a second: that is not late.
    if (meterStill > 0) gap = MAX(gap - meterStill * 1000, MIN(gap, 1000.0 / 60));
    meterStill = 0;
    // Nothing moved for so long: the app was at rest, and no picture was late.
    if (gap > 400) return;
    _gaps[_at++ % 80] = (float)gap;
    _seen++;
    _sum += gap;
    _longest = MAX(_longest, (float)gap);
}
- (void)tell {
    NSString *pace = _seen ? [NSString stringWithFormat:@"%.0f fps  slowest %.0f ms", _seen * 1000 / _sum, _longest] : @"at rest";
    NSString *app = [NSString stringWithFormat:@"app %.1f, most %.1f ms", _seen ? meterTook * 1000 / _seen : 0, meterMost * 1000];
#if !TARGET_OS_SIMULATOR // Its chip is the Mac's, and it says nothing true of its time.
    app = [app stringByAppendingFormat:@"  chip %.0f", _chip * 1000];
#endif
    _words = [NSString stringWithFormat:@"%@\n%@", pace, app];
    _seen = 0;
    _sum = _chip = meterTook = meterMost = 0;
    _longest = 0;
    [self setNeedsDisplay];
}
- (void)drawRect:(CGRect)rect {
    (void)rect;
    [_words drawInRect:CGRectMake(6, 4, self.bounds.size.width - 8, 30)
        withAttributes:@{ NSFontAttributeName: [UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightMedium], NSForegroundColorAttributeName: UIColor.whiteColor }];
    // A bar for each of the last pictures: as high as it was late.
    CGFloat foot = self.bounds.size.height - 4;
    for (unsigned i = 0; i < 80; i++) {
        float gap = _gaps[(_at + i) % 80];
        if (gap <= 0) continue;
        [(gap < 20 ? UIColor.systemGreenColor : gap < 37 ? UIColor.systemYellowColor : UIColor.systemRedColor) setFill];
        CGFloat high = MIN(gap / 50, 1) * 12 + 1;
        UIRectFill(CGRectMake(6 + i * 2, foot - high, 1.5, high));
    }
}
- (void)removeFromSuperview { [_timer invalidate]; [super removeFromSuperview]; }
@end
