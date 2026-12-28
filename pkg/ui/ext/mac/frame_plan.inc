// What of a frame is hidden under an opaque sheet and need not be shaded, and how long frames took. Included by mac/metal_mac.m.
typedef struct {
    uint32_t hides_key; float hides_y;      // 0: nothing hides anything
    uint32_t washed; MTLClearColor wash;    // 1: the first quad is one colour over the whole screen, and is how it is cleared
} FramePlan;
#define DRAW_KEY(layer, band) (((layer) << 16) | (band))
#define ALL_BANDS (UI_MAX_DRAW_BAND + 1u)

static inline uint32_t quad_key(const UiLastFrame *f, const QuadInst *quads, uint32_t i) { return DRAW_KEY(i >= f->ov_q_start ? 1u : 0u, ui_draw_band(quads[i].flags)); }
// The colour a frame begins with costs nothing as what its picture is cleared to, and a whole screen of shading as a quad.
static void plan_wash(const UiLastFrame *f, const QuadInst *q, float w, float h, FramePlan *plan) {
    plan->wash = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
    if (!q || !f->base_q_end || q->kind != 0u || (float)q->fill[3] < 0.9999f || (q->flags & 32u) != 0u) return;
    if (f->base_max_band && ui_draw_band(q->flags) != ui_band_mask_next(f->base_band_mask, 0u)) return;
    if (q->rect[0] > 0.0f || q->rect[1] > 0.0f || q->rect[0] + q->rect[2] < w || q->rect[1] + q->rect[3] < h) return;
    if ((q->clip[2] != 0.0f || q->clip[3] != 0.0f) && (q->clip[0] > 0.0f || q->clip[1] > 0.0f || q->clip[0] + q->clip[2] < w || q->clip[1] + q->clip[3] < h)) return;
    for (uint32_t i = 0; i < 4u; i++) if ((float)q->radii[i] > 0.01f) return;
    if ((float)q->border[0] > 0.01f && (float)q->second_ink[3] > 0.001f) return;
    plan->washed = 1u;
    plan->wash = MTLClearColorMake((float)q->fill[0], (float)q->fill[1], (float)q->fill[2], 1.0);
}

static void plan_frame(const UiMetal *m, const UiLastFrame *f, bool hides, FramePlan *plan) {
    memset(plan, 0, sizeof(*plan));
    const QuadInst *quads = m->slots[f->ri].quads.items;
    float w = (float)m->width_pt, h = (float)m->height_pt;
    plan_wash(f, quads, w, h, plan);
    if (!quads || LEFT_OUT(64u)) hides = false;
    for (uint32_t i = 0; hides && i < f->ov_q_start + f->ov_q_count; i++) {
        const QuadInst *q = &quads[i];
        if (q->kind != 0u || (float)q->fill[3] < 0.9999f || q->rect[0] > 0.0f || q->rect[0] + q->rect[2] < w || (q->flags & 32u) != 0u) continue;
        if ((float)q->border[0] > 0.01f && (float)q->second_ink[3] > 0.001f) continue;
        float top = fmaxf((float)q->radii[0], (float)q->radii[1]), foot = fmaxf((float)q->radii[2], (float)q->radii[3]);
        float y0 = q->rect[1] + top, y1 = q->rect[1] + q->rect[3] - foot;
        bool cut_off = (q->clip[2] != 0.0f || q->clip[3] != 0.0f) && (q->clip[0] > 0.0f || q->clip[0] + q->clip[2] < w || q->clip[1] > y0 || q->clip[1] + q->clip[3] < h);
        uint32_t key = quad_key(f, quads, i);
        if (cut_off || y1 < h || y0 > h * 0.9f || key == 0u) continue;
        if (!plan->hides_key || y0 <= plan->hides_y) { plan->hides_key = key; plan->hides_y = fmaxf(y0, 0.0f); }
    }
}

void ui_metal_watch_frames(UiMetal *m, void (^took)(double), void (^shown)(double)) {
    if (!m) return;
    m->async_state->gpu_took = [took copy];
    m->async_state->got_shown = [shown copy];
}

// What is drawn before the page or sheet that hides it shows only above it.
static void show_part(id<MTLRenderCommandEncoder> enc, id<MTLTexture> target, UiMetal *m, const FramePlan *plan, uint32_t key) {
    NSUInteger rows = target.height;
    if (plan->hides_key && key < plan->hides_key) rows = MIN(rows, (NSUInteger)ceilf((plan->hides_y + 1.0f) * (float)rows / (float)MAX(m->height_pt, 1u)));
    m->shown = (MTLScissorRect){ 0, 0, target.width, MAX(rows, 1u) };
    [enc setScissorRect:m->shown];
}

static void draw_shown(UiMetal *m, Pen *pen, id<MTLTexture> target, uint32_t ri, const FrameUniforms *u, const UiMetalPipelines *psos,
                       const UiMaterialPipelines *mats, LayerCursor *c, uint32_t from, uint32_t to, const FramePlan *plan, uint32_t layer) {
    if (layer == 0u && c->qi == 0u) c->qi = plan->washed;
    uint32_t split = plan->hides_key >> 16 > layer ? ALL_BANDS : plan->hides_key >> 16 == layer ? plan->hides_key & 0xFFFFu : 0u;
    if (from < split) {
        uint32_t end = MIN(to, split);
        show_part(pen->enc, target, m, plan, DRAW_KEY(layer, from));
        // The items in between are passed over when none of them shows.
        draw_bands(m, pen, ri, u, psos, mats, c, from, end);
        from = end;
    }
    if (from >= to) return;
    show_part(pen->enc, target, m, plan, DRAW_KEY(layer, from));
    draw_bands(m, pen, ri, u, psos, mats, c, from, to);
}
