// Vein Go: another app's library shown in place of the app's own code. The app's code goes on running unseen and is told
// what its plugins answer, so that it can go on hearing the computer. A library is loaded once and never unloaded: a
// Blood runtime cannot be taken out of a process again. Compiled only into an app with a plugin that asks for it.
#include <dlfcn.h>
#import <UserNotifications/UserNotifications.h>

static BloodCode home_code;
static uint64_t home_handle;
static bool home_running;
static NSURL *home_state;
static void (^guest_chose)(NSString *);

bool blood_guest_home_running(void) { return home_running; }

bool blood_guest_home_deliver(uint64_t host, uint64_t id, const uint8_t *packet, size_t size) {
    BloodSurface *s = shown;
    if (!s || !home_handle || host != home_handle || home_running) return false;
    home_running = true;
    home_code.event(home_handle, Woken, 0, (int32_t)id, (int32_t)(id >> 32), [s seenAt], false, packet, size);
    home_running = false;
    return true;
}

@interface BloodSurface (Guest)
- (NSString *)showGuest:(BloodCode)guest state:(NSURL *)state;
- (void)closeGuest;
- (void)startAgain;
@end

@implementation BloodSurface (Guest)
// What was drawn and typed for one app is let go before the other draws: pictures, fonts and glyphs with the renderer.
- (void)startOver {
    self.finger = nil;
    self.other = nil;
    [self endEditing:YES];
    if (self.renderer) { ui_metal_destroy(self.renderer); self.renderer = NULL; }
    self.tree = nil;
    self.words = nil;
    self.elements = nil;
    self.accessibilityElements = nil;
    self.size = CGSizeZero;
    [self setNeedsLayout];
    [self layoutIfNeeded];
}
- (NSString *)showGuest:(BloodCode)guest state:(NSURL *)state {
    if (!self.handle) return @"Vein Go is not on screen.";
    if (home_handle) [self closeGuest];
    // A write that waits asks the code of its own app: it goes out before another's takes that code's place.
    finishSaved();
    home_code = code;
    home_handle = self.handle;
    home_state = self.snapshotURL;
    code = guest;
    // What the project saved the last time. State that the new code cannot read is left behind.
    NSData *kept = [NSData dataWithContentsOfURL:state];
    uint64_t opened = code.open(kept.bytes, kept.length);
    if (!opened && kept) opened = code.open(NULL, 0);
    if (!opened) {
        NSString *why = @(code.trap() ?: "it did not open");
        code = home_code;
        home_handle = 0;
        return [@"The project cannot start: " stringByAppendingString:why];
    }
    self.handle = opened;
    self.snapshotURL = state;
    // Before the first frame: what it asks of the phone would be dropped, and a view's place is told only once.
    blood_native_start(opened);
    [self startOver];
    return @"";
}
- (void)closeGuest {
    if (!home_handle) return;
    finishSaved();
    code.close(self.handle);
    code = home_code;
    self.handle = home_handle;
    self.snapshotURL = home_state;
    home_handle = 0;
    [self startOver];
}
// The same code with nothing it saved, and nothing it asked the phone to tell later.
- (void)startAgain {
    if (!home_handle) return;
    BloodCode guest = code;
    NSURL *state = self.snapshotURL;
    // Or a write that waits, or is under way, would put back what is removed here.
    finishSaved();
    code.close(self.handle);
    [UNUserNotificationCenter.currentNotificationCenter removeAllPendingNotificationRequests];
    [UNUserNotificationCenter.currentNotificationCenter removeAllDeliveredNotifications];
    [NSFileManager.defaultManager removeItemAtURL:state error:nil];
    uint64_t opened = guest.open(NULL, 0);
    if (!opened) return;
    self.handle = opened;
    blood_native_start(opened);
    [self startOver];
}
@end

// The menu over a project, in Vein's look and made of UIKit, so that it opens when the project's own code has hung: a
// square button that can be dragged to any edge, a shake, or three fingers held. Under it, what went wrong last.

static UIColor *guest_ink(unsigned light, unsigned dark, CGFloat alpha) {
    return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) {
        unsigned c = t.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light;
        return [UIColor colorWithRed:((c >> 16) & 255) / 255.0 green:((c >> 8) & 255) / 255.0 blue:(c & 255) / 255.0 alpha:alpha];
    }];
}
// vein's background, primary and outline (pkg/vein/tokens/colors.blood).
#define GUEST_GROUND guest_ink(0xffffff, 0x1c1c1c, 1)
#define GUEST_WORDS guest_ink(0x161616, 0xfafafa, 1)
#define GUEST_LINE guest_ink(0x000000, 0xffffff, 0.15)

// A solid card with a line of one pixel around it and tight corners.
static void guest_card(UIView *v) {
    v.backgroundColor = GUEST_GROUND;
    v.layer.cornerRadius = 10;
    v.layer.masksToBounds = YES;
    v.layer.borderWidth = 1 / v.traitCollection.displayScale;
    v.layer.borderColor = [GUEST_LINE resolvedColorWithTraitCollection:v.traitCollection].CGColor;
    [v registerForTraitChanges:@[UITraitUserInterfaceStyle.class] withHandler:^(UIView *card, UITraitCollection *was) {
        card.layer.borderColor = [GUEST_LINE resolvedColorWithTraitCollection:card.traitCollection].CGColor;
    }];
}

// Over the project, and lets every touch through but those on what is its own.
@interface BloodGuestOverlay : UIView
@property(nonatomic) UIButton *button;
@property(nonatomic) UIView *menu;
@property(nonatomic) NSInteger edge; // 0 left, 1 right, 2 top, 3 bottom
@property(nonatomic) CGFloat at;     // along that edge, 0 to 1
@end
@implementation BloodGuestOverlay
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}
- (CGRect)room { return CGRectInset(UIEdgeInsetsInsetRect(self.bounds, self.safeAreaInsets), 8, 8); }
- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect r = self.room;
    CGFloat x = r.origin.x + self.at * (r.size.width - 44), y = r.origin.y + self.at * (r.size.height - 44);
    if (self.edge == 0) x = CGRectGetMinX(r);
    if (self.edge == 1) x = CGRectGetMaxX(r) - 44;
    if (self.edge == 2) y = CGRectGetMinY(r);
    if (self.edge == 3) y = CGRectGetMaxY(r) - 44;
    self.button.frame = CGRectMake(x, y, 44, 44);
}
// The nearest edge to where it was let go, and how far along it.
- (void)keep:(CGPoint)c {
    CGRect r = self.room;
    CGFloat away[4] = { c.x - CGRectGetMinX(r), CGRectGetMaxX(r) - c.x, c.y - CGRectGetMinY(r), CGRectGetMaxY(r) - c.y };
    NSInteger edge = 0;
    for (NSInteger i = 1; i < 4; i++) if (away[i] < away[edge]) edge = i;
    CGFloat along = edge < 2 ? (c.y - 22 - r.origin.y) / MAX(1, r.size.height - 44) : (c.x - 22 - r.origin.x) / MAX(1, r.size.width - 44);
    [self put:edge at:MIN(1, MAX(0, along))];
}
- (void)put:(NSInteger)edge at:(CGFloat)at {
    self.edge = edge;
    self.at = at;
    [NSUserDefaults.standardUserDefaults setObject:@[@(edge), @(at)] forKey:@"blood.go.menu"];
    [UIView animateWithDuration:UIAccessibilityIsReduceMotionEnabled() ? 0 : 0.25 animations:^{ [self setNeedsLayout]; [self layoutIfNeeded]; }];
}
- (void)drag:(UIPanGestureRecognizer *)g {
    CGPoint by = [g translationInView:self];
    [g setTranslation:CGPointZero inView:self];
    self.button.center = CGPointMake(self.button.center.x + by.x, self.button.center.y + by.y);
    if (g.state == UIGestureRecognizerStateEnded || g.state == UIGestureRecognizerStateCancelled) [self keep:self.button.center];
}
// A screen reader's two-finger scrub closes the menu.
- (BOOL)accessibilityPerformEscape {
    if (!self.menu) return NO;
    [self.menu removeFromSuperview];
    self.menu = nil;
    return YES;
}
@end

@interface BloodGuestMenu : NSObject
@property(nonatomic) BloodGuestOverlay *over;
@property(nonatomic, copy) NSString *wrong;
@property(nonatomic) UIView *note;
+ (instancetype)shared;
@end

@implementation BloodGuestMenu {
    UILongPressGestureRecognizer *_three;
}
+ (instancetype)shared {
    static BloodGuestMenu *one;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ one = [BloodGuestMenu new]; });
    return one;
}
- (UIButton *)row:(NSString *)words then:(void (^)(void))then {
    UIButtonConfiguration *look = [UIButtonConfiguration plainButtonConfiguration];
    look.title = words;
    look.baseForegroundColor = GUEST_WORDS;
    look.contentInsets = NSDirectionalEdgeInsetsMake(12, 16, 12, 16);
    look.background.cornerRadius = 0;
    __weak BloodGuestMenu *me = self;
    UIButton *b = [UIButton buttonWithConfiguration:look primaryAction:[UIAction actionWithHandler:^(UIAction *a) { [me close]; then(); }]];
    b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    [b.heightAnchor constraintGreaterThanOrEqualToConstant:48].active = YES;
    return b;
}
- (void)showOn:(UIView *)surface {
    UIView *under = surface.superview;
    if (!under) return;
    if (!_over) {
        _over = [BloodGuestOverlay new];
        NSArray *kept = [NSUserDefaults.standardUserDefaults arrayForKey:@"blood.go.menu"];
        _over.edge = kept.count == 2 ? [kept[0] integerValue] : 1;
        _over.at = kept.count == 2 ? [kept[1] doubleValue] : 0.5;
        UIButtonConfiguration *look = [UIButtonConfiguration plainButtonConfiguration];
        look.image = [UIImage systemImageNamed:@"ellipsis"];
        look.baseForegroundColor = GUEST_WORDS;
        // Else the system rounds it into a circle, whatever the layer says.
        look.cornerStyle = UIButtonConfigurationCornerStyleFixed;
        look.background.cornerRadius = 10;
        _over.button = [UIButton buttonWithConfiguration:look primaryAction:[UIAction actionWithHandler:^(UIAction *a) { [BloodGuestMenu.shared open]; }]];
        guest_card(_over.button);
        _over.button.accessibilityLabel = @"Vein Go menu";
        __weak BloodGuestOverlay *over = _over;
        _over.button.accessibilityCustomActions = @[[[UIAccessibilityCustomAction alloc] initWithName:@"Move to the other side" actionHandler:^BOOL(UIAccessibilityCustomAction *a) {
            [over put:over.edge == 0 ? 1 : 0 at:over.at];
            return YES;
        }]];
        [_over.button addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:_over action:@selector(drag:)]];
        [_over addSubview:_over.button];
        _three = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(held:)];
        _three.numberOfTouchesRequired = 3;
        _three.minimumPressDuration = 0.5;
    }
    _over.frame = under.bounds;
    _over.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [under addSubview:_over];
    [under addGestureRecognizer:_three];
}
// What went wrong, in red, as code. A tap puts it away; the menu brings it back.
- (void)say { [self say:_wrong wrong:YES]; }
// Anything else is said in the look of the rest, and goes by itself.
- (void)say:(NSString *)words wrong:(BOOL)wrong {
    [_note removeFromSuperview];
    _note = nil;
    if (!words.length || !_over.superview) return;
    UILabel *label = [UILabel new];
    label.text = words;
    label.numberOfLines = 0;
    label.font = wrong ? [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightMedium] : [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    label.adjustsFontForContentSizeCategory = !wrong;
    label.textColor = wrong ? UIColor.whiteColor : GUEST_WORDS;
    UIView *card = _note = [UIView new];
    guest_card(card);
    if (wrong) { card.backgroundColor = [UIColor colorWithRed:0.72 green:0.18 blue:0.21 alpha:0.96]; card.layer.borderWidth = 0; }
    card.translatesAutoresizingMaskIntoConstraints = label.translatesAutoresizingMaskIntoConstraints = NO;
    [card addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:card action:@selector(removeFromSuperview)]];
    [card addSubview:label];
    [_over insertSubview:card atIndex:0];
    UILayoutGuide *safe = _over.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [card.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:8], [card.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-8],
        [card.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-8],
        [card.heightAnchor constraintLessThanOrEqualToAnchor:_over.heightAnchor multiplier:0.6],
        [label.topAnchor constraintEqualToAnchor:card.topAnchor constant:12], [label.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12],
        [label.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12], [label.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12]
    ]];
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, words);
    if (!wrong) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [card removeFromSuperview]; });
}
- (void)gone {
    _wrong = nil;
    [self say];
    [self close];
    [_over removeFromSuperview];
    [_three.view removeGestureRecognizer:_three];
}
- (void)held:(UIGestureRecognizer *)g { if (g.state == UIGestureRecognizerStateBegan) [self open]; }
- (void)close {
    [_over.menu removeFromSuperview];
    _over.menu = nil;
}
- (void)open {
    if (!guest_chose || !_over.superview || _over.menu) return;
    [_over.superview endEditing:YES];
    [_over.superview bringSubviewToFront:_over];
    UIControl *dim = [[UIControl alloc] initWithFrame:_over.bounds];
    dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
    dim.accessibilityViewIsModal = YES;
    __weak BloodGuestMenu *me = self;
    [dim addAction:[UIAction actionWithHandler:^(UIAction *a) { [me close]; }] forControlEvents:UIControlEventTouchUpInside];

    NSMutableArray<UIView *> *rows = [NSMutableArray new];
    [rows addObject:[self row:@"Reload" then:^{ if (guest_chose) guest_chose(@"reload"); }]];
    [rows addObject:[self row:@"Start again" then:^{ [shown startAgain]; }]];
    if (_wrong.length) [rows addObject:[self row:@"What went wrong" then:^{ [BloodGuestMenu.shared say]; }]];
    [rows addObject:[self row:@"Back to Vein Go" then:^{ if (guest_chose) guest_chose(@"back"); }]];
    UIStackView *list = [UIStackView new];
    list.axis = UILayoutConstraintAxisVertical;
    for (UIView *row in rows) {
        if (list.arrangedSubviews.count) {
            UIView *line = [UIView new];
            line.backgroundColor = GUEST_LINE;
            [line.heightAnchor constraintEqualToConstant:1 / _over.traitCollection.displayScale].active = YES;
            [list addArrangedSubview:line];
        }
        [list addArrangedSubview:row];
    }
    UIView *card = [UIView new];
    guest_card(card);
    card.translatesAutoresizingMaskIntoConstraints = NO;
    list.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:list];
    [dim addSubview:card];
    [_over addSubview:dim];
    _over.menu = dim;
    NSLayoutConstraint *wide = [card.widthAnchor constraintEqualToConstant:280];
    wide.priority = UILayoutPriorityDefaultHigh;
    [NSLayoutConstraint activateConstraints:@[
        wide, [card.widthAnchor constraintLessThanOrEqualToAnchor:dim.widthAnchor constant:-32],
        [card.centerXAnchor constraintEqualToAnchor:dim.centerXAnchor], [card.centerYAnchor constraintEqualToAnchor:dim.centerYAnchor],
        [list.leadingAnchor constraintEqualToAnchor:card.leadingAnchor], [list.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [list.topAnchor constraintEqualToAnchor:card.topAnchor], [list.bottomAnchor constraintEqualToAnchor:card.bottomAnchor]
    ]];
    UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, rows.firstObject);
}
@end

@implementation BloodViewController (Guest)
- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    if (motion == UIEventSubtypeMotionShake && home_handle) [BloodGuestMenu.shared open];
    [super motionEnded:motion withEvent:event];
}
@end

// Loads a library once, however often it is shown.
static NSString *guest_load(NSString *path, BloodCode *into) {
    static NSMutableDictionary<NSString *, NSData *> *loaded;
    if (!loaded) loaded = [NSMutableDictionary new];
    NSData *had = loaded[path];
    if (had) { [had getBytes:into length:sizeof *into]; return nil; }
    void *image = dlopen(path.fileSystemRepresentation, RTLD_NOW | RTLD_LOCAL);
    if (!image) return @(dlerror());
    BloodCode found = { dlsym(image, "blood_ios_open"), dlsym(image, "blood_ios_close"), dlsym(image, "blood_ios_event"),
                        dlsym(image, "blood_ios_snapshot"), dlsym(image, "blood_ios_adopt"),
                        dlsym(image, "blood_hot_state"), dlsym(image, "blood_hot_trap") };
    if (!found.open || !found.close || !found.event || !found.snapshot || !found.adopt || !found.state || !found.trap)
        return @"The project's code is missing a function.";
    loaded[path] = [NSData dataWithBytes:&found length:sizeof found];
    *into = found;
    return nil;
}

NSString *blood_guest_show(NSString *library, NSString *state, void (^chose)(NSString *)) {
    BloodCode guest;
    NSString *why = guest_load(library, &guest);
    if (why) return why;
    BloodSurface *s = shown;
    if (!s) return @"Vein Go is not on screen.";
    why = [s showGuest:guest state:[NSURL fileURLWithPath:state]];
    if (why.length) return why;
    guest_chose = [chose copy];
    [BloodGuestMenu.shared showOn:s];
    return @"";
}

void blood_guest_note(NSString *words) {
    if (!home_handle) return;
    BloodGuestMenu.shared.wrong = words;
    [BloodGuestMenu.shared say];
}

void blood_guest_tell(NSString *words) {
    if (home_handle) [BloodGuestMenu.shared say:words wrong:NO];
}

void blood_guest_menu(void) { if (home_handle) [BloodGuestMenu.shared open]; }

void blood_guest_close(void) {
    [BloodGuestMenu.shared gone];
    guest_chose = nil;
    [shown closeGuest];
}
