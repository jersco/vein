// Made by make-shaders.mjs from ../web/shaders.js. Do not edit.
#pragma once
constexpr int PIECES = 16;
struct ShaderSource { const char *name, *vertex, *fragment; };
static const ShaderSource SHADERS[] = {
{ "blur", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))
void main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); })glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))
out vec4 ink; uniform sampler2D from; uniform vec2 size; uniform vec2 apart;
#define uv (gl_FragCoord.xy / size)
void main() {
    ink = texture(from, uv) * 0.2270270270
        + (texture(from, uv + apart) + texture(from, uv - apart)) * 0.1945945946 + (texture(from, uv + apart * 2.0) + texture(from, uv - apart * 2.0)) * 0.1216216216
        + (texture(from, uv + apart * 3.0) + texture(from, uv - apart * 3.0)) * 0.0540540541 + (texture(from, uv + apart * 4.0) + texture(from, uv - apart * 4.0)) * 0.0162162162;
})glsl" },
{ "glass", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, flip > 0.0 ? -1.0 : 1.0), 0.0, 1.0); }
vec2 corner() { int i = gl_VertexID; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
vec4 clip_part(uint slot, int part) { return texelFetch(clips, ivec2(int(slot & 255u) * 2 + part, int(slot >> 8u)), 0); }

flat out uint turn_slot;
void turn_by(uint slot) { turn_slot = slot < 16383u && clip_part(slot, 1).x < 0.0 ? slot : 0xFFFFFFFFu; }
vec2 turned(vec2 p) {
    if (turn_slot == 0xFFFFFFFFu) return p;
    vec4 t = clip_part(turn_slot + 1u, 0);
    return vec2(t.x * p.x - t.y * p.y + t.z, t.y * p.x + t.x * p.y + t.w);
}

uniform vec4 box;
void main() { put(box.xy + corner() * box.zw); })glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
vec2 pixel() { return flip > 0.0 ? vec2(gl_FragCoord.x, flip - gl_FragCoord.y) : gl_FragCoord.xy; }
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
const vec3 LUMA = vec3(0.2126390, 0.7151687, 0.0721923);

uniform sampler2D sharp, soft0, soft1, light, wide;
uniform vec4 pieces[96];  // rect, radii, border, fill, second, shadow
uniform uint squircles;            // a bit each
uniform int count;
uniform uint kind;
uniform vec4 clip, round;
uniform float opacity, melt, widest;

vec3 soft(vec2 uv, float lod) { return mix(textureLod(soft0, uv, 0.0).rgb, textureLod(soft1, uv, 0.0).rgb, lod); }
// What is at uv, blurred by about sigma points.
vec3 behind(vec2 uv, float sigma) {
    if (sigma >= 5.0) return mix(textureLod(light, uv, 0.0).rgb, textureLod(wide, uv, 0.0).rgb, sat((sigma - 5.0) / (widest - 5.0)));
    if (sigma < 0.35) return mix(textureLod(sharp, uv, 0.0).rgb, textureLod(soft0, uv, 0.0).rgb, sat(sigma / 0.35));
    // Nine taps of a picture that is already a little soft.
    float fine = min(sigma, 2.0), lod = sat(fine * 1.2 - 0.5);
    vec2 o = 1.3 * fine / (vec2(textureSize(light, 0)) * 2.0);
    vec3 c = soft(uv, lod) * 0.4444444;
    c += (soft(uv + vec2(o.x, 0.0), lod) + soft(uv - vec2(o.x, 0.0), lod)
        + soft(uv + vec2(0.0, o.y), lod) + soft(uv - vec2(0.0, o.y), lod)) * 0.1111111;
    c += (soft(uv + o, lod) + soft(uv - o, lod)
        + soft(uv + vec2(o.x, -o.y), lod) + soft(uv - vec2(o.x, -o.y), lod)) * 0.0277778;
    return sigma > 2.0 ? mix(c, textureLod(light, uv, 0.0).rgb, (sigma - 2.0) / 3.0) : c;
}

// Liquid glass (QuadInst kind 6): a clear pane whose edge curves away like a lens. The numbers come from measuring the
// glass of iOS 27 over plain colors, ramps and lines.
//   border: how wide the curved edge is, how far it bends light, the blur (all in points), opacity.
//   shadow: the drop shadow's blur, color dispersion, how much color comes through, the shadow's opacity.
//   radii: the corners, then how much the middle grays are lifted, how much light (or below 0 dark) detail stays sharp, how dark the
//   hairline around it is over white.
//   fill: what it adds, and how much of the light behind it it takes away. 2 and more is colored glass: 2 for none of
//   what is behind it, more to darken over something dark, less to pale over something light.
//   second_ink: the light its edge catches from above and below, then the radius of the lower corners. Below 0 there is a
//   tail instead: -1 to -2 is where along the lower side, -3 to -4 along the upper one.
struct Glass {
    vec2 n;      // the way out
    float d;       // to the edge, negative inside
    float alpha;
    float shade;   // of the drop shadow
    float bezel, lens, sigma, spread, vivid, bow, clarity, edge;
    float thick;   // from its middle to its nearest edge
    float stain, solid;
    float low;     // to its lower side
    float held;    // 1 for the lens of a control
    float under;   // how deep it is inside the same shape 6 points further down
    vec2 away;   // how much further from its middle it shows what is behind it, at this point
    vec4 fill, ink;
};

// The point of a popover, 32 points wide and 13 high, grown out of the edge at mid. side is 1 below and -1 above.
Glass tailed(Glass g, vec2 p, float mid, float half_h, float side) {
    vec2 at = vec2(p.x - mid, p.y * side - half_h);
    float x = sqrt(at.x * at.x + 1.7);
    float d = max(dot(vec2(x, at.y - 14.4), vec2(0.734, 0.679)), -16.0 - at.y);
    float h = sat(0.5 + 0.125 * (g.d - d));
    g.d = mix(g.d, d, h) - 4.0 * h * (1.0 - h);
    vec2 n = mix(g.n, vec2(0.734 * at.x / x, 0.679 * side), h);
    g.n = n / max(length(n), 0.35);
    return g;
}

Glass glass_of(int i, vec2 pt, float aa) {
    vec4 rect = pieces[i * 6], radii = pieces[i * 6 + 1], border = pieces[i * 6 + 2], shadow = pieces[i * 6 + 5];
    vec2 half_sz = rect.zw * 0.5;
    vec2 p = pt - (rect.xy + half_sz);
    float low = pieces[i * 6 + 4].w;
    float rad = max(p.y > 0.0 && low > 0.0 ? low : radii.x, 0.0);
    Glass g;
    g.d = sdf_rrect(p, half_sz, rad, (squircles >> uint(i) & 1u) != 0u);
    g.alpha = clamp(border.w, 0.0, 1.0);
    g.thick = min(half_sz.x, half_sz.y);
    g.low = half_sz.y - p.y;
    float turn = min(rad, g.thick);
    vec2 below = abs(p - vec2(0.0, 6.0)) - (half_sz - turn);
    g.under = turn - length(max(below, vec2(0.0))) - min(max(below.x, below.y), 0.0);
    // Small glass is thinner: its edge is narrower and bends less.
    g.bezel = clamp(border.x, 0.5, max(g.thick * 0.6666667, 0.5));
    // Except the lens of a control, whose edge is always the same.
    float z = -border.z;
    g.held = z > 0.0 ? 1.0 : 0.0;
    g.lens = border.y * (z > 0.0 ? 1.0 : min(g.thick / 45.0, 1.0));
    vec2 corner = abs(p) - (half_sz - vec2(min(max(rad, g.bezel), g.thick)));
    g.n = (corner.x > 0.0 && corner.y > 0.0) ? normalize(corner)
        : (corner.x > corner.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
    g.n *= sign(p);
    g.sigma = z > 0.0 ? floor(z * 0.5) * 0.25 : -z;
    float size = z > 0.0 ? clamp(z - 2.0 * floor(z * 0.5), 0.2, 2.0) : 1.0;
    g.away = p * (1.0 / size - 1.0);
    g.lens /= size;
    g.spread = shadow.y;
    g.vivid = shadow.z;
    g.bow = radii.y;
    g.clarity = radii.z;
    g.edge = radii.w;
    g.fill = pieces[i * 6 + 3];
    g.solid = g.fill.a > 1.01 ? 1.0 : 0.0;
    g.stain = g.solid * (g.fill.a - 2.0);
    g.fill.a = min(g.fill.a, 1.0);
    g.ink = pieces[i * 6 + 4];
    float sb = shadow.x;
    g.shade = (sb > 0.01 && shadow.w > 0.001 && g.d > -aa)
        ? shadow_rounded_box(p - vec2(0.0, sb * 0.24), half_sz, rad, sb, false) * shadow.w : 0.0;
    if (low < 0.0) g = tailed(g, p, (fract(-low) - 0.5) * rect.z, half_sz.y, low < -2.5 ? -1.0 : 1.0);
    return g;
}

// A piece that is more see-through than its group, most, is smaller instead, so that it can grow out of another.
Glass thinned(Glass g) {
    float part = sat(g.alpha / max(opacity, 1e-3));
    g.d += (1.0 - part) * g.thick;
    g.under -= (1.0 - part) * g.thick;
    g.shade *= part;
    g.alpha = opacity;
    return g;
}

// Two pieces of glass as one body. Closer than half of melt a neck grows between them, everything in it changes
// smoothly from one to the other. Edges that run side by side don't pull on each other, so two pieces in the same
// place are not thicker than one.
Glass melted(Glass a, Glass b) {
    float k = melt * sat(1.0 - dot(a.n, b.n)) + 1e-3;
    float h = sat(0.5 + 0.5 * (a.d - b.d) / k);
    Glass g;
    g.d = mix(a.d, b.d, h) - k * h * (1.0 - h);
    vec2 n = mix(a.n, b.n, h);
    // It fades where the two pull opposite ways: the middle of a neck is flat.
    g.n = n / max(length(n), 0.35);
    g.alpha = mix(a.alpha, b.alpha, h);
    g.shade = max(a.shade, b.shade);
    g.bezel = mix(a.bezel, b.bezel, h);
    g.lens = mix(a.lens, b.lens, h);
    g.thick = mix(a.thick, b.thick, h);
    g.sigma = mix(a.sigma, b.sigma, h);
    g.spread = mix(a.spread, b.spread, h);
    g.vivid = mix(a.vivid, b.vivid, h);
    g.bow = mix(a.bow, b.bow, h);
    g.clarity = mix(a.clarity, b.clarity, h);
    g.edge = mix(a.edge, b.edge, h);
    g.stain = mix(a.stain, b.stain, h);
    g.solid = mix(a.solid, b.solid, h);
    g.held = mix(a.held, b.held, h);
    g.low = mix(a.low, b.low, h);
    g.under = mix(a.under, b.under, h);
    g.away = mix(a.away, b.away, h);
    g.fill = mix(a.fill, b.fill, h);
    g.ink = mix(a.ink, b.ink, h);
    return g;
}

// How much of the light from above and below an edge that faces n catches: none at the sides.
float facing(vec2 n) {
    return pow(atan(abs(n.y), abs(n.x) + 1e-4) * 0.6366198, 1.25) * min(length(n), 1.0);
}

// The hairline of shade right outside the edge, darkest where the edge is not lit and what is around it is dark. Around
// colored glass that darkens it is a deeper shade of that color.
vec4 outline(Glass q, vec2 pt) {
    float line = sat(1.25 - 1.5 * max(q.d, 0.0));
    if (line <= 0.0 || q.edge <= 0.0) return vec4(0.0);
    float around = sat(dot(behind((pt + q.n) / max(view, vec2(1.0)), 0.35), LUMA));
    float top = 0.3 * sat((dot(q.fill.rgb, LUMA) - 0.13) / 0.39);
    float shade = line * mix(0.9, q.edge, around) * mix(1.0, top, facing(q.n));
    float own = q.solid * (q.stain > 0.0 ? 1.0 : 0.0);
    return vec4(q.fill.rgb * (own * (0.57 + 0.29 * around)), mix(shade, line, own) * sat(q.edge * 8.0));
}

vec3 liquid(Glass q, vec2 pt) {
    float inset = max(-q.d, 0.0);
    vec2 n = q.n;
    float u = 1.0 - sat(inset / q.bezel);
    float bend = (1.0 - sqrt(max(1.0 - u * u, 0.0))) * q.lens;
    vec2 vp = max(view, vec2(1.0)), from = pt + q.away, at = (from - n * bend) / vp;
    vec3 c = behind(at, q.sigma);
    if (q.spread > 0.001 && bend > 0.05) {
        c.r = behind((from - n * (bend * (1.0 + q.spread))) / vp, q.sigma).r;
        c.b = behind((from - n * (bend * (1.0 - q.spread))) / vp, q.sigma).b;
    }
    if (abs(q.clarity) > 0.001) {
        // Light glass keeps the detail that is lighter than what is around it, dark glass what is darker. From 1 on it is
        // both, a little soft.
        bool even = q.clarity >= 1.0;
        vec3 more = behind(at, even ? clamp(1.2 + 0.117 * (q.low - 16.0), 1.2, 5.0) : 0.35) - c;
        c += even ? more * (q.clarity - 1.0) : more * abs(q.clarity) * mix(vec3(0.15), vec3(1.0), vec3(greaterThan(more * q.clarity, vec3(0.0))));
    }
    // The edge catches light: a bright line a point wide, and a glow that fades over the next few.
    // A lens over a control catches less in the dark.
    float lit = (max(0.41 - 0.34 * inset, 0.0) + max(0.11 * exp(-inset / 2.7) - 0.004, 0.0)) * facing(n);
    float base = sat(dot(c, LUMA));
    c += q.ink.rgb * (lit * q.held) * (c * 1.6 + 0.13);
    float l = sat(dot(c, LUMA));
    float curve = 4.0 * q.bow * l * (1.0 - l);
    vec3 pane = q.fill.rgb + (1.0 - q.fill.a) * l + curve + (c - l) * (q.vivid * (1.0 - min(3.0 * q.bow, 0.35) * l));
    // A soft shade falls into it from above, a little from the sides and not from below: that of its own shape, 6 points
    // further down. So the middle, where words are, is its lightest part.
    float past = q.under - 3.0, bright = dot(pane, LUMA);
    float fall = past < 0.0 ? 1.0 + 0.089 * past : pow(max(1.0 - past * past / 144.0, 0.0), 1.5);
    pane -= (0.004 + 0.015 * bright) * max(fall, 0.0) * sat(q.low / 16.0) * min(q.lens, 1.0) * (1.0 - q.held);
    // The light on its edge is about as strong over anything, less on large dark glass, and fades where the glass is white.
    // Large light glass also catches some along its lower side, which reaches further in.
    float night = 1.0 - sat((dot(q.fill.rgb, LUMA) - 0.13) / 0.39), large = sat((q.thick - 35.0) / 32.0);
    float line = max(1.18 - 0.98 * inset, 0.0);
    float glow = (line + 0.44 * exp(-inset / 1.5)) * facing(n) * (0.05 + 0.09 * sat(2.2 * bright)) * (1.0 - 0.3 * night * large)
        + large * (1.0 - night) * max(n.y, 0.0) * (0.2 * line + 0.05 * exp(-inset / 11.0));
    glow *= sat((1.0 - bright) / 0.06) * (1.0 - q.held);
    pane = sqrt(max(pane * pane + q.ink.rgb * glow, vec3(0.0)));
    if (q.solid > 0.0) {
        float pale = max(-q.stain, 0.0), deep = max(q.stain, 0.0);
        // White stays white.
        deep *= 1.0 - smoothstep(0.85, 1.0, dot(q.fill.rgb, LUMA));
        // It gets darker, not duller.
        float own = dot(q.fill.rgb, LUMA);
        vec3 color = mix(max(q.fill.rgb - own * deep * (1.0 - base), vec3(0.0)), vec3(0.8), pale * base);
        pane = mix(pane, color + q.ink.rgb * lit * (0.55 * q.fill.rgb + max(0.54 - 0.93 * own, 0.0)), q.solid);
    }
    // The rim of a control's lens throws a soft shade into it from above, deepest 9.5 points in.
    float deep_in = max(inset - 9.5, 0.0) * 0.2;
    pane -= (0.5 + 0.5 * l) * q.held * 0.088 * pow(0.5 - 0.5 * n.y, 1.5) * (inset < 9.5 ? 0.4 + 0.063 * inset : exp(-deep_in * deep_in));
    return min(pane, vec3(1.0));
}
void main() {
    vec2 pt = place();
    float aa = half_px, clip_cov = clip_coverage(clip, round, pt, aa);
    if (clip_cov <= 0.0005) discard;
    if (kind == 6u) {
        Glass g = glass_of(0, pt, aa);
        if (count > 1) { g = thinned(g); for (int i = 1; i < count; i++) g = melted(g, thinned(glass_of(i, pt, aa))); }
        float cov = sat(0.5 - g.d / (2.0 * aa)), k = cov * clip_cov * g.alpha;
        // Outside there is only shade: a hairline of it along the edge, and the soft shadow.
        vec4 edge = k < clip_cov ? outline(g, pt) : vec4(0.0);
        float dark = sat((1.0 - cov) * clip_cov * (1.0 - (1.0 - g.shade) * (1.0 - edge.a * g.alpha)));
        if (k + dark <= 0.0005) discard;
        ink = dithered(vec4((k > 0.0 ? liquid(g, pt) : vec3(0.0)) * k + edge.rgb * dark, k + dark));
        return;
    }
    vec4 rect = pieces[0], radii = pieces[1], fill = pieces[3], second = pieces[4], shadow = pieces[5];
    vec2 half_sz = rect.zw * 0.5, p = pt - (rect.xy + half_sz);
    float d = sdf_rrect(p, half_sz, corner_radius(p, radii), (squircles & 1u) != 0u);
    float cov = most(radii) <= 0.01 ? (pt.x >= rect.x && pt.x < rect.x + rect.z && pt.y >= rect.y && pt.y < rect.y + rect.w ? 1.0 : 0.0) : sat(0.5 - d / (2.0 * aa));
    float k = cov * clip_cov * sat(opacity);
    if (k <= 0.0005) discard;
    if (kind == 5u) {
        float t = shadow.x > 0.5 ? sat((pt.y - rect.y) / max(rect.w, 1.0)) : sat((pt.x - rect.x) / max(rect.z, 1.0));
        float m = sat(mix(fill.a, second.a, t) / max(max(fill.a, second.a), 1e-4));
        k *= sat(m * 3.0);
        ink = vec4(behind(pt / max(view, vec2(1.0)), m * m * 14.0) * k, k);
        return;
    }
    float edge = exp(-max(-d, 0.0) / 5.0);
    vec2 across = p / max(half_sz, vec2(1.0));
    vec4 b = textureLod(wide, (pt - across * (edge * 3.0)) / max(view, vec2(1.0)), 0.0);
    float up = sat(1.0 - (pt.y - rect.y) / max(rect.w, 1.0));
    vec3 c = mix(b.rgb, vec3(dot(b.rgb, LUMA)), 0.28) + (0.008 + 0.012 * up * up) * b.a + edge * edge * (0.25 + 0.75 * sat(-across.y)) * 0.06;
    ink = vec4(c * k, k);
})glsl" },
{ "glyph", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, flip > 0.0 ? -1.0 : 1.0), 0.0, 1.0); }
vec2 corner() { int i = gl_VertexID; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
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
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
vec2 pixel() { return flip > 0.0 ? vec2(gl_FragCoord.x, flip - gl_FragCoord.y) : gl_FragCoord.xy; }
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
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, flip > 0.0 ? -1.0 : 1.0), 0.0, 1.0); }
vec2 corner() { int i = gl_VertexID; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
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
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
vec2 pixel() { return flip > 0.0 ? vec2(gl_FragCoord.x, flip - gl_FragCoord.y) : gl_FragCoord.xy; }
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
{ "probe", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))
void main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); })glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))
out vec4 ink; uniform sampler2D from; uniform vec4 area;
void main() {
    float sum = 0.0;
    for (int k = 0; k < 32; k++) sum += sat(dot(texture(from, area.xy + area.zw * (vec2(k % 8, k / 8) + 0.5) / vec2(8.0, 4.0)).rgb, vec3(0.2126390, 0.7151687, 0.0721923)));
    ink = vec4(sum / 32.0, 0.0, 0.0, 1.0);
})glsl" },
{ "quad", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, flip > 0.0 ? -1.0 : 1.0), 0.0, 1.0); }
vec2 corner() { int i = gl_VertexID; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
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
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
vec2 pixel() { return flip > 0.0 ? vec2(gl_FragCoord.x, flip - gl_FragCoord.y) : gl_FragCoord.xy; }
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
    // Liquid glass (6) reads what is under it, which the glass program does.
    if (clip_cov <= 0.0005 || kind.x == 6u) discard;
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
    if (kind.x == 2u || kind.x == 3u) {
        if (cov <= 0.0005) discard;
        bool pill = kind.x == 3u;
        float inset = max(-d, 0.0), bw = max(border.x, 0.5), spread = max(border.y, 1.0);
        vec2 k = min(vec2(max(most(radii) * 1.25, 12.0)), max(half_sz * 0.85, vec2(2.0)));
        vec2 raw = exp(-max(half_sz - p, 0.0) / k) - exp(-max(half_sz + p, 0.0) / k), n = raw / sqrt(dot(raw, raw) + 0.015);
        float top = sat(-n.y), bottom = sat(n.y);
        float tl = pow(sat(dot(n, normalize(vec2(-0.65, -0.76)))), 2.1), br = pow(sat(dot(n, normalize(vec2(0.65, 0.76)))), 2.4);
        vec3 tint = vec3(1.0);
        if (second.a > 0.0005) { vec3 u = sat(second.rgb / max(second.a, 0.0005)); tint = u / max(max(u.r, u.g), max(u.b, 0.001)); }
        vec4 c = fill * cov;
        if (shadow.z > 0.0005) {
            float sheen = exp(-sat((pt.y - rect.y) / max(rect.w, 1.0)) * 5.2) * shadow.z * cov;
            c = vec4(c.rgb + tint * sheen, sat(c.a + sheen * 0.4));
        }
        if (border.z > 0.0005) {
            float g = exp(-inset / (spread * 0.36)) * cov * border.z * (pill ? 0.45 + 0.65 * top : 0.72 + 0.28 * top + 0.14 * bottom + shadow.y * (0.25 * tl + 0.18 * br));
            vec4 gc = vec4(tint * g, clamp(g * 0.82, 0.0, 0.88));
            c = gc + c * (1.0 - gc.a);
        }
        float ring = sat(cov - sat(0.5 - (d + bw) / (2.0 * aa)));
        if (ring > 0.0005 && second.a > 0.0005) {
            vec4 bc = second * (ring * (pill ? 0.30 + 0.85 * top : 0.45 + 0.55 * top + 0.25 * bottom + shadow.x * (0.35 * tl + 0.22 * br)));
            if ((kind.y & 16u) == 0u && border.w > 0.0005) bc.rgb += vec3(sat(-n.x), sat(abs(n.y)) * 0.5, sat(n.x)) * (border.w * ring * (0.35 + 0.65 * (tl + br)) * 0.35);
            c = bc + c * (1.0 - sat(bc.a));
        }
        c *= clip_cov;
        if (c.a <= 0.0005) discard;
        ink = dithered(c);
        return;
    }
    if (kind.x == 5u) {
        if (cov <= 0.0005) discard;
        float t = shadow.x > 0.5 ? sat((pt.y - rect.y) / max(rect.w, 1.0)) : sat((pt.x - rect.x) / max(rect.z, 1.0)), rim = 0.0;
        if (border.x > 0.01 && shadow.y > 0.001) rim = sat(shadow.y * sat(cov - sat(0.5 - (d + border.x) / (2.0 * aa))));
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
{ "show", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))
void main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); })glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))
out vec4 ink; uniform sampler2D from;
void main() {
    ink = texelFetch(from, ivec2(gl_FragCoord.x, float(textureSize(from, 0).y) - gl_FragCoord.y), 0);
})glsl" },
{ "shrink", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))
void main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); })glsl",
R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))
out vec4 ink; uniform sampler2D from; uniform vec2 size; uniform vec2 apart;
#define uv (gl_FragCoord.xy / size)
void main() {
    if (apart.x == 0.0) { ink = texture(from, uv); return; }
    ink = 0.25 * (texture(from, uv + apart) + texture(from, uv - apart) + texture(from, uv + vec2(apart.x, -apart.y)) + texture(from, uv - vec2(apart.x, -apart.y)));
})glsl" },
{ "stroke", R"glsl(#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, flip > 0.0 ? -1.0 : 1.0), 0.0, 1.0); }
vec2 corner() { int i = gl_VertexID; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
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
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
vec2 pixel() { return flip > 0.0 ? vec2(gl_FragCoord.x, flip - gl_FragCoord.y) : gl_FragCoord.xy; }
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
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

uniform sampler2D clips;  // two texels each: rect, radii
void put(vec2 pt) { gl_Position = vec4((pt / max(view, vec2(1.0)) * 2.0 - 1.0) * vec2(1.0, flip > 0.0 ? -1.0 : 1.0), 0.0, 1.0); }
vec2 corner() { int i = gl_VertexID; return vec2(i == 1 || i == 3 || i == 4, i == 2 || i == 4 || i == 5); }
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
uniform vec2 view;    // in points
uniform float scale;  // pixels in a point
uniform float flip;   // the screen's height in pixels when drawing straight to it, 0 into a texture
#define sat(x) clamp(x, 0.0, 1.0)
#define half_px (0.5 / max(scale, 1.0))

out vec4 ink;
vec2 pixel() { return flip > 0.0 ? vec2(gl_FragCoord.x, flip - gl_FragCoord.y) : gl_FragCoord.xy; }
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
