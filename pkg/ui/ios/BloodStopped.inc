// When Blood has stopped: noticing it, writing nothing over what was saved, and telling the person.

// Whether this stop has been told. Cleared before a run of the app is opened.
static bool stop_told;

// Why Blood stopped, or NULL.
static const char *stopped(void) {
#if BLOOD_RELOAD
    return code.trap();
#else
    const char *why = blood_last_trap_code() ? blood_last_trap_msg() : NULL;
    // Said once, to plugins that observe "BloodStopped", such as one that keeps a record. Not in a `vein dev` build.
    if (why && !stop_told) {
        stop_told = true;
        [NSNotificationCenter.defaultCenter postNotificationName:@"BloodStopped" object:@(why)];
    }
    return why;
#endif
}

// Writes down what the app wants kept. NO when Blood stopped over it, and then nothing is written.
static BOOL save(uint64_t handle, NSURL *url) {
    NSMutableData *data = [NSMutableData dataWithLength:8192];
    uint64_t n = code.snapshot(handle, data.mutableBytes, data.length);
    if (n > data.length) {
        data.length = n;
        n = code.snapshot(handle, data.mutableBytes, data.length);
    }
    // Nothing to keep is written down too, or what an app cleared would come back. Not so when Blood stopped.
    if (!n && stopped()) return NO;
    BOOL whole = n <= data.length;
    if (whole) data.length = n;
    NSError *error = nil;
    if (!whole || ![data writeToURL:url options:NSDataWritingAtomic error:&error])
        NSLog(@"Cannot save Blood snapshot: %@", error);
    return YES;
}

#if !BLOOD_RELOAD
// The screen of an app that stopped, over everything in `root`, as on Android and the web. A screen reader says its
// words at once. The words are vein's, the same on every host.
static UIView *stopped_screen(UIView *root, id target, SEL again) {
    UIView *screen = [[UIView alloc] initWithFrame:root.bounds];
    screen.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    screen.backgroundColor = UIColor.systemBackgroundColor;
    screen.accessibilityViewIsModal = YES;
    UILabel *words = [UILabel new];
    words.text = [NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodStoppedWords"];
    words.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    words.adjustsFontForContentSizeCategory = YES;
    words.numberOfLines = 0;
    words.textAlignment = NSTextAlignmentCenter;
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:[NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodStartAgain"] forState:UIControlStateNormal];
    button.titleLabel.font = words.font;
    button.titleLabel.adjustsFontForContentSizeCategory = YES;
    [button addTarget:target action:again forControlEvents:UIControlEventTouchUpInside];
    UIStackView *both = [[UIStackView alloc] initWithArrangedSubviews:@[words, button]];
    both.axis = UILayoutConstraintAxisVertical;
    both.alignment = UIStackViewAlignmentCenter;
    both.spacing = 16;
    both.translatesAutoresizingMaskIntoConstraints = NO;
    [screen addSubview:both];
    [root addSubview:screen];
    [NSLayoutConstraint activateConstraints:@[
        [both.centerXAnchor constraintEqualToAnchor:screen.centerXAnchor],
        [both.centerYAnchor constraintEqualToAnchor:screen.centerYAnchor],
        [both.widthAnchor constraintLessThanOrEqualToAnchor:screen.widthAnchor constant:-48]
    ]];
    UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, words);
    return screen;
}
#endif

@interface BloodSurface (Private)
- (void)suspend:(NSNotification *)notification;
@end
@interface BloodSurface (Stopped)
// Blood stopped in the middle of something, or as the app opened.
- (void)broke;
@end
@implementation BloodSurface (Stopped)
- (void)broke {
#if BLOOD_RELOAD
    // A note on screen says where, and new code takes this one's place.
    if (self.trapped) self.trapped(@(stopped() ?: "Cannot open the saved state."));
#else
    if (self.screen) return;
    self.screen = stopped_screen(self.superview, self.superview.nextResponder, NSSelectorFromString(@"bloodStartAgain"));
    // Lets go of the finger, the next frame and the keyboard. Nothing of it reaches Blood any more.
    [self suspend:nil];
    [self endEditing:YES];
    self.accessibilityElementsHidden = YES;
#endif
}
@end
