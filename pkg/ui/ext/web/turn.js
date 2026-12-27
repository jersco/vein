// View.turn in GLSL, for shaders.js; mac/turn.metal.inc in Metal. Something turned names two slots of the clip table:
// its own box in its own coordinates, marked by a first radius below zero (-1 - radius), then the turn (c, s, tx, ty)
// and the slot of what cuts it from outside, -1 for nothing. Vertices are turned onto the screen; a pixel is turned back
// before any shape is computed, so every edge stays as smooth as upright.

// For vertex shaders, after clip_part.
export const turnVertex = `
flat out uint turn_slot;
void turn_by(uint slot) { turn_slot = slot < 16383u && clip_part(slot, 1).x < 0.0 ? slot : 0xFFFFFFFFu; }
vec2 turned(vec2 p) {
    if (turn_slot == 0xFFFFFFFFu) return p;
    vec4 t = clip_part(turn_slot + 1u, 0);
    return vec2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}
`

// For fragment shaders, after clip_coverage.
export const turnFragment = `
flat in uint turn_slot;
uniform sampler2D clips;
vec4 turn_texel(uint slot, int part) { return texelFetch(clips, ivec2(int(slot & 255u) * 2 + part, int(slot >> 8u)), 0); }
vec2 turn_back(vec4 t, vec2 p) { vec2 d = p - t.zw; return vec2(t.x * d.x + t.y * d.y, t.x * d.y - t.y * d.x); }
// A clip seen in its own turned coordinates: soft on every edge, straight ones too.
float turn_box(vec4 c, vec4 radii, vec2 p, float aa) {
    if (c == vec4(0.0)) return 1.0;
    if (!(c.z > 0.0 && c.w > 0.0)) return 0.0;
    vec2 h = c.zw * 0.5, at = p - c.xy - h, pair = at.x > 0.0 ? radii.yz : radii.xw;
    float rad = min(max(at.y > 0.0 ? pair.y : pair.x, 0.0), min(h.x, h.y));
    vec2 q = abs(at) - (h - vec2(rad));
    return clamp(0.5 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad) / (2.0 * aa), 0.0, 1.0);
}
// How much of the pixel the clips let through. For something turned, pt becomes the point in its own coordinates.
float turn_cover(vec4 c, vec4 radii, inout vec2 pt, float aa) {
    if (turn_slot == 0xFFFFFFFFu) return clip_coverage(c, radii, pt, aa);
    vec2 screen = pt;
    pt = turn_back(turn_texel(turn_slot + 1u, 0), screen);
    radii.x = -1.0 - radii.x;
    float cover = turn_box(c, radii, pt, aa), next = turn_texel(turn_slot + 1u, 1).x;
    // What cuts it from outside: upright on screen, or itself turned.
    for (int i = 0; i < 4 && next >= 0.0 && next < 16383.0; i++) {
        uint n = uint(next);
        vec4 cut = turn_texel(n, 0), corners = turn_texel(n, 1);
        if (corners.x < 0.0) {
            corners.x = -1.0 - corners.x;
            cover *= turn_box(cut, corners, turn_back(turn_texel(n + 1u, 0), screen), aa);
            next = turn_texel(n + 1u, 1).x;
        } else {
            cover *= clip_coverage(cut, corners, screen, aa);
            next = -1.0;
        }
    }
    return cover;
}
`
