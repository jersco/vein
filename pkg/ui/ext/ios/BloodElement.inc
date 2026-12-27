// One thing VoiceOver stands on: a node of Blood's tree. Part of BloodViewController.m.

@interface BloodElement : UIAccessibilityElement
@property(nonatomic) uint64_t node;
@property(nonatomic) BOOL field;
@property(nonatomic) BOOL onTop; // read ahead of what it covers
@property(nonatomic) BOOL pressable; // a button, a switch or a field
@property(nonatomic) uint32_t way; // `View.way_out`: 1 closes what lies on top, 2 leaves a page
// An action of the element that is such a way out (`View.spoken_action`), and which.
@property(nonatomic) uint64_t outNode;
@property(nonatomic) uint32_t outWay;
@end

// `field`: what the system's own text field is to VoiceOver.
static UIAccessibilityTraits a11yTraitsForNode(const UiA11yNode *node, UIAccessibilityTraits field) {
    UIAccessibilityTraits traits = UIAccessibilityTraitStaticText;
    if (node->flags & UI_A11Y_FLAG_ADJUSTABLE) traits = UIAccessibilityTraitAdjustable;
    else if (node->role == UI_A11Y_ROLE_TEXT_FIELD) traits = field;
    else if (node->role == UI_A11Y_ROLE_BUTTON || node->role == UI_A11Y_ROLE_SWITCH || node->role >= UI_A11Y_ROLE_RADIO) {
        traits = UIAccessibilityTraitButton;
        if (node->role == UI_A11Y_ROLE_SWITCH || node->role == UI_A11Y_ROLE_CHECKBOX) {
            if (@available(iOS 17.0, *)) {
                traits |= UIAccessibilityTraitToggleButton;
            }
        }
    }
    if (node->role == UI_A11Y_ROLE_HEADING) traits |= UIAccessibilityTraitHeader;
    if (node->flags & UI_A11Y_FLAG_DISABLED) traits |= UIAccessibilityTraitNotEnabled;
    if (node->flags & (UI_A11Y_FLAG_SELECTED | UI_A11Y_FLAG_CHECKED)) traits |= UIAccessibilityTraitSelected;
    return traits;
}

@implementation BloodElement
- (BOOL)act:(uint32_t)what {
    if (self.accessibilityTraits & UIAccessibilityTraitNotEnabled) return NO;
    BloodSurface *surface = self.accessibilityContainer;
    if (surface.elements[@(_node)] != self) return NO;
    return [surface send:UI_EV_A11Y_ACTION mods:what a:(int32_t)_node b:(int32_t)(_node >> 32) text:nil];
}
- (BOOL)accessibilityActivate {
    if (_field) return [self act:UI_A11Y_ACT_FOCUS];
    return self.accessibilityTraits & UIAccessibilityTraitButton ? [self act:UI_A11Y_ACT_PRESS] : NO;
}
// Presses another node of the tree: an action of this element.
- (BOOL)press:(uint64_t)node {
    BloodSurface *surface = self.accessibilityContainer;
    return [surface send:UI_EV_A11Y_ACTION mods:UI_A11Y_ACT_PRESS a:(int32_t)node b:(int32_t)(node >> 32) text:nil];
}
// VoiceOver is on it now (`ui.A11Y_ACT_SEEN`): what is out of sight, such as a further page, comes into it. Also one
// that takes no press.
- (void)accessibilityElementDidBecomeFocused {
    BloodSurface *surface = self.accessibilityContainer;
    if (surface.elements[@(_node)] == self) [surface send:UI_EV_A11Y_ACTION mods:6 a:(int32_t)_node b:(int32_t)(_node >> 32) text:nil];
}
- (void)accessibilityIncrement { [self act:UI_A11Y_ACT_MORE]; }
- (void)accessibilityDecrement { [self act:UI_A11Y_ACT_LESS]; }
@end
