#import "BloodReload.h"
#if BLOOD_RELOAD
#if !BLOOD_GUEST
extern bool blood_unseen(void); // BloodHost.h
#endif
#include <arpa/inet.h>
#include <dlfcn.h>
#include <netinet/tcp.h>
#include <os/log.h>
#include <sys/socket.h>
#include "BloodState.c"  // The same file is compiled into every reload.

void BloodExchange(BloodCode a, BloodCode b) { blood_exchange(a.state, b.state); }

// Vein Go swaps whole libraries itself (BloodGuest.inc). It takes none from `tmp`, where a project can write, and listens
// to nobody.
#if !BLOOD_GUEST
// What `dbg()` writes goes to descriptor 2, which no log keeps for an app that was only started. Read from there into the
// system's log, as the app's own, and written on to where it went, such as Xcode's console.
static void hear_stderr(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        int ends[2], was = dup(STDERR_FILENO);
        if (was < 0 || pipe(ends)) return;
        // Opened before descriptor 2 moves: with nobody reading the pipe, the app would wait for good once it is full.
        FILE *in = fdopen(ends[0], "r");
        if (!in) { close(ends[0]); close(ends[1]); close(was); return; }
        dup2(ends[1], STDERR_FILENO);
        close(ends[1]);
        dispatch_async(dispatch_queue_create("blood.stderr", DISPATCH_QUEUE_SERIAL), ^{
            char line[2048], mine[24];
            snprintf(mine, sizeof mine, "[%d:", getpid());
            while (fgets(line, sizeof line, in)) {
                write(was, line, strlen(line));
                // Under a debugger the system writes its log here too: that must not go round again.
                if (strstr(line, "Blood: ")) continue;
                // NSLog writes here too, a date and `[pid:thread]` first. A system framework's line is in the log
                // already, and is not the app's. The host's own go on: the log keeps their words only from here.
                const char *stamp = line[0] == '2' ? strstr(line, mine) : NULL, *words = line;
                if (stamp && !strstr(stamp, "Blood")) continue;
                if (stamp && strstr(stamp, "] ")) words = strstr(stamp, "] ") + 2;
                line[strcspn(line, "\n")] = 0;
                os_log(OS_LOG_DEFAULT, "Blood: %{public}s", words);
            }
        });
    });
}

@implementation BloodReload {
    __weak UIView *_view;
    NSString *(^_swap)(BloodCode);
    dispatch_source_t _changes;
    NSString *_dir;
    // The number of the code that runs, and of the last file taken.
    _Atomic NSInteger _runs;
    NSInteger _last;
    _Atomic BOOL _stopped;
    // What was said to the last code, how large its file was and when: `load:number:`.
    NSString *_said;
    unsigned long long _bytes;
    CFTimeInterval _swapped;
    UILabel *_note;
    // The connection on which `vein dev` takes words the app says unasked, or -1, and those not yet sent. Every write on a
    // connection, and both of these, are under @synchronized(_unsaid).
    int _ear;
    NSMutableArray<NSString *> *_unsaid;
    // Requests of `vein do` that wait for the app's answer, by their number.
    NSMutableDictionary<NSNumber *, void (^)(NSString *)> *_waiting;
    uint32_t _asked;
}

- (instancetype)initWithView:(UIView *)view swap:(NSString *(^)(BloodCode))swap {
    if (!(self = [super init])) return nil;
    hear_stderr();
    _view = view;
    _swap = swap;
#if TARGET_OS_MACCATALYST
    // That folder is every app's on a Mac, and several copies of one may run.
    _dir = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"hot-%d", getpid()]];
#else
    _dir = [NSTemporaryDirectory() stringByAppendingPathComponent:@"hot"];
#endif
    // Files from an earlier run belong to older code.
    [NSFileManager.defaultManager removeItemAtPath:_dir error:nil];
    [NSFileManager.defaultManager createDirectoryAtPath:_dir withIntermediateDirectories:YES attributes:nil error:nil];
    [self watch];
    _waiting = [NSMutableDictionary new];
    _ear = -1;
    _unsaid = [NSMutableArray new];
    // What the app says back to `vein do` comes as a call of its own: see Plugin.swift.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(driven:) name:@"BloodDrive" object:nil];
    // `vein dev` launches the app with `-BLOOD_HOT port:token`. Remembered, for when you open the app again by hand.
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSArray<NSString *> *parts = [[defaults stringForKey:@"BLOOD_HOT"] componentsSeparatedByString:@":"];
    if (parts.count == 2 && parts[1].length >= 16) {
        [defaults setObject:[parts componentsJoinedByString:@":"] forKey:@"BLOOD_HOT"];
        __weak BloodReload *weak = self;
        uint16_t port = (uint16_t)parts[0].integerValue;
        NSString *token = [parts[1] copy];
        dispatch_async(dispatch_queue_create("blood.reload", DISPATCH_QUEUE_SERIAL), ^{ serve(weak, port, token); });
    }
    return self;
}
- (void)stop {
    _stopped = YES;
    [NSNotificationCenter.defaultCenter removeObserver:self];
    if (_changes) dispatch_source_cancel(_changes);
    _changes = nil;
}

// MARK: Over the network. The Mac connects and sends "token\n", then "number kind size\n" and that many bytes, as often
// as there is something new. Every message gets one line back once its code has drawn a frame.

static BOOL take(FILE *in, NSString *path, size_t size) {
    FILE *out = fopen(path.fileSystemRepresentation, "wb");
    char part[1 << 16];
    while (out && size) {
        size_t n = fread(part, 1, MIN(size, sizeof part), in);
        if (!n || fwrite(part, 1, n, out) != n) break;
        size -= n;
    }
    return out && fclose(out) == 0 && size == 0;
}

// The answer of `vein do`'s request, the box of a picture the app wants taken, or words about a mistake of the app's to
// put on the screen. On the main thread.
- (void)driven:(NSNotification *)note {
    if ([note.userInfo[@"name"] isEqualToString:@"@drive.note"]) {
        NSString *words = [[NSString alloc] initWithData:note.userInfo[@"args"] encoding:NSUTF8StringEncoding];
        [self note:words];
        if (words) @synchronized (_unsaid) { [_unsaid addObject:words]; [self tell:_ear]; }
        return;
    }
    NSNumber *number = note.userInfo[@"id"];
    void (^answer)(NSString *) = _waiting[number];
    NSData *args = note.userInfo[@"args"];
    if (!answer) { [self ended:number]; return; }
    [_waiting removeObjectForKey:number];
    if ([note.userInfo[@"name"] isEqualToString:@"@drive.picture"] && args.length >= 32) {
        double n[4];
        memcpy(n, args.bytes, 32);
        if (self.picture && self.picture(number.unsignedIntValue, CGRectMake(n[0], n[1], n[2], n[3]), answer)) { [self ended:number]; return; }
    }
    void (^own)(NSString *) = answer;
    answer = ^(NSString *words) { [self ended:number]; own(words); };
    if ([note.userInfo[@"name"] isEqualToString:@"@drive.open"]) {
        NSString *why = self.reopen ? self.reopen(number.unsignedIntValue, args ?: NSData.data) : @"This screen cannot be opened anew.";
        answer(why ? [@"no|" stringByAppendingString:why] : @"ok|opened");
        return;
    }
    if (![note.userInfo[@"name"] isEqualToString:@"@drive.picture"]) {
        answer([[NSString alloc] initWithData:args encoding:NSUTF8StringEncoding] ?: @"no|The app's answer cannot be read.");
        return;
    }
    UIView *view = _view;
    if (args.length < 32 || !view) { answer(@"no|There is no screen to take a picture of."); return; }
    double n[4];
    memcpy(n, args.bytes, 32);
    CGRect box = CGRectMake(n[0], n[1], n[2], n[3]);
    // One pixel to a point. Also what the system draws into the app, such as a map or a video.
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat new];
    format.scale = 1;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(MAX(1, round(box.size.width)), MAX(1, round(box.size.height))) format:format];
    __block BOOL drawn = NO;
    NSData *png = [renderer PNGDataWithActions:^(UIGraphicsImageRendererContext *context) {
        drawn = [view drawViewHierarchyInRect:CGRectOffset(view.bounds, -box.origin.x, -box.origin.y) afterScreenUpdates:YES];
    }];
    answer(drawn ? [@"png|" stringByAppendingString:[png base64EncodedStringWithOptions:0]] : @"no|The screen could not be drawn. Is the app in front?");
}

// One line on a connection, whole.
static BOOL put(int fd, NSString *words) {
    NSData *line = [[[words stringByReplacingOccurrencesOfString:@"\n" withString:@" "] stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    for (size_t sent = 0; sent < line.length;) {
        ssize_t n = write(fd, (const char *)line.bytes + sent, line.length - sent);
        if (n <= 0) return NO;
        sent += (size_t)n;
    }
    return YES;
}

// What the app has to say by itself, each once. Under @synchronized(_unsaid).
- (void)tell:(int)fd {
    while (fd >= 0 && _unsaid.count && put(fd, [@"note " stringByAppendingString:_unsaid.firstObject])) [_unsaid removeObjectAtIndex:0];
}

- (void)answer:(NSString *)words on:(int)fd {
    @synchronized (_unsaid) { put(fd, words); }
}

// `vein dev` says that it takes such words on this connection.
- (void)hearOn:(int)fd {
    @synchronized (_unsaid) { _ear = fd; [self tell:fd]; put(fd, @"ok"); }
}

- (void)leave:(int)fd {
    @synchronized (_unsaid) { if (_ear == fd) _ear = -1; }
}

// The app started again, and what it was asked before went with what it was.
- (void)lost {
    NSDictionary<NSNumber *, void (^)(NSString *)> *all = [_waiting copy];
    [_waiting removeAllObjects];
    for (NSNumber *number in all) { [self ended:number]; all[number](@"no|The app started again with new code meanwhile. Ask once more."); }
}
- (void)ended:(NSNumber *)number { if (self.over) self.over(number.unsignedIntValue); }

// One request, from a connection's own thread: into the app on the main thread, and back with its answer. For a seat,
// a line with its name and size comes first. `kind` is as in the header, or "do" for the window.
- (NSString *)ask:(NSData *)line kind:(NSString *)kind {
#if !TARGET_OS_SIMULATOR && !TARGET_OS_MACCATALYST
    return @"no|`vein do` does not reach a real iPhone yet.";
#endif
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block NSString *said = nil;
    __block NSNumber *number = nil;
    NSString *head = nil;
    if (![kind isEqualToString:@"do"]) {
        NSRange end = [line rangeOfData:[NSData dataWithBytes:"\n" length:1] options:0 range:NSMakeRange(0, line.length)];
        if (end.location == NSNotFound || !self.seat) return @"no|There are no seats here: a Mac app of `vein dev` has them.";
        head = [[NSString alloc] initWithData:[line subdataWithRange:NSMakeRange(0, end.location)] encoding:NSUTF8StringEncoding] ?: @"";
        line = [line subdataWithRange:NSMakeRange(NSMaxRange(end), line.length - NSMaxRange(end))];
    }
    dispatch_sync(dispatch_get_main_queue(), ^{
        number = @(++self->_asked);
        self->_waiting[number] = ^(NSString *words) { said = words; dispatch_semaphore_signal(done); };
        NSString *why = head ? self.seat(head, number.unsignedIntValue, line, kind) : self.drive && self.drive(number.unsignedIntValue, line) ? nil : blood_unseen() ? @"The app runs without a window. Say in which seat of it, with a name of your own: --seat NAME." : @"The app cannot take a request now. Is it in front?";
        if (why) {
            [self->_waiting removeObjectForKey:number];
            said = [@"no|" stringByAppendingString:why];
            dispatch_semaphore_signal(done);
        }
    });
    if (dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 62 * NSEC_PER_SEC))) {
        dispatch_sync(dispatch_get_main_queue(), ^{ [self->_waiting removeObjectForKey:number]; [self ended:number]; });
        return @"no|The app did not answer. It may be in the background.";
    }
    return said;
}

// `vein do film`: a line with the seat's name and size, then the seconds and how many pictures each has. One that is
// long takes its time: a tenth of a second for each picture and a minute is far more than it needs.
- (NSString *)film:(NSData *)request {
    NSArray<NSString *> *lines = [[[NSString alloc] initWithData:request encoding:NSUTF8StringEncoding] componentsSeparatedByString:@"\n"];
    double secs = 0;
    int fps = 0;
    if (!self.film || lines.count < 2 || sscanf(lines[1].UTF8String, "%lf %d", &secs, &fps) != 2) return @"no|There are no seats here to film: a Mac app of `vein dev` has them.";
    if (!(secs > 0 && secs <= 120) || fps < 1 || fps > 120) return @"no|A film is up to 120 seconds long, with 1 to 120 pictures a second.";
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block NSString *said = nil;
    dispatch_sync(dispatch_get_main_queue(), ^{ self.film(lines[0], secs, fps, ^(NSString *words) { said = words; dispatch_semaphore_signal(done); }); });
    if (dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, (int64_t)((60 + secs * fps / 10) * NSEC_PER_SEC)))) return @"no|The film took too long.";
    return said;
}

static void talk(BloodReload *__weak weak, int fd, NSString *token) {
    FILE *in = fdopen(fd, "r");
    if (!in) { close(fd); return; }
    char line[256];
    BOOL known = fgets(line, sizeof line, in) && [@(line) isEqualToString:[token stringByAppendingString:@"\n"]];
    BloodReload *me = weak;
    if (known && me) dprintf(fd, "%ld\n", (long)me->_runs);
    me = nil;
    long number;
    char kind[8];
    size_t size;
    while (known && fgets(line, sizeof line, in) && sscanf(line, "%ld %7s %zu", &number, kind, &size) == 3 && (me = weak)) {
        // A request of `vein do` is words, not a file, and its answer is a line as it is.
        if (strcmp(kind, "do") == 0 || strcmp(kind, "seat") == 0 || strcmp(kind, "looks") == 0 || strcmp(kind, "paced") == 0 || strcmp(kind, "film") == 0) {
            // What `restore` brings may be large.
            NSMutableData *request = size <= 32 << 20 ? [NSMutableData dataWithLength:size] : nil;
            if (!request || fread(request.mutableBytes, 1, size, in) != size) break;
            [me answer:strcmp(kind, "film") == 0 ? [me film:request] : [me ask:request kind:@(kind)] on:fd];
            me = nil;
            continue;
        }
        if (strcmp(kind, "notes") == 0) {
            [me hearOn:fd];
            me = nil;
            continue;
        }
        if (strcmp(kind, "tell") == 0 || strcmp(kind, "shapes") == 0) {
            const BOOL shapes = strcmp(kind, "shapes") == 0;
            NSMutableData *words = size <= 1 << 20 ? [NSMutableData dataWithLength:size] : nil;
            if (!words || fread(words.mutableBytes, 1, size, in) != size) break;
            __block BOOL took = NO;
            __block int drawn = 0;
            dispatch_sync(dispatch_get_main_queue(), ^{
                if (shapes) { took = me.shapes != nil; drawn = took ? me.shapes([[NSString alloc] initWithData:words encoding:NSUTF8StringEncoding] ?: @"") : 0; }
                else took = me.tell && me.tell(words);
            });
            [me answer:!took ? @"the app cannot take it now" : shapes ? [NSString stringWithFormat:@"told %d", drawn] : @"told" on:fd];
            me = nil;
            continue;
        }
        NSString *path = [me->_dir stringByAppendingPathComponent:[NSString stringWithFormat:@"net%ld.%s", number, kind]];
        if (!take(in, path, size)) break;
        [me answer:[me load:path number:number] on:fd];
        me = nil;
    }
    BloodReload *last = weak;
    [last leave:fd];
    fclose(in);
}

static void serve(BloodReload *__weak weak, uint16_t port, NSString *token) {
    int yes = 1;
    for (;;) {
        BloodReload *me = weak;
        if (!me || me->_stopped) return;
        me = nil;
#if TARGET_OS_SIMULATOR || TARGET_OS_MACCATALYST
        struct sockaddr_in at = { .sin_len = sizeof at, .sin_family = AF_INET, .sin_port = htons(port), .sin_addr.s_addr = htonl(INADDR_LOOPBACK) };
#else
        struct sockaddr_in6 at = { .sin6_len = sizeof at, .sin6_family = AF_INET6, .sin6_port = htons(port), .sin6_addr = in6addr_any };
#endif
        int door = socket(((struct sockaddr *)&at)->sa_family, SOCK_STREAM, 0);
        setsockopt(door, SOL_SOCKET, SO_REUSEADDR, &yes, sizeof yes);
        if (door >= 0 && bind(door, (struct sockaddr *)&at, sizeof at) == 0 && listen(door, 8) == 0) {
            for (int fd; (fd = accept(door, NULL, NULL)) >= 0;) {
                setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &yes, sizeof yes);
                setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, &yes, sizeof yes);
                // `vein dev` keeps its connection open, and `vein do` comes with one of its own.
                dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ talk(weak, fd, token); });
            }
        }
        // iOS takes the socket away while the app is in the background.
        if (door >= 0) close(door);
        usleep(200000);
    }
}

// MARK: As files, for a phone the Mac cannot connect to.

- (void)watch {
    int fd = open(_dir.fileSystemRepresentation, O_EVTONLY);
    if (fd < 0) return;
    _changes = dispatch_source_create(DISPATCH_SOURCE_TYPE_VNODE, (uintptr_t)fd, DISPATCH_VNODE_WRITE, dispatch_get_main_queue());
    __weak BloodReload *weak = self;
    dispatch_source_set_event_handler(_changes, ^{ [weak look]; });
    dispatch_source_set_cancel_handler(_changes, ^{ close(fd); });
    dispatch_resume(_changes);
}

- (void)look {
    NSString *newest = nil;
    for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:_dir error:nil]) {
        if (name.integerValue > _last) { _last = name.integerValue; newest = name; }
    }
    if (!newest) return;
    NSString *path = [_dir stringByAppendingPathComponent:newest];
    // The name says how big the file is, so a half-copied one waits.
    unsigned long long size = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil].fileSize;
    NSString *want = [newest.stringByDeletingPathExtension componentsSeparatedByString:@"-"].lastObject;
    if (size != (unsigned long long)want.longLongValue) {
        _last--;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 20), dispatch_get_main_queue(), ^{ [self look]; });
        return;
    }
    NSInteger number = _last;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *words = [self load:path number:number];
        [[NSString stringWithFormat:@"%ld %@", (long)number, words] writeToFile:[self->_dir stringByAppendingPathComponent:@"status"]
                                                                     atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
}

// Not on the main thread: loading takes a while, and the app goes on moving meanwhile.
- (NSString *)load:(NSString *)path number:(NSInteger)number {
    NSString *words = nil, *__block said = nil;
    const CFTimeInterval came = CACurrentMediaTime();
    const unsigned long long bytes = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil].fileSize;
    BloodCode code = { 0 };
    if ([path.pathExtension isEqualToString:@"txt"]) {
        words = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        said = @"shown";
    } else {
        // Old code is never unloaded: text and tables in the running app may still point into it.
        void *image = dlopen(path.fileSystemRepresentation, RTLD_NOW | RTLD_LOCAL);
        if (image) {
            code = (BloodCode){ dlsym(image, "blood_ios_open"), dlsym(image, "blood_ios_close"), dlsym(image, "blood_ios_event"),
                                dlsym(image, "blood_ios_snapshot"), dlsym(image, "blood_ios_adopt"),
                                dlsym(image, "blood_hot_state"), dlsym(image, "blood_hot_trap") };
            if (!code.open || !code.close || !code.event || !code.snapshot || !code.adopt || !code.state || !code.trap) words = @"The new code is missing a function.";
        } else words = @(dlerror());
    }
    // Loaded, the file has done its work.
    unlink(path.fileSystemRepresentation);
    dispatch_sync(dispatch_get_main_queue(), ^{
        [self note:words];
        if (words) return;
        // `vein dev` sends code again that got no answer in five seconds. When an app takes longer to start over, it is there
        // twice: the second is no news, and the answer is the one to the first.
        if (number == self->_runs && bytes == self->_bytes && came < self->_swapped) { said = self->_said; return; }
        said = self->_swap(code);
        self->_runs = number;
        self->_said = said;
        self->_bytes = bytes;
        self->_swapped = CACurrentMediaTime();
        if ([said hasPrefix:@"restarted"]) [self lost];
    });
    return said ?: words;
}

- (void)note:(NSString *)words {
    // Not NSLog: the system's log keeps a string it is handed as `<private>`. A line each, for `vein logs` to know them.
    NSString *mark = @"Blood reload:";
    for (NSString *line in [(words ?: @"ok") componentsSeparatedByString:@"\n"]) {
        os_log(OS_LOG_DEFAULT, "%{public}@ %{public}@", mark, line);
        mark = @"Blood:";
    }
    [_note removeFromSuperview];
    _note = nil;
    UIView *view = _view;
    if (!words || !view) return;
    _note = [UILabel new];
    _note.text = words;
    _note.numberOfLines = 0;
    _note.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightMedium];
    _note.textColor = UIColor.whiteColor;
    _note.backgroundColor = [UIColor colorWithRed:0.7 green:0.08 blue:0.1 alpha:0.96];
    _note.translatesAutoresizingMaskIntoConstraints = NO;
    [view addSubview:_note];
    [NSLayoutConstraint activateConstraints:@[
        [_note.leadingAnchor constraintEqualToAnchor:view.leadingAnchor], [_note.trailingAnchor constraintEqualToAnchor:view.trailingAnchor],
        [_note.bottomAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.bottomAnchor],
        [_note.heightAnchor constraintLessThanOrEqualToAnchor:view.heightAnchor multiplier:0.6]
    ]];
}
@end
#endif
#endif
