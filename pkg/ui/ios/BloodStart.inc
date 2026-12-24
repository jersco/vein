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
/// The first frame with the app in it has been handed to the system.
static void start_drawn(void) {
    if (start_done) return;
    start_mark("frame");
    start_done = YES;
    NSLog(@"BloodStart: %@", start_marks);
}
