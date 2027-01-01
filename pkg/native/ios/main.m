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

bool blood_unseen(void) {
    // `vein dev` alone passes `-BLOOD_UNSEEN`, for the copies that stand on Vein Desktop's stage with no
    // window. Gated on BLOOD_RELOAD, which the Debug configuration vein dev builds with defines: a finished
    // build must never start windowless (and with its state redirected) on a stray launch argument or a
    // defaults key. The answer is read once, from the command line that started it.
#if BLOOD_RELOAD && TARGET_OS_MACCATALYST && !BLOOD_SHARE
    static bool is;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ is = [NSUserDefaults.standardUserDefaults stringForKey:@"BLOOD_UNSEEN"].length > 0; });
    return is;
#else
    return false;
#endif
}

NSURL *BloodStateURL(void) {
    // Several copies of one app run beside each other without a window: each keeps what it saves in its own project.
    if (blood_unseen()) {
        NSURL *own = [NSURL fileURLWithPath:[NSUserDefaults.standardUserDefaults stringForKey:@"BLOOD_UNSEEN"] isDirectory:YES];
        [NSFileManager.defaultManager createDirectoryAtURL:own withIntermediateDirectories:YES attributes:nil error:nil];
        return [own URLByAppendingPathComponent:@"state.txt"];
    }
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

#if TARGET_OS_MACCATALYST
#import <objc/message.h>
#import <objc/runtime.h>

// The AppKit window behind a Catalyst scene answers to these, which UIKit's headers do not declare.
@interface NSObject (BloodKitWindow)
- (void)setTitlebarAppearsTransparent:(BOOL)clear;
- (void)performZoom:(id)sender;
- (id)standardWindowButton:(NSUInteger)which;
@end

// A clear title bar: app.json's "mac" window with `"bar": "clear"`. No title, and the window's three buttons over
// the app's own top row. The app reads the room they take from its safe insets: the strip at the top, and 70 points
// at the left, which full screen gives back. The empty parts of that strip drag the window and a double click in
// them zooms it; the app's own keys there still work, because the gestures cancel nothing and a click that does
// not move is the app's.
@interface BloodBar : NSObject <UIGestureRecognizerDelegate>
@property(nonatomic, weak) UIWindowScene *pane;
@property(nonatomic, weak) UIViewController *host;
@property(nonatomic) CGRect start;
@property(nonatomic) CGRect parked;
@property(nonatomic) BOOL parkedOn;
@property(nonatomic) UIEdgeInsets extra;
@end

@implementation BloodBar
// The AppKit window behind this scene, reached by name as elsewhere in Vein: some builds of the system give
// Catalyst no other door to it. Nil where there is none.
- (id)appKitWindow {
    id kite = nil;
    @try { kite = [self.pane valueForKey:@"nsWindow"]; } @catch (NSException *e) { kite = nil; }
    if (!kite) {
        @try { kite = [self.host.view.window valueForKey:@"nsWindow"]; } @catch (NSException *e) { kite = nil; }
    }
    if ([kite isKindOfClass:[NSObject class]] && kite != self.pane) return kite;
    // Newer systems do not answer to that name: there it is the window that says it holds ours.
    UIWindow *ours = self.host.viewIfLoaded.window;
    if (!ours) return nil;
    @try {
        for (id one in [[NSClassFromString(@"NSApplication") valueForKey:@"sharedApplication"] valueForKey:@"windows"]) {
            if ([one respondsToSelector:NSSelectorFromString(@"uiWindows")] && [[one valueForKey:@"uiWindows"] containsObject:ours]) return one;
        }
    } @catch (NSException *e) { (void)e; }
    return nil;
}

- (BOOL)fullScreen {
    id kite = [self appKitWindow];
    if (kite && [kite respondsToSelector:@selector(styleMask)]) {
        NSUInteger mask = 0;
        @try { mask = [[kite valueForKey:@"styleMask"] unsignedIntegerValue]; } @catch (NSException *e) { mask = 0; }
        if (mask) return (mask & (1u << 14)) != 0;
    }
    if (@available(macCatalyst 16.0, *)) {
        CGRect at = self.pane.effectiveGeometry.systemFrame;
        return !CGRectIsEmpty(at) && CGRectEqualToRect(at, self.pane.screen.bounds);
    }
    return NO;
}

// Full screen has no title bar and no buttons over it: the room comes back, and leaving brings it again.
- (void)enteredFullScreen { self.host.additionalSafeAreaInsets = UIEdgeInsetsZero; }
- (void)leftFullScreen { self.host.additionalSafeAreaInsets = self.extra; }

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    CGPoint at = [touch locationInView:gesture.view];
    return at.y < MAX(28.0, gesture.view.safeAreaInsets.top);
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other { return YES; }

// Dragging the empty strip moves the window by the hand's movement, in the space the geometry preferences use:
// its origin is the main display's top left corner, as a pan's y is down.
- (void)drag:(UIPanGestureRecognizer *)gesture {
    if (@available(macCatalyst 16.0, *)) {
        if (gesture.state == UIGestureRecognizerStateBegan) {
            self.start = [self fullScreen] ? CGRectNull : self.pane.effectiveGeometry.systemFrame;
        } else if (gesture.state == UIGestureRecognizerStateChanged && !CGRectIsNull(self.start)) {
            CGPoint moved = [gesture translationInView:gesture.view];
            CGRect to = CGRectOffset(self.start, moved.x, moved.y);
            [self.pane requestGeometryUpdateWithPreferences:[[UIWindowSceneGeometryPreferencesMac alloc] initWithSystemFrame:to] errorHandler:nil];
        }
    }
}

// A double click in the strip zooms, as on a title bar: AppKit zooms its own window where it can be reached.
- (void)zoomTap:(UITapGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateRecognized || [self fullScreen]) return;
    id kite = [self appKitWindow];
    if (kite && [kite respondsToSelector:@selector(performZoom:)]) {
        [kite performZoom:nil];
        return;
    }
    if (@available(macCatalyst 16.0, *)) {
        CGRect at = self.pane.effectiveGeometry.systemFrame;
        CGRect big = self.pane.screen.bounds;
        big.origin.y += 28;
        big.size.height -= 28;
        if (self.parkedOn && CGSizeEqualToSize(at.size, big.size)) {
            [self.pane requestGeometryUpdateWithPreferences:[[UIWindowSceneGeometryPreferencesMac alloc] initWithSystemFrame:self.parked] errorHandler:nil];
            self.parkedOn = NO;
        } else if (!CGRectIsEmpty(at)) {
            self.parked = at;
            self.parkedOn = YES;
            [self.pane requestGeometryUpdateWithPreferences:[[UIWindowSceneGeometryPreferencesMac alloc] initWithSystemFrame:big] errorHandler:nil];
        }
    }
}
@end

// The system's own title bar and its empty toolbar lie over the app's top row and would take every click there. Of all
// that is in them only the window's buttons are to be pressed, so anywhere else they say that nothing of theirs is hit,
// and the click goes on to the app below. It is this window's bar alone that answers so, by a class made for it.
static id BloodBarHit(id bar, SEL ask, CGPoint at) {
    struct objc_super above = { bar, class_getSuperclass(object_getClass(bar)) };
    id hit = ((id (*)(struct objc_super *, SEL, CGPoint))objc_msgSendSuper)(&above, ask, at);
    Class control = NSClassFromString(@"NSControl");
    for (id on = hit; on && on != bar; on = [on valueForKey:@"superview"]) if ([on isKindOfClass:control]) return hit;
    return nil;
}

static void BloodBarLetsThrough(BloodBar *bar, int tries) {
    id top = nil;
    @try {
        id kite = [bar appKitWindow], root = [[kite valueForKey:@"contentView"] valueForKey:@"superview"];
        // From the close button up to the part of the window's frame that holds the whole bar.
        id on = [kite respondsToSelector:@selector(standardWindowButton:)] ? [kite standardWindowButton:0] : nil;
        while (on && on != root) { top = on; on = [on valueForKey:@"superview"]; }
        if (!on) top = nil;
    } @catch (NSException *e) { top = nil; }
    if (!top) {
        // The window is not there yet: asked again shortly.
        if (tries > 0) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 50 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ BloodBarLetsThrough(bar, tries - 1); });
        return;
    }
    Class was = object_getClass(top);
    NSString *name = [@"BloodThrough_" stringByAppendingString:NSStringFromClass(was)];
    if ([NSStringFromClass(was) hasPrefix:@"BloodThrough_"]) return;
    Class through = NSClassFromString(name);
    if (!through && (through = objc_allocateClassPair(was, name.UTF8String, 0))) {
        SEL ask = NSSelectorFromString(@"hitTest:");
        class_addMethod(through, ask, (IMP)BloodBarHit, method_getTypeEncoding(class_getInstanceMethod(was, ask)));
        objc_registerClassPair(through);
    }
    if (through) object_setClass(top, through);
}

// An unseen copy's window never stands on screen: Catalyst orders the scene's AppKit window in when the scene
// connects, made key or not, so skipping `makeKeyAndVisible` alone left a blank window over the desktop. The
// UIKit window is hidden and its AppKit window ordered out — asked by name first, then as the clear bar below
// asks, by the window that says it holds ours — asking again shortly while it is not there yet.
static void BloodUnseenWindow(UIWindow *ours, UIWindowScene *pane, int tries) {
    id kite = nil;
    @try { kite = [pane valueForKey:@"nsWindow"]; } @catch (NSException *e) { kite = nil; }
    if (!kite || kite == pane) {
        kite = nil;
        @try {
            for (id one in [[NSClassFromString(@"NSApplication") valueForKey:@"sharedApplication"] valueForKey:@"windows"]) {
                if ([one respondsToSelector:NSSelectorFromString(@"uiWindows")] && [[one valueForKey:@"uiWindows"] containsObject:ours]) { kite = one; break; }
            }
        } @catch (NSException *e) { kite = nil; }
    }
    if (kite && [kite respondsToSelector:@selector(orderOut:)]) {
        BOOL shown = YES;
        @try { shown = [[kite valueForKey:@"isVisible"] boolValue]; } @catch (NSException *e) { shown = YES; }
        if (shown) [kite performSelector:@selector(orderOut:) withObject:nil];
    }
    if (tries > 0) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 50 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ BloodUnseenWindow(ours, pane, tries - 1); });
}

// The clear bar itself, on the scene that is about to show. AppKit's window is asked by name, and every ask that
// fails is left alone: the bar still hides its title and keeps its strip.
static void BloodClearBar(UIWindowScene *pane, UIViewController *host) {
    pane.titlebar.titleVisibility = UITitlebarTitleVisibilityHidden;
    // An empty toolbar makes the title bar as high as an app's top row, with the three buttons in its middle.
    pane.titlebar.toolbar = [[NSToolbar alloc] initWithIdentifier:@"BloodBar"];
    if (@available(macCatalyst 14.0, *)) pane.titlebar.toolbarStyle = UITitlebarToolbarStyleUnified;
    if (@available(macCatalyst 14.0, *)) pane.titlebar.separatorStyle = UITitlebarSeparatorStyleNone;
    BloodBar *bar = [[BloodBar alloc] init];
    bar.pane = pane;
    bar.host = host;
    bar.start = CGRectNull;
    bar.parked = CGRectNull;
    id kite = [bar appKitWindow];
    @try {
        if (kite && [kite respondsToSelector:@selector(setTitlebarAppearsTransparent:)]) [kite setTitlebarAppearsTransparent:YES];
        if (kite) {
            NSUInteger mask = [[kite valueForKey:@"styleMask"] unsignedIntegerValue];
            [kite setValue:@(mask | (1u << 15)) forKey:@"styleMask"];
        }
    } @catch (NSException *e) { (void)e; }
    BloodBarLetsThrough(bar, 100);
    // The room the three buttons take, told through the safe insets: 70 points at the left. The strip at the top
    // is the safe area's own, which the system already counts.
    bar.extra = UIEdgeInsetsMake(0, 70, 0, 0);
    host.additionalSafeAreaInsets = bar.extra;
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:bar action:@selector(drag:)];
    pan.delegate = bar;
    pan.cancelsTouchesInView = NO;
    pan.delaysTouchesBegan = NO;
    pan.maximumNumberOfTouches = 1;
    [host.view addGestureRecognizer:pan];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:bar action:@selector(zoomTap:)];
    tap.delegate = bar;
    tap.cancelsTouchesInView = NO;
    tap.delaysTouchesBegan = NO;
    tap.numberOfTapsRequired = 2;
    [host.view addGestureRecognizer:tap];
    // The gestures' target is not kept by the view, so the bar keeps itself there.
    objc_setAssociatedObject(host.view, @"BloodBar", bar, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [NSNotificationCenter.defaultCenter addObserver:bar selector:@selector(enteredFullScreen) name:@"NSWindowDidEnterFullScreenNotification" object:kite];
    [NSNotificationCenter.defaultCenter addObserver:bar selector:@selector(leftFullScreen) name:@"NSWindowDidExitFullScreenNotification" object:kite];
}
#endif

@implementation SceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController =
        [[BloodViewController alloc] initWithSnapshotURL:BloodStateURL()];
#if TARGET_OS_MACCATALYST
    UIWindowScene *pane = (UIWindowScene *)scene;
    // A clear title bar, when app.json asks for one: the app draws up to the top edge, behind the three buttons.
    NSDictionary *first = [NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodWindow"];
    if ([first[@"bar"] isKindOfClass:[NSString class]] && [first[@"bar"] isEqualToString:@"clear"]) {
        BloodClearBar(pane, self.window.rootViewController);
    }
    pane.sizeRestrictions.minimumSize = CGSizeMake(340, 480);
#endif
#if TARGET_OS_MACCATALYST
    if (blood_unseen()) {
        // Its code runs from here, and no window stands on screen. It is in neither the Dock nor the list of apps.
        [self.window.rootViewController loadViewIfNeeded];
        [self.window setHidden:YES];
        [[NSClassFromString(@"NSApplication") valueForKey:@"sharedApplication"] setValue:@2 forKey:@"activationPolicy"];
        BloodUnseenWindow(self.window, pane, 100);
        return;
    }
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
