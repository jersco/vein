// The inputs of the field being typed in and of the others of its form. Blood paints every field, so their words,
// caret and ground are clear. They are there so that iPhone shows the right keys, fills the whole form in and offers
// to keep a password. `ui/form.blood` says what a form is.

// What the input nodes tell of one field: see `push_editor` in `surface.blood`.
@interface BloodAsked : NSObject
@property(nonatomic) uint64_t node;
@property(nonatomic) CGRect frame;
@property(nonatomic) NSString *text, *label;
@property(nonatomic) uint16_t keys;
@end
@implementation BloodAsked
@end

// A field that takes no touch: what is under it is Blood's.
@interface BloodField : UITextField
@property(nonatomic) uint64_t node;
// What it was last set up for.
@property(nonatomic) int32_t set;
@end
@implementation BloodField
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event { (void)point; (void)event; return nil; }
#if TARGET_OS_MACCATALYST
// Where a reader would click: Catalyst says the window's corner.
- (CGPoint)accessibilityActivationPoint {
    CGRect at = UIAccessibilityConvertFrameToScreenCoordinates(self.bounds, self);
    return CGPointMake(CGRectGetMidX(at), CGRectGetMidY(at));
}
#endif
@end

// The order of `ui.Content`.
enum { HoldsText, HoldsName, HoldsGivenName, HoldsFamilyName, HoldsEmail, HoldsUsername, HoldsPassword, HoldsNewPassword,
    HoldsCode, HoldsPhone, HoldsStreet, HoldsStreet2, HoldsCity, HoldsRegion, HoldsPostalCode, HoldsCountry, HoldsCardName,
    HoldsCardNumber, HoldsCardExpiry, HoldsCardCode, HoldsNumber, HoldsDecimal, HoldsUrl, HoldsSearch, HoldsAmount };

// The keys, what the system fills in, capitals, spelling help and the word on Return. `account` is whether the form
// has a password, beside which the address is what the account goes by.
static void blood_field_set(BloodField *f, uint16_t keys, BOOL account) {
    int32_t set = (keys & 255) | (account ? 256 : 0) | 512;
    if (f.set == set) return;
    f.set = set;
    UIKeyboardType kind = UIKeyboardTypeDefault;
    UITextContentType content = nil;
    UITextAutocapitalizationType capitals = UITextAutocapitalizationTypeNone;
    BOOL spelled = NO, secret = NO;
    switch (keys & 31) {
    case HoldsText: capitals = UITextAutocapitalizationTypeSentences; spelled = YES; break;
    case HoldsName: content = UITextContentTypeName; capitals = UITextAutocapitalizationTypeWords; break;
    case HoldsGivenName: content = UITextContentTypeGivenName; capitals = UITextAutocapitalizationTypeWords; break;
    case HoldsFamilyName: content = UITextContentTypeFamilyName; capitals = UITextAutocapitalizationTypeWords; break;
    case HoldsEmail: content = account ? UITextContentTypeUsername : UITextContentTypeEmailAddress; kind = UIKeyboardTypeEmailAddress; break;
    case HoldsUsername: content = UITextContentTypeUsername; break;
    case HoldsPassword: content = UITextContentTypePassword; secret = YES; break;
    case HoldsNewPassword: content = UITextContentTypeNewPassword; secret = YES; break;
    case HoldsCode: content = UITextContentTypeOneTimeCode; kind = UIKeyboardTypeNumberPad; break;
    case HoldsPhone: content = UITextContentTypeTelephoneNumber; kind = UIKeyboardTypePhonePad; break;
    case HoldsStreet: content = UITextContentTypeStreetAddressLine1; capitals = UITextAutocapitalizationTypeWords; break;
    case HoldsStreet2: content = UITextContentTypeStreetAddressLine2; capitals = UITextAutocapitalizationTypeWords; break;
    case HoldsCity: content = UITextContentTypeAddressCity; capitals = UITextAutocapitalizationTypeWords; break;
    case HoldsRegion: content = UITextContentTypeAddressState; capitals = UITextAutocapitalizationTypeWords; break;
    case HoldsPostalCode: content = UITextContentTypePostalCode; capitals = UITextAutocapitalizationTypeAllCharacters; break;
    case HoldsCountry: content = UITextContentTypeCountryName; capitals = UITextAutocapitalizationTypeWords; break;
    case HoldsCardName: content = UITextContentTypeCreditCardName; capitals = UITextAutocapitalizationTypeWords; break;
    case HoldsCardNumber: content = UITextContentTypeCreditCardNumber; kind = UIKeyboardTypeNumberPad; break;
    case HoldsCardExpiry: content = UITextContentTypeCreditCardExpiration; kind = UIKeyboardTypeNumbersAndPunctuation; break;
    case HoldsCardCode: content = UITextContentTypeCreditCardSecurityCode; kind = UIKeyboardTypeNumberPad; secret = YES; break;
    case HoldsNumber: kind = UIKeyboardTypeNumberPad; break;
    case HoldsDecimal: kind = UIKeyboardTypeDecimalPad; break;
    case HoldsAmount: kind = UIKeyboardTypeNumbersAndPunctuation; break;
    case HoldsUrl: content = UITextContentTypeURL; kind = UIKeyboardTypeURL; break;
    default: break;
    }
    static const UIReturnKeyType returns[] = { UIReturnKeyDone, UIReturnKeyNext, UIReturnKeyGo, UIReturnKeySend, UIReturnKeySearch };
    f.keyboardType = kind;
    f.textContentType = content;
    f.autocapitalizationType = capitals;
    f.autocorrectionType = spelled ? UITextAutocorrectionTypeDefault : UITextAutocorrectionTypeNo;
    f.spellCheckingType = spelled ? UITextSpellCheckingTypeDefault : UITextSpellCheckingTypeNo;
    f.secureTextEntry = secret;
    f.returnKeyType = returns[MIN(keys >> 5 & 7, 4)];
}

@interface BloodForm : NSObject
// The input while no field has the keyboard.
@property(nonatomic, readonly) BloodField *spare;
- (instancetype)initIn:(UIView<UITextFieldDelegate> *)surface edited:(SEL)edited;
// Makes the inputs those of `asked`, a form's fields in order, and gives the one of `focus`.
- (BloodField *)show:(NSArray<BloodAsked *> *)asked focus:(uint64_t)focus;
// The input of the field `node`, or nil when the form being typed in has none for it.
- (BloodField *)inputOf:(uint64_t)node;
// Takes the form's inputs away, which is when iPhone offers to keep a password.
- (void)clear;
// The field before or after the one of `node`, or 0.
- (uint64_t)beside:(uint64_t)node by:(NSInteger)step;
@end

@implementation BloodForm {
    __weak UIView<UITextFieldDelegate> *_surface;
    SEL _edited;
    NSMutableDictionary<NSNumber *, BloodField *> *_fields;
    NSArray<BloodAsked *> *_asked;
}
- (instancetype)initIn:(UIView<UITextFieldDelegate> *)surface edited:(SEL)edited {
    if (!(self = [super init])) return nil;
    _surface = surface;
    _edited = edited;
    _fields = [NSMutableDictionary dictionary];
    _spare = [self make:0];
    return self;
}
- (BloodField *)make:(uint64_t)node {
    BloodField *f = [[BloodField alloc] initWithFrame:CGRectZero];
    f.node = node;
    f.delegate = _surface;
    f.isAccessibilityElement = NO;
    f.textColor = UIColor.clearColor;
    f.tintColor = UIColor.clearColor;
    f.backgroundColor = UIColor.clearColor;
    f.autocorrectionType = UITextAutocorrectionTypeNo;
    f.returnKeyType = UIReturnKeyDone;
    [f addTarget:_surface action:_edited forControlEvents:UIControlEventEditingChanged];
    [_surface addSubview:f];
    return f;
}
- (BloodField *)show:(NSArray<BloodAsked *> *)asked focus:(uint64_t)focus {
    _asked = asked;
    BOOL account = NO;
    NSMutableSet<NSNumber *> *kept = [NSMutableSet set];
    for (BloodAsked *a in asked) {
        [kept addObject:@(a.node)];
        account |= (a.keys & 31) == HoldsPassword || (a.keys & 31) == HoldsNewPassword;
    }
    for (NSNumber *node in _fields.allKeys) {
        if ([kept containsObject:node]) continue;
        [_fields[node] removeFromSuperview];
        [_fields removeObjectForKey:node];
    }
    for (BloodAsked *a in asked) {
        BloodField *f = _fields[@(a.node)] ?: (_fields[@(a.node)] = [self make:a.node]);
        int32_t was = f.set;
        blood_field_set(f, a.keys, account);
        if (was != f.set) {
            uint16_t kind = f.keyboardType;
            BOOL pad = kind == UIKeyboardTypeNumberPad || kind == UIKeyboardTypeDecimalPad || kind == UIKeyboardTypePhonePad;
            f.inputAccessoryView = pad && UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPhone ? [self bar:f returns:a.keys >> 5 & 7] : nil;
            if (f.isFirstResponder) [f reloadInputViews];
        }
        if (a.node != focus && ![f.text isEqualToString:a.text]) f.text = a.text;
        f.accessibilityLabel = a.label;
        // One that is not on screen keeps a size, so that it is still filled.
        f.frame = CGRectIsEmpty(a.frame) ? CGRectMake(0, 0, 100, 20) : a.frame;
    }
    // The arrows lead to a neighbor. A field alone has none to lead to, and shows none.
    for (BloodAsked *a in asked) {
        NSArray<UIBarButtonItem *> *items = ((UIToolbar *)_fields[@(a.node)].inputAccessoryView).items;
        if (!items) continue;
        BOOL before = [self beside:a.node by:-1] != 0, after = [self beside:a.node by:1] != 0;
        items[0].enabled = before;
        items[1].enabled = after;
        if (@available(iOS 16.0, *)) items[0].hidden = items[1].hidden = !before && !after;
    }
    return _fields[@(focus)];
}
- (BloodField *)inputOf:(uint64_t)node { return _fields[@(node)]; }
- (uint64_t)beside:(uint64_t)node by:(NSInteger)step {
    for (NSUInteger i = 0; i < _asked.count; i++) {
        if (_asked[i].node != node) continue;
        NSInteger at = (NSInteger)i + step;
        return at >= 0 && at < (NSInteger)_asked.count ? _asked[(NSUInteger)at].node : 0;
    }
    return 0;
}
// Keys that are all digits have no Return: a bar over them does what it would.
- (UIToolbar *)bar:(BloodField *)f returns:(int)returns {
    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, 320, 44)];
    __weak BloodForm *form = self;
    __weak BloodField *field = f;
    UIBarButtonItem *(^item)(NSString *, void (^)(void)) = ^(NSString *symbol, void (^does)(void)) {
        return [[UIBarButtonItem alloc] initWithPrimaryAction:[UIAction actionWithTitle:@"" image:[UIImage systemImageNamed:symbol] identifier:nil handler:^(UIAction *a) { (void)a; does(); }]];
    };
    UIBarButtonItem *space = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
    UIBarButtonItem *before = item(@"chevron.up", ^{ [form go:field by:-1]; });
    UIBarButtonItem *after = item(@"chevron.down", ^{ [form go:field by:1]; });
    // The host has no words in the app's language of its own, so these are English. Done is UIKit's, which it says.
    before.accessibilityLabel = @"Previous field";
    after.accessibilityLabel = @"Next field";
    // Where Return would go on to the next field, the button at the end puts the keys away.
    UIBarButtonItem *end = returns == 2 || returns == 3
        ? item(returns == 2 ? @"arrow.right.circle.fill" : @"arrow.up.circle.fill", ^{ [form enter:NO]; })
        : [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone primaryAction:[UIAction actionWithHandler:^(UIAction *a) { (void)a; [form enter:returns == 1]; }]];
    bar.items = @[before, after, space, end];
    [bar sizeToFit];
    return bar;
}
- (void)go:(BloodField *)from by:(NSInteger)step {
    uint64_t to = [self beside:from.node by:step];
    if (to) [(BloodSurface *)_surface focusField:to];
}
- (void)enter:(BOOL)away { [(BloodSurface *)_surface pressReturn:away]; }
- (void)clear {
    for (BloodField *f in _fields.allValues) [f removeFromSuperview];
    [_fields removeAllObjects];
    _asked = nil;
    _spare.text = @"";
}
@end
