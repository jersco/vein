// Starts the app and puts Blood's view on screen. Saved state lives in Application Support.
#import "BloodViewController.h"

// The link that started the app. The phone module takes it.
NSURL *BloodLaunchURL;

@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic) UIWindow *window;
@end
@implementation SceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    NSURL *dir = [NSFileManager.defaultManager URLForDirectory:NSApplicationSupportDirectory inDomain:NSUserDomainMask
                                             appropriateForURL:nil create:YES error:nil];
#if TARGET_OS_MACCATALYST
    // On a Mac every app shares that folder. The same place as BloodFiles.support.
    dir = [dir URLByAppendingPathComponent:NSBundle.mainBundle.bundleIdentifier isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil];
#endif
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController =
        [[BloodViewController alloc] initWithSnapshotURL:[dir URLByAppendingPathComponent:@"state.txt"]];
#if TARGET_OS_MACCATALYST
    // The app draws up to the top edge of the window, behind the three buttons.
    UIWindowScene *pane = (UIWindowScene *)scene;
    pane.titlebar.titleVisibility = UITitlebarTitleVisibilityHidden;
    pane.titlebar.toolbar = nil;
    pane.sizeRestrictions.minimumSize = CGSizeMake(340, 480);
#endif
    [self.window makeKeyAndVisible];
    BloodLaunchURL = options.URLContexts.anyObject.URL ?: options.userActivities.anyObject.webpageURL;
}
- (void)opened:(NSURL *)url { if (url) [NSNotificationCenter.defaultCenter postNotificationName:@"BloodOpenURL" object:url]; }
- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)contexts { [self opened:contexts.anyObject.URL]; }
- (void)scene:(UIScene *)scene continueUserActivity:(NSUserActivity *)activity { [self opened:activity.webpageURL]; }
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@end
@implementation AppDelegate
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, @"AppDelegate"); }
}
