// The compiled Blood code a view runs. A debug build can swap it while the app is open.
#import <UIKit/UIKit.h>
#import "BloodState.h"

typedef struct {
    uint64_t (*open)(const uint8_t *data, size_t size);
    void (*close)(uint64_t handle);
    uint64_t (*event)(uint64_t handle, uint32_t kind, uint32_t mods, int32_t a, int32_t b, uint64_t t_ns, bool reduce, const uint8_t *text, size_t size);
    uint64_t (*snapshot)(uint64_t handle, uint8_t *out, size_t size);
    uint32_t (*adopt)(uint64_t handle);
#if BLOOD_RELOAD
    size_t (*state)(BloodPart *parts);
    const char *(*trap)(void);
#endif
} BloodCode;

#if BLOOD_RELOAD
// Takes what `vein dev` sends: new code, or a compile error to show. It comes over the network, or as files in tmp/hot
// (`N-SIZE.dylib` and `N-SIZE.txt`, answered in `tmp/hot/status`). `swap` says what became of the app's state.
@interface BloodReload : NSObject
- (instancetype)initWithView:(UIView *)view swap:(NSString *(^)(BloodCode code))swap;
// `vein do`: sends a request into the running app, on the main thread. NO when it cannot take one now.
@property(nonatomic, copy) BOOL (^drive)(uint32_t number, NSData *line);
// Literals changed since this code was built, for `ui.EV_TELL`. NO when the app cannot take them.
@property(nonatomic, copy) BOOL (^tell)(NSData *words);
// Shapes of assets/ that were changed, a line each with its name, a tab and where it is now. How many of them the window or
// a seat has drawn from.
@property(nonatomic, copy) int (^shapes)(NSString *lines);
// `vein do restore`: opens the app anew with what was kept. Nil, or why it could not.
@property(nonatomic, copy) NSString *(^reopen)(uint32_t number, NSData *saved);
// The same for a seat (BloodSeats.inc), which `head` names: nil, or why it cannot take the request. `kind` is "seat"; "looks" when
// it changes nothing there; "paced" when it waits for something from outside, so that the seat's seconds are real ones. `over` says that a
// request was answered, and `picture` takes one of a seat: NO when request `number` is not a seat's.
@property(nonatomic, copy) NSString *(^seat)(NSString *head, uint32_t number, NSData *line, NSString *kind);
@property(nonatomic, copy) void (^over)(uint32_t number);
// A film of a seat, so many seconds of its clock: answered with the file's path.
@property(nonatomic, copy) void (^film)(NSString *head, double secs, int fps, void (^answer)(NSString *));
@property(nonatomic, copy) BOOL (^picture)(uint32_t number, CGRect box, void (^answer)(NSString *));
- (void)stop;
// Shows words over the app, or takes them away.
- (void)note:(NSString *)words;
@end
// Swaps the runtime state of two pieces of code, so the app's data moves from one to the other.
void BloodExchange(BloodCode a, BloodCode b);
#endif
