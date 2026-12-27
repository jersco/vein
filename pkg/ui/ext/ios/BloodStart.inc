// How long a start took, step by step, in milliseconds since the process began. `vein measure` reads it.
#include <sys/sysctl.h>

static NSMutableString *start_marks;
static BOOL start_done;

static double since_start(void) {
    struct kinfo_proc p; size_t n = sizeof p;
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid() };
    if (sysctl(mib, 4, &p, &n, NULL, 0)) return 0;
    struct timeval now; gettimeofday(&now, NULL);
    struct timeval began = p.kp_proc.p_starttime;
    return (now.tv_sec - began.tv_sec) * 1e3 + (now.tv_usec - began.tv_usec) / 1e3;
}
static void start_mark(const char *name) {
    if (start_done) return;
    if (!start_marks) start_marks = [NSMutableString new];
    [start_marks appendFormat:@"%s %.0f ", name, since_start()];
}
/// The launch screen kept up until the app says `screen.ready`, or `BloodLaunchHold` seconds have passed: a view over
/// the app that looks the same.
static void start_hold(UIView *root) {
    static BOOL told;
    double seconds = [[NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodLaunchHold"] doubleValue];
    if (seconds <= 0 || told) return;
    UIView *cover = [[UIView alloc] initWithFrame:root.bounds];
    cover.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    cover.backgroundColor = [UIColor colorNamed:@"LaunchGround"] ?: UIColor.systemBackgroundColor;
    UIImageView *picture = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"LaunchPicture"]];
    picture.center = CGPointMake(CGRectGetMidX(root.bounds), CGRectGetMidY(root.bounds));
    picture.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin | UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    [cover addSubview:picture];
    [root addSubview:cover];
    __block id heard = nil;
    void (^lift)(void) = ^{
        told = YES;
        if (heard) [NSNotificationCenter.defaultCenter removeObserver:heard];
        heard = nil;
        // A short fade, which also covers the frame that is still on its way.
        [UIView animateWithDuration:0.2 delay:0.05 options:0 animations:^{ cover.alpha = 0; } completion:^(BOOL done) { [cover removeFromSuperview]; }];
    };
    heard = [NSNotificationCenter.defaultCenter addObserverForName:@"BloodReady" object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) { lift(); }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ if (cover.superview && heard) lift(); });
}
/// The first frame with the app in it has been handed to the system.
static void start_drawn(void) {
    if (start_done) return;
    start_mark("frame");
    start_done = YES;
    NSLog(@"BloodStart: %@", start_marks);
}
