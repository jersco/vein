// The cast pictures of doors (`ui.Draw.casts`): how near the nearest thing is, for their other draws to compare with.
// Included by metal_door.inc, before what paints doors ahead of the frame.

static id<MTLTexture> ui_door_nearness(UiMetal *m, NSUInteger side) {
    MTLTextureDescriptor *td = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatDepth16Unorm width:side height:side mipmapped:NO];
    td.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
    td.storageMode = MTLStorageModePrivate;
    return [m->device newTextureWithDescriptor:td];
}

// A pass into `depth` alone, which starts with nothing near.
static id<MTLRenderCommandEncoder> ui_door_casting(id<MTLCommandBuffer> cb, id<MTLTexture> depth) {
    MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
    rpd.depthAttachment.texture = depth;
    rpd.depthAttachment.loadAction = MTLLoadActionClear;
    rpd.depthAttachment.storeAction = MTLStoreActionStore;
    rpd.depthAttachment.clearDepth = 1.0;
    return [cb renderCommandEncoderWithDescriptor:rpd];
}

// All that one draw is painted from.
static uint64_t ui_door_mix_draw(UiMetal *m, UiDoors *d, uint64_t h, UiDoorDraw draw) {
    h = ui_door_mix(h, (const float *)d.numbers.bytes + draw.numbers_at, (size_t)draw.numbers * 4);
    for (uint32_t t = 0; t < draw.textures; t++) {
        const UiDoorTexture texture = ((const UiDoorTexture *)d.textures.bytes)[draw.textures_at + t];
        uint32_t unused = 0;
        const uint64_t of[3] = { (uint64_t)texture.slot << 32 | texture.across << 16 | texture.down,
            (uint64_t)(uintptr_t)(__bridge void *)image_texture(m, texture.slot, &unused), texture.slot >= 1 && texture.slot <= MAX_IMAGES ? m->image_writes[texture.slot - 1] : 0 };
        h = ui_door_mix(h, of, sizeof(of));
    }
    if (draw.records & UI_DOOR_WRITTEN) { const uint64_t times = d.turns[ui_door_key(draw.records)].times; h = ui_door_mix(h, &times, sizeof(times)); }
    // Where in the frame its numbers and pictures were is nothing of it.
    draw.numbers_at = draw.textures_at = 0;
    return ui_door_mix(h, &draw, sizeof(draw));
}

// All that the cast picture of `place` comes from, as one number: its draws, and no clock and no camera. Never 0.
static uint64_t ui_door_cast_of(UiMetal *m, UiDoors *d, const UiDoorPlace *place) {
    uint64_t changes = d.changes, h = ui_door_mix(0x13198A2E03707344uLL, &changes, sizeof(changes));
    for (uint32_t k = 0; k < place->count; k++) {
        const UiDoorDraw *draw = (const UiDoorDraw *)d.draws.bytes + place->first + k;
        if (draw->casts) h = ui_door_mix_draw(m, d, h, *draw);
    }
    return h ? h : 1;
}

// Paints the cast picture of each door that has draws for one. The door those are given is as large as the picture and has
// no camera, so that a picture whose draws are as they were serves again however the ground is dragged.
static void ui_door_cast(UiMetal *m, id<MTLCommandBuffer> cb) {
    UiDoors *d = m->doors;
    if (!d.uncast) {
        d.uncast = ui_door_nearness(m, 1);
        [ui_door_casting(cb, d.uncast) endEncoding];
        MTLSamplerDescriptor *sd = [MTLSamplerDescriptor new];
        sd.minFilter = sd.magFilter = MTLSamplerMinMagFilterLinear;
        sd.compareFunction = MTLCompareFunctionLessEqual;
        d.nearest = [m->device newSamplerStateWithDescriptor:sd];
        d.casts = [NSMutableArray new];
    }
    UiDoorPlace *places = (UiDoorPlace *)d.places.mutableBytes;
    NSUInteger n = 0;
    for (uint32_t i = 0; i < d.places.length / sizeof(UiDoorPlace); i++) {
        UiDoorPlace *place = &places[i];
        place->cast = 0;
        if (!place->side) continue;
        if (n == d.casts.count) [d.casts addObject:[UiDoorCast new]];
        UiDoorCast *cast = d.casts[n++];
        if (cast.depth.width != place->side) { cast.depth = ui_door_nearness(m, place->side); cast.what = 0; }
        if (!cast.depth) continue;
        place->cast = (uint32_t)n;
        const uint64_t what = ui_door_cast_of(m, d, place);
        if (cast.what == what) continue;
        id<MTLRenderCommandEncoder> enc = ui_door_casting(cb, cast.depth);
        if (!enc) continue;
        [enc setDepthStencilState:d.nearer];
        // The picture's rows go up, as clip space and OpenGL's pictures do: one line in a shader finds a place in it everywhere.
        [enc setViewport:(MTLViewport){ 0, (double)place->side, (double)place->side, -(double)place->side, 0, 1 }];
        // A little farther than it is, more on a slope: else what faces the light lies in its own shadow in stripes.
        [enc setDepthBias:4.0f slopeScale:1.5f clamp:0.0f];
        const float uniforms[28] = { (float)place->side, (float)place->side, 1.0f };
        ui_door_run(m, d, enc, place, (MTLScissorRect){ 0, 0, place->side, place->side }, uniforms, UI_DOOR_CASTING);
        [enc endEncoding];
        cast.what = what;
        d.by = cb;
    }
    while (d.casts.count > n) [d.casts removeLastObject];
}
