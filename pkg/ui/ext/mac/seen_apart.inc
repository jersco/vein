// The picture of a renderer without a window, given on without a copy through the processor: what another renderer shows
// in one of its pictures, a film takes, or a file is written of. Included by camera_frames.inc.

// Puts the last picture of `m` into `into`, one 8-bit BGRA plane in an IOSurface. One half, a quarter or an eighth as
// large as the picture, it is made smaller with every dot in it. `done` runs on the main thread when it is there.
bool ui_metal_apart(UiMetal *m, CVPixelBufferRef into, void (^done)(bool whole)) {
    if (!m || !m->headless || !m->offscreen_tex || !atomic_load(&m->offscreen_fresh) || !into) return false;
    id<MTLTexture> from = m->offscreen_tex, to = surface_texture(m, CVPixelBufferGetIOSurface(into));
    if (!to || to.pixelFormat != from.pixelFormat) return false;
    NSUInteger level = 0;
    while (level < 3 && (from.width >> level) > to.width) level++;
    if ((from.width >> level) != to.width || (from.height >> level) != to.height) return false;
    id<MTLCommandBuffer> cb = [m->queue commandBuffer];
    id<MTLBlitCommandEncoder> copy = [cb blitCommandEncoder];
    if (!copy) return false;
    const MTLOrigin zero = MTLOriginMake(0, 0, 0);
    if (level) {
        MTLTextureDescriptor *td = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:from.pixelFormat width:from.width height:from.height mipmapped:YES];
        td.mipmapLevelCount = level + 1;
        td.usage = MTLTextureUsageShaderRead | MTLTextureUsageRenderTarget;
        td.storageMode = MTLStorageModePrivate;
        id<MTLTexture> steps = [m->device newTextureWithDescriptor:td];
        if (!steps) { [copy endEncoding]; return false; }
        [copy copyFromTexture:from sourceSlice:0 sourceLevel:0 sourceOrigin:zero sourceSize:MTLSizeMake(from.width, from.height, 1)
                    toTexture:steps destinationSlice:0 destinationLevel:0 destinationOrigin:zero];
        [copy generateMipmapsForTexture:steps];
        from = steps;
    }
    [copy copyFromTexture:from sourceSlice:0 sourceLevel:level sourceOrigin:zero sourceSize:MTLSizeMake(to.width, to.height, 1)
                toTexture:to destinationSlice:0 destinationLevel:0 destinationOrigin:zero];
    [copy endEncoding];
    CVPixelBufferRetain(into);
    [cb addCompletedHandler:^(id<MTLCommandBuffer> over) {
        const bool whole = over.status == MTLCommandBufferStatusCompleted;
        dispatch_async(dispatch_get_main_queue(), ^{ done(whole); CVPixelBufferRelease(into); });
    }];
    [cb commit];
    return true;
}
