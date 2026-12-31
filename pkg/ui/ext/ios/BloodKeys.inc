// A hardware keyboard: keys and modifiers going down and coming up. Part of BloodViewController.m, inside its surface.

// Another app is in front, and will hear the keys come up instead.
- (void)letKeysGo:(NSNotification *)notification {
    (void)notification;
    [self send:Mods mods:0 a:0 b:0 text:nil];
    [self send:KeyUp mods:0 a:0 b:0 text:nil];
    _behind = YES;
    [self sendTraits];
}

- (void)keysBack:(NSNotification *)notification {
    (void)notification;
    _behind = NO;
    [self sendTraits];
}

// `ui.ios.IF_BOUND`: the key is the text's unless the app has it bound.
enum { IfBound = 32 };
static uint32_t modsOf(UIKeyModifierFlags held) {
    return (held & UIKeyModifierCommand ? UI_MOD_CMD : 0) | (held & UIKeyModifierShift ? UI_MOD_SHIFT : 0) |
           (held & UIKeyModifierAlternate ? UI_MOD_OPT : 0) | (held & UIKeyModifierControl ? UI_MOD_CTRL : 0);
}
// UIKit cancels a press of Shift, Option or Control alone as soon as it is down on a Mac, and says no more of the key.
// A click goes by what is held, as Shift+click in a table does, so there AppKit says it, each time it changes.
enum { PressesTellModifiers = !TARGET_OS_MACCATALYST };
#if TARGET_OS_MACCATALYST
- (void)hearModifiers {
    __weak BloodSurface *weak = self;
    // 1 << 12: `NSEventMaskFlagsChanged`. AppKit's flags are UIKit's.
    _modifiers = [(Class<BloodEvents>)NSClassFromString(@"NSEvent") addLocalMonitorForEventsMatchingMask:1 << 12 handler:^id(id event) {
        uint32_t held = modsOf((UIKeyModifierFlags)[[event valueForKey:@"modifierFlags"] unsignedIntegerValue]);
        [weak send:Mods mods:held a:0 b:0 text:nil];
        return event;
    }];
}
- (void)leaveModifiers {
    if (!_modifiers) return;
    [(Class<BloodEvents>)NSClassFromString(@"NSEvent") removeMonitor:_modifiers];
    _modifiers = nil;
}
#endif
// The modifier a key is, so that it can be said to be held, or no longer held, on its own.
static uint32_t modOf(UIKey *key) {
    switch (key.keyCode) {
        case UIKeyboardHIDUsageKeyboardLeftGUI: case UIKeyboardHIDUsageKeyboardRightGUI: return UI_MOD_CMD;
        case UIKeyboardHIDUsageKeyboardLeftShift: case UIKeyboardHIDUsageKeyboardRightShift: return UI_MOD_SHIFT;
        case UIKeyboardHIDUsageKeyboardLeftAlt: case UIKeyboardHIDUsageKeyboardRightAlt: return UI_MOD_OPT;
        case UIKeyboardHIDUsageKeyboardLeftControl: case UIKeyboardHIDUsageKeyboardRightControl: return UI_MOD_CTRL;
        default: return 0;
    }
}
// The letter a US keyboard has where the key is, for keys that go by their place (`drive.blood`): 0 where there is none.
static int32_t placeOf(UIKey *key) {
    NSInteger i = key.keyCode - UIKeyboardHIDUsageKeyboardA;
    return i >= 0 && i < 26 ? 'a' + (int32_t)i : 0;
}
- (void)pressesBegan:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    UIKey *key = presses.anyObject.key;
    int code = key ? [self code:key] : 0;
    if (key && modOf(key) && PressesTellModifiers) [self send:Mods mods:modsOf(key.modifierFlags) | modOf(key) a:0 b:0 text:nil];
    if (code) [self send:Key mods:modsOf(key.modifierFlags) a:code b:placeOf(key) text:nil];
    else [super pressesBegan:presses withEvent:event];
}
- (void)pressesEnded:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    [self released:presses];
    [super pressesEnded:presses withEvent:event];
}
- (void)pressesCancelled:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    [self released:presses];
    [super pressesCancelled:presses withEvent:event];
}
- (void)released:(NSSet<UIPress *> *)presses {
    for (UIPress *press in presses) {
        UIKey *key = press.key;
        if (!key) continue;
        if (modOf(key) && PressesTellModifiers) [self send:Mods mods:modsOf(key.modifierFlags) & ~modOf(key) a:0 b:0 text:nil];
        else if ([self code:key]) [self send:KeyUp mods:modsOf(key.modifierFlags) a:[self code:key] b:placeOf(key) text:nil];
    }
}
// A module put the keyboard away (`application.drag_hides_keyboard`). Blood's field keeps its focus, so without this
// the next frame would bring the keyboard straight back. A tap brings it, as on Android.
- (void)putAway:(NSNotification *)notification {
    if (notification.object != self.window || !_input.isFirstResponder) return;
    _away = YES;
    [_input resignFirstResponder];
    [self performSelector:@selector(listen) withObject:nil afterDelay:0];
}
// While typing, Up and Down are the text's unless the app has bound them, and UIKit's field would keep them to itself.
- (NSArray<UIKeyCommand *> *)keyCommands {
    if (!_input.isFirstResponder) return @[];
    UIKeyCommand *up = [UIKeyCommand keyCommandWithInput:UIKeyInputUpArrow modifierFlags:0 action:@selector(arrow:)];
    UIKeyCommand *down = [UIKeyCommand keyCommandWithInput:UIKeyInputDownArrow modifierFlags:0 action:@selector(arrow:)];
    up.wantsPriorityOverSystemBehavior = down.wantsPriorityOverSystemBehavior = YES;
    return @[ up, down ];
}
- (void)arrow:(UIKeyCommand *)command {
    BOOL up = [command.input isEqualToString:UIKeyInputUpArrow];
    if ([self send:Key mods:IfBound a:up ? UI_KEY_UP : UI_KEY_DOWN b:0 text:nil] && (_asked & TookKey)) return;
    // Not the app's: what a field of one line does with it, to its start or its end.
    UITextPosition *to = up ? _input.beginningOfDocument : _input.endOfDocument;
    _input.selectedTextRange = [_input textRangeFromPosition:to toPosition:to];
}
// While typing, the arrows and letters belong to the text.
- (int)code:(UIKey *)key {
    BOOL typing = _input.isFirstResponder;
    switch (key.keyCode) {
        case UIKeyboardHIDUsageKeyboardEscape: return UI_KEY_ESCAPE;
        case UIKeyboardHIDUsageKeyboardTab: return UI_KEY_TAB;
        case UIKeyboardHIDUsageKeyboardReturnOrEnter: return UI_KEY_ENTER;
        // In an empty field there is nothing to delete, and the app may want it.
        case UIKeyboardHIDUsageKeyboardDeleteOrBackspace: return typing && _input.hasText ? 0 : UI_KEY_BACKSPACE;
        case UIKeyboardHIDUsageKeyboardUpArrow: return typing ? 0 : UI_KEY_UP;
        case UIKeyboardHIDUsageKeyboardDownArrow: return typing ? 0 : UI_KEY_DOWN;
        case UIKeyboardHIDUsageKeyboardLeftArrow: return typing ? 0 : UI_KEY_LEFT;
        case UIKeyboardHIDUsageKeyboardRightArrow: return typing ? 0 : UI_KEY_RIGHT;
        case UIKeyboardHIDUsageKeyboardHome: return typing ? 0 : UI_KEY_HOME;
        case UIKeyboardHIDUsageKeyboardEnd: return typing ? 0 : UI_KEY_END;
        case UIKeyboardHIDUsageKeyboardPageUp: return UI_KEY_PAGE_UP;
        case UIKeyboardHIDUsageKeyboardPageDown: return UI_KEY_PAGE_DOWN;
        // F1 to F12, numbered as on a Mac.
        case UIKeyboardHIDUsageKeyboardF1 ... UIKeyboardHIDUsageKeyboardF12: return 0xF704 + (int)(key.keyCode - UIKeyboardHIDUsageKeyboardF1);
        default: break;
    }
    // Shortcuts of the app's own, such as Cmd-N. The menus take theirs first.
    NSString *c = key.charactersIgnoringModifiers.lowercaseString;
    BOOL shortcut = key.modifierFlags & (UIKeyModifierCommand | UIKeyModifierControl);
    unichar u = c.length == 1 ? [c characterAtIndex:0] : 0;
    // Any letter, with marks or without, but not Delete or a key UIKit puts in the range kept for its own.
    BOOL letter = u && u != 0x7F && !(u >= 0xD800 && u <= 0xF8FF);
    return letter && (shortcut || !typing) ? u : 0;
}
