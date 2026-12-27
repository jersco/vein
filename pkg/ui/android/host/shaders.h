// Made by make-shaders.mjs from ../web/shaders.js. Do not edit.
#pragma once
struct ShaderSource { const char *name, *vertex, *fragment; };
static const ShaderSource SHADERS[] = {
{ "glyph", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
#ifdef VULKAN
void put(vec2 pt) {
    vec2 p = pt / max(view, vec2(1.0)) * 2.0 - 1.0;
    if (rotation == 1) p = vec2(-p.y, p.x); else if (rotation == 2) p = -p; else if (rotation == 3) p = vec2(p.y, -p.x);
    gl_Position = vec4(p, 0.0, 1.0);
}
#else
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, -1.0), 0.0, 1.0); }
#endif
vec2 corner() { int i = VERTEX_INDEX; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
vec4 clip_part(uint slot, int part) { return texelFetch(clips, ivec2(int(slot & 255u) * 2 + part, int(slot >> 8u)), 0); }

flat out uint turn_slot;
void turn_by(uint slot) { turn_slot = slot < 16383u && clip_part(slot, 1).x < 0.0 ? slot : 0xFFFFFFFFu; }
vec2 turned(vec2 p) {
    if (turn_slot == 0xFFFFFFFFu) return p;
    vec4 t = clip_part(turn_slot + 1u, 0);
    return vec2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}

flat out vec4 clip, round;
void clip_by(uint slot) {
    clip = vec4(0.0); round = vec4(0.0); turn_slot = 0xFFFFFFFFu;
    if (slot < 16384u) { clip = clip_part(slot, 0); round = clip_part(slot, 1); turn_by(slot); }
}

layout(location=0) in vec4 i_rect; layout(location=1) in vec4 i_uv; layout(location=2) in vec4 i_tone; layout(location=3) in uvec4 i_how;
flat out vec4 tone, box; flat out uvec2 how; out vec2 uv;
void main() {
    tone = i_tone; box = i_uv; how = i_how.yz;
    clip_by(i_how.x);
    vec2 grow = i_uv.zw / max(i_rect.zw, vec2(1e-3)), at = corner() * (i_rect.zw + 2.0) - 1.0;
    uv = i_uv.xy + at * grow;
    put(turned((i_rect.xy + at) / scale));
})glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
#ifdef VULKAN
vec2 pixel() {
    vec2 at = gl_FragCoord.xy;  // in the picture as it lies, which may be turned; upright is its size the right way up
    return rotation == 1 ? vec2(at.y, upright.y - at.x) : rotation == 2 ? upright - at : rotation == 3 ? vec2(upright.x - at.y, at.x) : at;
}
#else
vec2 pixel() { return vec2(gl_FragCoord.x, flip - gl_FragCoord.y); }
#endif
vec2 place() { return pixel() / max(scale, 1e-4); }

float clip_coverage(vec4 c, vec4 radii, vec2 pt, float aa) {
    if (c == vec4(0.0)) return 1.0;
    float x0 = c.x, y0 = c.y, x1 = c.x + c.z, y1 = c.y + c.w;
    if (!(c.z > 0.0 && c.w > 0.0 && c.z < 1e9 && c.w < 1e9) || !(pt.x >= x0 && pt.x <= x1 && pt.y >= y0 && pt.y <= y1)) return 0.0;
    vec4 r = mix(vec4(0.0), radii, vec4(greaterThan(radii, vec4(0.01))) * vec4(lessThan(radii, vec4(1e9))));
    if (max(max(r.x, r.y), max(r.z, r.w)) <= 0.01) return pt.x < x1 && pt.y < y1 ? 1.0 : 0.0;
    vec2 q = vec2(max(x0 - pt.x, pt.x - x1), max(y0 - pt.y, pt.y - y1));
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
    if (r.x > 0.0 && pt.x < x0 + r.x && pt.y < y0 + r.x) d = max(d, length(pt - vec2(x0 + r.x, y0 + r.x)) - r.x);
    if (r.y > 0.0 && pt.x > x1 - r.y && pt.y < y0 + r.y) d = max(d, length(pt - vec2(x1 - r.y, y0 + r.y)) - r.y);
    if (r.z > 0.0 && pt.x > x1 - r.z && pt.y > y1 - r.z) d = max(d, length(pt - vec2(x1 - r.z, y1 - r.z)) - r.z);
    if (r.w > 0.0 && pt.x < x0 + r.w && pt.y > y1 - r.w) d = max(d, length(pt - vec2(x0 + r.w, y1 - r.w)) - r.w);
    return sat(0.5 - d / (2.0 * aa));
}

float dither() { return (fract(52.9829189 * fract(dot(pixel(), vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0; }
// Noise against bands in a color ramp, as strong as half a step of the 8 bits it is stored in.
vec4 dithered(vec4 c) { return vec4(max(c.rgb + dither() * c.a, vec3(0.0)), c.a); }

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

uniform sampler2D masks, colors;
flat in vec4 clip, round, tone, box; flat in uvec2 how; in vec2 uv;
float mask(ivec2 t) { return any(lessThan(t, ivec2(0))) || any(greaterThanEqual(t, ivec2(box.zw))) ? 0.0 : texelFetch(masks, ivec2(box.xy) + t, 0).r; }
vec4 color(ivec2 t) { return any(lessThan(t, ivec2(0))) || any(greaterThanEqual(t, ivec2(box.zw))) ? vec4(0.0) : texelFetch(colors, ivec2(box.xy) + t, 0); }
void main() {
    vec2 pt = place(), t = uv - box.xy - 0.5, f = fract(t);
    float cov = turn_cover(clip, round, pt, half_px);
    if (cov <= 0.0005) discard;
    if (how.y != 0u) cov *= sat(min(pt.y - clip.y, clip.y + clip.w - pt.y) * (64.0 / float(how.y)));
    ivec2 i = ivec2(floor(t));
    // On whole pixels the bitmap is copied as it is.
    f = mix(f, vec2(0.0), lessThan(f, vec2(0.002)));
    if (f.x > 0.998) { f.x = 0.0; i.x++; }
    if (f.y > 0.998) { f.y = 0.0; i.y++; }
    if (how.x == 2u) {
        vec4 c = mix(mix(color(i), color(i + ivec2(1, 0)), f.x), mix(color(i + ivec2(0, 1)), color(i + 1), f.x), f.y);
        if (c.a <= 0.002) discard;
        ink = c * (cov * tone.a);
        return;
    }
    float a = mix(mix(mask(i), mask(i + ivec2(1, 0)), f.x), mix(mask(i + ivec2(0, 1)), mask(i + 1), f.x), f.y);
    if (a <= 0.002) discard;
    ink = tone * (a * cov);
    if (ink.a <= 0.0005) discard;
})glsl" },
{ "image", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
#ifdef VULKAN
void put(vec2 pt) {
    vec2 p = pt / max(view, vec2(1.0)) * 2.0 - 1.0;
    if (rotation == 1) p = vec2(-p.y, p.x); else if (rotation == 2) p = -p; else if (rotation == 3) p = vec2(p.y, -p.x);
    gl_Position = vec4(p, 0.0, 1.0);
}
#else
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, -1.0), 0.0, 1.0); }
#endif
vec2 corner() { int i = VERTEX_INDEX; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
vec4 clip_part(uint slot, int part) { return texelFetch(clips, ivec2(int(slot & 255u) * 2 + part, int(slot >> 8u)), 0); }

flat out uint turn_slot;
void turn_by(uint slot) { turn_slot = slot < 16383u && clip_part(slot, 1).x < 0.0 ? slot : 0xFFFFFFFFu; }
vec2 turned(vec2 p) {
    if (turn_slot == 0xFFFFFFFFu) return p;
    vec4 t = clip_part(turn_slot + 1u, 0);
    return vec2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}

flat out vec4 clip, round;
void clip_by(uint slot) {
    clip = vec4(0.0); round = vec4(0.0); turn_slot = 0xFFFFFFFFu;
    if (slot < 16384u) { clip = clip_part(slot, 0); round = clip_part(slot, 1); turn_by(slot); }
}

layout(location=0) in vec4 i_rect; layout(location=1) in vec4 i_clip; layout(location=2) in vec4 i_uv; layout(location=3) in vec4 i_tint; layout(location=4) in uvec2 i_meta;
uniform highp sampler2D picture;
flat out vec4 tint, area, span; out vec2 uv;
void main() {
    tint = i_tint;
    if ((i_meta.y & 32u) != 0u) clip_by(i_meta.y >> 16u); else { clip = min(i_clip, vec4(9e8)); round = vec4(0.0); turn_slot = 0xFFFFFFFFu; }
    vec2 o = corner();
    area = i_rect; span = i_uv;
    // Turned, the edges are softened in the fragment shader and want a point of room around them.
    if (turn_slot != 0xFFFFFFFFu) o = (o * (i_rect.zw + 2.0) - 1.0) / max(i_rect.zw, vec2(1e-3));
    uv = mix(i_uv.xy, i_uv.zw, o);
    // A picture as large as its place, such as a text view's, goes onto whole pixels and stays sharp.
    vec2 size = vec2(textureSize(picture, 0)), at = i_rect.xy, wide = i_rect.zw;
    if (turn_slot == 0xFFFFFFFFu && all(lessThan(abs(wide * scale - size), vec2(1.0))) && i_uv == vec4(0.0, 0.0, 1.0, 1.0)) { at = floor(at * scale + 0.5) / scale; wide = size / scale; }
    put(turned(at + o * wide));
})glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
#ifdef VULKAN
vec2 pixel() {
    vec2 at = gl_FragCoord.xy;  // in the picture as it lies, which may be turned; upright is its size the right way up
    return rotation == 1 ? vec2(at.y, upright.y - at.x) : rotation == 2 ? upright - at : rotation == 3 ? vec2(upright.x - at.y, at.x) : at;
}
#else
vec2 pixel() { return vec2(gl_FragCoord.x, flip - gl_FragCoord.y); }
#endif
vec2 place() { return pixel() / max(scale, 1e-4); }

float clip_coverage(vec4 c, vec4 radii, vec2 pt, float aa) {
    if (c == vec4(0.0)) return 1.0;
    float x0 = c.x, y0 = c.y, x1 = c.x + c.z, y1 = c.y + c.w;
    if (!(c.z > 0.0 && c.w > 0.0 && c.z < 1e9 && c.w < 1e9) || !(pt.x >= x0 && pt.x <= x1 && pt.y >= y0 && pt.y <= y1)) return 0.0;
    vec4 r = mix(vec4(0.0), radii, vec4(greaterThan(radii, vec4(0.01))) * vec4(lessThan(radii, vec4(1e9))));
    if (max(max(r.x, r.y), max(r.z, r.w)) <= 0.01) return pt.x < x1 && pt.y < y1 ? 1.0 : 0.0;
    vec2 q = vec2(max(x0 - pt.x, pt.x - x1), max(y0 - pt.y, pt.y - y1));
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
    if (r.x > 0.0 && pt.x < x0 + r.x && pt.y < y0 + r.x) d = max(d, length(pt - vec2(x0 + r.x, y0 + r.x)) - r.x);
    if (r.y > 0.0 && pt.x > x1 - r.y && pt.y < y0 + r.y) d = max(d, length(pt - vec2(x1 - r.y, y0 + r.y)) - r.y);
    if (r.z > 0.0 && pt.x > x1 - r.z && pt.y > y1 - r.z) d = max(d, length(pt - vec2(x1 - r.z, y1 - r.z)) - r.z);
    if (r.w > 0.0 && pt.x < x0 + r.w && pt.y > y1 - r.w) d = max(d, length(pt - vec2(x0 + r.w, y1 - r.w)) - r.w);
    return sat(0.5 - d / (2.0 * aa));
}

float dither() { return (fract(52.9829189 * fract(dot(pixel(), vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0; }
// Noise against bands in a color ramp, as strong as half a step of the 8 bits it is stored in.
vec4 dithered(vec4 c) { return vec4(max(c.rgb + dither() * c.a, vec3(0.0)), c.a); }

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

uniform highp sampler2D picture;
flat in vec4 clip, round, tint, area, span; in vec2 uv;
void main() {
    vec2 pt = place(), from = uv;
    float cover = turn_cover(clip, round, pt, half_px);
    if (turn_slot != 0xFFFFFFFFu) { cover *= turn_box(area, vec4(0.0), pt, half_px); from = clamp(uv, min(span.xy, span.zw), max(span.xy, span.zw)); }
    vec4 c = texture(picture, from);
    ink = vec4(c.rgb * c.a, c.a) * tint * cover;
    if (ink.a <= 0.0005) discard;
})glsl" },
{ "inside", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
#ifdef VULKAN
void put(vec2 pt) {
    vec2 p = pt / max(view, vec2(1.0)) * 2.0 - 1.0;
    if (rotation == 1) p = vec2(-p.y, p.x); else if (rotation == 2) p = -p; else if (rotation == 3) p = vec2(p.y, -p.x);
    gl_Position = vec4(p, 0.0, 1.0);
}
#else
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, -1.0), 0.0, 1.0); }
#endif
vec2 corner() { int i = VERTEX_INDEX; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
vec4 clip_part(uint slot, int part) { return texelFetch(clips, ivec2(int(slot & 255u) * 2 + part, int(slot >> 8u)), 0); }

flat out uint turn_slot;
void turn_by(uint slot) { turn_slot = slot < 16383u && clip_part(slot, 1).x < 0.0 ? slot : 0xFFFFFFFFu; }
vec2 turned(vec2 p) {
    if (turn_slot == 0xFFFFFFFFu) return p;
    vec4 t = clip_part(turn_slot + 1u, 0);
    return vec2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}

layout(location=0) in vec4 i_rect; layout(location=1) in vec4 i_clip; layout(location=2) in uvec2 i_kind;
layout(location=3) in vec4 i_radii; layout(location=4) in vec4 i_border; layout(location=5) in vec4 i_fill;
layout(location=6) in vec4 i_second; layout(location=7) in vec4 i_shadow;
flat out vec4 rect, clip, round, radii, border, fill, second, shadow; flat out uvec2 kind;
void main() {
    rect = i_rect; radii = i_radii; border = i_border; fill = i_fill; second = i_second; shadow = i_shadow;
    kind = uvec2(i_kind.x & 255u, i_kind.y);
    round = vec4(0.0); clip = min(i_clip, vec4(9e8)); turn_slot = 0xFFFFFFFFu;
    if ((i_kind.y & 32u) != 0u) { clip = clip_part(i_kind.y >> 16u, 0); round = clip_part(i_kind.y >> 16u, 1); turn_by(i_kind.y >> 16u); }
    float pad = kind.x == 0u && shadow.x > 0.01 && shadow.w > 0.001 ? shadow.x * 0.5 * clamp(sqrt(2.0 * log(max(250.0 * shadow.w, 1.0))), 1.0, 3.6) + abs(shadow.y) + 2.0 : 1.5;
    put(turned(rect.xy - pad + corner() * (rect.zw + 2.0 * pad)));
})glsl",
R"glsl(#version 300 es
precision highp float; flat in vec4 fill; out vec4 ink;
void main() { ink = fill; })glsl" },
{ "quad", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
#ifdef VULKAN
void put(vec2 pt) {
    vec2 p = pt / max(view, vec2(1.0)) * 2.0 - 1.0;
    if (rotation == 1) p = vec2(-p.y, p.x); else if (rotation == 2) p = -p; else if (rotation == 3) p = vec2(p.y, -p.x);
    gl_Position = vec4(p, 0.0, 1.0);
}
#else
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, -1.0), 0.0, 1.0); }
#endif
vec2 corner() { int i = VERTEX_INDEX; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
vec4 clip_part(uint slot, int part) { return texelFetch(clips, ivec2(int(slot & 255u) * 2 + part, int(slot >> 8u)), 0); }

flat out uint turn_slot;
void turn_by(uint slot) { turn_slot = slot < 16383u && clip_part(slot, 1).x < 0.0 ? slot : 0xFFFFFFFFu; }
vec2 turned(vec2 p) {
    if (turn_slot == 0xFFFFFFFFu) return p;
    vec4 t = clip_part(turn_slot + 1u, 0);
    return vec2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}

layout(location=0) in vec4 i_rect; layout(location=1) in vec4 i_clip; layout(location=2) in uvec2 i_kind;
layout(location=3) in vec4 i_radii; layout(location=4) in vec4 i_border; layout(location=5) in vec4 i_fill;
layout(location=6) in vec4 i_second; layout(location=7) in vec4 i_shadow;
flat out vec4 rect, clip, round, radii, border, fill, second, shadow; flat out uvec2 kind;
void main() {
    rect = i_rect; radii = i_radii; border = i_border; fill = i_fill; second = i_second; shadow = i_shadow;
    kind = uvec2(i_kind.x & 255u, i_kind.y);
    round = vec4(0.0); clip = min(i_clip, vec4(9e8)); turn_slot = 0xFFFFFFFFu;
    if ((i_kind.y & 32u) != 0u) { clip = clip_part(i_kind.y >> 16u, 0); round = clip_part(i_kind.y >> 16u, 1); turn_by(i_kind.y >> 16u); }
    float pad = kind.x == 0u && shadow.x > 0.01 && shadow.w > 0.001 ? shadow.x * 0.5 * clamp(sqrt(2.0 * log(max(250.0 * shadow.w, 1.0))), 1.0, 3.6) + abs(shadow.y) + 2.0 : 1.5;
    put(turned(rect.xy - pad + corner() * (rect.zw + 2.0 * pad)));
})glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
#ifdef VULKAN
vec2 pixel() {
    vec2 at = gl_FragCoord.xy;  // in the picture as it lies, which may be turned; upright is its size the right way up
    return rotation == 1 ? vec2(at.y, upright.y - at.x) : rotation == 2 ? upright - at : rotation == 3 ? vec2(upright.x - at.y, at.x) : at;
}
#else
vec2 pixel() { return vec2(gl_FragCoord.x, flip - gl_FragCoord.y); }
#endif
vec2 place() { return pixel() / max(scale, 1e-4); }

float clip_coverage(vec4 c, vec4 radii, vec2 pt, float aa) {
    if (c == vec4(0.0)) return 1.0;
    float x0 = c.x, y0 = c.y, x1 = c.x + c.z, y1 = c.y + c.w;
    if (!(c.z > 0.0 && c.w > 0.0 && c.z < 1e9 && c.w < 1e9) || !(pt.x >= x0 && pt.x <= x1 && pt.y >= y0 && pt.y <= y1)) return 0.0;
    vec4 r = mix(vec4(0.0), radii, vec4(greaterThan(radii, vec4(0.01))) * vec4(lessThan(radii, vec4(1e9))));
    if (max(max(r.x, r.y), max(r.z, r.w)) <= 0.01) return pt.x < x1 && pt.y < y1 ? 1.0 : 0.0;
    vec2 q = vec2(max(x0 - pt.x, pt.x - x1), max(y0 - pt.y, pt.y - y1));
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
    if (r.x > 0.0 && pt.x < x0 + r.x && pt.y < y0 + r.x) d = max(d, length(pt - vec2(x0 + r.x, y0 + r.x)) - r.x);
    if (r.y > 0.0 && pt.x > x1 - r.y && pt.y < y0 + r.y) d = max(d, length(pt - vec2(x1 - r.y, y0 + r.y)) - r.y);
    if (r.z > 0.0 && pt.x > x1 - r.z && pt.y > y1 - r.z) d = max(d, length(pt - vec2(x1 - r.z, y1 - r.z)) - r.z);
    if (r.w > 0.0 && pt.x < x0 + r.w && pt.y > y1 - r.w) d = max(d, length(pt - vec2(x0 + r.w, y1 - r.w)) - r.w);
    return sat(0.5 - d / (2.0 * aa));
}

float dither() { return (fract(52.9829189 * fract(dot(pixel(), vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0; }
// Noise against bands in a color ramp, as strong as half a step of the 8 bits it is stored in.
vec4 dithered(vec4 c) { return vec4(max(c.rgb + dither() * c.a, vec3(0.0)), c.a); }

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

float poly_erf(float x) {
    float a = abs(x), t = 1.0 / (1.0 + 0.3275911 * a);
    return sign(x) * (1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-a * a));
}
// A sharp box has the pixels whose middle is in it. One thinner than a pixel would sometimes have none, so it gets the
// first middle after its start: a hairline is one whole pixel wherever it lies.
bool within(float at, float start, float size) {
    if (at >= start && at < start + size) return true;
    return size > 0.0 && size * scale < 1.0 && at >= start && at < start + 1.0 / scale;
}
// The same within 0.0005 and without exp(), for a sum that needs many.
float quick_erf(float x) {
    float a = abs(x), d = 1.0 + a * (0.278393 + a * (0.230389 + a * (0.000972 + a * 0.078108)));
    d *= d;
    return sign(x) * (1.0 - 1.0 / (d * d));
}
// Gaussian shadow of a rounded box: exact across, and summed in six slices down where the corners reach. Six stay
// within 0.015 of the true blur for any radius and sigma, with no step where a corner begins.
float shadow_rounded_box(vec2 p, vec2 half_size, float r, float sigma, bool sharp) {
    float s = max(sigma * 0.5, 0.5), inv_s = 1.0 / (1.41421356 * s);
    vec2 qa = abs(p);
    if (sharp) {
        float gx = 0.5 * (poly_erf((half_size.x - qa.x) * inv_s) + poly_erf((half_size.x + qa.x) * inv_s));
        float gy = 0.5 * (poly_erf((half_size.y - qa.y) * inv_s) + poly_erf((half_size.y + qa.y) * inv_s));
        return sat(gx * gy);
    }
    float rad = clamp(r, 0.0, min(half_size.x, half_size.y));
    vec2 q = qa - (half_size - vec2(rad));
    // Further than the blur reaches from the corners a side is straight.
    if (q.y < -3.0 * s) return 0.5 * (poly_erf((half_size.x - qa.x) * inv_s) + poly_erf((half_size.x + qa.x) * inv_s));
    if (q.x < -3.0 * s) return 0.5 * (poly_erf((half_size.y - qa.y) * inv_s) + poly_erf((half_size.y + qa.y) * inv_s));
    float from = clamp(-3.0 * s, qa.y - half_size.y, qa.y + half_size.y);
    float slice = (clamp(3.0 * s, qa.y - half_size.y, qa.y + half_size.y) - from) / 6.0;
    float sum = 0.0;
    // The far side of anything but a small box is out of the blur's reach.
    bool wide = half_size.x - rad + qa.x > 3.0 * s;
    for (int i = 0; i < 6; i++) {
        float t = from + (float(i) + 0.5) * slice;
        float c = max(abs(qa.y - t) - (half_size.y - rad), 0.0);
        float across = half_size.x - rad + sqrt(max(rad * rad - c * c, 0.0));
        sum += exp(-t * t * inv_s * inv_s) * (quick_erf((across - qa.x) * inv_s) + (wide ? 1.0 : quick_erf((across + qa.x) * inv_s)));
    }
    return sat(sum * slice * 0.19947114 / s);
}
// Continuous corners the way iOS draws them: a circular arc, with a soft start half a radius before and after the
// point where it meets the straight edge. Where an edge has no room for that, as at the ends of a pill, it is an arc.
float sdf_rrect(vec2 p, vec2 half_size, float r, bool squircle) {
    float rad = min(r, min(half_size.x, half_size.y));
    vec2 q = abs(p) - (half_size - vec2(rad));
    float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - rad;
    if (squircle && rad > 1.5) {
        // Along the edge that is nearest, from where the arc begins.
        bool side = q.x > q.y;
        float along = side ? q.y : q.x, room = side ? half_size.y - rad : half_size.x - rad;
        float t = (along / rad - 0.09) / 0.55;
        float soft = max(1.0 - t * t, 0.0);
        d += 0.0168 * rad * soft * soft * sat(room / (0.53 * rad));
    }
    return d;
}
float corner_radius(vec2 p, vec4 radii) {
    vec2 pair = p.x > 0.0 ? radii.yz : radii.xw;
    return max(p.y > 0.0 ? pair.y : pair.x, 0.0);
}
float most(vec4 v) { return max(max(v.x, v.y), max(v.z, v.w)); }

flat in vec4 rect, clip, round, radii, border, fill, second, shadow; flat in uvec2 kind;
vec3 to_light(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, vec3(lessThanEqual(c, vec3(0.04045)))); }
vec3 from_light(vec3 c) { c = max(c, 0.0); return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, vec3(lessThanEqual(c, vec3(0.0031308)))); }
// Oklab, where a step looks as large in every color, and back.
vec3 to_lab(vec3 c) {
    c = to_light(c);
    vec3 l = pow(max(vec3(dot(c, vec3(0.4122214708, 0.5363325363, 0.0514459929)), dot(c, vec3(0.2119034982, 0.6806995451, 0.1073969566)), dot(c, vec3(0.0883024619, 0.2817188376, 0.6299787005))), 0.0), vec3(1.0 / 3.0));
    return vec3(dot(l, vec3(0.2104542553, 0.7936177850, -0.0040720468)), dot(l, vec3(1.9779984951, -2.4285922050, 0.4505937099)), dot(l, vec3(0.0259040371, 0.7827717662, -0.8086757660)));
}
vec3 from_lab(vec3 c) {
    vec3 l = vec3(dot(c, vec3(1.0, 0.3963377774, 0.2158037573)), dot(c, vec3(1.0, -0.1055613458, -0.0638541728)), dot(c, vec3(1.0, -0.0894841775, -1.2914855480)));
    l = l * l * l;
    return from_light(vec3(dot(l, vec3(4.0767416621, -3.3077115913, 0.2309699292)), dot(l, vec3(-1.2684380046, 2.6097574011, -0.3413193965)), dot(l, vec3(-0.0041960863, -0.7034186147, 1.7076147010))));
}
// A gradient at t, between two premultiplied colors. SwiftUI's go through Oklab: red to blue is purple on the way, not
// dull. Fading a color out needs none of that.
vec4 between(vec4 a, vec4 b, float t) {
    vec4 c = mix(a, b, t);
    if (c.a <= 0.0005 || all(lessThan(abs(a.rgb * b.a - b.rgb * a.a), vec3(0.002)))) return c;
    vec3 lab = mix(to_lab(a.rgb / max(a.a, 1e-4)) * a.a, to_lab(b.rgb / max(b.a, 1e-4)) * b.a, t) / c.a;
    return vec4(clamp(from_lab(lab), 0.0, 1.0) * c.a, c.a);
}
void main() {
    vec2 pt = place();
    float aa = half_px, clip_cov = turn_cover(clip, round, pt, aa);
    if (clip_cov <= 0.0005) discard;
    vec2 half_sz = rect.zw * 0.5, p = pt - (rect.xy + half_sz);
    float d = sdf_rrect(p, half_sz, corner_radius(p, radii), (kind.y & 1u) != 0u);
    bool sharp = most(radii) <= 0.01;
    float cov = sharp && turn_slot == 0xFFFFFFFFu ? (within(pt.x, rect.x, rect.z) && within(pt.y, rect.y, rect.w) ? 1.0 : 0.0) : sat(0.5 - d / (2.0 * aa));

    if (kind.x == 1u) {  // A hole for a view of the page. The blend mode takes the alpha away.
        float k = cov * clip_cov;
        if (k <= 0.0005) discard;
        ink = vec4(fill.rgb * k, k);
        return;
    }
    if (kind.x == 4u) {
        vec2 ur = p / max(half_sz, vec2(1e-4));
        float d2 = dot(ur, ur);
        if (d2 >= 1.0) discard;
        float sigma = shadow.x > 0.01 ? shadow.x : 0.45, k = 0.5 / (sigma * sigma), edge = exp(-k);
        vec4 c = fill * (sat((exp(-k * d2) - edge) / max(1.0 - edge, 1e-5)) * (1.0 - d2) * clip_cov);
        if (c.a <= 0.0005) discard;
        ink = dithered(c);
        return;
    }
    // 6 blurs what is behind it too, where soften.js lays it; here it is the gradient alone.
    if (kind.x == 5u || kind.x == 6u) {
        if (cov <= 0.0005) discard;
        float t = shadow.x > 0.5 ? sat((pt.y - rect.y) / max(rect.w, 1.0)) : sat((pt.x - rect.x) / max(rect.z, 1.0)), rim = 0.0;
        if (kind.x == 6u) {
            // The stronger end holds for a part of the box, then a smooth step.
            bool back = fill.a < second.a;
            float x = smoothstep(shadow.z, 1.0, back ? 1.0 - t : t);
            t = back ? 1.0 - x : x;
        } else if (shadow.z > 0.5) {
            // Eased: a smooth step of the square of the way from the stronger end, which holds there and goes out gently.
            bool back = fill.a < second.a;
            float x = back ? 1.0 - t : t;
            x = smoothstep(0.0, 1.0, x * x);
            t = back ? 1.0 - x : x;
        }
        if (kind.x == 5u && border.x > 0.01 && shadow.y > 0.001) rim = sat(shadow.y * sat(cov - sat(0.5 - (d + border.x) / (2.0 * aa))));
        vec4 c = (vec4(rim) + between(fill, second, t) * max(cov - rim, 0.0)) * clip_cov;
        if (c.a <= 0.0005) discard;
        ink = dithered(c);
        return;
    }
    vec4 c = vec4(0.0);
    // Under an opaque inside there is no shadow to see.
    bool shaded = shadow.x > 0.01 && shadow.w > 0.001 && !(fill.a >= 0.9999 && d + border.x < -aa);
    if (shaded) {
        vec2 sp = p - vec2(0.0, shadow.y);
        float s = max(shadow.x * 0.5, 0.5), tx = smoothstep(-s, s, sp.x), ty = smoothstep(-s, s, sp.y);
        float r = mix(mix(max(radii.x, 0.0), max(radii.y, 0.0), tx), mix(max(radii.w, 0.0), max(radii.z, 0.0), tx), ty);
        c.a = shadow_rounded_box(sp, half_sz, r, shadow.x, sharp) * shadow.w;
    }
    vec4 line = vec4(0.0);
    if (border.x > 0.01 && second.a > 0.001) line = second * sat(cov - sat(0.5 - (d + border.x) / (2.0 * aa)));
    // A border that fades away under the top edge.
    float reach = min(border.y, half_sz.y);
    if (reach > 0.0) line *= 1.0 - sat((p.y + half_sz.y) / reach);
    vec4 body = line + fill * max(cov - line.a, 0.0);
    c = (body + c * (1.0 - sat(body.a))) * clip_cov;
    if (c.a <= 0.0005) discard;
    ink = shaded && body.a < 1.0 ? dithered(c) : c;
})glsl" },
{ "stroke", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
#ifdef VULKAN
void put(vec2 pt) {
    vec2 p = pt / max(view, vec2(1.0)) * 2.0 - 1.0;
    if (rotation == 1) p = vec2(-p.y, p.x); else if (rotation == 2) p = -p; else if (rotation == 3) p = vec2(p.y, -p.x);
    gl_Position = vec4(p, 0.0, 1.0);
}
#else
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, -1.0), 0.0, 1.0); }
#endif
vec2 corner() { int i = VERTEX_INDEX; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
vec4 clip_part(uint slot, int part) { return texelFetch(clips, ivec2(int(slot & 255u) * 2 + part, int(slot >> 8u)), 0); }

flat out uint turn_slot;
void turn_by(uint slot) { turn_slot = slot < 16383u && clip_part(slot, 1).x < 0.0 ? slot : 0xFFFFFFFFu; }
vec2 turned(vec2 p) {
    if (turn_slot == 0xFFFFFFFFu) return p;
    vec4 t = clip_part(turn_slot + 1u, 0);
    return vec2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}

flat out vec4 clip, round;
void clip_by(uint slot) {
    clip = vec4(0.0); round = vec4(0.0); turn_slot = 0xFFFFFFFFu;
    if (slot < 16384u) { clip = clip_part(slot, 0); round = clip_part(slot, 1); turn_by(slot); }
}

layout(location=0) in vec4 i_ctrl; layout(location=1) in vec4 i_end; layout(location=2) in vec4 i_arc; layout(location=3) in vec4 i_ink; layout(location=4) in uvec4 i_meta;
flat out vec4 ctrl, end, arc, tone; flat out uvec3 meta;
void main() {
    ctrl = i_ctrl; end = i_end; arc = i_arc; tone = i_ink; meta = i_meta.yzw;
    clip_by(i_meta.x);
    float pad = end.z + 2.0;
    vec2 lo, hi;
    if (meta.z == 2u) {
        // Only the part of the circle that is drawn: its two ends, and every side of the circle it passes.
        float sweep = ctrl.w - ctrl.z, a = ctrl.z + sweep * arc.x, b = ctrl.z + sweep * arc.y, from = min(a, b), to = max(a, b);
        vec2 e0 = vec2(cos(from), sin(from)), e1 = vec2(cos(to), sin(to));
        lo = min(e0, e1); hi = max(e0, e1);
        for (int k = 0; k < 4; k++) {
            float side = float(k) * 1.5707963;
            if (side + 6.2831853 * ceil((from - side) / 6.2831853) > to) continue;
            vec2 at = k == 0 ? vec2(1, 0) : k == 1 ? vec2(0, 1) : k == 2 ? vec2(-1, 0) : vec2(0, -1);
            lo = min(lo, at); hi = max(hi, at);
        }
        lo = ctrl.xy + lo * end.x - pad; hi = ctrl.xy + hi * end.x + pad;
    }
    else { lo = min(ctrl.xy, min(ctrl.zw, end.xy)) - pad; hi = max(ctrl.xy, max(ctrl.zw, end.xy)) + pad; }
    put(turned(mix(lo, hi, corner())));
})glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
#ifdef VULKAN
vec2 pixel() {
    vec2 at = gl_FragCoord.xy;  // in the picture as it lies, which may be turned; upright is its size the right way up
    return rotation == 1 ? vec2(at.y, upright.y - at.x) : rotation == 2 ? upright - at : rotation == 3 ? vec2(upright.x - at.y, at.x) : at;
}
#else
vec2 pixel() { return vec2(gl_FragCoord.x, flip - gl_FragCoord.y); }
#endif
vec2 place() { return pixel() / max(scale, 1e-4); }

float clip_coverage(vec4 c, vec4 radii, vec2 pt, float aa) {
    if (c == vec4(0.0)) return 1.0;
    float x0 = c.x, y0 = c.y, x1 = c.x + c.z, y1 = c.y + c.w;
    if (!(c.z > 0.0 && c.w > 0.0 && c.z < 1e9 && c.w < 1e9) || !(pt.x >= x0 && pt.x <= x1 && pt.y >= y0 && pt.y <= y1)) return 0.0;
    vec4 r = mix(vec4(0.0), radii, vec4(greaterThan(radii, vec4(0.01))) * vec4(lessThan(radii, vec4(1e9))));
    if (max(max(r.x, r.y), max(r.z, r.w)) <= 0.01) return pt.x < x1 && pt.y < y1 ? 1.0 : 0.0;
    vec2 q = vec2(max(x0 - pt.x, pt.x - x1), max(y0 - pt.y, pt.y - y1));
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
    if (r.x > 0.0 && pt.x < x0 + r.x && pt.y < y0 + r.x) d = max(d, length(pt - vec2(x0 + r.x, y0 + r.x)) - r.x);
    if (r.y > 0.0 && pt.x > x1 - r.y && pt.y < y0 + r.y) d = max(d, length(pt - vec2(x1 - r.y, y0 + r.y)) - r.y);
    if (r.z > 0.0 && pt.x > x1 - r.z && pt.y > y1 - r.z) d = max(d, length(pt - vec2(x1 - r.z, y1 - r.z)) - r.z);
    if (r.w > 0.0 && pt.x < x0 + r.w && pt.y > y1 - r.w) d = max(d, length(pt - vec2(x0 + r.w, y1 - r.w)) - r.w);
    return sat(0.5 - d / (2.0 * aa));
}

float dither() { return (fract(52.9829189 * fract(dot(pixel(), vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0; }
// Noise against bands in a color ramp, as strong as half a step of the 8 bits it is stored in.
vec4 dithered(vec4 c) { return vec4(max(c.rgb + dither() * c.a, vec3(0.0)), c.a); }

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

flat in vec4 clip, round, ctrl, end, arc, tone; flat in uvec3 meta;
vec2 at(float t) { float m = 1.0 - t; return m * m * ctrl.xy + 2.0 * m * t * ctrl.zw + t * t * end.xy; }
float nearest(vec2 p) {
    float t = 0.5;
    for (int i = 0; i < 5; i++) {
        vec2 db = 2.0 * (1.0 - t) * (ctrl.zw - ctrl.xy) + 2.0 * t * (end.xy - ctrl.zw);
        t = sat(t - dot(at(t) - p, db) / (dot(db, db) + 1e-5));
    }
    return t;
}
float speed(float u, float d2, float eps) {
    float r = sqrt(u * u + d2);
    return 0.5 * (u * r + (d2 > eps ? d2 * sign(u) * log(max((abs(u) + r) / sqrt(d2), 1.0)) : 0.0));
}
float arc_len(vec2 a, vec2 b, float t) {
    float c2 = dot(a, a), a2 = dot(b, b);
    if (a2 <= 1e-4 * c2) return t * length(a + (0.5 * t) * b);
    float sa = sqrt(a2), u0 = dot(a, b) / sa, d2 = max(c2 - u0 * u0, 0.0), eps = 1e-10 * max(c2, a2);
    return max((speed(u0 + sa * t, d2, eps) - speed(u0, d2, eps)) / sa, 0.0);
}
float t_for(vec2 a, vec2 b, float total, float target) {
    if (target <= 0.0 || target >= 1.0 || total <= 1e-6) return target;
    float goal = target * total, lo = 0.0, hi = 1.0, t = target;
    for (int i = 0; i < 6; i++) {
        float err = arc_len(a, b, t) - goal;
        if (abs(err) <= 1e-5 * total) return t;
        if (err < 0.0) lo = t; else hi = t;
        float spd = length(a + t * b), next = spd > 1e-5 ? t - err / spd : 0.5 * (lo + hi);
        t = next > lo && next < hi ? next : 0.5 * (lo + hi);
    }
    return t;
}
void main() {
    vec2 p = place();
    float aa = 0.75 / max(scale, 1.0), clip_cov = turn_cover(clip, round, p, half_px);
    if (clip_cov <= 0.0005) discard;
    float hw = end.z, s0 = arc.x, s1 = arc.y, feather = arc.z, period = arc.w, d, t, total = 0.0;
    bool dashed = (meta.y & 16u) != 0u && period > 0.01, is_arc = meta.z == 2u, by_len = false;
    float a0 = ctrl.z, sweep = ctrl.w - a0;
    if (is_arc) {
        vec2 v = p - ctrl.xy;
        d = abs(length(v) - end.x);
        float rel = (dot(v, v) < 1e-12 ? a0 : atan(v.y, v.x)) - a0;
        rel -= 6.2831853 * trunc(rel / 6.2831853);
        if (sweep >= 0.0) { if (rel < 0.0) rel += 6.2831853; } else if (rel > 0.0) rel -= 6.2831853;
        t = sweep == 0.0 ? 0.0 : rel / sweep;
    } else { t = nearest(p); d = length(p - at(t)); }
    float raw = t;
    vec2 ba = ctrl.zw - ctrl.xy, bb = ctrl.xy - 2.0 * ctrl.zw + end.xy;
    if (!is_arc && (s0 > 0.0 || s1 < 1.0 || feather > 0.01 || dashed) && dot(bb, bb) > 1e-4 * dot(ba, ba)) {
        total = arc_len(ba, bb, 1.0);
        if (total > 1e-6) { by_len = true; t = raw <= 0.0 ? 0.0 : raw >= 1.0 ? 1.0 : sat(arc_len(ba, bb, raw) / total); }
    }
    if ((meta.y & 1u) != 0u) {
        vec2 e0, e1;
        if (is_arc) {
            e0 = ctrl.xy + end.x * vec2(cos(a0 + sweep * s0), sin(a0 + sweep * s0));
            e1 = ctrl.xy + end.x * vec2(cos(a0 + sweep * s1), sin(a0 + sweep * s1));
        } else {
            e0 = at(by_len ? t_for(ba, bb, total, s0) : s0);
            e1 = at(by_len ? t_for(ba, bb, total, s1) : s1);
        }
        float d0 = length(p - e0), d1 = length(p - e1), cap = min(d0, d1);
        if (t < s0 || t > s1) { if (cap > hw + aa) discard; d = cap; t = d0 <= d1 ? s0 : s1; } else d = min(d, cap);
    } else {
        if (t < s0 || t > s1) discard;
        if (!is_arc) {
            if (s0 <= 0.0 && raw <= 0.0 && dot(p - ctrl.xy, dot(ba, ba) < 1e-8 ? end.xy - ctrl.xy : ba) < 0.0) discard;
            vec2 last = end.xy - ctrl.zw;
            if (s1 >= 1.0 && raw >= 1.0 && dot(p - end.xy, dot(last, last) < 1e-8 ? end.xy - ctrl.xy : last) > 0.0) discard;
        }
    }
    float cov = sat((hw + 0.5 * aa - d) / max(aa, 1e-4)) * clip_cov;
    if (cov <= 0.002) discard;
    if (feather > 0.01) { float f = sat((t - s0) * max(end.w * scale, 1e-3) / feather); cov *= f * f; }
    if (dashed && fract(t * end.w / period) > float(meta.x) / 255.0) discard;
    ink = tone * cov;
    if (ink.a <= 0.0005) discard;
    if (feather > 0.01) ink = dithered(ink);
})glsl" },
{ "triangle", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
#ifdef VULKAN
void put(vec2 pt) {
    vec2 p = pt / max(view, vec2(1.0)) * 2.0 - 1.0;
    if (rotation == 1) p = vec2(-p.y, p.x); else if (rotation == 2) p = -p; else if (rotation == 3) p = vec2(p.y, -p.x);
    gl_Position = vec4(p, 0.0, 1.0);
}
#else
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, -1.0), 0.0, 1.0); }
#endif
vec2 corner() { int i = VERTEX_INDEX; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
vec4 clip_part(uint slot, int part) { return texelFetch(clips, ivec2(int(slot & 255u) * 2 + part, int(slot >> 8u)), 0); }

flat out uint turn_slot;
void turn_by(uint slot) { turn_slot = slot < 16383u && clip_part(slot, 1).x < 0.0 ? slot : 0xFFFFFFFFu; }
vec2 turned(vec2 p) {
    if (turn_slot == 0xFFFFFFFFu) return p;
    vec4 t = clip_part(turn_slot + 1u, 0);
    return vec2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}

flat out vec4 clip, round;
void clip_by(uint slot) {
    clip = vec4(0.0); round = vec4(0.0); turn_slot = 0xFFFFFFFFu;
    if (slot < 16384u) { clip = clip_part(slot, 0); round = clip_part(slot, 1); turn_by(slot); }
}

layout(location=0) in vec4 i_ab; layout(location=1) in vec2 i_c; layout(location=2) in vec4 i_ink_a; layout(location=3) in vec4 i_ink_b; layout(location=4) in vec4 i_ink_c; layout(location=5) in uvec4 i_meta;
flat out vec4 ab, ink_a, ink_b, ink_c; flat out vec2 c; flat out uint flags;
void main() {
    ab = i_ab; c = i_c; ink_a = i_ink_a; ink_b = i_ink_b; ink_c = i_ink_c; flags = i_meta.y;
    clip_by(i_meta.x);
    vec2 lo = min(ab.xy, min(ab.zw, c)) - 1.5, hi = max(ab.xy, max(ab.zw, c)) + 1.5;
    put(turned(mix(lo, hi, corner())));
})glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
#ifdef VULKAN
vec2 pixel() {
    vec2 at = gl_FragCoord.xy;  // in the picture as it lies, which may be turned; upright is its size the right way up
    return rotation == 1 ? vec2(at.y, upright.y - at.x) : rotation == 2 ? upright - at : rotation == 3 ? vec2(upright.x - at.y, at.x) : at;
}
#else
vec2 pixel() { return vec2(gl_FragCoord.x, flip - gl_FragCoord.y); }
#endif
vec2 place() { return pixel() / max(scale, 1e-4); }

float clip_coverage(vec4 c, vec4 radii, vec2 pt, float aa) {
    if (c == vec4(0.0)) return 1.0;
    float x0 = c.x, y0 = c.y, x1 = c.x + c.z, y1 = c.y + c.w;
    if (!(c.z > 0.0 && c.w > 0.0 && c.z < 1e9 && c.w < 1e9) || !(pt.x >= x0 && pt.x <= x1 && pt.y >= y0 && pt.y <= y1)) return 0.0;
    vec4 r = mix(vec4(0.0), radii, vec4(greaterThan(radii, vec4(0.01))) * vec4(lessThan(radii, vec4(1e9))));
    if (max(max(r.x, r.y), max(r.z, r.w)) <= 0.01) return pt.x < x1 && pt.y < y1 ? 1.0 : 0.0;
    vec2 q = vec2(max(x0 - pt.x, pt.x - x1), max(y0 - pt.y, pt.y - y1));
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
    if (r.x > 0.0 && pt.x < x0 + r.x && pt.y < y0 + r.x) d = max(d, length(pt - vec2(x0 + r.x, y0 + r.x)) - r.x);
    if (r.y > 0.0 && pt.x > x1 - r.y && pt.y < y0 + r.y) d = max(d, length(pt - vec2(x1 - r.y, y0 + r.y)) - r.y);
    if (r.z > 0.0 && pt.x > x1 - r.z && pt.y > y1 - r.z) d = max(d, length(pt - vec2(x1 - r.z, y1 - r.z)) - r.z);
    if (r.w > 0.0 && pt.x < x0 + r.w && pt.y > y1 - r.w) d = max(d, length(pt - vec2(x0 + r.w, y1 - r.w)) - r.w);
    return sat(0.5 - d / (2.0 * aa));
}

float dither() { return (fract(52.9829189 * fract(dot(pixel(), vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0; }
// Noise against bands in a color ramp, as strong as half a step of the 8 bits it is stored in.
vec4 dithered(vec4 c) { return vec4(max(c.rgb + dither() * c.a, vec3(0.0)), c.a); }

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

flat in vec4 clip, round, ab, ink_a, ink_b, ink_c; flat in vec2 c; flat in uint flags;
float cross2(vec2 a, vec2 b) { return a.x * b.y - a.y * b.x; }
// From the same end whichever way the edge is given, so that two triangles sharing it leave no pixel between them.
float side(vec2 a, vec2 b, vec2 p) {
    bool turned = a.x > b.x || (a.x == b.x && a.y > b.y);
    vec2 from = turned ? b : a, to = turned ? a : b;
    float d = cross2(to - from, p - from);
    return turned ? -d : d;
}
// Inside and past an end the edge is as far as that end, or a thin triangle would be faint along the line it lies on.
float edge(float d, vec2 e, vec2 v, float s, float aa, bool sharp) {
    if (!sharp) {
        float along = dot(v, e), all = dot(e, e);
        if (d > 0.0 && along < 0.0) d = length(v); else if (d > 0.0 && along > all) d = length(v - e);
        return sat(0.5 + d / (2.0 * aa));
    }
    vec2 dir = e * s;
    return d > 0.0 || (d == 0.0 && (dir.y < 0.0 || (dir.y == 0.0 && dir.x > 0.0))) ? 1.0 : 0.0;
}
void main() {
    vec2 pt = place(), a = ab.xy, b = ab.zw, e0 = b - a, e1 = c - b, e2 = a - c;
    float aa = half_px, area2 = cross2(e0, c - a), s = area2 >= 0.0 ? 1.0 : -1.0;
    if (abs(area2) < 1e-5) discard;
    float cut = turn_cover(clip, round, pt, aa);
    float c0 = edge(s * side(a, b, pt) / max(length(e0), 1e-5), e0, pt - a, s, aa, (flags & 8u) != 0u);
    float c1 = edge(s * side(b, c, pt) / max(length(e1), 1e-5), e1, pt - b, s, aa, (flags & 16u) != 0u);
    float c2 = edge(s * side(c, a, pt) / max(length(e2), 1e-5), e2, pt - c, s, aa, (flags & 32u) != 0u);
    float cov = min(c0, min(c1, c2)) * cut;
    if (cov <= 0.0005) discard;
    float wa = cross2(e1, pt - b) / area2, wc = cross2(e0, pt - a) / area2;
    vec3 w = max(vec3(wa, 1.0 - wa - wc, wc), 0.0);
    w /= max(w.x + w.y + w.z, 1e-6);
    ink = (ink_a * w.x + ink_b * w.y + ink_c * w.z) * cov;
    if (ink.a <= 0.0005) discard;
    if (ink_a != ink_b || ink_a != ink_c) ink = dithered(ink);
})glsl" },
};
static const ShaderSource SOFTENS[] = {
{ "composite", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
#ifdef VULKAN
void put(vec2 pt) {
    vec2 p = pt / max(view, vec2(1.0)) * 2.0 - 1.0;
    if (rotation == 1) p = vec2(-p.y, p.x); else if (rotation == 2) p = -p; else if (rotation == 3) p = vec2(p.y, -p.x);
    gl_Position = vec4(p, 0.0, 1.0);
}
#else
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, -1.0), 0.0, 1.0); }
#endif
vec2 corner() { int i = VERTEX_INDEX; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
vec4 clip_part(uint slot, int part) { return texelFetch(clips, ivec2(int(slot & 255u) * 2 + part, int(slot >> 8u)), 0); }

flat out uint turn_slot;
void turn_by(uint slot) { turn_slot = slot < 16383u && clip_part(slot, 1).x < 0.0 ? slot : 0xFFFFFFFFu; }
vec2 turned(vec2 p) {
    if (turn_slot == 0xFFFFFFFFu) return p;
    vec4 t = clip_part(turn_slot + 1u, 0);
    return vec2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}

layout(location=0) in vec4 i_rect; layout(location=1) in vec4 i_clip; layout(location=2) in uvec2 i_kind;
layout(location=3) in vec4 i_radii; layout(location=4) in vec4 i_border; layout(location=5) in vec4 i_fill;
layout(location=6) in vec4 i_second; layout(location=7) in vec4 i_shadow;
flat out vec4 rect, clip, round, radii, border, fill, second, shadow; flat out uvec2 kind;
void main() {
    rect = i_rect; radii = i_radii; border = i_border; fill = i_fill; second = i_second; shadow = i_shadow;
    kind = uvec2(i_kind.x & 255u, i_kind.y);
    round = vec4(0.0); clip = min(i_clip, vec4(9e8)); turn_slot = 0xFFFFFFFFu;
    if ((i_kind.y & 32u) != 0u) { clip = clip_part(i_kind.y >> 16u, 0); round = clip_part(i_kind.y >> 16u, 1); turn_by(i_kind.y >> 16u); }
    float pad = kind.x == 0u && shadow.x > 0.01 && shadow.w > 0.001 ? shadow.x * 0.5 * clamp(sqrt(2.0 * log(max(250.0 * shadow.w, 1.0))), 1.0, 3.6) + abs(shadow.y) + 2.0 : 1.5;
    put(turned(rect.xy - pad + corner() * (rect.zw + 2.0 * pad)));
})glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
#ifdef VULKAN
layout(push_constant) uniform Screen { vec2 view; float scale; float flip; vec2 upright; int rotation; };
#define VERTEX_INDEX gl_VertexIndex
#else
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels
#define VERTEX_INDEX gl_VertexID
#endif
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
#ifdef VULKAN
vec2 pixel() {
    vec2 at = gl_FragCoord.xy;  // in the picture as it lies, which may be turned; upright is its size the right way up
    return rotation == 1 ? vec2(at.y, upright.y - at.x) : rotation == 2 ? upright - at : rotation == 3 ? vec2(upright.x - at.y, at.x) : at;
}
#else
vec2 pixel() { return vec2(gl_FragCoord.x, flip - gl_FragCoord.y); }
#endif
vec2 place() { return pixel() / max(scale, 1e-4); }

float clip_coverage(vec4 c, vec4 radii, vec2 pt, float aa) {
    if (c == vec4(0.0)) return 1.0;
    float x0 = c.x, y0 = c.y, x1 = c.x + c.z, y1 = c.y + c.w;
    if (!(c.z > 0.0 && c.w > 0.0 && c.z < 1e9 && c.w < 1e9) || !(pt.x >= x0 && pt.x <= x1 && pt.y >= y0 && pt.y <= y1)) return 0.0;
    vec4 r = mix(vec4(0.0), radii, vec4(greaterThan(radii, vec4(0.01))) * vec4(lessThan(radii, vec4(1e9))));
    if (max(max(r.x, r.y), max(r.z, r.w)) <= 0.01) return pt.x < x1 && pt.y < y1 ? 1.0 : 0.0;
    vec2 q = vec2(max(x0 - pt.x, pt.x - x1), max(y0 - pt.y, pt.y - y1));
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
    if (r.x > 0.0 && pt.x < x0 + r.x && pt.y < y0 + r.x) d = max(d, length(pt - vec2(x0 + r.x, y0 + r.x)) - r.x);
    if (r.y > 0.0 && pt.x > x1 - r.y && pt.y < y0 + r.y) d = max(d, length(pt - vec2(x1 - r.y, y0 + r.y)) - r.y);
    if (r.z > 0.0 && pt.x > x1 - r.z && pt.y > y1 - r.z) d = max(d, length(pt - vec2(x1 - r.z, y1 - r.z)) - r.z);
    if (r.w > 0.0 && pt.x < x0 + r.w && pt.y > y1 - r.w) d = max(d, length(pt - vec2(x0 + r.w, y1 - r.w)) - r.w);
    return sat(0.5 - d / (2.0 * aa));
}

float dither() { return (fract(52.9829189 * fract(dot(pixel(), vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0; }
// Noise against bands in a color ramp, as strong as half a step of the 8 bits it is stored in.
vec4 dithered(vec4 c) { return vec4(max(c.rgb + dither() * c.a, vec3(0.0)), c.a); }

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

float poly_erf(float x) {
    float a = abs(x), t = 1.0 / (1.0 + 0.3275911 * a);
    return sign(x) * (1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-a * a));
}
// A sharp box has the pixels whose middle is in it. One thinner than a pixel would sometimes have none, so it gets the
// first middle after its start: a hairline is one whole pixel wherever it lies.
bool within(float at, float start, float size) {
    if (at >= start && at < start + size) return true;
    return size > 0.0 && size * scale < 1.0 && at >= start && at < start + 1.0 / scale;
}
// The same within 0.0005 and without exp(), for a sum that needs many.
float quick_erf(float x) {
    float a = abs(x), d = 1.0 + a * (0.278393 + a * (0.230389 + a * (0.000972 + a * 0.078108)));
    d *= d;
    return sign(x) * (1.0 - 1.0 / (d * d));
}
// Gaussian shadow of a rounded box: exact across, and summed in six slices down where the corners reach. Six stay
// within 0.015 of the true blur for any radius and sigma, with no step where a corner begins.
float shadow_rounded_box(vec2 p, vec2 half_size, float r, float sigma, bool sharp) {
    float s = max(sigma * 0.5, 0.5), inv_s = 1.0 / (1.41421356 * s);
    vec2 qa = abs(p);
    if (sharp) {
        float gx = 0.5 * (poly_erf((half_size.x - qa.x) * inv_s) + poly_erf((half_size.x + qa.x) * inv_s));
        float gy = 0.5 * (poly_erf((half_size.y - qa.y) * inv_s) + poly_erf((half_size.y + qa.y) * inv_s));
        return sat(gx * gy);
    }
    float rad = clamp(r, 0.0, min(half_size.x, half_size.y));
    vec2 q = qa - (half_size - vec2(rad));
    // Further than the blur reaches from the corners a side is straight.
    if (q.y < -3.0 * s) return 0.5 * (poly_erf((half_size.x - qa.x) * inv_s) + poly_erf((half_size.x + qa.x) * inv_s));
    if (q.x < -3.0 * s) return 0.5 * (poly_erf((half_size.y - qa.y) * inv_s) + poly_erf((half_size.y + qa.y) * inv_s));
    float from = clamp(-3.0 * s, qa.y - half_size.y, qa.y + half_size.y);
    float slice = (clamp(3.0 * s, qa.y - half_size.y, qa.y + half_size.y) - from) / 6.0;
    float sum = 0.0;
    // The far side of anything but a small box is out of the blur's reach.
    bool wide = half_size.x - rad + qa.x > 3.0 * s;
    for (int i = 0; i < 6; i++) {
        float t = from + (float(i) + 0.5) * slice;
        float c = max(abs(qa.y - t) - (half_size.y - rad), 0.0);
        float across = half_size.x - rad + sqrt(max(rad * rad - c * c, 0.0));
        sum += exp(-t * t * inv_s * inv_s) * (quick_erf((across - qa.x) * inv_s) + (wide ? 1.0 : quick_erf((across + qa.x) * inv_s)));
    }
    return sat(sum * slice * 0.19947114 / s);
}
// Continuous corners the way iOS draws them: a circular arc, with a soft start half a radius before and after the
// point where it meets the straight edge. Where an edge has no room for that, as at the ends of a pill, it is an arc.
float sdf_rrect(vec2 p, vec2 half_size, float r, bool squircle) {
    float rad = min(r, min(half_size.x, half_size.y));
    vec2 q = abs(p) - (half_size - vec2(rad));
    float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - rad;
    if (squircle && rad > 1.5) {
        // Along the edge that is nearest, from where the arc begins.
        bool side = q.x > q.y;
        float along = side ? q.y : q.x, room = side ? half_size.y - rad : half_size.x - rad;
        float t = (along / rad - 0.09) / 0.55;
        float soft = max(1.0 - t * t, 0.0);
        d += 0.0168 * rad * soft * soft * sat(room / (0.53 * rad));
    }
    return d;
}
float corner_radius(vec2 p, vec4 radii) {
    vec2 pair = p.x > 0.0 ? radii.yz : radii.xw;
    return max(p.y > 0.0 ? pair.y : pair.x, 0.0);
}
float most(vec4 v) { return max(max(v.x, v.y), max(v.z, v.w)); }

flat in vec4 rect, clip, round, radii, border, fill, second, shadow; flat in uvec2 kind;
uniform sampler2D half_way, all_way, wash;
uniform vec4 area;    // the copied part of the screen in pixels from the bottom left: x, y, width, height
const float VEIL = 0.58, WASH = 0.6;
void main() {
    vec2 pt = place(), half_sz = rect.zw * 0.5, p = pt - (rect.xy + half_sz);
    float aa = half_px, cover = turn_cover(clip, round, pt, aa);
    if (most(radii) > 0.01) cover *= sat(0.5 - sdf_rrect(p, half_sz, corner_radius(p, radii), (kind.y & 1u) != 0u) / (2.0 * aa));
    else if (!(within(pt.x, rect.x, rect.z) && within(pt.y, rect.y, rect.w))) discard;
    if (cover <= 0.0005) discard;
    float t = shadow.x > 0.5 ? sat((pt.y - rect.y) / max(rect.w, 1.0)) : sat((pt.x - rect.x) / max(rect.z, 1.0));
    bool back = fill.a < second.a;
    float x = back ? 1.0 - t : t;
    float much = 1.0 - smoothstep(0.0, 1.0, x * x);
    vec4 veil = mix(back ? fill : second, back ? second : fill, much) * (VEIL * cover);
    float on = sat(much * 2.0) * shadow.w * cover;
    vec2 at = (gl_FragCoord.xy - area.xy) / area.zw;
    vec3 c = mix(texture(half_way, at).rgb, texture(all_way, at).rgb, sat(much * 2.0 - 1.0));
    c = mix(c, texture(wash, at).rgb, WASH * much);
    vec4 under = vec4(c * on, on);
    ink = dithered(veil + under * (1.0 - veil.a));
})glsl" },
{ "gauss", R"glsl(#version 300 es
precision highp float;
out vec2 uv;
void main() {
    uv = vec2(gl_VertexID == 1 ? 2.0 : 0.0, gl_VertexID == 2 ? 2.0 : 0.0);
    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);
})glsl",
R"glsl(#version 300 es
precision highp float; precision highp sampler2D;
uniform sampler2D from;
uniform vec2 step;     // one texel, along the way blurred
uniform float sigma;   // in texels
in vec2 uv; out vec4 ink;
void main() {
    vec4 sum = texture(from, uv);
    float total = 1.0;
    for (float i = 1.0; i < 2.5 * sigma; i += 2.0) {
        float a = exp(-0.5 * i * i / (sigma * sigma)), b = exp(-0.5 * (i + 1.0) * (i + 1.0) / (sigma * sigma)), w = a + b;
        vec2 off = step * (i + b / w);
        sum += (texture(from, uv + off) + texture(from, uv - off)) * w;
        total += 2.0 * w;
    }
    ink = sum / total;
})glsl" },
{ "copy", R"glsl(#version 300 es
precision highp float;
out vec2 uv;
void main() {
    uv = vec2(gl_VertexID == 1 ? 2.0 : 0.0, gl_VertexID == 2 ? 2.0 : 0.0);
    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);
})glsl",
R"glsl(#version 300 es
precision highp float; precision highp sampler2D;
uniform sampler2D from;
in vec2 uv; out vec4 ink;
void main() { ink = texture(from, uv); })glsl" },
};
