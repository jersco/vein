// What a screen reader is told: a node of Blood's tree is one thing VoiceOver stands on. Part of BloodViewController.m.
//
// Blood hands over its tree at every change, and elements are made of it only once something has asked the view for
// them. Nothing can hold one before that, and VoiceOver, Switch Control, Voice Control, Full Keyboard Access, a UI test
// and any other outside reader all ask, so none has to be recognized. From the first such question on they are made and
// told of at every change. Until then a change costs a copy, and what the host itself wants to know it reads in the tree.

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

@interface BloodSurface ()
@property(nonatomic) NSData *tree, *words; // the last one, and the words its nodes point into
@property(nonatomic) BOOL read;            // the elements have been asked for
@property(nonatomic) NSDictionary<NSNumber *, UIAccessibilityElement *> *elements;
/// The number of the last move of VoiceOver's cursor the app asked for, see pkg/ui/ext/a11y_take.blood.
@property(nonatomic) unsigned turn;
@end

@interface BloodSurface (Reading)
- (void)told:(NSData *)tree words:(NSData *)words;
- (NSString *)word:(uint32_t)at length:(uint32_t)length;
// The last node the test takes among those that are elements (an element's actions are not), or NULL.
- (const UiA11yNode *)lastNode:(BOOL (^)(const UiA11yNode *node))is;
- (BOOL)pressableAt:(CGPoint)p;
@end

static NSString *span(const uint8_t *p, uint64_t n, uint32_t start, uint32_t size) {
    if (!size || start > n || size > n - start) return nil;
    return [[NSString alloc] initWithBytes:p + start length:size encoding:NSUTF8StringEncoding];
}

// A button, a switch or a field.
static BOOL pressable(uint32_t role) {
    return role == UI_A11Y_ROLE_BUTTON || role == UI_A11Y_ROLE_SWITCH || role == UI_A11Y_ROLE_TEXT_FIELD || role == UI_A11Y_ROLE_RADIO_BUTTON || role == UI_A11Y_ROLE_CHECKBOX;
}

static CGRect a11yFrame(const UiA11yNode *node) { return CGRectMake(node->x, node->y, node->w, node->h); }

// `field`: what the system's own text field is to VoiceOver.
static UIAccessibilityTraits a11yTraitsForNode(const UiA11yNode *node, UIAccessibilityTraits field) {
    UIAccessibilityTraits traits = UIAccessibilityTraitStaticText;
    if (node->flags & UI_A11Y_FLAG_ADJUSTABLE) traits = UIAccessibilityTraitAdjustable;
    else if (node->role == UI_A11Y_ROLE_TEXT_FIELD) traits = field;
    else if (node->role == UI_A11Y_ROLE_BUTTON || node->role == UI_A11Y_ROLE_SWITCH || node->role == UI_A11Y_ROLE_RADIO_BUTTON || node->role == UI_A11Y_ROLE_CHECKBOX || node->role == UI_A11Y_ROLE_ACTION) {
        traits = UIAccessibilityTraitButton;
        if (node->role == UI_A11Y_ROLE_SWITCH || node->role == UI_A11Y_ROLE_CHECKBOX) {
            if (@available(iOS 17.0, *)) {
                traits |= UIAccessibilityTraitToggleButton;
            }
        }
    }
    if (node->role == UI_A11Y_ROLE_HEADING) traits |= UIAccessibilityTraitHeader;
    if (node->role == UI_A11Y_ROLE_IMAGE) traits = UIAccessibilityTraitImage;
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
#if TARGET_OS_MACCATALYST
// A Mac reads whether a switch is on from its value, as from a UISwitch's.
- (NSString *)accessibilityValue {
    NSString *value = super.accessibilityValue;
    if (!value.length && self.accessibilityTraits & UIAccessibilityTraitToggleButton)
        return self.accessibilityTraits & UIAccessibilityTraitSelected ? @"1" : @"0";
    return value;
}
// An element has no caret or selection to give. So the field being typed in is read as the input behind it, which has
// both, and the element only holds it. Worked out when a reader asks.
- (UIView *)typed {
    BloodField *input = _field ? [((BloodSurface *)self.accessibilityContainer).form inputOf:_node] : nil;
    if (!input.isFirstResponder) return nil;
    input.isAccessibilityElement = YES;
    return input;
}
- (BOOL)isAccessibilityElement { return !self.typed; }
- (NSArray *)accessibilityElements { UIView *typed = self.typed; return typed ? @[typed] : nil; }
#endif
@end

@implementation BloodSurface (Reading)
- (NSString *)word:(uint32_t)at length:(uint32_t)length { return span(self.words.bytes, self.words.length, at, length); }
- (void)told:(NSData *)tree words:(NSData *)words {
    self.tree = tree;
    self.words = words;
    if (!self.read) return;
    BloodElement *to = nil;
    // With an element, VoiceOver moves there.
    if ([self make:&to]) UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, to);
}
// The first question makes them; whoever asked holds them from here on, so `told` keeps them current.
- (NSArray *)accessibilityElements {
    if (!self.read) {
        self.read = YES;
        BloodElement *to = nil; // the one asking is not sent elsewhere
        [self make:&to];
    }
    return [super accessibilityElements];
}
// Makes the elements of the last tree. Answers whether anything came, went or moved, and in `to` where the app asked for
// VoiceOver's cursor.
- (BOOL)make:(BloodElement **)to {
    const UiA11yNode *nodes = self.tree.bytes;
    NSUInteger count = self.tree.length / sizeof *nodes;
    NSArray *prevOrdered = [super accessibilityElements];
    BOOL layoutChanged = prevOrdered == nil && count > 0;
    NSMutableArray *ordered = [NSMutableArray arrayWithCapacity:count];
    NSMutableDictionary *next = [NSMutableDictionary dictionaryWithCapacity:count];
    // What the element last made can do by name: its actions follow it.
    BloodElement *last = nil;
    NSMutableArray<UIAccessibilityCustomAction *> *offers = nil;
    for (NSUInteger i = 0; i < count; i++) {
        const UiA11yNode *node = &nodes[i];
        if (node->role == UI_A11Y_ROLE_ACTION) {
            if (node->parent != last.node) continue;
            uint64_t acts = node->id;
            __weak BloodElement *on = last;
            [offers addObject:[[UIAccessibilityCustomAction alloc] initWithName:[self word:node->label_at length:node->label_len] ?: @""
                actionHandler:^BOOL(UIAccessibilityCustomAction *action) { return [on press:acts]; }]];
            last.accessibilityCustomActions = offers;
            if (node->way) { last.outWay = node->way; last.outNode = acts; }
            continue;
        }
        NSNumber *key = @(node->id);
        BloodElement *existing = (BloodElement *)self.elements[key];
        BloodElement *e = existing ?: [[BloodElement alloc] initWithAccessibilityContainer:self];
        CGRect frame = a11yFrame(node);
        e.accessibilityCustomActions = nil;
        e.outWay = 0;
        last = e;
        offers = [NSMutableArray array];
        if (!layoutChanged && (!existing || ordered.count >= prevOrdered.count || prevOrdered[ordered.count] != e ||
            !CGRectEqualToRect(e.accessibilityFrameInContainerSpace, frame))) {
            layoutChanged = YES;
        }
        e.node = node->id;
        e.accessibilityLabel = [self word:node->label_at length:node->label_len];
        e.accessibilityValue = [self word:node->value_at length:node->value_len];
        // A field is to VoiceOver what its own input is, a secure one only if it is. One without is what the spare is.
        e.accessibilityTraits = a11yTraitsForNode(node, node->role == UI_A11Y_ROLE_TEXT_FIELD ? ([self.form inputOf:node->id] ?: self.form.spare).accessibilityTraits : 0);
        e.field = node->role == UI_A11Y_ROLE_TEXT_FIELD;
        e.way = node->way;
        e.pressable = pressable(node->role);
        e.onTop = (node->flags & UI_A11Y_FLAG_ON_TOP) != 0;
        // What can open says whether it is, from iOS 18 on.
        if (@available(iOS 18.0, *)) {
            e.accessibilityExpandedStatus = (node->extra & 3) == 2 ? UIAccessibilityExpandedStatusExpanded
                : (node->extra & 3) == 1 ? UIAccessibilityExpandedStatusCollapsed : UIAccessibilityExpandedStatusUnsupported;
        }
        e.accessibilityFrameInContainerSpace = frame;
        next[key] = e;
        [ordered addObject:e];
        // A sheet or a menu came up or went.
        unsigned turn = node->extra >> 8;
        if (turn && turn != self.turn) { self.turn = turn; *to = e; }
    }
    layoutChanged = layoutChanged || prevOrdered.count != ordered.count;
    self.elements = next;
    self.accessibilityElements = ordered;
    return layoutChanged || *to;
}
- (const UiA11yNode *)lastNode:(BOOL (^)(const UiA11yNode *node))is {
    const UiA11yNode *nodes = self.tree.bytes;
    for (NSUInteger i = self.tree.length / sizeof *nodes; i-- > 0;)
        if (nodes[i].role != UI_A11Y_ROLE_ACTION && is(&nodes[i])) return &nodes[i];
    return NULL;
}
// Whether something to press is there, by what a screen reader is told.
- (BOOL)pressableAt:(CGPoint)p {
    return [self lastNode:^BOOL(const UiA11yNode *node) { return pressable(node->role) && CGRectContainsPoint(a11yFrame(node), p); }] != NULL;
}
@end
