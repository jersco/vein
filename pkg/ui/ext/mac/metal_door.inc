// `View.door`: the shaders an app or a package brings, painted in the place of a picture among the others, and the
// drawing of those pictures. Included by metal_mac.m. `ui.engine.Decl.door_calls` (pkg/ui/ext/door_engine.blood) says what
// comes; what a shader is given is in docs/design/door.md.

typedef struct { uint64_t shader, records, vertices, indices; uint32_t instances, corners, numbers, numbers_at, textures, textures_at, cull, sheer, blend, casts; } UiDoorDraw;
// `samples` are those of the layer a door with depth is painted in, and 0 without depth; `dots` is as `door_calls` says
// it, and `fine` what that makes of this screen: the share of its pixels across that it is painted with. `layer` and `box` are where it has been painted ahead of the frame, and
// `lay` what stretches it from there: the layer's pixels to one of the screen, whether edges are smoothed on the way, and the middles of the
// first and last filled. `side` is how many pixels its cast picture has, and `cast` which of `UiDoors.casts` that is, from 1.
typedef struct { float by[2], edges, unused, inner[4]; } UiDoorLay;
typedef struct { float uniforms[28]; float scissor[4]; uint32_t samples, first, count; float dots, fine; int32_t layer; MTLScissorRect box; UiDoorLay lay; uint32_t side, cast; } UiDoorPlace;
typedef struct { uint32_t slot, across, down; } UiDoorTexture;

// Notes that a frame reads `tex`, so that a new upload to its slot does not write into it meanwhile.
static void mark_image_used(UiMetal *m, uint32_t img, id<MTLTexture> tex) {
    if (img < 1u || img > MAX_IMAGES) return;
    uint32_t slot = img - 1u;
    uint8_t ak = m->image_active[slot];
    if (ak >= RING_COUNT || m->image_ring[slot][ak] != tex) return;
    if (m->replay_pending) m->image_ring_mask[slot][ak] |= IMAGE_RING_REPLAY_BIT;
    else if (m->encode_ri < RING_COUNT) m->image_ring_mask[slot][ak] |= (uint8_t)(1u << m->encode_ri);
}

@interface UiDoorProgram : NSObject
@property(nonatomic, strong) id<MTLRenderPipelineState> state;
// The same for a pass with a depth buffer, and without blending for a draw that asks,
// made from `made` for the first such draw.
@property(nonatomic, strong) id<MTLRenderPipelineState> deep, deepSolid, casting;
@property(nonatomic, strong) MTLRenderPipelineDescriptor *made;
@property(nonatomic) BOOL fields, shapes;
// The bytes of one record and of one corner of the shape.
@property(nonatomic) NSUInteger record, shape;
@end
@implementation UiDoorProgram
@end

// A buffer that was read from a file of assets/ (`ui.Kept.asset`): its name, the highest corner it points at when it
// holds indices, and whether it has been said that it does not fit.
@interface UiDoorFile : NSObject
@property(nonatomic) uint64_t under; // the number it was asked for by
@property(nonatomic, copy) NSString *name;
@property(nonatomic) NSUInteger last;
@property(nonatomic) BOOL said, indices;
@end
@implementation UiDoorFile
@end

// A frame has some hundred draws, and each asked four dictionaries: a third of the time a frame took to be written down.
// These are asked before them. An entry goes when what it says is changed (`ui_door_changed`), so none outlives its owner.
#define UI_DOOR_QUICK 1024u
#define UI_DOOR_SHEETS 64u
// So many layers are known to be still as they were; more than that are painted for every frame.
#define UI_DOOR_LAYERS 8u
@class UiDoorProgram;
typedef struct { uint64_t id; __unsafe_unretained id<MTLBuffer> buffer; } UiDoorHeld;
typedef struct { uint64_t id; __unsafe_unretained UiDoorProgram *program; } UiDoorShader;
typedef struct { uint32_t slot, across, down; uint64_t writes; __unsafe_unretained id<MTLTexture> of, made; } UiDoorSheet;
// What the pass being written has set already, so that it is not said again: draws beside each other are much alike.
typedef struct {
    __unsafe_unretained id<MTLRenderPipelineState> state;
    __unsafe_unretained id<MTLTexture> textures[8];
    uint32_t numbers, numbers_at;
    bool samplers;
} UiDoorSaid;
typedef struct { UiDoorHeld held[UI_DOOR_QUICK]; UiDoorShader shaders[64]; UiDoorSheet sheets[UI_DOOR_SHEETS]; uint32_t cut; UiDoorSaid said; } UiDoorQuick;

static uint32_t ui_door_end(uint64_t id) { return (uint32_t)((id ^ id >> 21 ^ id >> 42) * 0x9E3779B1u >> 12); }

// The buffers that the records of one draw take in turn, and which it was last.
@interface UiDoorTurns : NSObject
@property(nonatomic, strong) NSMutableArray<id<MTLBuffer>> *all;
@property(nonatomic) NSUInteger at;
// How many bytes the last was written with.
@property(nonatomic) uint64_t len;
// How often it was written with something else.
@property(nonatomic) uint64_t times;
@end
@implementation UiDoorTurns
@end

// The cast picture of one door (metal_door_cast.inc): `what` it was painted from last, 0 for nothing.
@interface UiDoorCast : NSObject
@property(nonatomic, strong) id<MTLTexture> depth;
@property(nonatomic) uint64_t what;
@end
@implementation UiDoorCast
@end

@interface UiDoors : NSObject
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, UiDoorProgram *> *programs;
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, id<MTLBuffer>> *kept;
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, UiDoorFile *> *files;
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, UiDoorTurns *> *turns;
// A picture cut into layers, the picture it was made of and how often that had been written.
@property(nonatomic, strong) NSMutableDictionary<NSString *, NSArray *> *arrays;
// The doors of the frame being painted.
@property(nonatomic, strong) NSMutableData *places, *draws, *numbers, *blocks, *textures;
@property(nonatomic, strong) id<MTLSamplerState> edge, around;
// What was looked up last, by the ends of its name. The dictionaries hold them.
@property(nonatomic) UiDoorQuick *quick;
// For doors with depth or drawn coarser: the layers they are painted in, as large as the target, the depth buffer,
// the test against it and what lays a layer into the frame.
// Nothing of it without such a door.
@property(nonatomic, strong) NSMutableArray<id<MTLTexture>> *layers;
@property(nonatomic, strong) id<MTLTexture> depth;
@property(nonatomic, strong) id<MTLDepthStencilState> nearer;
@property(nonatomic, strong) id<MTLDepthStencilState> sheer;
@property(nonatomic, strong) id<MTLRenderPipelineState> laid;
// What each layer was painted from last (`ui_door_what`), 0 for nothing, and in which work for the chip: where that never
// went out or failed, nothing is in it. `changes` counts what came for all doors: shaders, bytes and
// files, but for what a frame writes anew, which is only its own door's (`UiDoorTurns.times`).
@property(nonatomic) uint64_t *painted;
@property(nonatomic) uint64_t changes;
@property(nonatomic, strong) id<MTLCommandBuffer> by;
// The frame had layers, and all of them were still as they had been painted: its time says nothing of what the doors cost.
@property(nonatomic) BOOL spared;
// The cast pictures (metal_door_cast.inc), the one of a door that has none, in which nothing is near, and what compares with them.
@property(nonatomic, strong) NSMutableArray<UiDoorCast *> *casts;
@property(nonatomic, strong) id<MTLTexture> uncast;
@property(nonatomic, strong) id<MTLSamplerState> nearest;
// How many renderers came before this one: a new one holds nothing of what the last was sent.
@property(nonatomic) uint64_t generation;
@end
@implementation UiDoors
- (void)dealloc { free(_quick); free(_painted); }
@end

// What a name is called in the dictionaries. Names differ in their last bits alone, and a number that large is hashed as
// the double next to it, by which they would all be one: its last bits are carried to the front.
static NSNumber *ui_door_key(uint64_t name) { return @(name * 0x9FB21C651E98DF25uLL); }

static void ui_door_changed(UiDoors *d, uint64_t name) {
    UiDoorHeld *held = &d.quick->held[ui_door_end(name) % UI_DOOR_QUICK];
    if (held->id == name) *held = (UiDoorHeld){ 0 };
    UiDoorShader *shader = &d.quick->shaders[ui_door_end(name) % 64u];
    if (shader->id == name) *shader = (UiDoorShader){ 0 };
}

static id<MTLBuffer> ui_door_held(UiDoors *d, uint64_t name) {
    if (!name) return nil;
    UiDoorHeld *held = &d.quick->held[ui_door_end(name) % UI_DOOR_QUICK];
    if (held->id == name) return held->buffer;
    id<MTLBuffer> buffer = d.kept[ui_door_key(name)];
    if (buffer) { held->id = name; held->buffer = buffer; }
    return buffer;
}

static UiDoorProgram *ui_door_shader(UiDoors *d, uint64_t name) {
    UiDoorShader *shader = &d.quick->shaders[ui_door_end(name) % 64u];
    if (shader->id == name && shader->program) return shader->program;
    UiDoorProgram *program = d.programs[ui_door_key(name)];
    if (program) { shader->id = name; shader->program = program; }
    return program;
}

static uint64_t ui_door_renderers = 0;

static UiDoors *ui_doors(UiMetal *m) {
    if (m->doors) return m->doors;
    UiDoors *d = [UiDoors new];
    d.programs = [NSMutableDictionary new];
    d.kept = [NSMutableDictionary new];
    d.files = [NSMutableDictionary new];
    d.turns = [NSMutableDictionary new];
    d.quick = calloc(1, sizeof(UiDoorQuick));
    d.painted = calloc(UI_DOOR_LAYERS, sizeof(uint64_t));
    d.arrays = [NSMutableDictionary new];
    d.places = [NSMutableData new];
    d.draws = [NSMutableData new];
    d.numbers = [NSMutableData new];
    d.blocks = [NSMutableData new];
    d.textures = [NSMutableData new];
    d.layers = [NSMutableArray new];
    MTLSamplerDescriptor *sd = [MTLSamplerDescriptor new];
    sd.minFilter = sd.magFilter = MTLSamplerMinMagFilterLinear;
    sd.sAddressMode = sd.tAddressMode = MTLSamplerAddressModeClampToEdge;
    d.edge = [m->device newSamplerStateWithDescriptor:sd];
    sd.mipFilter = MTLSamplerMipFilterLinear;
    sd.sAddressMode = sd.tAddressMode = MTLSamplerAddressModeRepeat;
    d.around = [m->device newSamplerStateWithDescriptor:sd];
    MTLDepthStencilDescriptor *test = [MTLDepthStencilDescriptor new];
    test.depthCompareFunction = MTLCompareFunctionLessEqual;
    test.depthWriteEnabled = YES;
    d.nearer = [m->device newDepthStencilStateWithDescriptor:test];
    test.depthWriteEnabled = NO;
    d.sheer = [m->device newDepthStencilStateWithDescriptor:test];
    d.generation = ui_door_renderers++;
    m->doors = d;
    return d;
}

static MTLVertexFormat ui_door_format(const char *name) {
    static const struct { const char *name; MTLVertexFormat format; } all[] = {
        {"float32x1", MTLVertexFormatFloat}, {"float32x2", MTLVertexFormatFloat2}, {"float32x3", MTLVertexFormatFloat3}, {"float32x4", MTLVertexFormatFloat4},
        {"uint32x1", MTLVertexFormatUInt}, {"uint32x2", MTLVertexFormatUInt2}, {"uint32x3", MTLVertexFormatUInt3}, {"uint32x4", MTLVertexFormatUInt4},
        {"sint32x1", MTLVertexFormatInt}, {"sint32x2", MTLVertexFormatInt2}, {"sint32x3", MTLVertexFormatInt3}, {"sint32x4", MTLVertexFormatInt4},
        {"uint16x1", MTLVertexFormatUShort}, {"uint16x2", MTLVertexFormatUShort2}, {"uint16x3", MTLVertexFormatUShort3}, {"uint16x4", MTLVertexFormatUShort4},
        {"sint16x1", MTLVertexFormatShort}, {"sint16x2", MTLVertexFormatShort2}, {"sint16x3", MTLVertexFormatShort3}, {"sint16x4", MTLVertexFormatShort4},
        {"uint8x1", MTLVertexFormatUChar}, {"uint8x2", MTLVertexFormatUChar2}, {"uint8x3", MTLVertexFormatUChar3}, {"uint8x4", MTLVertexFormatUChar4},
        {"sint8x1", MTLVertexFormatChar}, {"sint8x2", MTLVertexFormatChar2}, {"sint8x3", MTLVertexFormatChar3}, {"sint8x4", MTLVertexFormatChar4},
        {"unorm8x1", MTLVertexFormatUCharNormalized}, {"unorm8x2", MTLVertexFormatUChar2Normalized}, {"unorm8x3", MTLVertexFormatUChar3Normalized}, {"unorm8x4", MTLVertexFormatUChar4Normalized},
        {"snorm8x1", MTLVertexFormatCharNormalized}, {"snorm8x2", MTLVertexFormatChar2Normalized}, {"snorm8x3", MTLVertexFormatChar3Normalized}, {"snorm8x4", MTLVertexFormatChar4Normalized},
        {"unorm16x1", MTLVertexFormatUShortNormalized}, {"unorm16x2", MTLVertexFormatUShort2Normalized}, {"unorm16x3", MTLVertexFormatUShort3Normalized}, {"unorm16x4", MTLVertexFormatUShort4Normalized},
        {"float16x1", MTLVertexFormatHalf}, {"float16x2", MTLVertexFormatHalf2}, {"float16x3", MTLVertexFormatHalf3}, {"float16x4", MTLVertexFormatHalf4},
    };
    for (size_t i = 0; i < sizeof(all) / sizeof(all[0]); i++) if (!strcmp(all[i].name, name)) return all[i].format;
    return MTLVertexFormatInvalid;
}

// What scripts/shaders.mjs wrote: the layout lines, then each language after its `--- name` line.
static UiDoorProgram *ui_door_compile(UiMetal *m, const uint8_t *data, uint64_t len) {
    UiDoorProgram *p = [UiDoorProgram new];
    NSString *code = [[NSString alloc] initWithBytes:data length:len encoding:NSUTF8StringEncoding];
    NSRange metal = [code rangeOfString:@"\n--- metal\n"];
    NSRange first = [code rangeOfString:@"\n--- "];
    if (!code || metal.location == NSNotFound) return p;
    MTLVertexDescriptor *layout = [MTLVertexDescriptor new];
    NSUInteger record = 0, shape = 0;
    for (NSString *line in [[code substringToIndex:first.location] componentsSeparatedByString:@"\n"]) {
        char what[16], format[16];
        unsigned a = 0, offset = 0;
        const char *s = line.UTF8String;
        if (sscanf(s, "record %u", &a) == 1) record = a;
        else if (sscanf(s, "shape %u", &a) == 1) shape = a;
        else if (sscanf(s, "%15s %u %15s %u", what, &a, format, &offset) == 4 && a < 31) {
            BOOL of_shape = !strcmp(what, "shape_field");
            layout.attributes[a].format = ui_door_format(format);
            layout.attributes[a].offset = offset;
            layout.attributes[a].bufferIndex = of_shape ? 1 : 0;
            if (of_shape) p.shapes = YES; else p.fields = YES;
        }
    }
    if (p.fields) { layout.layouts[0].stride = record; layout.layouts[0].stepFunction = MTLVertexStepFunctionPerInstance; }
    if (p.shapes) layout.layouts[1].stride = shape;
    p.record = record;
    p.shape = shape;
    NSError *err = nil;
    id<MTLLibrary> library = [m->device newLibraryWithSource:[code substringFromIndex:NSMaxRange(metal)] options:nil error:&err];
    MTLRenderPipelineDescriptor *pd = [MTLRenderPipelineDescriptor new];
    pd.vertexFunction = [library newFunctionWithName:@"vs"];
    pd.fragmentFunction = [library newFunctionWithName:@"fs"];
    if (p.fields || p.shapes) pd.vertexDescriptor = layout;
    MTLRenderPipelineColorAttachmentDescriptor *color = pd.colorAttachments[0];
    color.pixelFormat = MTLPixelFormatBGRA8Unorm;
    color.blendingEnabled = YES;
    color.sourceRGBBlendFactor = color.sourceAlphaBlendFactor = MTLBlendFactorOne;
    color.destinationRGBBlendFactor = color.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    if (pd.vertexFunction && pd.fragmentFunction) p.state = [m->device newRenderPipelineStateWithDescriptor:pd error:&err];
    if (!p.state) NSLog(@"A door's shader: %@", err.localizedDescription ?: @"no vs or fs");
    else p.made = pd;
    return p;
}

// The frame's doors, as `door_calls` lays them out.
static void ui_door_read(UiDoors *d, const uint8_t *data, uint64_t len) {
    __block uint64_t at = 0;
    uint32_t (^word)(void) = ^uint32_t{ uint32_t x = 0; if (at + 4 <= len) memcpy(&x, data + at, 4); at += 4; return x; };
    uint64_t (^name)(void) = ^uint64_t{ uint64_t x = 0; if (at + 8 <= len) memcpy(&x, data + at, 8); at += 8; return x; };
    d.places.length = d.draws.length = d.numbers.length = d.blocks.length = d.textures.length = 0;
    for (uint32_t p = word(); p > 0 && at < len; p--) {
        UiDoorPlace place = {0};
        for (int i = 0; i < 28; i++) { uint32_t x = word(); memcpy(&place.uniforms[i], &x, 4); }
        for (int i = 0; i < 4; i++) { uint32_t x = word(); memcpy(&place.scissor[i], &x, 4); }
        // More than one asks for smooth edges, which laying it gives (`ui_door_lay`).
        place.samples = word();
        if (place.samples > 1u) { place.samples = 1u; place.lay.edges = 1.0f; }
        { uint32_t x = word(); memcpy(&place.dots, &x, 4); }
        place.first = (uint32_t)(d.draws.length / sizeof(UiDoorDraw));
        for (uint32_t n = word(); n > 0 && at < len; n--) {
            UiDoorDraw draw = {0};
            draw.shader = name();
            draw.records = name();
            draw.vertices = name();
            draw.indices = name();
            draw.instances = word();
            draw.corners = word();
            draw.numbers = word();
            draw.textures = word();
            uint32_t how = word();
            draw.cull = how & 1;
            draw.sheer = how >> 1 & 1;
            draw.blend = how >> 2 & 1;
            draw.casts = how >> 8;
            // One that casts is not seen: nothing of it is left out, and nothing blends.
            if (draw.casts) { draw.cull = draw.sheer = draw.blend = 0; place.side = MAX(place.side, draw.casts); }
            draw.textures_at = (uint32_t)(d.textures.length / sizeof(UiDoorTexture));
            if (how >> 3 & 1) {
                // The numbers of an earlier draw of this frame: the count says which of the blocks that came.
                const uint32_t which = draw.numbers;
                draw.numbers = 0;
                if (which < d.blocks.length / 4) {
                    const UiDoorDraw *from = (const UiDoorDraw *)d.draws.bytes + ((const uint32_t *)d.blocks.bytes)[which];
                    draw.numbers = from->numbers;
                    draw.numbers_at = from->numbers_at;
                }
            } else if (draw.numbers) {
                const uint32_t here = (uint32_t)(d.draws.length / sizeof(UiDoorDraw));
                [d.blocks appendBytes:&here length:4];
                draw.numbers_at = (uint32_t)(d.numbers.length / 4);
                // Taken whole: some hundred come with each of some hundred draws, and an append each cost 0.1 ms a frame.
                uint64_t all = (uint64_t)draw.numbers * 4;
                if (at + all <= len) [d.numbers appendBytes:data + at length:all];
                else draw.numbers = 0;
                at += all;
                // A uniform block ends at a whole row of four.
                for (uint32_t i = draw.numbers; i % 4 != 0; i++) { uint32_t x = 0; [d.numbers appendBytes:&x length:4]; draw.numbers = i + 1; }
            }
            for (uint32_t i = 0; i < draw.textures && at < len; i++) {
                UiDoorTexture t;
                t.slot = word();
                t.across = word();
                t.down = word();
                (void)word();
                [d.textures appendBytes:&t length:sizeof(t)];
            }
            [d.draws appendBytes:&draw length:sizeof(draw)];
            place.count++;
        }
        [d.places appendBytes:&place length:sizeof(place)];
    }
}

#define UI_DOOR_WRITTEN (1ull << 63) // in the names of records that a frame writes anew (`written_name` in door_engine.blood)

// Room for the records of one draw that every frame writes: a few buffers in turn, one more than frames can be on the
// GPU, so that none is written into while it is read. Each has some to spare, for a few more records make no new one.
static id<MTLBuffer> ui_door_again(UiMetal *m, UiDoors *d, NSNumber *key, const uint8_t *data, uint64_t len) {
    UiDoorTurns *turns = d.turns[key];
    if (!turns) { turns = [UiDoorTurns new]; turns.all = [NSMutableArray new]; d.turns[key] = turns; }
    // The same as before: it stays, and so does what was painted with it.
    if (turns.len == len && turns.at < turns.all.count && !memcmp(turns.all[turns.at].contents, data, len)) return turns.all[turns.at];
    turns.times++;
    turns.len = 0;
    turns.at = (turns.at + 1) % (RING_COUNT + 1);
    id<MTLBuffer> buffer = turns.at < turns.all.count ? turns.all[turns.at] : nil;
    // One far too large is let go too: a crowd that went by.
    if (!buffer || buffer.length < len || buffer.length > len * 4 + 65536) {
        buffer = [m->device newBufferWithLength:(len + len / 4 + 4095) & ~4095ull options:MTLResourceStorageModeShared];
        if (!buffer) return nil;
        if (turns.at < turns.all.count) turns.all[turns.at] = buffer;
        else { turns.at = turns.all.count; [turns.all addObject:buffer]; }
    }
    memcpy(buffer.contents, data, len);
    turns.len = len;
    return buffer;
}

uint64_t ui_metal_door(UiMetal *m, uint32_t op, uint64_t id, const uint8_t *data, uint64_t len) {
    if (!m || !m->device) return 0;
    UiDoors *d = ui_doors(m);
    NSNumber *key = ui_door_key(id);
    if (op != 2) ui_door_changed(d, id);
    // What is written anew counts itself, where it is not the same again.
    if (op != 2 && !(op == 1 && len && id & UI_DOOR_WRITTEN)) d.changes++;
    if (op == 0) d.programs[key] = ui_door_compile(m, data, len);
    else if (op == 1 || op == 3) {
        d.kept[key] = len ? (op == 1 && id & UI_DOOR_WRITTEN ? ui_door_again(m, d, key, data, len) : [m->device newBufferWithBytes:data length:len options:MTLResourceStorageModeShared]) : nil;
        __auto_type buffer = d.kept[key];
        if (buffer) d.quick->held[ui_door_end(id) % UI_DOOR_QUICK] = (UiDoorHeld){ .id = id, .buffer = buffer };
        if (!len) d.turns[key] = nil;
        d.files[key] = nil;
    } else if (op == 2) ui_door_read(d, data, len);
    // From bit 32 the chip's time, and from bit 48 the screen's pixels to a point in sixteenths.
    return (d.generation & 0xFFFFFFFFuLL) | (uint64_t)atomic_load_explicit(&m->async_state->chip, memory_order_relaxed) << 32 | (uint64_t)lroundf(m->scale * 16.0f) << 48;
}

uint64_t ui_metal_door_file(UiMetal *m, uint32_t op, uint64_t id, const char *name, const uint8_t *data, uint64_t len) {
    if (!m || !m->device) return 0;
    uint64_t generation = ui_metal_door(m, op == 5 ? 3 : 1, id, data, len);
    UiDoorFile *file = [UiDoorFile new];
    file.name = @(name);
    file.under = id;
    file.indices = op == 5;
    if (!len) NSLog(@"A door cannot read assets/%@: it is missing or empty.", file.name);
    else if (op == 5) for (uint64_t i = 0; i + 1 < len; i += 2) file.last = MAX(file.last, (NSUInteger)(data[i] | data[i + 1] << 8));
    ui_doors(m).files[ui_door_key(id)] = file;
    return generation;
}

static bool ui_door_wrong(UiDoorFile *file, id<MTLBuffer> buffer, NSString *words) {
    if (!file.said) NSLog(@"assets/%@ is %lu bytes: %@", file.name, (unsigned long)buffer.length, words);
    file.said = YES;
    return false;
}

// How many instances and corners `draw` has: what the frame says, or what its files hold. False, said once, for a file
// that does not fit.
static bool ui_door_counts(UiDoors *d, const UiDoorProgram *p, const UiDoorDraw *draw, id<MTLBuffer> records, id<MTLBuffer> vertices,
    id<MTLBuffer> indices, NSUInteger *instances, NSUInteger *corners) {
    *instances = draw->instances;
    *corners = draw->corners;
    if (!d.files.count) return true;
    UiDoorFile *of_records = d.files[ui_door_key(draw->records)], *of_vertices = d.files[ui_door_key(draw->vertices)], *of_indices = d.files[ui_door_key(draw->indices)];
    if (of_records && p.record && records.length % p.record)
        return ui_door_wrong(of_records, records, [NSString stringWithFormat:@"not a whole number of records of %lu.", (unsigned long)p.record]);
    if (of_vertices && p.shape && vertices.length % p.shape)
        return ui_door_wrong(of_vertices, vertices, [NSString stringWithFormat:@"not a whole number of corners of %lu.", (unsigned long)p.shape]);
    if (of_indices) {
        if (indices.length % 2) return ui_door_wrong(of_indices, indices, @"indices are 2 bytes each.");
        if (vertices && p.shape && of_indices.last >= vertices.length / p.shape)
            return ui_door_wrong(of_indices, indices, [NSString stringWithFormat:@"one of them points at corner %lu, and there are %lu.",
                (unsigned long)of_indices.last, (unsigned long)(vertices.length / p.shape)]);
    }
    // 0xFFFFFFFF: from the file.
    if (draw->instances == UINT32_MAX) *instances = p.record ? records.length / p.record : 0;
    if (draw->corners == UINT32_MAX) *corners = indices ? indices.length / 2 : p.shape ? vertices.length / p.shape : 0;
    return true;
}

// The squares of `texture` as layers that repeat, with smaller copies, made once.
static id<MTLTexture> ui_door_cut(UiMetal *m, UiDoors *d, id<MTLTexture> texture, UiDoorTexture t);
static id<MTLTexture> ui_door_layers(UiMetal *m, UiDoors *d, id<MTLTexture> texture, UiDoorTexture t) {
    uint64_t writes = t.slot >= 1 && t.slot <= MAX_IMAGES ? m->image_writes[t.slot - 1] : 0;
    UiDoorQuick *quick = d.quick;
    UiDoorSheet *sheet = NULL;
    for (uint32_t i = 0; i < quick->cut && !sheet; i++) {
        UiDoorSheet *one = &quick->sheets[i];
        if (one->slot == t.slot && one->across == t.across && one->down == t.down) sheet = one;
    }
    if (sheet && sheet->of == texture && sheet->writes == writes) return sheet->made;
    id<MTLTexture> made = ui_door_cut(m, d, texture, t);
    // One made anew takes the old one's place here as in `arrays`, which was all that held it. With no room left, the rest are asked of `arrays`.
    if (!sheet && quick->cut < UI_DOOR_SHEETS) sheet = &quick->sheets[quick->cut++];
    if (sheet) *sheet = (UiDoorSheet){ .slot = t.slot, .across = t.across, .down = t.down, .writes = writes, .of = made ? texture : nil, .made = made };
    return made;
}

static id<MTLTexture> ui_door_cut(UiMetal *m, UiDoors *d, id<MTLTexture> texture, UiDoorTexture t) {
    NSString *key = [NSString stringWithFormat:@"%u %u %u", t.slot, t.across, t.down];
    NSNumber *written = @(t.slot >= 1 && t.slot <= MAX_IMAGES ? m->image_writes[t.slot - 1] : 0);
    NSArray *old = d.arrays[key];
    if (old && old[0] == texture && [old[2] isEqual:written]) return old[1];
    uint32_t down = t.down ? t.down : 1;
    NSUInteger w = MAX(texture.width / t.across, 1u), h = MAX(texture.height / down, 1u), levels = 1;
    while ((MAX(w, h) >> levels) > 0) levels++;
    MTLTextureDescriptor *td = [MTLTextureDescriptor new];
    td.textureType = MTLTextureType2DArray;
    td.pixelFormat = texture.pixelFormat;
    td.width = w;
    td.height = h;
    td.arrayLength = (NSUInteger)t.across * down;
    td.mipmapLevelCount = levels;
    td.usage = MTLTextureUsageShaderRead;
    td.storageMode = MTLStorageModePrivate;
    id<MTLTexture> array = [m->device newTextureWithDescriptor:td];
    // Committed before the frame that reads it, so it runs first.
    id<MTLCommandBuffer> cb = [m->queue commandBuffer];
    id<MTLBlitCommandEncoder> blit = [cb blitCommandEncoder];
    for (uint32_t y = 0; y < down; y++) for (uint32_t x = 0; x < t.across; x++) {
        [blit copyFromTexture:texture sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(x * w, y * h, 0) sourceSize:MTLSizeMake(w, h, 1)
                    toTexture:array destinationSlice:(NSUInteger)y * t.across + x destinationLevel:0 destinationOrigin:MTLOriginMake(0, 0, 0)];
    }
    if (levels > 1) [blit generateMipmapsForTexture:array];
    [blit endEncoding];
    [cb commit];
    d.arrays[key] = @[texture, array, written];
    return array;
}

// In place of the samples of a pass: it is one into a cast picture.
#define UI_DOOR_CASTING UINT32_MAX
static void ui_door_one(UiMetal *m, UiDoors *d, id<MTLRenderCommandEncoder> enc, const UiDoorDraw *draw, uint32_t samples) {
    UiDoorProgram *p = ui_door_shader(d, draw->shader);
    if (!p.state || !draw->instances || !draw->corners) return;
    // Only in a door with depth: one painted straight into the frame writes what its box's round corners cut away too.
    const bool solid = !draw->blend && samples;
    id<MTLRenderPipelineState> state = samples == 0 ? p.state : samples == UI_DOOR_CASTING ? p.casting : solid ? p.deepSolid : p.deep;
    if (!state) {
        p.made.depthAttachmentPixelFormat = samples == UI_DOOR_CASTING ? MTLPixelFormatDepth16Unorm : MTLPixelFormatDepth32Float;
        p.made.colorAttachments[0].blendingEnabled = !solid;
        if (samples == UI_DOOR_CASTING) p.made.colorAttachments[0].pixelFormat = MTLPixelFormatInvalid;
        state = [m->device newRenderPipelineStateWithDescriptor:p.made error:nil];
        p.made.colorAttachments[0].blendingEnabled = YES;
        p.made.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
        if (!state) return;
        if (samples == UI_DOOR_CASTING) p.casting = state; else if (solid) p.deepSolid = state; else p.deep = state;
    }
    id<MTLBuffer> records = ui_door_held(d, draw->records);
    id<MTLBuffer> vertices = ui_door_held(d, draw->vertices);
    id<MTLBuffer> indices = ui_door_held(d, draw->indices);
    if ((p.fields && !records) || (p.shapes && !vertices) || (draw->indices && !indices)) return;
    NSUInteger instances = 0, corners = 0;
    if (!ui_door_counts(d, p, draw, records, vertices, indices, &instances, &corners) || !instances || !corners) return;
    const UiDoorTexture *textures = (const UiDoorTexture *)d.textures.bytes + draw->textures_at;
    // Painted once its pictures are there.
    for (uint32_t i = 0; i < draw->textures; i++) {
        uint32_t premultiplied = 0;
        if (!textures[i].slot || !image_texture(m, textures[i].slot, &premultiplied)) return;
    }
    UiDoorSaid *said = &d.quick->said;
    // The front of a triangle is the side it goes round against the clock on, as the web has it: Metal has it the other way unless told.
    if (said->state != state) { [enc setRenderPipelineState:state]; [enc setFrontFacingWinding:MTLWindingCounterClockwise]; said->state = state; }
    for (uint32_t i = 0; i < draw->textures; i++) {
        uint32_t premultiplied = 0;
        id<MTLTexture> texture = image_texture(m, textures[i].slot, &premultiplied);
        if (textures[i].across) texture = ui_door_layers(m, d, texture, textures[i]);
        else mark_image_used(m, textures[i].slot, texture);
        if (i < 8 && said->textures[i] == texture) continue;
        [enc setVertexTexture:texture atIndex:i];
        [enc setFragmentTexture:texture atIndex:i];
        if (i < 8) said->textures[i] = texture;
    }
    if (!said->samplers) {
        [enc setVertexSamplerState:d.edge atIndex:0];
        [enc setFragmentSamplerState:d.edge atIndex:0];
        [enc setVertexSamplerState:d.around atIndex:1];
        [enc setFragmentSamplerState:d.around atIndex:1];
        [enc setVertexSamplerState:d.nearest atIndex:12];
        [enc setFragmentSamplerState:d.nearest atIndex:12];
        said->samplers = true;
    }
    if (draw->numbers && (said->numbers != draw->numbers || said->numbers_at != draw->numbers_at)) {
        said->numbers = draw->numbers;
        said->numbers_at = draw->numbers_at;
        const float *numbers = (const float *)d.numbers.bytes + draw->numbers_at;
        NSUInteger bytes = (NSUInteger)draw->numbers * 4;
        if (bytes <= 4096) {
            [enc setVertexBytes:numbers length:bytes atIndex:3];
            [enc setFragmentBytes:numbers length:bytes atIndex:3];
        } else {
            id<MTLBuffer> buffer = [m->device newBufferWithBytes:numbers length:bytes options:MTLResourceStorageModeShared];
            [enc setVertexBuffer:buffer offset:0 atIndex:3];
            [enc setFragmentBuffer:buffer offset:0 atIndex:3];
        }
    }
    // The frame's own shapes are drawn with nothing left out.
    if (draw->cull) [enc setCullMode:MTLCullModeBack];
    if (draw->sheer && samples) [enc setDepthStencilState:d.sheer];
    if (records) [enc setVertexBuffer:records offset:0 atIndex:0];
    if (vertices) [enc setVertexBuffer:vertices offset:0 atIndex:1];
    if (indices) [enc drawIndexedPrimitives:MTLPrimitiveTypeTriangle indexCount:corners indexType:MTLIndexTypeUInt16 indexBuffer:indices indexBufferOffset:0 instanceCount:instances];
    else [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:corners instanceCount:instances];
    if (draw->cull) [enc setCullMode:MTLCullModeNone];
    if (draw->sheer && samples) [enc setDepthStencilState:d.nearer];
}

// The pixels of `within` that door `place` may paint: false for none.
static bool ui_door_box(UiMetal *m, const UiDoorPlace *place, MTLScissorRect within, MTLScissorRect *box) {
    float scale = (float)within.width / (float)MAX(m->width_pt, 1u);
    float left = MAX(floorf(place->scissor[0] * scale), (float)within.x);
    float top = MAX(floorf(place->scissor[1] * scale), (float)within.y);
    float right = MIN(ceilf((place->scissor[0] + place->scissor[2]) * scale), (float)(within.x + within.width));
    float bottom = MIN(ceilf((place->scissor[1] + place->scissor[3]) * scale), (float)(within.y + within.height));
    if (right <= left || bottom <= top) return false;
    *box = (MTLScissorRect){ (NSUInteger)left, (NSUInteger)top, (NSUInteger)(right - left), (NSUInteger)(bottom - top) };
    return true;
}

// Runs the draws of one door, inside `box`, into a pass of `samples` with a depth buffer, or of 0 into one without, with
// `fine` of the screen's pixels across.
static void ui_door_run(UiMetal *m, UiDoors *d, id<MTLRenderCommandEncoder> enc, const UiDoorPlace *place, MTLScissorRect box, const float uniforms[28], uint32_t samples) {
    d.quick->said = (UiDoorSaid){ 0 };
    [enc setScissorRect:box];
    [enc setVertexBytes:uniforms length:28 * sizeof(float) atIndex:2];
    [enc setFragmentBytes:uniforms length:28 * sizeof(float) atIndex:2];
    const bool casting = samples == UI_DOOR_CASTING;
    id<MTLTexture> cast = !casting && place->cast ? d.casts[place->cast - 1].depth : d.uncast;
    [enc setVertexTexture:cast atIndex:7];
    [enc setFragmentTexture:cast atIndex:7];
    for (uint32_t i = 0; i < place->count; i++) {
        const UiDoorDraw *draw = (const UiDoorDraw *)d.draws.bytes + place->first + i;
        if (casting == (draw->casts > 0)) ui_door_one(m, d, enc, draw, samples);
    }
}

static void ui_door_paint(UiMetal *m, UiDoors *d, id<MTLRenderCommandEncoder> enc, const UiDoorPlace *place, MTLScissorRect box, uint32_t samples, float fine) {
    float uniforms[28];
    memcpy(uniforms, place->uniforms, sizeof(uniforms));
    uniforms[0] = (float)m->width_pt;
    uniforms[1] = (float)m->height_pt;
    uniforms[2] = m->scale * fine;
    ui_door_run(m, d, enc, place, box, uniforms, samples);
}

static bool ui_door_meet(MTLScissorRect a, MTLScissorRect b) {
    return a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height;
}

// A texture as large as `like` that a pass draws into, and that is read where `reads`.
static id<MTLTexture> ui_door_surface(UiMetal *m, id<MTLTexture> like, MTLPixelFormat format, bool reads, MTLStorageMode storage) {
    MTLTextureDescriptor *td = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:format width:like.width height:like.height mipmapped:NO];
    td.usage = MTLTextureUsageRenderTarget | (reads ? MTLTextureUsageShaderRead : 0);
    td.storageMode = storage;
    return [m->device newTextureWithDescriptor:td];
}

static uint64_t ui_door_mix(uint64_t h, const void *data, size_t len) {
    const uint8_t *at = data;
    for (; len >= 8; at += 8, len -= 8) { uint64_t x; memcpy(&x, at, 8); h = (h ^ x) * 0x9FB21C651E98DF25uLL; h ^= h >> 32; }
    for (; len; at++, len--) h = (h ^ *at) * 0x9FB21C651E98DF25uLL;
    return h ^ h >> 29;
}

#include "metal_door_cast.inc"

// All that the picture in layer `n` comes from, as one number: where its doors stand, their clocks, cameras, words and
// numbers, and what has come for them. Never 0.
static uint64_t ui_door_what(UiMetal *m, UiDoors *d, const UiDoorPlace *places, uint32_t count, int32_t n) {
    uint64_t changes = d.changes, h = ui_door_mix(0x243F6A8885A308D3uLL, &changes, sizeof(changes));
    float screen[3] = { (float)m->width_pt, (float)m->height_pt, m->scale };
    h = ui_door_mix(h, screen, sizeof(screen));
    for (uint32_t i = 0; i < count; i++) {
        const UiDoorPlace *place = &places[i];
        if (place->layer != n) continue;
        h = ui_door_mix(h, place->uniforms, sizeof(place->uniforms));
        h = ui_door_mix(h, &place->box, sizeof(place->box));
        const uint32_t how[3] = { place->samples, place->count, (uint32_t)lroundf(place->fine * 4096.0f) };
        h = ui_door_mix(h, how, sizeof(how));
        for (uint32_t k = 0; k < place->count; k++) h = ui_door_mix_draw(m, d, h, ((const UiDoorDraw *)d.draws.bytes)[place->first + k]);
    }
    return h ? h : 1;
}

static bool ui_doors_spared(const UiMetal *m) { return m->doors && m->doors.spared; }

// Before the frame's own pass: paints each door with depth, and each that is drawn coarser, into a layer as large as
// `target`, which `ui_door_draw` then lays where the door stands. A coarser door fills only the layer's upper left, and is
// stretched from there. Doors that do not meet there and are alike share a layer. Without one, nothing is held. A layer whose
// doors are still what they were keeps its picture: what moves over a world costs what it costs itself (`ui.Door.holds`).
static void ui_door_prepare(UiMetal *m, id<MTLCommandBuffer> cb, id<MTLTexture> target) {
    UiDoors *d = m->doors;
    if (!d) return;
    d.spared = NO;
    if (d.by && d.by != cb && (d.by.status == MTLCommandBufferStatusNotEnqueued || d.by.status == MTLCommandBufferStatusError)) {
        memset(d.painted, 0, UI_DOOR_LAYERS * sizeof(uint64_t));
        [d.casts removeAllObjects];
        d.uncast = nil;
    }
    ui_door_cast(m, cb);
    UiDoorPlace *places = (UiDoorPlace *)d.places.mutableBytes;
    uint32_t count = (uint32_t)(d.places.length / sizeof(UiDoorPlace));
    int32_t layers = 0;
    bool deep = false;
    NSUInteger wide = target.width, high = target.height;
    for (uint32_t i = 0; i < count; i++) {
        UiDoorPlace *place = &places[i];
        place->layer = -1;
        // At most `dots` pixels to a point.
        place->fine = place->dots > 0.0f ? MIN(1.0f, place->dots / m->scale) : 1.0f;
        MTLScissorRect box;
        if ((!place->samples && place->fine >= 1.0f) || !ui_door_box(m, place, (MTLScissorRect){ 0, 0, wide, high }, &box)) continue;
        float x = roundf((float)wide * place->fine) / (float)wide, y = roundf((float)high * place->fine) / (float)high;
        NSUInteger left = (NSUInteger)floorf((float)box.x * x), top = (NSUInteger)floorf((float)box.y * y);
        place->box = (MTLScissorRect){ left, top, (NSUInteger)ceilf((float)(box.x + box.width) * x) - left, (NSUInteger)ceilf((float)(box.y + box.height) * y) - top };
        place->lay = (UiDoorLay){ .by = { x, y }, .edges = place->lay.edges, .inner = { ceilf((float)box.x * x - 0.5f) + 0.5f, ceilf((float)box.y * y - 0.5f) + 0.5f,
            floorf((float)(box.x + box.width) * x - 0.5f) + 0.5f, floorf((float)(box.y + box.height) * y - 0.5f) + 0.5f } };
        int32_t n = 0;
        for (bool taken = true; taken; n += taken) {
            taken = false;
            for (uint32_t j = 0; j < i && !taken; j++)
                taken = places[j].layer == n && (places[j].samples != place->samples || places[j].fine != place->fine || ui_door_meet(places[j].box, place->box));
        }
        place->layer = n;
        layers = MAX(layers, n + 1);
        if (place->samples) deep = true;
    }
    id<MTLTexture> first = d.layers.firstObject;
    if (first && (first.width != target.width || first.height != target.height)) {
        d.depth = nil;
        [d.layers removeAllObjects];
    }
    while (d.layers.count > (NSUInteger)layers) [d.layers removeLastObject];
    if (!layers) { d.depth = nil; d.by = nil; return; }
    MTLStorageMode storage = MTLStorageModePrivate;
#if !TARGET_OS_SIMULATOR
    // A chip that works in tiles keeps the depth in the tile alone: no memory is taken for them.
    if ([m->device supportsFamily:MTLGPUFamilyApple1]) storage = MTLStorageModeMemoryless;
#endif
    if (deep && !d.depth) d.depth = ui_door_surface(m, target, MTLPixelFormatDepth32Float, false, storage);
    while (d.layers.count < (NSUInteger)layers) {
        id<MTLTexture> layer = ui_door_surface(m, target, MTLPixelFormatBGRA8Unorm, true, MTLStorageModePrivate);
        if (!layer) return;
        if (d.layers.count < UI_DOOR_LAYERS) d.painted[d.layers.count] = 0;
        [d.layers addObject:layer];
    }
    d.spared = YES;
    for (int32_t n = 0; n < layers; n++) {
        const uint64_t what = (uint32_t)n < UI_DOOR_LAYERS ? ui_door_what(m, d, places, count, n) : 0;
        if (what && d.painted[n] == what) continue;
        d.spared = NO;
        if (what) d.painted[n] = 0;
        uint32_t samples = 0;
        float fine = 1.0f;
        for (uint32_t i = 0; i < count; i++) if (places[i].layer == n) { samples = places[i].samples; fine = places[i].fine; }
        MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
        rpd.colorAttachments[0].texture = d.layers[(NSUInteger)n];
        rpd.colorAttachments[0].loadAction = MTLLoadActionClear;
        rpd.colorAttachments[0].storeAction = MTLStoreActionStore;
        rpd.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
        if (samples) {
            rpd.depthAttachment.texture = d.depth;
            rpd.depthAttachment.loadAction = MTLLoadActionClear;
            rpd.depthAttachment.storeAction = MTLStoreActionDontCare;
            rpd.depthAttachment.clearDepth = 1.0;
        }
        id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
        if (!enc) return;
        if (samples) [enc setDepthStencilState:d.nearer];
        [enc setViewport:(MTLViewport){ 0, 0, roundf((float)wide * fine), roundf((float)high * fine), 0, 1 }];
        for (uint32_t i = 0; i < count; i++) if (places[i].layer == n) ui_door_paint(m, d, enc, &places[i], places[i].box, samples, fine);
        [enc endEncoding];
        if (what) d.painted[n] = what;
        d.by = cb;
    }
}

// Lays what `layer` holds of one door into the frame.
static void ui_door_lay(UiMetal *m, UiDoors *d, id<MTLRenderCommandEncoder> enc, id<MTLTexture> layer, const UiDoorLay *lay) {
    if (!d.laid) {
        NSString *code = @"#include <metal_stdlib>\nusing namespace metal;\n"
            "vertex float4 vs(uint i [[vertex_id]]) { return float4(i == 1 ? 3.0 : -1.0, i == 2 ? 3.0 : -1.0, 0.0, 1.0); }\n"
            "struct Lay { float2 by; float edges, unused; float4 inner; };\n"
            "// FXAA (Timothy Lottes): the picture along an edge is mixed where neighbours differ, and nowhere else. Four samples a pixel cost a frame a third more.\n"
            "static float4 at(texture2d<float> t, constant Lay &lay, float2 p) {\n"
            "    constexpr sampler linear(filter::linear);\n"
            "    return t.sample(linear, clamp(p, lay.inner.xy, lay.inner.zw) / float2(t.get_width(), t.get_height()), level(0.0));\n"
            "}\n"
            "static float much(float4 c) { return dot(c, float4(0.299, 0.587, 0.114, 0.4)); }\n"
            "fragment float4 fs(float4 pos [[position]], texture2d<float> t [[texture(0)]], constant Lay &lay [[buffer(0)]]) {\n"
            "    float2 p = pos.xy * lay.by;\n"
            "    float4 color = at(t, lay, p);\n"
            "    if (lay.edges < 0.5) return color;\n"
            "    float m = much(color), a = much(at(t, lay, p + float2(-1.0, -1.0))), b = much(at(t, lay, p + float2(1.0, -1.0))), c = much(at(t, lay, p + float2(-1.0, 1.0))), d = much(at(t, lay, p + float2(1.0, 1.0)));\n"
            "    float least = min(m, min(min(a, b), min(c, d))), most = max(m, max(max(a, b), max(c, d)));\n"
            "    if (most - least < max(0.07, most * 0.16)) return color;\n"
            "    float2 way = float2((c + d) - (a + b), (a + c) - (b + d));\n"
            "    way = clamp(way / (min(abs(way.x), abs(way.y)) + max((a + b + c + d) * 0.03125, 0.0078125)), -6.0, 6.0);\n"
            "    float4 near = 0.5 * (at(t, lay, p - way * 0.16667) + at(t, lay, p + way * 0.16667)), far = near * 0.5 + 0.25 * (at(t, lay, p - way * 0.5) + at(t, lay, p + way * 0.5));\n"
            "    float x = much(far);\n"
            "    return x < least || x > most ? near : far;\n"
            "}\n";
        id<MTLLibrary> library = [m->device newLibraryWithSource:code options:nil error:nil];
        MTLRenderPipelineDescriptor *pd = [MTLRenderPipelineDescriptor new];
        pd.vertexFunction = [library newFunctionWithName:@"vs"];
        pd.fragmentFunction = [library newFunctionWithName:@"fs"];
        MTLRenderPipelineColorAttachmentDescriptor *color = pd.colorAttachments[0];
        color.pixelFormat = MTLPixelFormatBGRA8Unorm;
        color.blendingEnabled = YES;
        color.sourceRGBBlendFactor = color.sourceAlphaBlendFactor = MTLBlendFactorOne;
        color.destinationRGBBlendFactor = color.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
        d.laid = [m->device newRenderPipelineStateWithDescriptor:pd error:nil];
        if (!d.laid) return;
    }
    [enc setRenderPipelineState:d.laid];
    [enc setFragmentTexture:layer atIndex:0];
    [enc setFragmentBytes:lay length:sizeof(*lay) atIndex:0];
    [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
}

// Draws door number `at` of the frame, inside what of the target may be painted now (`m->shown`). Gives whether the
// encoder's state was changed.
static bool ui_door_draw(UiMetal *m, id<MTLRenderCommandEncoder> enc, uint32_t at) {
    UiDoors *d = m->doors;
    if (!d || at >= d.places.length / sizeof(UiDoorPlace)) return false;
    const UiDoorPlace *place = (const UiDoorPlace *)d.places.bytes + at;
    MTLScissorRect shown = m->shown, box;
    if (!ui_door_box(m, place, shown, &box)) return false;
    if (!place->samples && place->fine >= 1.0f) ui_door_paint(m, d, enc, place, box, 0, 1.0f);
    else if (place->layer >= 0 && (NSUInteger)place->layer < d.layers.count) {
        [enc setScissorRect:box];
        ui_door_lay(m, d, enc, d.layers[(NSUInteger)place->layer], &place->lay);
    }
    [enc setScissorRect:shown];
    return true;
}

static void bind_images(id<MTLRenderPipelineState> image_pso, id<MTLRenderCommandEncoder> enc, id<MTLBuffer> buf, id<MTLBuffer> clips_buf, const FrameUniforms *u) {
    [enc setRenderPipelineState:image_pso];
    [enc setVertexBuffer:buf offset:0 atIndex:0];
    [enc setVertexBytes:u length:sizeof(*u) atIndex:1];
    [enc setFragmentBuffer:buf offset:0 atIndex:0];
    [enc setFragmentBuffer:clips_buf offset:0 atIndex:2]; [enc setVertexBuffer:clips_buf offset:0 atIndex:2];
    [enc setFragmentBytes:u length:sizeof(*u) atIndex:3];
}

// What marks an image instance as a door (uv.x says which of the frame's), or as a picture only a door reads.
#define IMAGE_DOOR 64u
#define IMAGE_DOOR_TEXTURE 128u

// Draws `count` image instances from `first` in `buf`, one draw per run of instances naming the
// same image; an instance whose image is not uploaded, or whose external slot is unbound, draws nothing.
static void draw_images(UiMetal *m, id<MTLRenderPipelineState> image_pso, id<MTLRenderCommandEncoder> enc, id<MTLBuffer> buf, const ImageInst *insts, uint32_t first, uint32_t count, id<MTLBuffer> clips_buf, const FrameUniforms *u) {
    if (count == 0) return;
    bind_images(image_pso, enc, buf, clips_buf, u);
    uint32_t i = first;
    uint32_t end = first + count;
    while (i < end) {
        if (insts[i].flags & (IMAGE_DOOR | IMAGE_DOOR_TEXTURE)) {
            if ((insts[i].flags & IMAGE_DOOR) && ui_door_draw(m, enc, (uint32_t)((const float *)&insts[i].uv)[0])) bind_images(image_pso, enc, buf, clips_buf, u);
            i++;
            continue;
        }
        uint32_t img = insts[i].image;
        uint32_t j = i + 1;
        while (j < end && insts[j].image == img && !(insts[j].flags & (IMAGE_DOOR | IMAGE_DOOR_TEXTURE))) j++;
        uint32_t premul = 0u;
        id<MTLTexture> tex = image_texture(m, img, &premul);
        if (tex) {
            mark_image_used(m, img, tex);
            [enc setFragmentTexture:tex atIndex:0];
            [enc setFragmentBytes:&premul length:sizeof(premul) atIndex:1];
            [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:6 instanceCount:j - i baseInstance:i];
        }
        i = j;
    }
}
