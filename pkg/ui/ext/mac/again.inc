// A frame in which only the doors changed: the last one shown once more. Nothing is shaped or uploaded for it, and what
// lies over the last door is painted once, into a picture that is laid over the doors of every such frame after it.
// Included by mac/metal_mac.m after `encode_frame_passes`.


static void frame_cursors(const UiLastFrame *f, InstanceSlot *slot, LayerCursor out[2]) {
    out[0] = (LayerCursor){
        0u, f->base_q_end, 0u, f->base_t_count, 0u, f->base_i_count, 0u, f->base_s_count,
        0u, f->base_ic_count, 0u, f->base_g_count, f->base_max_band, f->base_band_mask, &slot->base_bands
    };
    out[1] = (LayerCursor){
        f->ov_q_start, f->ov_q_start + f->ov_q_count,
        f->base_t_count, f->base_t_count + f->ov_t_count,
        f->base_i_count, f->base_i_count + f->ov_i_count,
        f->ov_s_start, f->ov_s_start + f->ov_s_count,
        f->ov_ic_start, f->ov_ic_count, f->ov_g_start, f->ov_g_count,
        f->ov_max_band, f->ov_band_mask, &slot->ov_bands
    };
}

// The image after the last door, counted from 1, and in which layer. 0: no door.
static uint32_t after_doors(const UiLastFrame *f, const ImageInst *images, uint32_t *layer) {
    for (uint32_t i = f->base_i_count + f->ov_i_count; i > 0; i--) {
        if (!(images[i - 1u].flags & IMAGE_DOOR)) continue;
        *layer = i > f->base_i_count ? 1u : 0u;
        return i;
    }
    return 0u;
}

// Whether what lies over the doors can be painted by itself: a hole and a softening box change what is under them.
static bool lies_alone(const QuadInst *quads, uint32_t from, uint32_t to) {
    for (uint32_t i = from; i < to; i++) if (quads[i].kind == 1u || (quads[i].kind == UI_QUAD_SOFTEN && (float)quads[i].shadow[3] > 0.004f)) return false;
    return true;
}

// Draws the last frame with the doors as they are now into `target`: what is under the last door, the doors, and the
// kept picture of the rest. False where the frame has no such picture, and nothing is encoded.
static bool encode_again(UiMetal *m, id<MTLCommandBuffer> cb, id<MTLTexture> target, const UiLastFrame *f) {
    InstanceSlot *slot = &m->slots[f->ri];
    uint32_t layer = 0u, halt = after_doors(f, slot->images.items, &layer);
    if (!halt || !m->doors || m->kept_not == m->full_frames) return false;
    UiMetalPipelines psos = {0};
    UiMaterialPipelines mats = {0};
    if (!frame_pipelines(m, f, &psos)) return false;
    pthread_mutex_lock(&m->pso_mu);
    mats = m->materials;
    pthread_mutex_unlock(&m->pso_mu);
    FramePlan plan;
    plan_frame(m, f, true, &plan);
    FrameUniforms u = f->uniforms;

    if (m->kept_of != m->full_frames || !m->kept_tex || m->kept_tex.width != target.width || m->kept_tex.height != target.height) {
        LayerCursor c[2];
        frame_cursors(f, slot, c);
        // Passes over what is under it: nothing is drawn without an encoder.
        Pen none = { nil, cb, nil };
        for (uint32_t l = 0; l <= layer; l++) {
            if (l == layer) c[l].halt = halt;
            draw_layer(m, &none, target, f, &u, &psos, &mats, &c[l], &plan, l, 0u);
        }
        bool alone = c[layer].halted && lies_alone(slot->quads.items, c[layer].qi, c[layer].qe) && (layer || lies_alone(slot->quads.items, c[1].qi, c[1].qe));
        if (!alone) { m->kept_not = m->full_frames; return false; }
        if (!m->kept_tex || m->kept_tex.width != target.width || m->kept_tex.height != target.height) m->kept_tex = ui_door_surface(m, target, MTLPixelFormatBGRA8Unorm, 1, MTLStorageModePrivate);
        if (!m->kept_tex) return false;
        MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
        rpd.colorAttachments[0].texture = m->kept_tex;
        rpd.colorAttachments[0].loadAction = MTLLoadActionClear;
        rpd.colorAttachments[0].storeAction = MTLStoreActionStore;
        rpd.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
        id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
        if (!enc) return false;
        bind_target_px(enc, m->kept_tex);
        Pen pen = { enc, cb, nil };
        uint32_t from = c[layer].band;
        c[layer].halt = 0u;
        c[layer].halted = false;
        for (uint32_t l = layer; l < 2u; l++) draw_layer(m, &pen, m->kept_tex, f, &u, &psos, &mats, &c[l], &plan, l, l == layer ? from : 0u);
        [enc endEncoding];
        m->kept_of = m->full_frames;
    }

    ui_door_prepare(m, cb, target);
    MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
    rpd.colorAttachments[0].texture = target;
    rpd.colorAttachments[0].loadAction = MTLLoadActionClear;
    rpd.colorAttachments[0].storeAction = MTLStoreActionStore;
    rpd.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
    id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
    if (!enc) return false;
    bind_target_px(enc, target);
    LayerCursor c[2];
    frame_cursors(f, slot, c);
    c[layer].halt = halt;
    Pen pen = { enc, cb, target };
    for (uint32_t l = 0; l <= layer; l++) draw_layer(m, &pen, target, f, &u, &psos, &mats, &c[l], &plan, l, 0u);
    enc = pen.enc;
    float w = (float)target.width, h = (float)target.height;
    [enc setScissorRect:(MTLScissorRect){ 0, 0, target.width, target.height }];
    ui_door_lay(m, m->doors, enc, m->kept_tex, &(UiDoorLay){ .by = { 1.0f, 1.0f }, .inner = { 0.5f, 0.5f, w - 0.5f, h - 0.5f } });
    [enc endEncoding];
    return true;
}

// Shows the last frame again with the doors as they are now. False where it takes a whole frame.
bool ui_metal_again(UiMetal *m, uint64_t *us) {
    if (!m || m->headless || !m->queue || !m->inflight || !m->last_frame.valid || m->overlay_layer || !m->pso_mu_init || m->post_pass_fn) return false;
    if (m->immediate_wake_needed || m->atlas_overflowed || m->icon_atlas_prev || m->icon_upload_n || m->glyph_blit_n || m->atlas_needs_clear || m->color_atlas_needs_clear) return false;
    if (atomic_load_explicit(&m->atlas_reset_bits, memory_order_acquire) || atomic_load_explicit(&m->icon_atlas_full, memory_order_acquire) ||
        atomic_load_explicit(&m->async_state->fail_bits, memory_order_acquire)) return false;
    UiLastFrame f = m->last_frame;
    if (f.uniforms.viewport_pt[0] != (float)m->width_pt || f.uniforms.viewport_pt[1] != (float)m->height_pt || f.uniforms.scale != m->scale) return false;
    @autoreleasepool {
        CFTimeInterval asked = CACurrentMediaTime();
        bool free = dispatch_semaphore_wait(m->inflight, dispatch_time(DISPATCH_TIME_NOW, (int64_t)FRAME_WAIT_NS)) == 0;
        if (!free) { blood_waited_for_screen += CACurrentMediaTime() - asked; m->dropped_frames++; return true; }
        m->layer.presentsWithTransaction = NO;
        id<CAMetalDrawable> drawable = [m->layer nextDrawable];
        blood_waited_for_screen += CACurrentMediaTime() - asked;
        id<MTLCommandBuffer> cb = drawable ? [m->queue commandBuffer] : nil;
        if (!cb) { m->dropped_frames++; dispatch_semaphore_signal(m->inflight); return true; }
        uint64_t began = now_ns(m);
        f.uniforms.frame_ix = m->frame_ix++;
        m->encode_ri = f.ri;
        m->encode_pending = true;
        bool done_so = encode_again(m, cb, drawable.texture, &f) || encode_frame_passes(m, cb, drawable.texture, nil, false, &f, false);
        m->encode_pending = false;
        dispatch_group_t gpu_done = nil;
        for (uint32_t i = 0; done_so && !gpu_done && i < RING_COUNT; i++) {
            if (dispatch_group_wait(m->gpu_done[i], DISPATCH_TIME_NOW) != 0) continue;
            gpu_done = m->gpu_done[i];
            m->gpu_ticket[i] = ++m->gpu_serial;
        }
        if (!gpu_done) { m->dropped_frames++; m->kept_of = 0uLL; dispatch_semaphore_signal(m->inflight); return true; }
        dispatch_group_enter(gpu_done);
        dispatch_semaphore_t sem = m->inflight;
        dispatch_group_t slot_done = m->slot_done[f.ri];
        UiMetalAsyncState *astate = m->async_state;
        dispatch_group_enter(slot_done);
        [cb addCompletedHandler:^(id<MTLCommandBuffer> _Nonnull done) {
            if (done.status != MTLCommandBufferStatusCompleted) fprintf(stderr, "ui metal: command buffer failed (status=%lu): %s\n", (unsigned long)done.status, done.error ? done.error.localizedDescription.UTF8String : "unknown");
            chip_took(astate, done.GPUEndTime - done.GPUStartTime);
            if (astate->gpu_took) astate->gpu_took(done.GPUEndTime - done.GPUStartTime);
            dispatch_group_leave(slot_done);
            dispatch_group_leave(gpu_done);
            dispatch_semaphore_signal(sem);
        }];
#if !TARGET_OS_SIMULATOR
        void (^got_shown)(double) = astate->got_shown;
        if (got_shown) [drawable addPresentedHandler:^(id<MTLDrawable> d) { got_shown(d.presentedTime); }];
#endif
        [cb presentDrawable:drawable];
        [cb commit];
        atomic_store(&m->offscreen_fresh, false);
        if (us) *us = (now_ns(m) - began) / 1000uLL;
        return true;
    }
}
