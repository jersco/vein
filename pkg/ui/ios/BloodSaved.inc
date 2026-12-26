// What `App.save` gave, on disk. Every host keeps one rule (docs/start.md, "When it is written"): a change is written at once
// when the last write is older than BloodEvery, else when it is that old, and at once when the person leaves. The copy
// is taken on the main thread and written on a queue of its own. All calls come on the main thread.
static const CFTimeInterval BloodEvery = 1;
// What the app changes as it hears that it was left is written at once too: for this long, and this many times, so that
// an app that changes all the time does not write at every change.
static const CFTimeInterval BloodLeaving = 1;
static const int BloodHurried = 3;

// The handle whose change waits to be written, or 0, and where it goes.
static uint64_t waits;
static NSURL *waitsURL;
// What runs when Blood stops over `App.save`.
static void (^waitsStops)(void);
// Keeps a process that was left running until what waits is on disk.
static UIBackgroundTaskIdentifier awake;
// When the last write began and when the app was last left.
static CFTimeInterval wrote = -1, left = -1;
static int hurried;

// Asks the system to let the process run until what waits is written. An extension cannot, and writes at once instead.
#if BLOOD_SHARE
static UIBackgroundTaskIdentifier stayAwake(void (^expired)(void)) { return UIBackgroundTaskInvalid; }
static void maySleep(UIBackgroundTaskIdentifier task) {}
#else
static UIBackgroundTaskIdentifier stayAwake(void (^expired)(void)) {
    return [UIApplication.sharedApplication beginBackgroundTaskWithName:@"blood.save" expirationHandler:expired];
}
static void maySleep(UIBackgroundTaskIdentifier task) { [UIApplication.sharedApplication endBackgroundTask:task]; }
#endif

static dispatch_queue_t writer(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("blood.save", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0));
    });
    return queue;
}

static void copyOut(uint64_t handle, NSURL *url, void (^stops)(void)) {
    // Room for what it was last time, so that `App.save` is asked once.
    static NSUInteger largest = 8192;
    NSMutableData *data = [NSMutableData dataWithLength:largest];
    uint64_t n = code.snapshot(handle, data.mutableBytes, data.length);
    if (n > data.length) {
        data.length = n;
        n = code.snapshot(handle, data.mutableBytes, data.length);
    }
    // Nothing to keep is written down too, or what an app cleared would come back. Not so when Blood stopped.
    if (!n && stopped()) { stops(); return; }
    if (n > data.length) { NSLog(@"Cannot save Blood snapshot"); return; }
    data.length = n;
    largest = MAX(8192, n + n / 8);
    wrote = CACurrentMediaTime();
    dispatch_async(writer(), ^{
        NSError *error = nil;
        if (![data writeToURL:url options:NSDataWritingAtomic error:&error]) NSLog(@"Cannot save Blood snapshot: %@", error);
    });
}

// Writes what waits, now.
static void flushSaved(void) {
    if (!waits) return;
    uint64_t handle = waits;
    waits = 0;
    UIBackgroundTaskIdentifier done = awake;
    copyOut(handle, waitsURL, waitsStops);
    dispatch_async(writer(), ^{ maySleep(done); });
}

static void forgetSaved(void) {
    if (!waits) return;
    waits = 0;
    maySleep(awake);
}

// Writes what waits and returns when it is on disk: for an app that may be gone, or stopped, right after.
static void finishSaved(void) {
    flushSaved();
    dispatch_sync(writer(), ^{});
}

// Hears of the app being left. Who calls this first is told first.
static void watchSaved(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
        for (NSNotificationName name in @[@"BloodLeft", UIApplicationDidEnterBackgroundNotification])
            [nc addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *n) { left = CACurrentMediaTime(); hurried = BloodHurried; flushSaved(); }];
        [nc addObserverForName:UIApplicationWillTerminateNotification object:nil queue:nil usingBlock:^(NSNotification *n) { finishSaved(); }];
    });
}

// The app behind `handle` has something new for the file at `url`.
static void changedSaved(uint64_t handle, NSURL *url, void (^stops)(void)) {
    watchSaved();
    // One that waits stays where it is: putting it off again would let a busy app write nothing.
    if (waits == handle) return;
    flushSaved();
    waits = handle;
    waitsURL = url;
    waitsStops = stops;
    awake = stayAwake(^{ flushSaved(); });
    static uint64_t asked;
    uint64_t mine = ++asked;
    CFTimeInterval now = CACurrentMediaTime();
#if BLOOD_SHARE
    // The screen can be closed at any moment, and nothing keeps the process: every change is written at once.
    BOOL hurry = YES;
#else
    BOOL hurry = hurried > 0 && now - left < BloodLeaving;
#endif
    if (hurry) hurried--;
    CFTimeInterval wait = hurry ? 0 : MAX(0, wrote + BloodEvery - now);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        // Not when it was written meanwhile and a later change waits its own turn.
        if (mine == asked) flushSaved();
    });
}

// What was last saved there.
static NSData *readSaved(NSURL *url) {
    finishSaved();
    return [NSData dataWithContentsOfURL:url];
}
