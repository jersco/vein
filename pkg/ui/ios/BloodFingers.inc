// Fingers, the mouse and the trackpad, as methods of `BloodSurface`: where they are and when goes to Blood, and what
// that means is decided there.

static uint32_t modsOf(UIKeyModifierFlags held); // in `BloodKeys.inc`

// Where a finger or the pointer is and when, and no more: what that means is decided in Blood.
- (void)touch:(uint32_t)phase at:(CGPoint)p time:(NSTimeInterval)time {
    _own = (uint64_t)(time * 1e9);
    [self send:RawTouch mods:phase | (_mouse ? MouseBit : 0) | _keys a:fixed(p.x) b:fixed(p.y) text:nil];
    _own = 0;
}
// A finger that a native view hands on: it is already on its way, so it came down a frame ago.
- (void)taken:(uint32_t)phase at:(CGPoint)p {
    _mouse = NO;
    _keys = 0;
    NSTimeInterval now = CACurrentMediaTime();
    [self touch:phase == DownPhase ? DownPhase | Taken : phase at:p time:phase == DownPhase ? now - 1.0 / 60 : now];
}
- (void)scrolled:(uint32_t)flags of:(UIGestureRecognizer *)g by:(CGPoint)by {
    CGPoint at = [g locationInView:self];
    uint32_t x = (uint32_t)MAX(0, MIN(at.x, 0x1FFF)), y = (uint32_t)MAX(0, MIN(at.y, 0x3FFF));
    uint32_t held = g.modifierFlags & (UIKeyModifierCommand | UIKeyModifierControl) ? Held : 0;
    _own = (uint64_t)(CACurrentMediaTime() * 1e9);
    [self send:Wheel mods:flags << 28 | held | x << 14 | y a:fixed(by.x) b:fixed(by.y) text:nil];
    _own = 0;
}
- (void)hover:(UIHoverGestureRecognizer *)recognizer {
    if (_finger) return;
    _mouse = YES;
    _keys = 0;
    CGPoint p = [recognizer locationInView:self];
    [self touch:HoverPhase at:recognizer.state == UIGestureRecognizerStateEnded ? CGPointMake(-1, -1) : p time:CACurrentMediaTime()];
}
// Two fingers on a trackpad, which say when they begin and end, and a mouse wheel, which steps.
- (void)trackpad:(UIPanGestureRecognizer *)g {
    if (_finger) return;
    CGPoint by = [g translationInView:self];
    [g setTranslation:CGPointZero inView:self];
    uint32_t stage = g.state == UIGestureRecognizerStateBegan ? Begins : g.state == UIGestureRecognizerStateChanged ? 0 : Ends;
    [self scrolled:Phased | stage of:g by:by];
}
// Two fingers on a trackpad that part, said as two fingers on a screen are (`gesture.blood`).
- (void)trackpadPinch:(UIPinchGestureRecognizer *)g {
    if (_finger) return;
    uint32_t phase = g.state == UIGestureRecognizerStateBegan ? 0 : g.state == UIGestureRecognizerStateChanged ? 1 : g.state == UIGestureRecognizerStateEnded ? 2 : 3;
    CGPoint p = [g locationInView:self];
    uint32_t x = (uint32_t)MAX(0, MIN(fixed(p.x), 0xFFFF)), y = (uint32_t)MAX(0, MIN(fixed(p.y), 0xFFFF));
    _own = (uint64_t)(CACurrentMediaTime() * 1e9);
    [self send:Pinch mods:phase << 28 | (uint32_t)MIN(g.scale * 4096, 0x0FFFFFFF) a:0 b:(int32_t)(x << 16 | y) text:nil];
    _own = 0;
}
- (void)wheel:(UIPanGestureRecognizer *)g {
    if (_finger) return;
    CGFloat by = [g translationInView:self].y;
    [g setTranslation:CGPointZero inView:self];
    if (by) [self scrolled:Notched of:g by:CGPointMake(0, by)];
}
// The first finger is number 0, one beside it number 1: what two mean is decided in Blood, and more are not told.
// `ui.touch.KEYS` is 20.
- (void)keysOf:(UIEvent *)event { if (event) _keys = modsOf(event.modifierFlags) << 20; }
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self keysOf:event];
    // A finger that UIKit no longer counts is one whose lifting got lost.
    if (event && ![event.allTouches containsObject:_finger]) _finger = nil;
    if (event && ![event.allTouches containsObject:_other]) _other = nil;
    for (UITouch *touch in touches) {
        CGPoint p = [touch locationInView:self];
        if (!_finger) {
            _finger = touch;
            _mouse = touch.type == UITouchTypeIndirectPointer;
#if TARGET_OS_MACCATALYST
            _mouse = YES;
#endif
            // The right button of a mouse or a trackpad asks for what holding shows, and the middle one only drags.
            uint32_t other = !_mouse ? 0 : event.buttonMask & UIEventButtonMaskSecondary ? OtherButton
                : event.buttonMask & UIEventButtonMaskForButtonNumber(3) ? MiddleButton : 0;
            [self touch:DownPhase | other at:p time:touch.timestamp];
        } else if (!_other && !_mouse) {
            _other = touch;
            [self touch:DownPhase | SecondFinger at:p time:touch.timestamp];
        }
    }
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self keysOf:event];
    // Every place since the last one, each with its time. Nothing is drawn until the screen next refreshes: drawing
    // here as well would use up the frames Metal has to give, and then wait for one.
    for (UITouch *finger in touches) {
        if (finger != _finger && finger != _other) continue;
        for (UITouch *t in [event coalescedTouchesForTouch:finger] ?: @[finger])
            [self touch:MovePhase | (finger == _other ? SecondFinger : 0) at:[t locationInView:self] time:t.timestamp];
        _touched = finger.timestamp;
    }
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self keysOf:event];
    [self other:UpPhase in:touches];
    if (!_finger || ![touches containsObject:_finger]) return;
    CGPoint end = [_finger locationInView:self];
    // A tap beside a native text view closes its keyboard, unless it is on something to press: a button keeps it.
    BOOL beside = !_input.isFirstResponder && ![self pressableAt:end];
    [self touch:UpPhase at:end time:_finger.timestamp];
    _finger = nil;
    if (beside && !(_asked & Moved)) [self.window endEditing:YES];
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    [self other:CancelPhase in:touches];
    if (!_finger || ![touches containsObject:_finger]) return;
    [self touch:CancelPhase at:[_finger locationInView:self] time:_finger.timestamp];
    _finger = nil;
}
- (void)other:(uint32_t)phase in:(NSSet<UITouch *> *)touches {
    if (!_other || ![touches containsObject:_other]) return;
    [self touch:phase | SecondFinger at:[_other locationInView:self] time:_other.timestamp];
    _other = nil;
}
