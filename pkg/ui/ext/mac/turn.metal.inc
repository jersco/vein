// View.turn. Something turned names two entries of the clip table (gpu/turned.blood): its own clip, in its own
// coordinates and marked by a first radius below zero (-1 - radius), then the turn (c, s, tx, ty) and the slot of
// what cuts it from outside, -1 for nothing. Vertices are turned onto the screen; a pixel is turned back before any
// shape is computed, so every edge stays as smooth as upright.
static inline float clip_coverage(ClipRect cr, float2 pt, float aa);
static inline float sdf_rrect(float2 p, float2 half_size, float r, bool squircle);
static inline float quad_corner_radius(float2 p, half4 radii);

static inline bool is_turned(device const ClipRect *clips, uint slot) {
    return slot < 16383u && clips[slot].radii.x < 0.0f;
}

// Where the point `p` of the thing in `slot` is on screen; `p` itself when it is not turned.
static inline float2 turned_at(device const ClipRect *clips, uint slot, float2 p) {
    if (!is_turned(clips, slot)) return p;
    float4 t = clips[slot + 1u].rect;
    return float2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}

static inline float2 turned_back(float4 t, float2 p) {
    float2 d = p - t.zw;
    return float2(t.x * d.x + t.y * d.y, t.x * d.y - t.y * d.x);
}

// A clip seen in its own turned coordinates: soft on every edge, straight ones too.
static inline float turned_box(ClipRect cr, float2 p, float aa) {
    float4 c = cr.rect;
    if (!any(c != 0.0f)) return 1.0f;
    if (!(c.z > 0.0f && c.w > 0.0f)) return 0.0f;
    float2 half_size = c.zw * 0.5f, at = p - c.xy - half_size;
    float d = sdf_rrect(at, half_size, quad_corner_radius(at, half4(max(cr.radii, float4(0.0f)))), false);
    return clamp(0.5f - d / (2.0f * aa), 0.0f, 1.0f);
}

// How much of the screen point `pt` the turned thing in `slot` may paint; `pt` becomes the point in its coordinates.
static inline float turned_clip(device const ClipRect *clips, uint slot, thread float2 &pt, float aa) {
    float2 screen = pt;
    ClipRect own = clips[slot], turn = clips[slot + 1u];
    pt = turned_back(turn.rect, screen);
    own.radii.x = -1.0f - own.radii.x;
    float cov = turned_box(own, pt, aa);
    float next = turn.radii.x;
    // What cuts it from outside: upright on screen, or itself turned.
    for (int i = 0; i < 4 && next >= 0.0f && next < 16383.0f; i++) {
        uint n = uint(next);
        ClipRect cut = clips[n];
        if (cut.radii.x < 0.0f) {
            ClipRect by = clips[n + 1u];
            cut.radii.x = -1.0f - cut.radii.x;
            cov *= turned_box(cut, turned_back(by.rect, screen), aa);
            next = by.radii.x;
        } else {
            cov *= clip_coverage(cut, screen, aa);
            next = -1.0f;
        }
    }
    return cov;
}
