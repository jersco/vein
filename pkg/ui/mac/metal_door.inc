// `View.door`: the shaders an app or a package brings, painted in the place of a picture among the others, and the
// drawing of those pictures. Included by metal_mac.m. `ui.engine.Decl.door_calls` (pkg/ui/door_engine.blood) says what
// comes; what a shader is given is in pkg/ui/door.wgsl.

typedef struct { uint64_t shader, records, vertices, indices; uint32_t instances, corners, numbers, numbers_at, textures, textures_at, cull; } UiDoorDraw;
typedef struct { float uniforms[24]; float scissor[4]; uint32_t depth, first, count; } UiDoorPlace;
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
@property(nonatomic) BOOL fields, shapes;
@end
@implementation UiDoorProgram
@end

@interface UiDoors : NSObject
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, UiDoorProgram *> *programs;
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, id<MTLBuffer>> *kept;
// A picture cut into layers, the picture it was made of and how often that had been written.
@property(nonatomic, strong) NSMutableDictionary<NSString *, NSArray *> *arrays;
// The doors of the frame being painted.
@property(nonatomic, strong) NSMutableData *places, *draws, *numbers, *textures;
@property(nonatomic, strong) id<MTLSamplerState> edge, around;
// How many renderers came before this one: a new one holds nothing of what the last was sent.
@property(nonatomic) uint64_t generation;
@end
@implementation UiDoors
@end

static uint64_t ui_door_renderers = 0;

static UiDoors *ui_doors(UiMetal *m) {
    if (m->doors) return m->doors;
    UiDoors *d = [UiDoors new];
    d.programs = [NSMutableDictionary new];
    d.kept = [NSMutableDictionary new];
    d.arrays = [NSMutableDictionary new];
    d.places = [NSMutableData new];
    d.draws = [NSMutableData new];
    d.numbers = [NSMutableData new];
    d.textures = [NSMutableData new];
    MTLSamplerDescriptor *sd = [MTLSamplerDescriptor new];
    sd.minFilter = sd.magFilter = MTLSamplerMinMagFilterLinear;
    sd.sAddressMode = sd.tAddressMode = MTLSamplerAddressModeClampToEdge;
    d.edge = [m->device newSamplerStateWithDescriptor:sd];
    sd.mipFilter = MTLSamplerMipFilterLinear;
    sd.sAddressMode = sd.tAddressMode = MTLSamplerAddressModeRepeat;
    d.around = [m->device newSamplerStateWithDescriptor:sd];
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
    return p;
}

// The frame's doors, as `door_calls` lays them out.
static void ui_door_read(UiDoors *d, const uint8_t *data, uint64_t len) {
    __block uint64_t at = 0;
    uint32_t (^word)(void) = ^uint32_t{ uint32_t x = 0; if (at + 4 <= len) memcpy(&x, data + at, 4); at += 4; return x; };
    uint64_t (^name)(void) = ^uint64_t{ uint64_t x = 0; if (at + 8 <= len) memcpy(&x, data + at, 8); at += 8; return x; };
    d.places.length = d.draws.length = d.numbers.length = d.textures.length = 0;
    for (uint32_t p = word(); p > 0 && at < len; p--) {
        UiDoorPlace place = {0};
        for (int i = 0; i < 24; i++) { uint32_t x = word(); memcpy(&place.uniforms[i], &x, 4); }
        for (int i = 0; i < 4; i++) { uint32_t x = word(); memcpy(&place.scissor[i], &x, 4); }
        place.depth = word();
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
            draw.cull = word();
            draw.numbers_at = (uint32_t)(d.numbers.length / 4);
            draw.textures_at = (uint32_t)(d.textures.length / sizeof(UiDoorTexture));
            for (uint32_t i = 0; i < draw.numbers && at < len; i++) { uint32_t x = word(); [d.numbers appendBytes:&x length:4]; }
            // A uniform block ends at a whole row of four.
            for (uint32_t i = draw.numbers; i % 4 != 0; i++) { uint32_t x = 0; [d.numbers appendBytes:&x length:4]; draw.numbers = i + 1; }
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

uint64_t ui_metal_door(UiMetal *m, uint32_t op, uint64_t id, const uint8_t *data, uint64_t len) {
    if (!m || !m->device) return 0;
    UiDoors *d = ui_doors(m);
    NSNumber *key = @(id);
    if (op == 0) d.programs[key] = ui_door_compile(m, data, len);
    else if (op == 1 || op == 3) {
        // A new buffer each time: a frame still on the GPU keeps the bytes it had.
        d.kept[key] = len ? [m->device newBufferWithBytes:data length:len options:MTLResourceStorageModeShared] : nil;
    } else if (op == 2) ui_door_read(d, data, len);
    return d.generation;
}

// The squares of `texture` as layers that repeat, with smaller copies, made once.
static id<MTLTexture> ui_door_layers(UiMetal *m, UiDoors *d, id<MTLTexture> texture, UiDoorTexture t) {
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

static void ui_door_one(UiMetal *m, UiDoors *d, id<MTLRenderCommandEncoder> enc, const UiDoorDraw *draw) {
    UiDoorProgram *p = d.programs[@(draw->shader)];
    if (!p.state || !draw->instances || !draw->corners) return;
    id<MTLBuffer> records = draw->records ? d.kept[@(draw->records)] : nil;
    id<MTLBuffer> vertices = draw->vertices ? d.kept[@(draw->vertices)] : nil;
    id<MTLBuffer> indices = draw->indices ? d.kept[@(draw->indices)] : nil;
    if ((p.fields && !records) || (p.shapes && !vertices) || (draw->indices && !indices)) return;
    const UiDoorTexture *textures = (const UiDoorTexture *)d.textures.bytes + draw->textures_at;
    // Painted once its pictures are there.
    for (uint32_t i = 0; i < draw->textures; i++) {
        uint32_t premultiplied = 0;
        if (!textures[i].slot || !image_texture(m, textures[i].slot, &premultiplied)) return;
    }
    [enc setRenderPipelineState:p.state];
    for (uint32_t i = 0; i < draw->textures; i++) {
        uint32_t premultiplied = 0;
        id<MTLTexture> texture = image_texture(m, textures[i].slot, &premultiplied);
        if (textures[i].across) texture = ui_door_layers(m, d, texture, textures[i]);
        else mark_image_used(m, textures[i].slot, texture);
        [enc setVertexTexture:texture atIndex:i];
        [enc setFragmentTexture:texture atIndex:i];
    }
    [enc setVertexSamplerState:d.edge atIndex:0];
    [enc setFragmentSamplerState:d.edge atIndex:0];
    [enc setVertexSamplerState:d.around atIndex:1];
    [enc setFragmentSamplerState:d.around atIndex:1];
    if (draw->numbers) {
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
    // The front is what goes anticlockwise on screen. The frame's own shapes are drawn with nothing left out.
    if (draw->cull) { [enc setFrontFacingWinding:MTLWindingCounterClockwise]; [enc setCullMode:MTLCullModeBack]; }
    if (records) [enc setVertexBuffer:records offset:0 atIndex:0];
    if (vertices) [enc setVertexBuffer:vertices offset:0 atIndex:1];
    if (indices) [enc drawIndexedPrimitives:MTLPrimitiveTypeTriangle indexCount:draw->corners indexType:MTLIndexTypeUInt16 indexBuffer:indices indexBufferOffset:0 instanceCount:draw->instances];
    else [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:draw->corners instanceCount:draw->instances];
    if (draw->cull) [enc setCullMode:MTLCullModeNone];
}

// Draws door number `at` of the frame, inside what of the target may be painted now (`m->shown`). Gives whether the
// encoder's state was changed.
static bool ui_door_draw(UiMetal *m, id<MTLRenderCommandEncoder> enc, uint32_t at) {
    UiDoors *d = m->doors;
    if (!d || at >= d.places.length / sizeof(UiDoorPlace)) return false;
    const UiDoorPlace *place = (const UiDoorPlace *)d.places.bytes + at;
    MTLScissorRect shown = m->shown;
    float scale = (float)shown.width / (float)MAX(m->width_pt, 1u);
    float left = MAX(floorf(place->scissor[0] * scale), (float)shown.x);
    float top = MAX(floorf(place->scissor[1] * scale), (float)shown.y);
    float right = MIN(ceilf((place->scissor[0] + place->scissor[2]) * scale), (float)(shown.x + shown.width));
    float bottom = MIN(ceilf((place->scissor[1] + place->scissor[3]) * scale), (float)(shown.y + shown.height));
    if (right <= left || bottom <= top) return false;
    [enc setScissorRect:(MTLScissorRect){ (NSUInteger)left, (NSUInteger)top, (NSUInteger)(right - left), (NSUInteger)(bottom - top) }];
    float uniforms[24];
    memcpy(uniforms, place->uniforms, sizeof(uniforms));
    uniforms[0] = (float)m->width_pt;
    uniforms[1] = (float)m->height_pt;
    uniforms[2] = m->scale;
    [enc setVertexBytes:uniforms length:sizeof(uniforms) atIndex:2];
    [enc setFragmentBytes:uniforms length:sizeof(uniforms) atIndex:2];
    for (uint32_t i = 0; i < place->count; i++) ui_door_one(m, d, enc, (const UiDoorDraw *)d.draws.bytes + place->first + i);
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
