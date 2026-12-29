// Text that only moved is not set again. Part of metal_mac.m.
//
// The glyphs a run came to are kept as they are relative to it: its words, size, face, box width and height. The next
// frame that has the same run takes them as they are, moved by how far the run moved, so a scrolling screen costs a
// copy instead of a walk over every line and glyph. A run keeps its glyphs while it moves by whole pixels sideways
// and by anything up or down, as each baseline is rounded to its pixel again; otherwise it is set anew, and kept
// again only once it rests.

#define MEMO_SLOTS 2048u          // A power of two.
#define MEMO_PROBES 4u
#define MEMO_GLYPHS 32768u        // Kept at once; when they are used up, all of it starts over.
#define MEMO_BYTES (192u * 1024u) // The words of the kept runs.
#define MEMO_RUN_MAX 2048u        // A run of more glyphs than this is set every time.

typedef struct {
    uint64_t hash;
    uint32_t text_at, text_len;
    uint32_t first, count;
    float w, h, x;    // The box when it was set; x is its left in pixels.
    float moved;      // Its left when it was last found between the pixels it was set for.
    uint16_t size_milli, word, lines;
    uint8_t face, align;
    bool used;
} MemoRun;

typedef struct GlyphMemo {
    MemoRun runs[MEMO_SLOTS];
    GlyphInst glyph[MEMO_GLYPHS];
    double baseline[MEMO_GLYPHS]; // Where the glyph's baseline is below the run's top, in pixels, not rounded.
    float above[MEMO_GLYPHS];     // From the baseline's pixel to the glyph's top.
    uint16_t texture[MEMO_GLYPHS];
    uint8_t text[MEMO_BYTES];
    uint32_t glyphs, bytes, seen;
    float recording[MEMO_RUN_MAX]; // The baselines of the run being set now.
} GlyphMemo;

// What tells two runs apart.
typedef struct {
    uint64_t hash;
    const uint8_t *text;
    uint32_t len;
    uint16_t size_milli, word, lines;
    uint8_t face, align;
    float w, h;
} MemoKey;

static inline bool memo_usable(const UiMetal *m) {
    return !m->glyph_budget_short && !m->glyph_stage_short && !m->atlas_overflowed;
}

// The memo of this frame, emptied when the atlas grew or a face changed since it was filled.
static GlyphMemo *glyph_memo(UiMetal *m) {
    if (!m->memo) m->memo = calloc(1, sizeof(GlyphMemo));
    GlyphMemo *g = m->memo;
    if (!g) return NULL;
    uint32_t now = atomic_load_explicit(&m->memo_stale, memory_order_acquire);
    if (g->seen != now) {
        memset(g->runs, 0, sizeof(g->runs));
        g->glyphs = 0; g->bytes = 0; g->seen = now;
    }
    return g;
}

static MemoKey memo_key(const TextRun *tr, const uint8_t *text) {
    MemoKey k = {
        .text = text, .len = run_bytes(tr), .size_milli = tr->size_milli, .word = run_word(tr), .lines = tr->lines,
        .face = tr->face, .align = (uint8_t)(tr->align & (0x03u | UI_RUN_TRIM_CAP)), .w = tr->rect[2], .h = tr->rect[3],
    };
    uint64_t h = fnv1a_bytes(text, k.len);
    uint32_t w_bits, h_bits;
    memcpy(&w_bits, &k.w, 4); memcpy(&h_bits, &k.h, 4);
    h = (h ^ ((uint64_t)w_bits << 32 | h_bits)) * 1099511628211uLL;
    h = (h ^ ((uint64_t)k.size_milli << 48 | (uint64_t)k.word << 32 | (uint64_t)k.lines << 16 | (uint64_t)k.face << 8 | k.align)) * 1099511628211uLL;
    k.hash = h;
    return k;
}

static MemoRun *memo_find(GlyphMemo *g, const MemoKey *k) {
    for (uint32_t p = 0; p < MEMO_PROBES; p++) {
        MemoRun *r = &g->runs[(k->hash + p) & (MEMO_SLOTS - 1u)];
        if (!r->used) return NULL;
        if (r->hash == k->hash && r->text_len == k->len && r->w == k->w && r->h == k->h && r->size_milli == k->size_milli &&
            r->word == k->word && r->lines == k->lines && r->face == k->face && r->align == k->align &&
            memcmp(g->text + r->text_at, k->text, k->len) == 0) return r;
    }
    return NULL;
}

typedef enum { MEMO_DONE, MEMO_KEEP, MEMO_PASS } MemoFate;

// Puts the kept glyphs of this run where it is now (MEMO_DONE), or says that it has to be set, and whether to keep
// what comes of it.
static MemoFate glyph_memo_replay(UiMetal *m, const MemoKey *k, const TextRun *tr, const _Float16 col[4],
                                  InstanceBuffer *out, uint32_t *out_count) {
    GlyphMemo *g = glyph_memo(m);
    if (!g) return MEMO_PASS;
    MemoRun *r = memo_find(g, k);
    if (!r) return MEMO_KEEP;
    double x = (double)tr->rect[0] * m->scale, y = (double)tr->rect[1] * m->scale;
    float dx = (float)(x - (double)r->x);
    float whole = roundf(dx);
    if (fabsf(dx - whole) > 0.002f) {
        // On its way, nothing set now would be of use. At the same place twice, it has come to rest.
        if (r->moved == (float)x) return MEMO_KEEP;
        r->moved = (float)x;
        return MEMO_PASS;
    }
    while (*out_count + r->count > out->capacity) if (!grow_glyphs(m, out)) return MEMO_PASS;
    GlyphInst *to = (GlyphInst *)out->items + *out_count;
    memcpy(to, g->glyph + r->first, r->count * sizeof(GlyphInst));
    memcpy(glyph_textures(out) + *out_count, g->texture + r->first, r->count * sizeof(uint16_t));
    for (uint32_t i = 0; i < r->count; i++) {
        to[i].pos[0] += whole;
        to[i].pos[1] = roundf((float)(y + g->baseline[r->first + i])) + g->above[r->first + i];
        memcpy(&to[i].color, col, sizeof(to[i].color));
    }
    *out_count += r->count;
    return MEMO_DONE;
}

// From here to `glyph_memo_keep`, emit_glyph_inst notes each glyph's baseline.
static void glyph_memo_record(UiMetal *m, uint32_t from) {
    GlyphMemo *g = glyph_memo(m);
    m->memo_baselines = NULL;
    if (!g || !memo_usable(m)) return;
    m->memo_from = from;
    m->memo_baselines = g->recording;
}

// Keeps what the run came to, unless some of it is missing: a glyph the frame had no time or room for.
static void glyph_memo_keep(UiMetal *m, const MemoKey *k, const TextRun *tr, const InstanceBuffer *out, uint32_t end) {
    if (!m->memo_baselines) return;
    m->memo_baselines = NULL;
    GlyphMemo *g = m->memo;
    uint32_t from = m->memo_from, n = end - from;
    if (!memo_usable(m) || n > MEMO_RUN_MAX || k->len > MEMO_BYTES / 4u) return;
    if (g->glyphs + n > MEMO_GLYPHS || g->bytes + k->len > MEMO_BYTES) {
        memset(g->runs, 0, sizeof(g->runs));
        g->glyphs = 0; g->bytes = 0;
    }
    MemoRun *r = memo_find(g, k);
    for (uint32_t p = 0; !r && p < MEMO_PROBES; p++) {
        MemoRun *free_one = &g->runs[(k->hash + p) & (MEMO_SLOTS - 1u)];
        if (!free_one->used) r = free_one;
    }
    if (!r) r = &g->runs[k->hash & (MEMO_SLOTS - 1u)];
    double y = (double)tr->rect[1] * m->scale;
    const GlyphInst *gs = (const GlyphInst *)out->items + from;
    memcpy(g->glyph + g->glyphs, gs, n * sizeof(GlyphInst));
    memcpy(g->texture + g->glyphs, glyph_textures(out) + from, n * sizeof(uint16_t));
    for (uint32_t i = 0; i < n; i++) {
        g->baseline[g->glyphs + i] = (double)g->recording[i] - y;
        g->above[g->glyphs + i] = gs[i].pos[1] - roundf(g->recording[i]);
    }
    memcpy(g->text + g->bytes, k->text, k->len);
    *r = (MemoRun){
        .hash = k->hash, .text_at = g->bytes, .text_len = k->len, .first = g->glyphs, .count = n,
        .w = k->w, .h = k->h, .x = (float)((double)tr->rect[0] * m->scale),
        .size_milli = k->size_milli, .word = k->word, .lines = k->lines, .face = k->face, .align = k->align, .used = true,
    };
    g->glyphs += n;
    g->bytes += k->len;
}
