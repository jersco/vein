// One layer's instances, drawn in ascending bands, for metal_mac.m. A softening box is laid over what has been drawn
// by then (soften.inc), which ends the encoder and begins another.

// Bind the active render-target pixel dimensions for frag_pt, since live CAMetalLayer
// drawableSize can differ by 1-2 px from round(viewport_pt * scale) under sync_metal_scale.
// Letters and icons are placed by `glyph_proj_dim`, which holds them to whole pixels while a window is being resized.
static inline void bind_target_px(id<MTLRenderCommandEncoder> enc, id<MTLTexture> tex, const FrameUniforms *u) {
    float px[2] = { (float)(tex ? tex.width : 1u), (float)(tex ? tex.height : 1u) };
    float proj_px[2] = { glyph_proj_dim(px[0], u->viewport_pt[0], u->scale), glyph_proj_dim(px[1], u->viewport_pt[1], u->scale) };
    [enc setVertexBytes:proj_px length:sizeof(proj_px) atIndex:4];
    [enc setFragmentBytes:px length:sizeof(px) atIndex:4];
}

#include "soften.inc"
#include "door_again.inc"

// The encoder a frame is drawn with, which a softening box ends and begins again, and what a new one needs.
typedef struct {
    id<MTLRenderCommandEncoder> enc;
    id<MTLCommandBuffer> cb;
    id<MTLTexture> target;     // nil where nothing is softened
} Pen;

// The quads from..to, each softening one laid over what has been drawn by then.
static void draw_quads(UiMetal *m, Pen *pen, const InstanceSlot *slot, const FrameUniforms *u, const UiMetalPipelines *psos,
                       const UiMaterialPipelines *mats, uint32_t from, uint32_t to) {
    const QuadInst *quads = slot->quads.items;
    for (uint32_t i = from; pen->target && i < to; i++) {
        if (quads[i].kind != UI_QUAD_SOFTEN) continue;
        UiSoftener *s = softener_for(m->softener, m->pipelines.library);
        m->softener = s;
        if (!s) break;
        draw_quads_range(pen->enc, quads, slot->quads.buffer, slot->clips.buffer, u, psos->state[PIPE_QUAD], mats, from, i - from);
        from = i;
        id<MTLRenderCommandEncoder> on = soften_lay(s, pen->cb, pen->enc, pen->target, &quads[i], i, slot->quads.buffer, slot->clips.buffer, u);
        // Not blurred, it stays with the quads after it.
        if (!on) continue;
        pen->enc = on;
        bind_target_px(on, pen->target, u);
        [on setScissorRect:m->shown];
        from = i + 1u;
    }
    draw_quads_range(pen->enc, quads, slot->quads.buffer, slot->clips.buffer, u, psos->state[PIPE_QUAD], mats, from, to - from);
}

// One layer's instances, drawn in ascending bands.
typedef struct {
    uint32_t qi, qe, ti, te, ii, ie, si, se, ic_start, ic_count, g_start, g_count, max_band;
    const uint32_t *band_mask;
    const UiLayerBands *bands;
    uint32_t halt, band;       // Drawing stops before image `halt`, in band `band`, and goes on from there (again.inc). 0: nowhere.
    bool halted;
} LayerCursor;

// Whether images up to `end` are where drawing stops. Says so, and where, once.
static bool halts(LayerCursor *c, uint32_t end, uint32_t band) {
    if (!c->halt || c->ii >= c->halt || end < c->halt) return false;
    c->halted = true;
    c->band = band;
    return true;
}

#if BLOOD_BENCH
// `vein measure` leaves out one part of a picture at a time to see what it costs, and counts the pictures.
// 4: soft shadows, 8: shapes, 16: words and icons, 64: draws hidden things too.
uint32_t ui_bench_leave = 0;
uint32_t ui_bench_tell = 0;           // tells once what is in a picture
#define LEFT_OUT(bit) (ui_bench_leave & (bit))
#else
#define LEFT_OUT(bit) false
#endif

// Draws the bands from..to, `to` excluded.
static void draw_bands(
    UiMetal *m,
    Pen *pen,
    uint32_t ri,
    const FrameUniforms *u,
    const UiMetalPipelines *psos,
    const UiMaterialPipelines *mats,
    LayerCursor *c,
    uint32_t from,
    uint32_t to
) {
    if (from >= to || c->halted) return;
    if (LEFT_OUT(8u)) c->qe = c->qi;
    const InstanceSlot *slot = &m->slots[ri];
    const QuadInst *qdst = slot->quads.items;
    const TriInst *tdst = slot->tris.items;
    const ImageInst *idst = slot->images.items;
    const StrokeInst *sdst = slot->strokes.items;
    if (c->max_band == 0u) {
        draw_quads(m, pen, slot, u, psos, mats, c->qi, c->qe);
        id<MTLRenderCommandEncoder> enc = pen->enc;
        draw_tris(m, psos->state[PIPE_TRI], enc, ri, c->ti, c->te - c->ti, u);
        bool stop = halts(c, c->ie, 0u);
        uint32_t end = stop ? c->halt : c->ie;
        draw_images(m, psos->state[PIPE_IMAGE], enc, slot->images.buffer, idst, c->ii, end - c->ii, slot->clips.buffer, u);
        if (stop) { c->qi = c->qe; c->ti = c->te; c->ii = end; return; }
        draw_strokes(m, psos->state[PIPE_STROKE], enc, ri, c->si, c->se - c->si, u);
        draw_icons_range(m, psos->state[PIPE_ICON], enc, ri, c->ic_start, c->ic_count, u);
        draw_glyphs_range(m, psos->state[PIPE_GLYPH], psos->state[PIPE_GLYPH_COLOR], enc, ri, c->g_start, c->g_count, u);
        return;
    }
    for (uint32_t b = ui_band_mask_next(c->band_mask, from); b <= UI_MAX_DRAW_BAND && b < to; b = ui_band_mask_next(c->band_mask, b + 1u)) {
        if (c->qi < c->qe) {
            uint32_t end = ui_quad_band_end(qdst, c->qi, c->qe, b);
            if (end > c->qi) draw_quads(m, pen, slot, u, psos, mats, c->qi, end);
            if (end > c->qi) c->qi = end;
        }
        id<MTLRenderCommandEncoder> enc = pen->enc;
        if (c->ti < c->te) {
            uint32_t end = ui_tri_band_end(tdst, c->ti, c->te, b);
            if (end > c->ti) draw_tris(m, psos->state[PIPE_TRI], enc, ri, c->ti, end - c->ti, u);
            if (end > c->ti) c->ti = end;
        }
        if (c->ii < c->ie) {
            uint32_t end = ui_image_band_end(idst, c->ii, c->ie, b);
            bool stop = halts(c, end, b);
            if (stop) end = c->halt;
            if (end > c->ii) draw_images(m, psos->state[PIPE_IMAGE], enc, slot->images.buffer, idst, c->ii, end - c->ii, slot->clips.buffer, u);
            if (end > c->ii) c->ii = end;
            if (stop) return;
        }
        if (c->si < c->se) {
            uint32_t end = ui_stroke_band_end(sdst, c->si, c->se, b);
            if (end > c->si) draw_strokes(m, psos->state[PIPE_STROKE], enc, ri, c->si, end - c->si, u);
            if (end > c->si) c->si = end;
        }
        if (LEFT_OUT(16u)) continue;
        if (c->bands->icons.count[b] > 0u) draw_icons_range(m, psos->state[PIPE_ICON], enc, ri, c->bands->icons.start[b], c->bands->icons.count[b], u);
        if (c->bands->glyphs.count[b] > 0u) draw_glyphs_range(m, psos->state[PIPE_GLYPH], psos->state[PIPE_GLYPH_COLOR], enc, ri, c->bands->glyphs.start[b], c->bands->glyphs.count[b], u);
    }
}
