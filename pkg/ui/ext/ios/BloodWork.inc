// What the frames of an event cost and did, for `BLOOD_TIMES` and `vein measure`. Part of BloodViewController.m.

// Milliseconds the event under way spent on drawing, for `BLOOD_TIMES`.
static double blood_drawing;

#if BLOOD_BENCH
// Since the part began: pictures, those for which `draw` ran, those it ran for because the app changed, to move
// something, or to hand over a finger, and those that laid out. See `pkg/ui/ext/work.blood`.
static unsigned benchWork[6], benchDid; // the last: what the event under way did, the bits of its pictures
static void bench_work(uint64_t flags) {
    benchDid |= (unsigned)(flags & 0xF00);
    benchWork[0]++;
    benchWork[1] += (flags & 0x700) != 0;
    benchWork[2] += (flags & 0x100) != 0;
    benchWork[3] += (flags & 0x200) != 0;
    benchWork[4] += (flags & 0x400) != 0;
    benchWork[5] += (flags & 0x800) != 0;
}
// An event begins: nothing is drawn for it yet.
#define BENCH_BEGIN() (blood_drawing = 0, benchDid = 0)
#define BENCH_WORK(flags) bench_work(flags)
#else
#define BENCH_BEGIN() ((void)0)
#define BENCH_WORK(flags) ((void)0)
#endif
