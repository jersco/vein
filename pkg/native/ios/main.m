// Starts the app and puts Blood's view on screen. Saved state lives in Application Support.
#import "BloodHost.h"

// The link that started the app. The phone module takes it.
NSURL *BloodLaunchURL;
UIApplicationShortcutItem *BloodLaunchShortcut;

NSURL *BloodStateURL(void) {
    NSURL *dir = [NSFileManager.defaultManager URLForDirectory:NSApplicationSupportDirectory inDomain:NSUserDomainMask
                                             appropriateForURL:nil create:YES error:nil];
#if TARGET_OS_MACCATALYST
    // On a Mac every app shares that folder. The same place as BloodFiles.support.
    dir = [dir URLByAppendingPathComponent:NSBundle.mainBundle.bundleIdentifier isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil];
#endif
    return [dir URLByAppendingPathComponent:@"state.txt"];
}

@implementation SceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController =
        [[BloodViewController alloc] initWithSnapshotURL:BloodStateURL()];
#if TARGET_OS_MACCATALYST
    // The app draws up to the top edge of the window, behind the three buttons.
    UIWindowScene *pane = (UIWindowScene *)scene;
    pane.titlebar.titleVisibility = UITitlebarTitleVisibilityHidden;
    pane.titlebar.toolbar = nil;
    pane.sizeRestrictions.minimumSize = CGSizeMake(340, 480);
#endif
    [self.window makeKeyAndVisible];
    BloodLaunchURL = options.URLContexts.anyObject.URL ?: options.userActivities.anyObject.webpageURL;
    BloodLaunchShortcut = options.shortcutItem;
}
- (void)opened:(NSURL *)url { if (url) [NSNotificationCenter.defaultCenter postNotificationName:@"BloodOpenURL" object:url]; }
- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)contexts { [self opened:contexts.anyObject.URL]; }
- (void)scene:(UIScene *)scene continueUserActivity:(NSUserActivity *)activity { [self opened:activity.webpageURL]; }
@end

// Modules that must be there before the app has finished launching, from "launch" in module.json.
extern void blood_native_launched(void);

@implementation AppDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    blood_native_launched();
    return YES;
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, @"AppDelegate"); }
}
