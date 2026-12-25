#import <UIKit/UIKit.h>

/// One Blood window per controller. Link the app's generated BloodApp.h and
/// archive, this adapter, and mac/metal_mac.m. Main thread only.
@interface BloodViewController : UIViewController
- (instancetype)initWithSnapshotURL:(NSURL *)url;
/// A link from outside, the whole address: for `vein.addresses`, which takes the app's own sites and schemes only.
- (void)openLink:(NSURL *)url;
@end
