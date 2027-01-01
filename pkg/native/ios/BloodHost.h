// What Swift plugins see of the Objective-C side.
#import <UIKit/UIKit.h>
#import "BloodViewController.h"

// The link that started the app, or nil.
extern NSURL *_Nullable BloodLaunchURL;

// The quick action on the icon that started the app, or nil. The shortcuts plugin takes it.
extern UIApplicationShortcutItem *_Nullable BloodLaunchShortcut;

// Where the app's state is written down.
NSURL *_Nonnull BloodStateURL(void);

// The folder of the app's resources, such as its `assets`. A share screen is a program inside the app and reads the app's.
NSURL *_Nonnull BloodResources(void);
// Where `asset:name` is. For the painter of doors, which reads an app's files itself (`ui.Kept.asset`).
NSURL *_Nonnull blood_asset_url(NSString *_Nonnull name);

// What the system tells an app goes to these. A plugin that wants to hear of something adds the method in an extension,
// so an app without the plugin does not answer to it.
@interface AppDelegate : UIResponder <UIApplicationDelegate>
@end
@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic, nullable) UIWindow *window;
@end

// Fills the menu bar: an id, whether it is gray, a title, its menu's title ("" for File) and its shortcut as `vein`
// writes it, for each line.
void blood_menu_set(NSArray<NSArray *> *_Nonnull lines);

// The handle of the app, opened without a view if there is none yet. 0 when it cannot be.
uint64_t blood_native_unseen(void);
// Runs `update` for an answer or event while the app may not be on screen, without drawing. 0: not taken. 1: done.
// 2: the app asked the phone for more.
int blood_native_wake(uint64_t host, uint64_t id, const uint8_t *_Nonnull packet, size_t size);
// Gives a view an answer. False if it cannot take one now: it is off screen or in the middle of a frame.
bool blood_native_deliver(uint64_t host, uint64_t id, const uint8_t *packet, size_t size);
// The view Blood draws in, or nil. It covers the native views, which it leaves holes for, but for those on top.
UIView *_Nullable blood_native_surface(void);
// A finger that began on a native view with no use for it, said to Blood as its own: `phase` 0 down, 1 moved, 2 up,
// 3 taken away. What is under where it came down takes it over, and nothing there is pressed.
void blood_native_drag(uint32_t phase, CGPoint at);
// Puts a picture in a slot that Blood draws from. `pixels` is sRGB RGBA with straight alpha. Null empties the slot.
bool blood_native_picture(uint64_t host, uint32_t slot, uint32_t width, uint32_t height, const uint8_t *_Nullable pixels);
// Puts the next frame of a moving picture in a slot, without copying it: one 8-bit BGRA plane in an IOSurface.
bool blood_native_frame(uint64_t host, uint32_t slot, CVPixelBufferRef frame);
// Tells Blood the picture is there, or with 0 by 0 that it cannot be loaded. False like `blood_native_deliver`.
bool blood_native_pictured(uint64_t host, uint32_t slot, int32_t width, int32_t height);

// The seats of a `vein dev` build (pkg/ui/ext/ios/BloodSeats.inc), for the `seats` plugin: the name of each, the address it
// opened last (`at`), its `width` and `height`, and whether it is `busy`. "BloodSeats" is posted when any of that changes.
NSArray<NSDictionary<NSString *, id> *> *_Nonnull blood_seats(void);
// Gives `frame` what the seat `name` draws until `blood_seat_unwatch` with what this returns: every step that is done
// there, or a `small` picture after it. With `runs` its clock goes on by itself meanwhile.
id _Nonnull blood_seat_watch(NSString *_Nonnull name, bool small, bool runs, void (^_Nonnull frame)(CVPixelBufferRef _Nonnull));
void blood_seat_unwatch(id _Nonnull watching);
// The person takes the seat in hand: its own view, as large as the seat is, to be put into the window over the picture of it.
// It draws nothing and hears the mouse and the keys. Its clock goes on, and what others ask to do there waits, until it is given back.
UIView *_Nullable blood_seat_take(NSString *_Nonnull name);
void blood_seat_give(NSString *_Nonnull name);

// The same of another app that `vein dev` runs on this Mac, a program of its own (pkg/ui/ext/ios/BloodBeside.inc). `file` says how
// to reach it: `.vein/drive/APP-mac.json` of its project. It may come and go: "BloodBeside" is posted with `file`, `seat` and
// `why` it cannot be seen, "" once it can.
id _Nonnull blood_beside_watch(NSString *_Nonnull file, NSString *_Nonnull seat, CGSize size, bool small, bool runs, void (^_Nonnull frame)(CVPixelBufferRef _Nonnull));
void blood_beside_unwatch(id _Nonnull watching);
// Who works in these apps is told too, with "" for `seat`, while nothing of them is shown. The last call counts.
void blood_beside_look(NSArray<NSString *> *_Nonnull files);
NSArray<NSDictionary<NSString *, NSString *> *> *_Nonnull blood_besides(void);
bool blood_beside_go(NSString *_Nonnull file, NSString *_Nonnull seat, NSString *_Nonnull address);
UIView *_Nullable blood_beside_take(NSString *_Nonnull file, NSString *_Nonnull seat);
void blood_beside_give(UIView *_Nonnull view);

// Whether this run has no window: `VEIN_UNSEEN=1 vein dev APP mac`. Its seats are all there is of it.
bool blood_unseen(void);

#if BLOOD_GUEST
// Vein Go: another app's library in place of this app's code, which goes on unseen. See pkg/ui/ext/ios/BloodGuest.inc.
// The library's path, where its state is kept, and who is told what its menu chose. Returns what went wrong, or "".
NSString *_Nonnull blood_guest_show(NSString *_Nonnull library, NSString *_Nonnull state, void (^_Nonnull chose)(NSString *_Nonnull));
void blood_guest_close(void);
// What went wrong, shown over the project until the next call, "" for none. What only differs, said once and put away.
// And the menu, opened from outside.
void blood_guest_note(NSString *_Nonnull words);
void blood_guest_tell(NSString *_Nonnull words);
void blood_guest_menu(void);
// Whether this app's own code is the one running, unseen, and the way an answer reaches it then.
bool blood_guest_home_running(void);
bool blood_guest_home_deliver(uint64_t host, uint64_t id, const uint8_t *_Nonnull packet, size_t size);
#endif
