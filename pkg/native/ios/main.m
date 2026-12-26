// Starts the app and puts Blood's view on screen. Saved state lives in Application Support.
#import "BloodHost.h"

// The link that started the app. The phone plugin takes it.
NSURL *BloodLaunchURL;
UIApplicationShortcutItem *BloodLaunchShortcut;

NSURL *BloodResources(void) {
#if BLOOD_SHARE
    // X.app/PlugIns/XShare.appex, and on a Mac the same with Contents in between, which NSBundle knows.
    NSURL *app = NSBundle.mainBundle.bundleURL.URLByDeletingLastPathComponent.URLByDeletingLastPathComponent;
#if TARGET_OS_MACCATALYST
    app = app.URLByDeletingLastPathComponent;
#endif
    return [NSBundle bundleWithURL:app].resourceURL;
#else
    return NSBundle.mainBundle.resourceURL;
#endif
}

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

#if BLOOD_SHARE
// The share screen is an extension: the system starts it, it has no window of its own and no menu bar.
void blood_menu_set(NSArray<NSArray *> *lines) {}
#else
// A hit in the phone's search (`search`) carries the address of a place of the app, and no page: it goes to
// `vein.addresses` under a scheme of its own, which no other app is told of.
static NSURL *searchHit(NSUserActivity *activity) {
    if (![activity.activityType isEqualToString:@"com.apple.corespotlightitem"]) return nil;
    NSString *at = activity.userInfo[@"kCSSearchableItemActivityIdentifier"];
    return at ? [NSURL URLWithString:[@"vein-search:" stringByAppendingString:at]] : nil;
}

#if TARGET_OS_MACCATALYST
// app.json's "mac": {"window": …}: the size of the window the first time the app opens on this Mac. From then on the Mac
// keeps the one it has. The window's middle stays where it is.
static void BloodSizeWindow(UIWindowScene *pane, CGSize size, int tries) {
    if (@available(macCatalyst 16.0, *)) {
        CGRect at = pane.effectiveGeometry.systemFrame;
        // A window that is not on the screen yet cannot say where it stands: asked again shortly.
        if (CGRectIsEmpty(at) && tries > 0) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 50 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ BloodSizeWindow(pane, size, tries - 1); });
            return;
        }
        CGRect to = CGRectMake(CGRectGetMidX(at) - size.width / 2, CGRectGetMidY(at) - size.height / 2, size.width, size.height);
        [pane requestGeometryUpdateWithPreferences:[[UIWindowSceneGeometryPreferencesMac alloc] initWithSystemFrame:to] errorHandler:nil];
    }
}

static void BloodFirstSize(UIWindowScene *pane) {
    NSDictionary *first = [NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodWindow"];
    NSUserDefaults *kept = NSUserDefaults.standardUserDefaults;
    // AppKit writes the second as soon as a window has opened, whether or not anybody sized it.
    if (!first || [kept boolForKey:@"BloodSized"] || [kept objectForKey:@"NSWindow Frame MainSceneWindow"]) return;
    [kept setBool:YES forKey:@"BloodSized"];
    CGSize size = CGSizeMake([first[@"width"] doubleValue], [first[@"height"] doubleValue]);
    dispatch_async(dispatch_get_main_queue(), ^{ BloodSizeWindow(pane, size, 40); });
}
#endif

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
#if TARGET_OS_MACCATALYST
    BloodFirstSize(pane);
#endif
    BloodLaunchURL = options.URLContexts.anyObject.URL ?: options.userActivities.anyObject.webpageURL ?: BloodLaunchURL;
    BloodLaunchShortcut = options.shortcutItem;
    [self page:BloodLaunchURL ?: searchHit(options.userActivities.anyObject)];
}
// The app's own pages (`vein.addresses`).
- (void)page:(NSURL *)url {
#if BLOOD_GUEST
    // A computer's link carries its key: it is for Go's plugins to hear, never for the project that may be on screen.
    if ([url.scheme.lowercaseString isEqualToString:@"veingo"]) return;
#endif
    if (url) [(BloodViewController *)self.window.rootViewController openLink:url];
}
- (void)opened:(NSURL *)url {
    if (!url) return;
    [NSNotificationCenter.defaultCenter postNotificationName:@"BloodOpenURL" object:url];
    [self page:url];
}
- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)contexts { [self opened:contexts.anyObject.URL]; }
- (void)scene:(UIScene *)scene continueUserActivity:(NSUserActivity *)activity {
    // A hit in Spotlight is a page of the app and no link: no package is told of it.
    [self page:searchHit(activity)];
    [self opened:activity.webpageURL];
}
@end

// Plugins that must be there before the app has finished launching, from "launch" in plugin.json.
extern void blood_native_launched(void);

// The app's lines of the menu bar: see `blood_menu_set`.
static NSArray<NSArray *> *BloodMenu;

void blood_menu_set(NSArray<NSArray *> *lines) {
    if ([BloodMenu isEqualToArray:lines] || (!BloodMenu && !lines.count)) return;
    BloodMenu = [lines copy];
    [UIMenuSystem.mainSystem setNeedsRebuild];
}

// "cmd+shift+k" as UIKit wants it: what the key types, and what is held with it. Nil for no key.
static NSString *BloodKey(NSString *shortcut, UIKeyModifierFlags *held) {
    NSDictionary<NSString *, NSString *> *named = @{
        @"enter": @"\r", @"escape": UIKeyInputEscape, @"tab": @"\t", @"space": @" ", @"backspace": @"\b",
        @"delete": UIKeyInputDelete, @"up": UIKeyInputUpArrow, @"down": UIKeyInputDownArrow,
        @"left": UIKeyInputLeftArrow, @"right": UIKeyInputRightArrow, @"home": UIKeyInputHome, @"end": UIKeyInputEnd,
        @"f1": UIKeyInputF1, @"f2": UIKeyInputF2, @"f3": UIKeyInputF3, @"f4": UIKeyInputF4, @"f5": UIKeyInputF5,
        @"f6": UIKeyInputF6, @"f7": UIKeyInputF7, @"f8": UIKeyInputF8, @"f9": UIKeyInputF9, @"f10": UIKeyInputF10,
        @"f11": UIKeyInputF11, @"f12": UIKeyInputF12,
    };
    NSString *key = nil;
    for (NSString *part in [shortcut.lowercaseString componentsSeparatedByString:@"+"]) {
        if ([part isEqualToString:@"cmd"]) *held |= UIKeyModifierCommand;
        else if ([part isEqualToString:@"shift"]) *held |= UIKeyModifierShift;
        else if ([part isEqualToString:@"opt"] || [part isEqualToString:@"alt"]) *held |= UIKeyModifierAlternate;
        else if ([part isEqualToString:@"ctrl"]) *held |= UIKeyModifierControl;
        else key = named[part] ?: (part.length == 1 ? part : nil);
    }
    return key;
}

// Every shortcut the menus already have. A second one with the same keys stops the app.
static void BloodTaken(UIMenuElement *element, NSMutableSet<NSString *> *into) {
    if ([element isKindOfClass:UIKeyCommand.class]) {
        UIKeyCommand *k = (UIKeyCommand *)element;
        if (k.input) [into addObject:[NSString stringWithFormat:@"%ld %@", (long)k.modifierFlags, k.input.lowercaseString]];
    } else if ([element isKindOfClass:UIMenu.class]) {
        for (UIMenuElement *child in ((UIMenu *)element).children) BloodTaken(child, into);
    }
}

// "BloodLeft" and "BloodBack": the app is left, and is back. The view, what writes the app's state and the plugins all
// hear it from here, once each time, so none of them has to know which of the system's notifications says it where.
// Left: something else is in front, on a Mac another app's window too.
static void BloodSayLeaving(void) {
    NSArray<NSNotificationName> *leaves = @[UIApplicationWillResignActiveNotification];
    NSArray<NSNotificationName> *returns = @[UIApplicationDidBecomeActiveNotification];
#if TARGET_OS_MACCATALYST
    // To UIKit a Mac app stays active while another is in front. AppKit says so, under names UIKit does not have.
    leaves = [leaves arrayByAddingObject:@"NSApplicationWillResignActiveNotification"];
    returns = [returns arrayByAddingObject:@"NSApplicationDidBecomeActiveNotification"];
#endif
    static BOOL left, said;
    void (^say)(BOOL) = ^(BOOL now) {
        if (said && left == now) return;
        said = YES;
        left = now;
        [NSNotificationCenter.defaultCenter postNotificationName:now ? @"BloodLeft" : @"BloodBack" object:nil];
    };
    for (NSNotificationName name in leaves)
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *n) { say(YES); }];
    for (NSNotificationName name in returns)
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *n) { say(NO); }];
}

@implementation AppDelegate
// The app's commands: a menu for each group, before Window, and those without a group at the start of File. Edit,
// Window and the other standard menus are the system's own, in its words.
- (void)buildMenuWithBuilder:(id<UIMenuBuilder>)builder {
    [super buildMenuWithBuilder:builder];
    if (builder.system != UIMenuSystem.mainSystem || !BloodMenu.count) return;
    NSMutableSet<NSString *> *taken = [NSMutableSet set];
    for (UIMenuIdentifier root in @[ UIMenuApplication, UIMenuFile, UIMenuEdit, UIMenuView, UIMenuWindow, UIMenuHelp, UIMenuFormat ]) {
        UIMenu *menu = [builder menuForIdentifier:root];
        if (menu) BloodTaken(menu, taken);
    }
    NSMutableArray<NSString *> *groups = [NSMutableArray array];
    NSMutableDictionary<NSString *, NSMutableArray<UIMenuElement *> *> *lines = [NSMutableDictionary dictionary];
    for (NSArray *line in BloodMenu) {
        NSString *title = line[2], *group = line[3];
        UIKeyModifierFlags held = 0;
        NSString *key = BloodKey(line[4], &held);
        NSString *keys = [NSString stringWithFormat:@"%ld %@", (long)held, key.lowercaseString];
        UICommand *command;
        if (key && ![taken containsObject:keys]) {
            [taken addObject:keys];
            command = [UIKeyCommand commandWithTitle:title image:nil action:NSSelectorFromString(@"bloodMenu:") input:key modifierFlags:held propertyList:line[0]];
        } else {
            command = [UICommand commandWithTitle:title image:nil action:NSSelectorFromString(@"bloodMenu:") propertyList:line[0]];
        }
        if ([line[1] boolValue]) command.attributes = UIMenuElementAttributesDisabled;
        if (!lines[group]) { lines[group] = [NSMutableArray array]; [groups addObject:group]; }
        [lines[group] addObject:command];
    }
    for (NSString *group in groups) {
        if (!group.length) {
            [builder insertChildMenu:[UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:lines[group]] atStartOfMenuForIdentifier:UIMenuFile];
        } else {
            [builder insertSiblingMenu:[UIMenu menuWithTitle:group children:lines[group]] beforeMenuForIdentifier:UIMenuWindow];
        }
    }
}

- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    BloodSayLeaving();
    blood_native_launched();
    // A control's address (pkg/widget/ios/Open.swift), which runs in this process and may come before the scene does.
    [NSNotificationCenter.defaultCenter addObserverForName:@"BloodOpenAddress" object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if ([scene.delegate isKindOfClass:SceneDelegate.class]) { [(SceneDelegate *)scene.delegate opened:note.object]; return; }
        }
        BloodLaunchURL = note.object;
    }];
    return YES;
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, @"AppDelegate"); }
}
#endif
