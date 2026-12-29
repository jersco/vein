// A frame in which only the doors changed: the last one shown once more. Nothing is shaped or uploaded for it, and what
// lies over the last door is painted once, into a picture that is laid over the doors of every such frame after it.
// A new frame in which more changed than the doors is cut higher up (still.inc): where the map moves the pins on it, the
// bars over them stay in the picture.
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

#include "still.inc"

typedef struct { FramePlan plan; FrameUniforms u; UiMetalPipelines psos; UiMaterialPipelines mats; uint32_t halt, layer; } Again;

static bool again_ready(UiMetal *m, const UiLastFrame *f, Again *a) {
    *a = (Again){ .u = f->uniforms };
    a->halt = after_doors(f, m->slots[f->ri].images.items, &a->layer);
    if (!a->halt || !m->doors || !frame_pipelines(m, f, &a->psos)) return false;
    pthread_mutex_lock(&m->pso_mu);
    a->mats = m->materials;
    pthread_mutex_unlock(&m->pso_mu);
    plan_frame(m, f, true, &a->plan);
    return true;
}

static void draw_part(UiMetal *m, Pen *pen, id<MTLTexture> target, const UiLastFrame *f, const Again *a, LayerCursor *c, uint32_t layer, uint32_t from, uint32_t to) {
    if (a->plan.hides_key >> 16 > layer && a->plan.hides_y <= 0.0f) return;
    draw_shown(m, pen, target, f->ri, &a->u, &a->psos, &a->mats, c, from, to, &a->plan, layer);
}

static bool kept_fits(const UiMetal *m, id<MTLTexture> target) { return m->kept_tex && m->kept_tex.width == target.width && m->kept_tex.height == target.height; }

// Paints what lies from `cut` on into the kept picture: at 0 from right behind the last door. False where it cannot be
// painted by itself.
static bool keep_from(UiMetal *m, id<MTLCommandBuffer> cb, id<MTLTexture> target, const UiLastFrame *f, const Again *a, uint32_t cut) {
    InstanceSlot *slot = &m->slots[f->ri];
    uint32_t layer = cut ? cut >> 16 : a->layer, from = cut & 0xFFFFu;
    LayerCursor c[2];
    frame_cursors(f, slot, c);
    // Passes over what is under it: nothing is drawn without an encoder.
    Pen none = { nil, cb, nil };
    if (!cut) c[layer].halt = a->halt;
    draw_part(m, &none, target, f, a, &c[layer], layer, 0u, cut ? from : ALL_BANDS);
    if (!cut && !c[layer].halted) return false;
    if (!cut) from = c[layer].band;
    if (!lies_alone(slot->quads.items, c[layer].qi, c[layer].qe) || (!layer && !lies_alone(slot->quads.items, c[1].qi, c[1].qe))) return false;
    if (!kept_fits(m, target)) m->kept_tex = ui_door_surface(m, target, MTLPixelFormatBGRA8Unorm, true, MTLStorageModePrivate);
    if (!m->kept_tex) return false;
    MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
    rpd.colorAttachments[0].texture = m->kept_tex;
    rpd.colorAttachments[0].loadAction = MTLLoadActionClear;
    rpd.colorAttachments[0].storeAction = MTLStoreActionStore;
    rpd.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
    id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
    if (!enc) return false;
    bind_target_px(enc, m->kept_tex, &f->uniforms);
    Pen pen = { enc, cb, nil };
    c[layer].halt = 0u;
    c[layer].halted = false;
    for (uint32_t l = layer; l < 2u; l++) draw_part(m, &pen, m->kept_tex, f, a, &c[l], l, l == layer ? from : 0u, ALL_BANDS);
    [enc endEncoding];
    m->kept_cut = cut;
    m->kept_calm = 0u;
    return true;
}

// Draws what lies under the kept picture into `target`, and that picture over it.
static bool lay_kept(UiMetal *m, id<MTLCommandBuffer> cb, id<MTLTexture> target, const UiLastFrame *f, const Again *a) {
    uint32_t cut = m->kept_cut, layer = cut ? cut >> 16 : a->layer;
    ui_door_prepare(m, cb, target);
    MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
    rpd.colorAttachments[0].texture = target;
    rpd.colorAttachments[0].loadAction = MTLLoadActionClear;
    rpd.colorAttachments[0].storeAction = MTLStoreActionStore;
    rpd.colorAttachments[0].clearColor = a->plan.wash;
    id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
    if (!enc) return false;
    bind_target_px(enc, target, &f->uniforms);
    LayerCursor c[2];
    frame_cursors(f, &m->slots[f->ri], c);
    if (!cut) c[layer].halt = a->halt;
    Pen pen = { enc, cb, target };
    for (uint32_t l = 0; l <= layer; l++) draw_part(m, &pen, target, f, a, &c[l], l, 0u, cut && l == layer ? cut & 0xFFFFu : ALL_BANDS);
    enc = pen.enc;
    float w = (float)target.width, h = (float)target.height;
    [enc setScissorRect:(MTLScissorRect){ 0, 0, target.width, target.height }];
    ui_door_lay(m, m->doors, enc, m->kept_tex, &(UiDoorLay){ .by = { 1.0f, 1.0f }, .inner = { 0.5f, 0.5f, w - 0.5f, h - 0.5f } });
    [enc endEncoding];
    return true;
}

// Draws the last frame with the doors as they are now into `target`: what is under the last door, the doors, and the
// kept picture of the rest. False where the frame has no such picture, and nothing is encoded.
static bool encode_again(UiMetal *m, id<MTLCommandBuffer> cb, id<MTLTexture> target, const UiLastFrame *f) {
    Again a;
    if (m->kept_not == m->full_frames || !again_ready(m, f, &a)) return false;
    // One that leaves something of the interface out is made anew once the interface rests.
    if (m->kept_of != m->full_frames || !kept_fits(m, target) || (m->kept_cut && ++m->kept_calm > KEPT_CALM)) {
        if (!keep_from(m, cb, target, f, &a, 0u)) { m->kept_not = m->full_frames; return false; }
        m->kept_of = m->full_frames;
    }
    return lay_kept(m, cb, target, f, &a);
}

// Draws the new frame `f` with what of the last one is still as it was, as a picture. False where that is not worth it,
// and nothing is encoded for the screen.
static bool encode_still(UiMetal *m, id<MTLCommandBuffer> cb, id<MTLTexture> target, const UiLastFrame *f) {
    bool holds = m->kept_of && m->kept_of == m->full_frames && kept_fits(m, target);
    m->kept_of = 0uLL;
    const UiLastFrame *was = &m->last_frame;
    if (!was->valid || was->ri == f->ri || memcmp(&was->uniforms, &f->uniforms, offsetof(FrameUniforms, frame_ix))) return false;
    Again a;
    if (!again_ready(m, f, &a) || a.mats.any) return false;
    bool worth = false;
    uint32_t cut = still_from(m, f, was, &a.halt, a.layer, &worth);
    if (cut == NOT_STILL) return false;
    holds = holds && (!cut || (m->kept_cut && m->kept_cut >= cut));
    if (!holds && !worth) return false;
    // More has come to rest than the picture holds: it is made anew when that has lasted.
    if (holds && m->kept_cut == cut) m->kept_calm = 0u;
    if ((!holds || (m->kept_cut != cut && worth && ++m->kept_calm > KEPT_CALM)) && !keep_from(m, cb, target, f, &a, cut)) return false;
    if (!lay_kept(m, cb, target, f, &a)) return false;
    // The number this frame gets once it is on its way.
    m->kept_of = m->full_frames + 1uLL;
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
        const bool spared = ui_doors_spared(m);
        dispatch_group_enter(slot_done);
        [cb addCompletedHandler:^(id<MTLCommandBuffer> _Nonnull done) {
            if (done.status != MTLCommandBufferStatusCompleted) fprintf(stderr, "ui metal: command buffer failed (status=%lu): %s\n", (unsigned long)done.status, done.error ? done.error.localizedDescription.UTF8String : "unknown");
            if (!spared) chip_took(astate, done.GPUEndTime - done.GPUStartTime);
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
