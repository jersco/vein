// How metal_mac.m draws a frame's images: pictures, and the pieces of meshes, which go in among them as instances that
// name a piece (pkg/ui/mesh.blood). Included where it is used, since both read the renderer's own state.

// The texture image id `img` names: an uploaded image, or IMAGE_EXTERNAL and a bound external slot.
static id<MTLTexture> image_texture(UiMetal *m, uint32_t img, uint32_t *premul) {
    *premul = 0u;
    if ((img & UI_IMAGE_EXTERNAL) != 0u) {
        uint32_t slot = img & ~UI_IMAGE_EXTERNAL;
        if (slot < 1 || slot > UI_MAX_EXTERNAL) return nil;
        *premul = m->ext_premul[slot - 1] ? 1u : 0u;
        return m->externals[slot - 1];
    }
    return (img >= 1 && img <= MAX_IMAGES) ? m->images[img - 1] : nil;
}

#define MESH_PAINTS 0xFFFFFFFFu
#define MESH_LOOK_BYTES (16u + 16u * 48u)

static NSNumber *mesh_key(uint32_t mesh, uint32_t piece) { return @(((uint64_t)mesh << 32) | piece); }

// What `WindowHost.mesh` hands over: a piece to keep or, with no data, to forget, or a mesh's paints.
void ui_metal_mesh(UiMetal *m, uint32_t mesh, uint32_t piece, const uint8_t *data, uint64_t len) {
    if (!m || !m->device) return;
    if (!m->mesh_pieces) {
        m->mesh_pieces = [NSMutableDictionary new];
        m->mesh_looks = [NSMutableDictionary new];
    }
    if (piece == MESH_PAINTS) {
        NSMutableData *look = [NSMutableData dataWithLength:MESH_LOOK_BYTES];
        if (data) memcpy(look.mutableBytes, data, (size_t)(len < MESH_LOOK_BYTES ? len : MESH_LOOK_BYTES));
        m->mesh_looks[@(mesh)] = look;
        return;
    }
    uint32_t head[2] = { 0, 0 };
    if (data && len >= 24) memcpy(head, data, sizeof(head));
    bool whole = head[1] > 0 && 24u + (uint64_t)head[0] * 16u + (uint64_t)head[1] * 2u <= len;
    m->mesh_pieces[mesh_key(mesh, piece)] = whole ? [m->device newBufferWithBytes:data length:(NSUInteger)len options:MTLResourceStorageModeShared] : nil;
}

// Cuts the textures of the meshes in this frame out of their pictures, where that is not done yet: repeating them and
// their mipmaps needs a layer each. Before the pass that draws them, on a command buffer that runs ahead of it.
static void mesh_prepare(UiMetal *m, const ImageInst *insts, uint32_t count) {
    if (!m->mesh_looks.count) return;
    id<MTLCommandBuffer> cb = nil;
    id<MTLBlitCommandEncoder> blit = nil;
    for (uint32_t i = 0; i < count; i++) {
        if (!(insts[i].flags & 64u)) continue;
        if (!m->mesh_white) {
            MTLTextureDescriptor *td = [MTLTextureDescriptor new];
            td.textureType = MTLTextureType2DArray;
            td.pixelFormat = MTLPixelFormatRGBA8Unorm;
            td.width = 1; td.height = 1; td.arrayLength = 1;
            td.usage = MTLTextureUsageShaderRead;
            td.storageMode = cpu_tex_storage_mode(m->device);
            m->mesh_white = [m->device newTextureWithDescriptor:td];
            const uint8_t plain[4] = { 255, 255, 255, 128 };
            [m->mesh_white replaceRegion:MTLRegionMake2D(0, 0, 1, 1) mipmapLevel:0 slice:0 withBytes:plain bytesPerRow:4 bytesPerImage:4];
        }
        uint32_t img = insts[i].image;
        if (img < 1 || img > MAX_IMAGES || !m->images[img - 1]) continue;
        NSData *look = m->mesh_looks[@((uint32_t)insts[i].uv[2])];
        if (!look) continue;
        const uint32_t *grid = look.bytes;
        uint32_t across = grid[0], down = grid[1], slot = img - 1u;
        if (!across || !down || across > 64 || down > 64) continue;
        if (m->mesh_arrays[slot] && m->mesh_grids[slot] == (across << 16 | down)) continue;
        id<MTLTexture> from = m->images[slot];
        NSUInteger side = from.width / across;
        if (!side || side * down > from.height) continue;
        NSUInteger levels = 1;
        while ((side >> levels) > 0) levels++;
        MTLTextureDescriptor *td = [MTLTextureDescriptor new];
        td.textureType = MTLTextureType2DArray;
        td.pixelFormat = MTLPixelFormatRGBA8Unorm;
        td.width = side; td.height = side; td.arrayLength = across * down;
        td.mipmapLevelCount = levels;
        td.usage = MTLTextureUsageShaderRead;
        td.storageMode = MTLStorageModePrivate;
        id<MTLTexture> cut = [m->device newTextureWithDescriptor:td];
        if (!cut) continue;
        if (!cb) { cb = [m->queue commandBuffer]; blit = [cb blitCommandEncoder]; }
        for (uint32_t k = 0; k < across * down; k++) {
            [blit copyFromTexture:from sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake((k % across) * side, (k / across) * side, 0) sourceSize:MTLSizeMake(side, side, 1)
                        toTexture:cut destinationSlice:k destinationLevel:0 destinationOrigin:MTLOriginMake(0, 0, 0)];
        }
        [blit generateMipmapsForTexture:cut];
        m->mesh_arrays[slot] = cut;
        m->mesh_grids[slot] = across << 16 | down;
    }
    [blit endEncoding];
    [cb commit];
}

// The piece instance `i` names, with the image's pipeline's buffers bound already.
static void draw_mesh(UiMetal *m, id<MTLRenderPipelineState> mesh_pso, id<MTLRenderCommandEncoder> enc, const ImageInst *in, uint32_t i) {
    uint32_t mesh = (uint32_t)in->uv[2];
    id<MTLBuffer> points = m->mesh_pieces[mesh_key(mesh, (uint32_t)in->uv[3])];
    NSData *look = m->mesh_looks[@(mesh)];
    if (!points || !look || !mesh_pso || !m->mesh_white) return;
    const uint32_t *head = points.contents;
    float places[4] = { 0 };
    memcpy(places, head + 2, 3 * sizeof(float));
    uint32_t img = in->image;
    id<MTLTexture> textures = img >= 1 && img <= MAX_IMAGES && m->mesh_arrays[img - 1] ? m->mesh_arrays[img - 1] : m->mesh_white;
    [enc setRenderPipelineState:mesh_pso];
    [enc setVertexBuffer:points offset:24 atIndex:3];
    [enc setVertexBytes:(const uint8_t *)look.bytes + 16 length:MESH_LOOK_BYTES - 16 atIndex:4];
    [enc setVertexBytes:places length:sizeof(places) atIndex:5];
    [enc setFragmentTexture:textures atIndex:0];
    [enc drawIndexedPrimitives:MTLPrimitiveTypeTriangle indexCount:head[1] indexType:MTLIndexTypeUInt16 indexBuffer:points indexBufferOffset:24 + (NSUInteger)head[0] * 16 instanceCount:1 baseVertex:0 baseInstance:i];
}

// Draws `count` image instances from `first` in `buf`, one draw per run of instances naming the
// same image; an instance whose image is not uploaded, or whose external slot is unbound, draws nothing.
static void draw_images(UiMetal *m, id<MTLRenderPipelineState> image_pso, id<MTLRenderPipelineState> mesh_pso, id<MTLRenderCommandEncoder> enc, id<MTLBuffer> buf, const ImageInst *insts, uint32_t first, uint32_t count, id<MTLBuffer> clips_buf, const FrameUniforms *u) {
    if (count == 0) return;
    [enc setRenderPipelineState:image_pso];
    [enc setVertexBuffer:buf offset:0 atIndex:0];
    [enc setVertexBytes:u length:sizeof(*u) atIndex:1];
    [enc setFragmentBuffer:buf offset:0 atIndex:0];
    [enc setFragmentBuffer:clips_buf offset:0 atIndex:2]; [enc setVertexBuffer:clips_buf offset:0 atIndex:2];
    [enc setFragmentBytes:u length:sizeof(*u) atIndex:3];
    uint32_t i = first;
    uint32_t end = first + count;
    while (i < end) {
        if (insts[i].flags & 64u) {
            draw_mesh(m, mesh_pso, enc, &insts[i], i);
            [enc setRenderPipelineState:image_pso];
            i++;
            continue;
        }
        uint32_t img = insts[i].image;
        uint32_t j = i + 1;
        while (j < end && insts[j].image == img && !(insts[j].flags & 64u)) j++;
        uint32_t premul = 0u;
        id<MTLTexture> tex = image_texture(m, img, &premul);
        if (tex) {
            if (img >= 1u && img <= MAX_IMAGES) {
                uint32_t slot = img - 1u;
                uint8_t ak = m->image_active[slot];
                if (ak < RING_COUNT && m->image_ring[slot][ak] == tex) {
                    if (m->replay_pending) {
                        m->image_ring_mask[slot][ak] |= IMAGE_RING_REPLAY_BIT;
                    } else if (m->encode_ri < RING_COUNT) {
                        m->image_ring_mask[slot][ak] |= (uint8_t)(1u << m->encode_ri);
                    }
                }
            }
            [enc setFragmentTexture:tex atIndex:0];
            [enc setFragmentBytes:&premul length:sizeof(premul) atIndex:1];
            [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:6 instanceCount:j - i baseInstance:i];
        }
        i = j;
    }
}
