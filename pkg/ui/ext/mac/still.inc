// What of a new frame is as it was in the last one: everything from some cut on. The instances of a layer lie in the
// order they are drawn, so what is still is the end of each of its lists. A cut is DRAW_KEY(layer, band), the first band
// that is still; 0 is right behind the last door. The web's painter does the same (ext/web/still.js).

#define NOT_STILL 0xFFFFFFFFu
#define KEPT_CALM 8u
// As many shapes as make up for laying a picture over the screen.
#define KEPT_WORTH 24u

typedef struct { const uint8_t *items; const InstanceSlot *slot; const UiBandRanges *bands; const uint32_t *mask; uint32_t max_band, n; } StillList;
typedef enum { STILL_QUAD, STILL_TRI, STILL_IMAGE, STILL_STROKE, STILL_ICON, STILL_GLYPH, STILL_KINDS } StillKind;
static const size_t still_size[STILL_KINDS] = { sizeof(QuadInst), sizeof(TriInst), sizeof(ImageInst), sizeof(StrokeInst), sizeof(GlyphInst), sizeof(GlyphInst) };

static uint32_t still_clip(StillKind kind, const void *item) {
    switch (kind) {
        case STILL_QUAD: { uint32_t flags = ((const QuadInst *)item)->flags; return flags & 32u ? flags >> 16 : UINT32_MAX; }
        case STILL_IMAGE: { uint32_t flags = ((const ImageInst *)item)->flags; return flags & 32u ? flags >> 16 : UINT32_MAX; }
        case STILL_TRI: return ((const TriInst *)item)->meta[0];
        case STILL_STROKE: return ((const StrokeInst *)item)->meta[0];
        default: return ((const GlyphInst *)item)->clip_ix;
    }
}

static uint32_t still_band(StillKind kind, const StillList *l, uint32_t i) {
    const void *item = l->items + (size_t)i * still_size[kind];
    switch (kind) {
        case STILL_QUAD: return ui_draw_band(((const QuadInst *)item)->flags);
        case STILL_IMAGE: return ui_draw_band(((const ImageInst *)item)->flags);
        case STILL_TRI: return ui_tri_band(item);
        case STILL_STROKE: return ui_stroke_band(item);
        default: break;
    }
    if (!l->max_band) return 0u;
    // Where the item lies in the whole list of the slot, which is how the bands count.
    const uint8_t *all = kind == STILL_ICON ? l->slot->icons.items : l->slot->glyphs.items;
    uint32_t at = (uint32_t)((size_t)((const uint8_t *)item - all) / sizeof(GlyphInst));
    // Only the bands of the mask have been counted in this frame.
    for (uint32_t b = ui_band_mask_next(l->mask, 0u); b <= l->max_band; b = ui_band_mask_next(l->mask, b + 1u)) if (at >= l->bands->start[b] && at - l->bands->start[b] < l->bands->count[b]) return b;
    return l->max_band;
}

static StillList still_list(const UiLastFrame *f, const InstanceSlot *s, StillKind kind, uint32_t layer) {
    const UiLayerBands *bands = layer ? &s->ov_bands : &s->base_bands;
    uint32_t from = 0u, n = 0u;
    const InstanceBuffer *of = NULL;
    switch (kind) {
        case STILL_QUAD: of = &s->quads; from = layer ? f->ov_q_start : 0u; n = layer ? f->ov_q_count : f->base_q_end; break;
        case STILL_TRI: of = &s->tris; from = layer ? f->base_t_count : 0u; n = layer ? f->ov_t_count : f->base_t_count; break;
        case STILL_IMAGE: of = &s->images; from = layer ? f->base_i_count : 0u; n = layer ? f->ov_i_count : f->base_i_count; break;
        case STILL_STROKE: of = &s->strokes; from = layer ? f->ov_s_start : 0u; n = layer ? f->ov_s_count : f->base_s_count; break;
        case STILL_ICON: of = &s->icons; from = layer ? f->ov_ic_start : 0u; n = layer ? f->ov_ic_count : f->base_ic_count; break;
        default: of = &s->glyphs; from = layer ? f->ov_g_start : 0u; n = layer ? f->ov_g_count : f->base_g_count; break;
    }
    if (!of->items) n = 0u;
    return (StillList){ n ? (const uint8_t *)of->items + (size_t)from * still_size[kind] : NULL, s, kind == STILL_ICON ? &bands->icons : &bands->glyphs, layer ? f->ov_band_mask : f->base_band_mask, layer ? f->ov_max_band : f->base_max_band, n };
}

static bool still_one(StillKind kind, const StillList *a, const StillList *b, uint32_t i, uint32_t j) {
    size_t size = still_size[kind];
    const uint8_t *x = a->items + (size_t)i * size, *y = b->items + (size_t)j * size;
    if (memcmp(x, y, size)) return false;
    // Which atlas a letter is in stands beside the list.
    if (kind == STILL_GLYPH) {
        const InstanceBuffer *g = &a->slot->glyphs, *h = &b->slot->glyphs;
        if (glyph_textures(g)[(const GlyphInst *)x - (const GlyphInst *)g->items] != glyph_textures(h)[(const GlyphInst *)y - (const GlyphInst *)h->items]) return false;
    }
    uint32_t clip = still_clip(kind, x);
    if (clip >= a->slot->clips.capacity || clip >= b->slot->clips.capacity) return true;
    return !memcmp((const ClipRect *)a->slot->clips.items + clip, (const ClipRect *)b->slot->clips.items + clip, sizeof(ClipRect));
}

// The cut from which on `f` is as `was`, and whether a picture of it is worth it. `halt` and `door_layer` say where the
// last door is. NOT_STILL where not even the last band is.
static uint32_t still_from(const UiMetal *m, const UiLastFrame *f, const UiLastFrame *was, const uint32_t *halt, uint32_t door_layer, bool *worth) {
    const InstanceSlot *now = &m->slots[f->ri], *old = &m->slots[was->ri];
    uint32_t old_layer = 0u, old_halt = after_doors(was, old->images.items, &old_layer);
    uint32_t door = DRAW_KEY(door_layer, ui_draw_band(((const ImageInst *)now->images.items)[*halt - 1u].flags));
    if (!old_halt || old_layer != door_layer || door != DRAW_KEY(old_layer, ui_draw_band(((const ImageInst *)old->images.items)[old_halt - 1u].flags))) return NOT_STILL;
    // The highest key with something that changed, plus one; and whether any of it lies behind the door in the door's own band.
    uint32_t cut = door;
    bool behind = false;
    for (uint32_t layer = 0; layer < 2u; layer++) for (StillKind kind = 0; kind < STILL_KINDS; kind++) {
        StillList a = still_list(f, now, kind, layer), b = still_list(was, old, kind, layer);
        uint32_t i = a.n, j = b.n;
        while (i && j && still_one(kind, &a, &b, i - 1u, j - 1u)) { i--; j--; }
        for (uint32_t side = 0; side < 2u; side++) {
            uint32_t left = side ? j : i;
            if (!left) continue;
            uint32_t key = DRAW_KEY(layer, still_band(kind, side ? &b : &a, left - 1u));
            if (key > cut) cut = key;
            if (key != door) continue;
            uint32_t at = kind == STILL_IMAGE ? left + (layer ? (side ? was : f)->base_i_count : 0u) : 0u;
            if (kind == STILL_IMAGE ? at > (side ? old_halt : *halt) : kind >= STILL_STROKE) behind = true;
        }
    }
    if (cut == door && !behind) cut = 0u;
    else {
        cut++;
        if (!(cut >> 16) && (cut & 0xFFFFu) > f->base_max_band) cut = DRAW_KEY(1u, 0u);
        if (cut >> 16 && (cut & 0xFFFFu) > f->ov_max_band) return NOT_STILL;
    }
    uint32_t many = 0u;
    for (uint32_t layer = 0; layer < 2u && many < KEPT_WORTH; layer++) for (StillKind kind = 0; kind <= STILL_STROKE; kind++) {
        StillList a = still_list(f, now, kind, layer);
        for (uint32_t i = a.n; i && many < KEPT_WORTH && DRAW_KEY(layer, still_band(kind, &a, i - 1u)) >= (cut ? cut : door + 1u); i--) many++;
    }
    *worth = many >= KEPT_WORTH;
    return cut;
}
