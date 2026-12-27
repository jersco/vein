// Files, words and links dragged in from another app, on an iPhone, an iPad and a Mac: see `pkg/ui/ext/drop.blood`.
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

// `ui.EV_CARRY`, what happened, and the bit of an answer that says it would be taken.
enum { Carry = 271, CarryOver = 0, CarryAway = 1, CarryDrop = 2, TakesDrop = 1 << 26 };

// Where `tmp:` paths are, as `BloodFiles` of the native plugins has it.
#if BLOOD_GUEST
extern NSURL *blood_guest_temporary(void);
#endif
static NSURL *temporary(void) {
#if BLOOD_GUEST
    return blood_guest_temporary();  // a project's own in Vein Go
#endif
    NSURL *dir = NSFileManager.defaultManager.temporaryDirectory;
#if TARGET_OS_MACCATALYST
    dir = [dir URLByAppendingPathComponent:NSBundle.mainBundle.bundleIdentifier ?: @"blood" isDirectory:YES];
#endif
    return dir;
}

// A file's type, everything it conforms to and its MIME type, as `View.on_drop` may name them.
static NSString *conforms(UTType *type) {
    NSMutableArray<NSString *> *all = [NSMutableArray arrayWithObject:type.identifier];
    for (UTType *wider in type.supertypes) [all addObject:wider.identifier];
    if (type.preferredMIMEType) [all addObject:type.preferredMIMEType];
    return [all componentsJoinedByString:@" "];
}

// What one dragged item is, "f", "l" or "w", and the type to load it by. Nil for a folder and for what is none of these.
static NSString *dragged(NSItemProvider *item, UTType **of) {
    UTType *media = nil, *text = nil, *data = nil;
    BOOL link = NO, file = NO;
    for (NSString *name in item.registeredTypeIdentifiers) {
        UTType *t = [UTType typeWithIdentifier:name];
        if (!t) continue;
        if ([t conformsToType:UTTypeDirectory]) return nil;
        if ([t conformsToType:UTTypeFileURL]) { file = YES; continue; }
        if ([t conformsToType:UTTypeURL]) link = YES;
        else if ([t conformsToType:UTTypeText]) text = text ?: t;
        else if ([t conformsToType:UTTypeImage] || [t conformsToType:UTTypeAudiovisualContent] || [t conformsToType:UTTypePDF] || [t conformsToType:UTTypeArchive]) media = media ?: t;
        else if ([t conformsToType:UTTypeData]) data = data ?: t;
    }
    // A picture dragged out of a page comes with its address: it is the picture.
    if (media) { *of = media; return @"f"; }
    if (link && !file) { *of = UTTypeURL; return @"l"; }
    // A text file has a name, and words picked out of a page have none.
    if (text && !file && !item.suggestedName.length) { *of = UTTypePlainText; return @"w"; }
    *of = text ?: data;
    return *of ? @"f" : nil;
}

// Without the two marks that part one thing from the next.
static NSString *clean(NSString *words) {
    return [[words stringByReplacingOccurrencesOfString:@"\x1E" withString:@""] stringByReplacingOccurrencesOfString:@"\x1F" withString:@""];
}

static NSString *thing(NSString *sort, UTType *type, NSString *value) {
    NSString *types = [sort isEqualToString:@"f"] ? conforms(type) : [sort isEqualToString:@"l"] ? @"public.url" : @"public.plain-text";
    return [NSString stringWithFormat:@"%@ %@\x1F%@", sort, types, clean(value)];
}

@interface BloodSurface (Drop) <UIDropInteractionDelegate>
@end

@implementation BloodSurface (Drop)

- (BOOL)carry:(uint32_t)what at:(CGPoint)at things:(NSArray<NSString *> *)things {
    NSData *text = [[things componentsJoinedByString:@"\x1E"] dataUsingEncoding:NSUTF8StringEncoding];
    return [self send:Carry mods:what a:fixed(at.x) b:fixed(at.y) text:text];
}

- (BOOL)dropInteraction:(UIDropInteraction *)interaction canHandleSession:(id<UIDropSession>)session { return YES; }

// Only what kinds are held is read before the drop.
- (UIDropProposal *)dropInteraction:(UIDropInteraction *)interaction sessionDidUpdate:(id<UIDropSession>)session {
    NSMutableArray<NSString *> *things = [NSMutableArray array];
    for (UIDragItem *each in session.items) {
        UTType *type = nil;
        NSString *sort = dragged(each.itemProvider, &type);
        if (sort) [things addObject:thing(sort, type, @"")];
    }
    BOOL takes = [self carry:CarryOver at:[session locationInView:self] things:things] && self.takesDrop;
    return [[UIDropProposal alloc] initWithDropOperation:takes ? UIDropOperationCopy : UIDropOperationForbidden];
}

- (void)dropInteraction:(UIDropInteraction *)interaction sessionDidExit:(id<UIDropSession>)session { [self carry:CarryAway at:CGPointZero things:@[]]; }
- (void)dropInteraction:(UIDropInteraction *)interaction sessionDidEnd:(id<UIDropSession>)session { [self carry:CarryAway at:CGPointZero things:@[]]; }

- (void)dropInteraction:(UIDropInteraction *)interaction performDrop:(id<UIDropSession>)session {
    CGPoint at = [session locationInView:self];
    NSMutableArray *things = [NSMutableArray array];
    dispatch_group_t all = dispatch_group_create();
    // Each comes when it is ready, and keeps its place.
    for (UIDragItem *each in session.items) {
        NSItemProvider *item = each.itemProvider;
        UTType *type = nil;
        NSString *sort = dragged(item, &type);
        if (!sort) continue;
        NSUInteger place = things.count;
        [things addObject:@""];
        dispatch_group_enter(all);
        void (^came)(NSString *) = ^(NSString *value) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (value) things[place] = thing(sort, type, value);
                dispatch_group_leave(all);
            });
        };
        if ([sort isEqualToString:@"f"]) {
            // The file is gone when this returns, so it is copied here, off the main thread.
            [item loadFileRepresentationForTypeIdentifier:type.identifier completionHandler:^(NSURL *url, NSError *error) {
                if (!url) return came(nil);
                NSString *folder = [@"dropped" stringByAppendingPathComponent:[NSUUID.UUID.UUIDString substringToIndex:8]];
                NSString *path = [folder stringByAppendingPathComponent:clean(url.lastPathComponent)];
                [NSFileManager.defaultManager createDirectoryAtURL:[temporary() URLByAppendingPathComponent:folder] withIntermediateDirectories:YES attributes:nil error:nil];
                BOOL copied = [NSFileManager.defaultManager copyItemAtURL:url toURL:[temporary() URLByAppendingPathComponent:path] error:nil];
                came(copied ? [@"tmp:" stringByAppendingString:path] : nil);
            }];
        } else if ([sort isEqualToString:@"l"]) {
            [item loadObjectOfClass:NSURL.class completionHandler:^(id<NSItemProviderReading> url, NSError *error) { came(((NSURL *)url).absoluteString); }];
        } else {
            [item loadObjectOfClass:NSString.class completionHandler:^(id<NSItemProviderReading> words, NSError *error) { came((NSString *)words); }];
        }
    }
    dispatch_group_notify(all, dispatch_get_main_queue(), ^{
        [things removeObject:@""];
        [self carry:CarryDrop at:at things:things];
    });
}

@end
