// Owned Metal shaders for ui (libs/ui/mac/shaders.metal.inc). All colors are sRGB numbers as the screen shows them, and
// they are blended as such: that is what SwiftUI, Core Graphics and browsers do.
// - Instanced 80-byte QuadInst: continuous squircle corners, crisp 1px borders,
//   Wallace analytical Gaussian box shadows (polynomial erf), rounded clip, Jimenez dither.
// - Instanced 32-byte GlyphInst: CoreText R8 4-subpixel-bin atlas with premultiplied blend,
//   a run in motion moved between pixels by its fractional origin, and BGRA8
//   icon/symbol/emoji atlas (icon_fs) sharing glyph_vs.
// - Instanced 64-byte StrokeInst: quadratic Bézier and circle-arc distance fields, an arc-length
//   window with a feathered tail, dashes, and round caps, so a canvas line is one instance.
// - Glass quads (kind 2 a surface, 3 a pill): a smooth outward normal, a top-down wash, a Fresnel edge
//   glow and an inner specular rim lit from above and at the corners.
// - Instanced 64-byte ImageInst: an uploaded RGBA8 texture or an external texture slot stretched over
//   a rect, clipped and tinted.
// - Frosted backdrop: a 9-tap separable Gaussian ping-pong at half-point resolution, laid inside the
//   rounded rect of each QUAD_FROST overlay quad, bent toward its centre at the rim and lit along it.
// QuadInst, GlyphInst, StrokeInst, ImageInst, FrameUniforms and FrostUniforms, with their layout asserts,
// are ui_types.metal.inc, derived from libs/ui/gpu_abi.blood with the same layouts as ui_types.h.
#ifndef UI_TYPES_METAL
#include "ui_types.metal.inc"
#endif
#pragma METAL fp contract(off)

struct QuadVOut {
    float4 pos       [[position]];
    float2 pt;
    uint   iid       [[flat]];
};

// Dual-source output for quad_fs: index(0) is premultiplied color, index(1).a is the
// destination attenuation factor (out = color + dst * (1 - mask.a)). Regular quads set
// mask.a = color.a (standard premul source-over); QUAD_VIBRANCY sets mask.a = fill_cov
// so it punches a true anti-aliased alpha hole even over opaque background quads.
struct QuadFOut {
    float4 color [[color(0), index(0)]];
    float4 mask  [[color(0), index(1)]];
};

static inline QuadFOut quad_over(float4 c) {
    return QuadFOut { c, float4(0.0f, 0.0f, 0.0f, c.a) };
}

static inline float2 to_ndc_pt(float2 pt, float2 viewport_pt) {
    float2 vp = max(viewport_pt, float2(1.0f));
    return float2((pt.x / vp.x) * 2.0f - 1.0f, 1.0f - (pt.y / vp.y) * 2.0f);
}

// Derive logical point coordinates directly from the rasterized fragment position instead of
// barycentrically interpolated vertex attributes, so every primitive sharing a pixel center
// computes the exact same bit-for-bit `pt` for clipping and sharp rectangle coverage (b1839).
static inline float2 frag_pt(float4 pos, float2 viewport_pt, float2 target_px, float scale) {
    float s = max(scale, 1e-4f);
    float2 vp = max(viewport_pt, float2(1.0f));
    float2 px = max(target_px, float2(1.0f));
    return select((pos.xy * vp) / px, pos.xy / s, px == vp * s);
}

// Slots in the clip table the host uploads (UI_CLIP_CAP in ui_clips.h / MAX_CLIPS in the hosts).
// A clip index at or past this bound is treated as unclipped here, but the hosts drop it first.
// Half-open [x0, x1) x [y0, y1) prevents double-blending or 1px gaps at fractional-scale edges.
static inline bool clip_reject(float4 c, float2 pt) {
    if (!any(c != 0.0f)) return false;
    return !(c.z > 0.0f) || !(c.w > 0.0f) ||
           pt.x < c.x || pt.x >= c.x + c.z ||
           pt.y < c.y || pt.y >= c.y + c.w;
}

// Exact 4-corner CSG intersection clip coverage in [0, 1].
// All-zero rect is unclipped (1.0); max(radii) <= 0.01 keeps the exact AABB fast path (0 or 1).
// Inherited radii are never shrunk to the sub-rect, avoiding bleed on short lines/nested clips
// and eliminating midline discontinuities when r_i > min(w, h) * 0.5.
static inline float clip_coverage(ClipRect cr, float2 pt, float aa) {
    float4 c = cr.rect;
    if (!any(c != 0.0f)) return 1.0f;
    float x0 = c.x, y0 = c.y, x1 = c.x + c.z, y1 = c.y + c.w;
    if (!(c.z > 0.0f && c.w > 0.0f && c.z < 1e9f && c.w < 1e9f) ||
        !(pt.x >= x0 && pt.x <= x1 && pt.y >= y0 && pt.y <= y1)) {
        return 0.0f;
    }
    float tl = (cr.radii.x > 0.01f && cr.radii.x < 1e9f) ? cr.radii.x : 0.0f;
    float tr = (cr.radii.y > 0.01f && cr.radii.y < 1e9f) ? cr.radii.y : 0.0f;
    float br = (cr.radii.z > 0.01f && cr.radii.z < 1e9f) ? cr.radii.z : 0.0f;
    float bl = (cr.radii.w > 0.01f && cr.radii.w < 1e9f) ? cr.radii.w : 0.0f;
    float max_r = max(max(tl, tr), max(br, bl));
    if (max_r <= 0.01f) return (pt.x < x1 && pt.y < y1) ? 1.0f : 0.0f;
    float2 qbox = float2(max(x0 - pt.x, pt.x - x1), max(y0 - pt.y, pt.y - y1));
    float d = length(max(qbox, float2(0.0f))) + min(max(qbox.x, qbox.y), 0.0f);
    if (tl > 0.0f && pt.x < x0 + tl && pt.y < y0 + tl) d = max(d, length(pt - float2(x0 + tl, y0 + tl)) - tl);
    if (tr > 0.0f && pt.x > x1 - tr && pt.y < y0 + tr) d = max(d, length(pt - float2(x1 - tr, y0 + tr)) - tr);
    if (br > 0.0f && pt.x > x1 - br && pt.y > y1 - br) d = max(d, length(pt - float2(x1 - br, y1 - br)) - br);
    if (bl > 0.0f && pt.x < x0 + bl && pt.y > y1 - bl) d = max(d, length(pt - float2(x0 + bl, y1 - bl)) - bl);
    return clamp(0.5f - d / (2.0f * aa), 0.0f, 1.0f);
}

struct GlyphVOut {
    float4 pos       [[position]];
    float2 uv;
    float2 pt;
    // The pixel's place in the glyph's bitmap, in texels from its top left.
    float2 cell;
    half4  color     [[flat]];
    uint   clip_ix   [[flat]];
    // How far right of and below the pixel grid the glyph sits, 0..1 pixels: zero for text at rest.
    float2 frac      [[flat]];
    float2 size      [[flat]];
    // A zoomed glyph's or icon's place in the atlas. Zero when it is drawn pixel for pixel.
    float4 box       [[flat]];
};


struct StrokeVOut {
    float4 pos      [[position]];
    float2 pt;
    uint   iid      [[flat]];
};

struct ImageVOut {
    float4 pos      [[position]];
    float2 pt;
    float2 uv;
    uint   iid      [[flat]];
};

// Abramowitz & Stegun 7.1.26 polynomial erf (max error < 1.5e-7) for Wallace analytical box shadows.
static inline float poly_erf(float x) {
    float s = sign(x);
    float a = abs(x);
    float t = 1.0f / (1.0f + 0.3275911f * a);
    float y = 1.0f - (((((1.061405429f * t - 1.453152027f) * t) + 1.421413741f) * t - 0.284496736f) * t + 0.254829592f) * t * exp(-a * a);
    return s * y;
}

// The same within 0.0005 and without exp(), for a sum that needs many.
static inline float quick_erf(float x) {
    float a = abs(x), d = 1.0f + a * (0.278393f + a * (0.230389f + a * (0.000972f + a * 0.078108f)));
    d *= d;
    return sign(x) * (1.0f - 1.0f / (d * d));
}

// Gaussian shadow of a rounded box: exact across, and summed in six slices down where the corners reach. Six stay
// within 0.015 of the true blur for any radius and sigma, with no step where a corner begins.
static inline float shadow_rounded_box(float2 p, float2 half_size, float r, float sigma, bool sharp) {
    float s = max(sigma * 0.5f, 0.5f);
    float inv_s = 1.0f / (1.41421356f * s);
    float2 qa = abs(p);
    // Sharp rectangle: exact separable Wallace convolution across the entire quad.
    if (sharp) {
        float gx = 0.5f * (poly_erf((half_size.x - qa.x) * inv_s) + poly_erf((half_size.x + qa.x) * inv_s));
        float gy = 0.5f * (poly_erf((half_size.y - qa.y) * inv_s) + poly_erf((half_size.y + qa.y) * inv_s));
        return clamp(gx * gy, 0.0f, 1.0f);
    }
    float rad = clamp(r, 0.0f, min(half_size.x, half_size.y));
    float2 q = qa - (half_size - float2(rad));
    // Further than the blur reaches from the corners a side is straight.
    if (q.y < -3.0f * s) return 0.5f * (poly_erf((half_size.x - qa.x) * inv_s) + poly_erf((half_size.x + qa.x) * inv_s));
    if (q.x < -3.0f * s) return 0.5f * (poly_erf((half_size.y - qa.y) * inv_s) + poly_erf((half_size.y + qa.y) * inv_s));
    float from = clamp(-3.0f * s, qa.y - half_size.y, qa.y + half_size.y);
    float slice = (clamp(3.0f * s, qa.y - half_size.y, qa.y + half_size.y) - from) / 6.0f;
    float sum = 0.0f;
    // The far side of anything but a small box is out of the blur's reach.
    bool wide = half_size.x - rad + qa.x > 3.0f * s;
    for (int i = 0; i < 6; i++) {
        float t = from + (float(i) + 0.5f) * slice;
        float c = max(abs(qa.y - t) - (half_size.y - rad), 0.0f);
        float across = half_size.x - rad + sqrt(max(rad * rad - c * c, 0.0f));
        sum += exp(-t * t * inv_s * inv_s) * (quick_erf((across - qa.x) * inv_s) + (wide ? 1.0f : quick_erf((across + qa.x) * inv_s)));
    }
    return clamp(sum * slice * 0.19947114f / s, 0.0f, 1.0f);
}

// Continuous corners the way iOS draws them: a circular arc, with a soft start half a radius before and after the
// point where it meets the straight edge. Where an edge has no room for that, as at the ends of a pill, it is an arc.
static inline float sdf_rrect(float2 p, float2 half_size, float r, bool squircle) {
    float rad = min(r, min(half_size.x, half_size.y));
    float2 q = abs(p) - (half_size - float2(rad));
    float d = length(max(q, float2(0.0f))) + min(max(q.x, q.y), 0.0f) - rad;
    if (squircle && rad > 1.5f) {
        // Along the edge that is nearest, from where the arc begins.
        bool side = q.x > q.y;
        float along = side ? q.y : q.x, room = side ? half_size.y - rad : half_size.x - rad;
        float t = (along / rad - 0.09f) / 0.55f;
        float soft = max(1.0f - t * t, 0.0f);
        d += 0.0168f * rad * soft * soft * saturate(room / (0.53f * rad));
    }
    return d;
}

// Selects the quadrant corner radius for p from (TL, TR, BR, BL) = (x, y, z, w).
static inline float quad_corner_radius(float2 p, half4 radii) {
    half2 pair = (p.x > 0.0f) ? radii.yz : radii.xw;
    return max(float((p.y > 0.0f) ? pair.y : pair.x), 0.0f);
}

// Smoothly interpolates corner radii across the Gaussian blur scale so asymmetric shadows
// remain C1-continuous across sp.x == 0 and sp.y == 0 (exact r when all four corners match).
static inline float shadow_corner_radius(float2 sp, half4 radii, float sigma) {
    float s = max(sigma * 0.5f, 0.5f);
    float tx = smoothstep(-s, s, sp.x);
    float ty = smoothstep(-s, s, sp.y);
    float top_r = mix(max(float(radii.x), 0.0f), max(float(radii.y), 0.0f), tx);
    float bot_r = mix(max(float(radii.w), 0.0f), max(float(radii.z), 0.0f), tx);
    return mix(top_r, bot_r, ty);
}

// Jimenez interleaved gradient noise against 8-bit banding on color ramps.
static inline float ign_dither(float2 pixel_pos) {
    float n = fract(52.9829189f * fract(dot(pixel_pos, float2(0.06711056f, 0.00583715f))));
    return (n - 0.5f) / 255.0f;
}

static inline float3 dithered(float2 pixel_pos, float4 premul) {
    return max(premul.rgb + ign_dither(pixel_pos) * premul.a, float3(0.0f));
}

// A sharp box has the pixels whose middle is in it. One thinner than a pixel would sometimes have none, so it gets the
// first middle after its start: a hairline is one whole pixel wherever it lies.
static inline bool within(float at, float start, float size, float scale) {
    if (at >= start && at < start + size) return true;
    return size > 0.0f && size * scale < 1.0f && at >= start && at < start + 1.0f / scale;
}

// How many times its deviation a shadow of opacity `a` can be seen: until less than half a step of a screen's color is left.
static inline float shadow_reach(float a) { return clamp(sqrt(2.0f * log(max(250.0f * a, 1.0f))), 1.0f, 3.6f); }

vertex QuadVOut quad_vs(
    uint vid [[vertex_id]],
    uint iid [[instance_id]],
    device const QuadInst *quads [[buffer(0)]],
    constant FrameUniforms &u    [[buffer(1)]]
) {
    device const QuadInst &q = quads[iid];
    float blur = float(q.shadow.x);
    float dy   = float(q.shadow.y);
    // Only a plain rect casts a shadow: a glass quad keeps its rim light in the shadow lanes.
    float pad  = (q.kind == 0u && blur > 0.01f && float(q.shadow.w) > 0.001f) ? (blur * 0.5f * shadow_reach(float(q.shadow.w)) + abs(dy) + 2.0f) : 1.5f;

    float x0 = q.rect.x - pad;
    float y0 = q.rect.y - pad;
    float x1 = q.rect.x + q.rect.z + pad;
    float y1 = q.rect.y + q.rect.w + pad;

    float2 corners[6] = {
        float2(x0, y0), float2(x1, y0), float2(x0, y1),
        float2(x1, y0), float2(x1, y1), float2(x0, y1)
    };
    float2 pt = corners[vid];
    float2 ndc = to_ndc_pt(pt, u.viewport_pt);
    QuadVOut out;
    out.pos = float4(ndc, 0.0f, 1.0f);
    out.pt = pt;
    out.iid = iid;
    return out;
}

static inline float3 to_light(float3 c) { return select(pow((c + 0.055f) / 1.055f, float3(2.4f)), c / 12.92f, c <= 0.04045f); }
static inline float3 from_light(float3 c) { c = max(c, float3(0.0f)); return select(1.055f * pow(c, float3(1.0f / 2.4f)) - 0.055f, c * 12.92f, c <= 0.0031308f); }
// Oklab, where a step looks as large in every color, and back.
static inline float3 to_lab(float3 c) {
    c = to_light(c);
    float3 l = pow(max(float3(dot(c, float3(0.4122214708f, 0.5363325363f, 0.0514459929f)), dot(c, float3(0.2119034982f, 0.6806995451f, 0.1073969566f)), dot(c, float3(0.0883024619f, 0.2817188376f, 0.6299787005f))), float3(0.0f)), float3(1.0f / 3.0f));
    return float3(dot(l, float3(0.2104542553f, 0.7936177850f, -0.0040720468f)), dot(l, float3(1.9779984951f, -2.4285922050f, 0.4505937099f)), dot(l, float3(0.0259040371f, 0.7827717662f, -0.8086757660f)));
}
static inline float3 from_lab(float3 c) {
    float3 l = float3(dot(c, float3(1.0f, 0.3963377774f, 0.2158037573f)), dot(c, float3(1.0f, -0.1055613458f, -0.0638541728f)), dot(c, float3(1.0f, -0.0894841775f, -1.2914855480f)));
    l = l * l * l;
    return from_light(float3(dot(l, float3(4.0767416621f, -3.3077115913f, 0.2309699292f)), dot(l, float3(-1.2684380046f, 2.6097574011f, -0.3413193965f)), dot(l, float3(-0.0041960863f, -0.7034186147f, 1.7076147010f))));
}

// A gradient at `t`, between two premultiplied colors. SwiftUI's go through Oklab: red to blue is purple on the way, not
// dull. Fading a color out needs none of that.
static inline float4 between(float4 a, float4 b, float t) {
    float4 c = mix(a, b, t);
    if (c.a <= 0.0005f || all(abs(a.rgb * b.a - b.rgb * a.a) < 0.002f)) return c;
    float3 lab = mix(to_lab(a.rgb / max(a.a, 1e-4f)) * a.a, to_lab(b.rgb / max(b.a, 1e-4f)) * b.a, t) / c.a;
    return float4(clamp(from_lab(lab), 0.0f, 1.0f) * c.a, c.a);
}

fragment QuadFOut quad_fs(
    QuadVOut in                    [[stage_in]],
    device const QuadInst *quads   [[buffer(0)]],
    constant FrameUniforms &u      [[buffer(1)]],
    device const ClipRect *clips   [[buffer(2)]],
    constant float2 &target_px     [[buffer(4)]]
) {
    device const QuadInst &q = quads[in.iid];
    float2 pt = frag_pt(in.pos, u.viewport_pt, target_px, u.scale);
    float aa = 0.5f / max(u.scale, 1.0f);
    // Per-instance clip: bit 5 (UI_FLAG_CLIP_INDEX) selects clips[flags >> 16] (rounded);
    // otherwise q.clip is an inline AABB where all-zero is none and zero-area hides the quad.
    float clip_cov = 1.0f;
    if ((q.flags & 32u) != 0u) {
        uint cslot = q.flags >> 16u;
        if (cslot >= 16384u) discard_fragment();
        clip_cov = clip_coverage(clips[cslot], pt, aa);
        if (clip_cov <= 0.0005f) discard_fragment();
    } else if (clip_reject(q.clip, pt)) {
        discard_fragment();
    }

    float2 center = q.rect.xy + q.rect.zw * 0.5f;
    float2 half_sz = q.rect.zw * 0.5f;
    float2 p = pt - center;
    float rad = quad_corner_radius(p, q.radii);
    float max_rad = max(max(float(q.radii.x), float(q.radii.y)), max(float(q.radii.z), float(q.radii.w)));
    bool squircle = (q.flags & 1u) != 0u;

    float d = sdf_rrect(p, half_sz, rad, squircle);
    // Sharp axis-aligned rectangles (panes, 1px hairlines, scrims) use direct half-open corner
    // bounds against `pt` (avoiding `center +/- half_sz` rounding drift) so adjacent quads share
    // an exact boundary with zero 1px gaps or double-blended seams.
    float fill_cov = (max_rad <= 0.01f)
        ? ((within(pt.x, q.rect.x, q.rect.z, u.scale) && within(pt.y, q.rect.y, q.rect.w, u.scale)) ? 1.0f : 0.0f)
        : clamp(0.5f - d / (2.0f * aa), 0.0f, 1.0f);

    // Liquid glass (kind 6) is laid by fs_frosted, which can read what is under it.
    if (q.kind == 6u) discard_fragment();

    // Vibrancy hole: punch alpha (or replace with optional translucent tint) via dual-source
    // mask = fill_cov so NSVisualEffectView shines through even over earlier opaque quads.
    if (q.kind == 1u) {
        float vc = fill_cov * clip_cov;
        if (vc <= 0.0005f) discard_fragment();
        return QuadFOut { float4(q.fill) * vc, float4(0.0f, 0.0f, 0.0f, vc) };
    }

    // Radial Gaussian glow (kind 4): rect = center/half-extents, fill = peak premultiplied, shadow.x = sigma.
    if (q.kind == 4u) {
        float2 ur = p / max(half_sz, float2(1e-4f));
        float d2 = dot(ur, ur);
        if (d2 >= 1.0f) discard_fragment();
        float s0 = float(q.shadow.x);
        float sigma = (s0 > 0.01f) ? s0 : 0.45f;
        float k = 0.5f / (sigma * sigma);
        float edge = exp(-k);
        float fall = clamp((exp(-k * d2) - edge) / max(1.0f - edge, 1e-5f), 0.0f, 1.0f) * (1.0f - d2);
        float4 out_col = float4(q.fill) * (fall * clip_cov);
        if (out_col.a <= 0.0005f) discard_fragment();
        out_col.rgb = dithered(in.pos.xy, out_col);
        return quad_over(out_col);
    }

    // Glass (kind 2 a surface, kind 3 a pill). border: rim width, glow spread, glow strength;
    // shadow: rim sheen, corner catch-light, top-down wash; second_ink: the rim's light.
    if (q.kind == 2u || q.kind == 3u) {
        if (fill_cov <= 0.0005f) discard_fragment();
        float inset = max(-d, 0.0f);
        float bw = max(float(q.border.x), 0.5f);
        float glow_spread = max(float(q.border.y), 1.0f);
        float glow_str = float(q.border.z);
        float top_sheen = float(q.shadow.x);
        float corner_boost = float(q.shadow.y);
        float wash = float(q.shadow.z);

        // A C-infinity smooth two-sided outward normal inside the rounded rect (max_rad prevents midline steps on asymmetric radii).
        float2 k = min(float2(max(max_rad * 1.25f, 12.0f)), max(half_sz * 0.85f, float2(2.0f)));
        float2 d_pos = max(half_sz - p, float2(0.0f));
        float2 d_neg = max(half_sz + p, float2(0.0f));
        float2 raw_n = exp(-d_pos / k) - exp(-d_neg / k);
        float2 n = raw_n / sqrt(dot(raw_n, raw_n) + 0.015f);
        float top_light = clamp(-n.y, 0.0f, 1.0f);
        float bot_bounce = clamp(n.y, 0.0f, 1.0f);
        float diag_tl = pow(clamp(dot(n, normalize(float2(-0.65f, -0.76f))), 0.0f, 1.0f), 2.1f);
        float diag_br = pow(clamp(dot(n, normalize(float2(0.65f, 0.76f))), 0.0f, 1.0f), 2.4f);

        // The highlight takes the rim's hue at full brightness: white when the rim is neutral.
        float3 hi_tint = float3(1.0f);
        if (float(q.second_ink.w) > 0.0005f) {
            float3 unpre = clamp(float3(q.second_ink.rgb) / max(float(q.second_ink.w), 0.0005f), float3(0.0f), float3(1.0f));
            float mx = max(max(unpre.r, unpre.g), max(unpre.b, 0.001f));
            hi_tint = unpre / mx;
        }

        float ny = clamp((pt.y - q.rect.y) / max(q.rect.w, 1.0f), 0.0f, 1.0f);
        float4 out_col = float4(q.fill) * fill_cov;
        if (wash > 0.0005f) {
            float sheen = exp(-ny * 5.2f) * wash * fill_cov;
            out_col.rgb += hi_tint * sheen;
            out_col.a = clamp(out_col.a + sheen * 0.4f, 0.0f, 1.0f);
        }
        if (glow_str > 0.0005f) {
            float fresnel = exp(-inset / (glow_spread * 0.36f)) * fill_cov;
            float dir_w = (q.kind == 3u)
                ? (0.45f + 0.65f * top_light)
                : (0.72f + 0.28f * top_light + 0.14f * bot_bounce + corner_boost * (0.25f * diag_tl + 0.18f * diag_br));
            float g_amt = fresnel * glow_str * dir_w;
            float4 gc = float4(hi_tint * g_amt, clamp(g_amt * 0.82f, 0.0f, 0.88f));
            out_col = gc + out_col * (1.0f - gc.a);
        }
        float inner_cov = clamp(0.5f - (d + bw) / (2.0f * aa), 0.0f, 1.0f);
        float ring = clamp(fill_cov - inner_cov, 0.0f, 1.0f);
        if (ring > 0.0005f && float(q.second_ink.w) > 0.0005f) {
            float rim_w = (q.kind == 3u)
                ? (0.30f + 0.85f * top_light)
                : (0.45f + 0.55f * top_light + 0.25f * bot_bounce + top_sheen * (0.35f * diag_tl + 0.22f * diag_br));
            float4 bc = float4(q.second_ink) * (ring * rim_w);
            // Optional chromatic prism dispersion packed in border.w when QUAD_FROST (bit 4) is unset.
            if ((q.flags & 16u) == 0u && float(q.border.w) > 0.0005f) {
                float prism = float(q.border.w) * ring * (0.35f + 0.65f * (diag_tl + diag_br));
                float3 disp = float3(clamp(-n.x, 0.0f, 1.0f), clamp(abs(n.y), 0.0f, 1.0f) * 0.5f, clamp(n.x, 0.0f, 1.0f));
                bc.rgb += disp * (prism * 0.35f);
            }
            out_col = bc + out_col * (1.0f - clamp(bc.a, 0.0f, 1.0f));
        }
        out_col *= clip_cov;
        if (out_col.a <= 0.0005f) discard_fragment();
        out_col.rgb = dithered(in.pos.xy, out_col);
        return quad_over(out_col);
    }

    // Rounded 2-stop linear gradient (kind 5): fill -> second_ink, shadow.x > 0.5 vertical,
    // border.x + shadow.y optional inner rim.
    if (q.kind == 5u) {
        if (fill_cov <= 0.0005f) discard_fragment();
        float t = (float(q.shadow.x) > 0.5f)
            ? clamp((pt.y - q.rect.y) / max(q.rect.w, 1.0f), 0.0f, 1.0f)
            : clamp((pt.x - q.rect.x) / max(q.rect.z, 1.0f), 0.0f, 1.0f);
        float4 grad = between(float4(q.fill), float4(q.second_ink), t);
        float bw = float(q.border.x);
        float rim_a = float(q.shadow.y);
        float ra = 0.0f;
        if (bw > 0.01f && rim_a > 0.001f) {
            float inner_cov = clamp(0.5f - (d + bw) / (2.0f * aa), 0.0f, 1.0f);
            float ring = clamp(fill_cov - inner_cov, 0.0f, 1.0f);
            ra = clamp(rim_a * ring, 0.0f, 1.0f);
        }
        float4 out_col = float4(ra, ra, ra, ra) + grad * max(fill_cov - ra, 0.0f);
        out_col *= clip_cov;
        if (out_col.a <= 0.0005f) discard_fragment();
        out_col.rgb = dithered(in.pos.xy, out_col);
        return quad_over(out_col);
    }

    // 1. Wallace analytical Gaussian box shadow (drawn outside/behind box).
    float4 out_col = float4(0.0f);
    float blur = float(q.shadow.x);
    float sh_alpha = float(q.shadow.w);
    // Under an opaque inside there is no shadow to see.
    bool has_shadow = blur > 0.01f && sh_alpha > 0.001f && !(float(q.fill.w) >= 0.9999f && d + float(q.border.x) < -aa);
    if (has_shadow) {
        float2 sp = p - float2(0.0f, float(q.shadow.y));
        float sh = shadow_rounded_box(sp, half_sz, shadow_corner_radius(sp, q.radii, blur), blur, max_rad <= 0.01f) * sh_alpha;
        // Premultiplied black shadow.
        out_col = float4(0.0f, 0.0f, 0.0f, sh);
    }

    // 2. Partition the shared outer SDF coverage between inner border ring and interior fill
    //    so outer AA is never double-counted, then composite once over the shadow.
    float4 bc = float4(0.0f);
    float bw = float(q.border.x);
    if (bw > 0.01f && float(q.second_ink.w) > 0.001f) {
        float inner_d = d + bw;
        float inner_cov = clamp(0.5f - inner_d / (2.0f * aa), 0.0f, 1.0f);
        float ring = clamp(fill_cov - inner_cov, 0.0f, 1.0f);
        bc = float4(q.second_ink) * ring;
        // A border that fades away under the top edge.
        float reach = min(float(q.border.y), half_sz.y);
        if (reach > 0.0f) bc *= 1.0f - clamp((p.y + half_sz.y) / reach, 0.0f, 1.0f);
    }
    float4 quad_col = bc + float4(q.fill) * max(fill_cov - bc.a, 0.0f);
    out_col = quad_col + out_col * (1.0f - clamp(quad_col.a, 0.0f, 1.0f));

    out_col *= clip_cov;
    if (out_col.a <= 0.0005f) discard_fragment();
    // A constant fill has no ramp to band; dither only where the shadow ramp is visible.
    if (has_shadow && quad_col.a < 1.0f) {
        out_col.rgb = dithered(in.pos.xy, out_col);
    }
    return quad_over(out_col);
}

static inline float cross2(float2 a, float2 b) { return a.x * b.y - a.y * b.x; }

// Which side of the line from a to b a point is on. Worked out from the same end whichever way the edge is given, so
// that two triangles sharing it agree to the last bit and leave no pixel between them.
static inline float edge_side(float2 a, float2 b, float2 p) {
    bool turned = a.x > b.x || (a.x == b.x && a.y > b.y);
    float2 from = turned ? b : a, to = turned ? a : b;
    float d = cross2(to - from, p - from);
    return turned ? -d : d;
}

// `v` leads from the edge's start to the point. Inside and past an end the edge is as far as that end, or a thin
// triangle would be faint along the line its short edge lies on.
static inline float tri_edge_cov(float d, float2 e, float2 v, float sgn, float aa, bool sharp) {
    if (!sharp) {
        float along = dot(v, e), all = dot(e, e);
        if (d > 0.0f && along < 0.0f) d = length(v);
        else if (d > 0.0f && along > all) d = length(v - e);
        return clamp(0.5f + d / (2.0f * aa), 0.0f, 1.0f);
    }
    float2 dir = e * sgn;
    bool tl = (dir.y < 0.0f) || (dir.y == 0.0f && dir.x > 0.0f);
    return (d > 0.0f || (d == 0.0f && tl)) ? 1.0f : 0.0f;
}

// One 64-byte Gouraud-shaded triangle over its padded bounding quad for analytical edge AA.
vertex QuadVOut tri_vs(
    uint vid [[vertex_id]], uint iid [[instance_id]],
    device const TriInst *tris [[buffer(0)]], constant FrameUniforms &u [[buffer(1)]]
) {
    device const TriInst &t = tris[iid];
    float2 lo = min(t.a, min(t.b, t.c)) - 1.5f, hi = max(t.a, max(t.b, t.c)) + 1.5f;
    float2 c[6] = { { lo.x, lo.y }, { hi.x, lo.y }, { lo.x, hi.y }, { hi.x, lo.y }, { hi.x, hi.y }, { lo.x, hi.y } };
    float2 pt = c[vid];
    float2 ndc = to_ndc_pt(pt, u.viewport_pt);
    return QuadVOut { float4(ndc, 0.0f, 1.0f), pt, iid };
}

fragment float4 tri_fs(
    QuadVOut in                  [[stage_in]],
    device const TriInst *tris   [[buffer(0)]],
    constant FrameUniforms &u    [[buffer(1)]],
    device const ClipRect *clips [[buffer(2)]],
    constant float2 &target_px   [[buffer(4)]]
) {
    device const TriInst &t = tris[in.iid];
    float2 pt = frag_pt(in.pos, u.viewport_pt, target_px, u.scale);
    float aa = 0.5f / max(u.scale, 1.0f);
    float clip_cov = 1.0f;
    uint cix = t.meta.x;
    if (cix != 0xFFFFFFFFu && cix < 16384u) {
        clip_cov = clip_coverage(clips[cix], pt, aa);
        if (clip_cov <= 0.0005f) discard_fragment();
    }
    float2 e0 = t.b - t.a, e1 = t.c - t.b, e2 = t.a - t.c;
    float area2 = cross2(e0, t.c - t.a);
    if (abs(area2) < 1e-5f) discard_fragment();
    float sgn = area2 >= 0.0f ? 1.0f : -1.0f;
    uint fl = t.meta.y;
    float c0 = tri_edge_cov(sgn * edge_side(t.a, t.b, pt) / max(length(e0), 1e-5f), e0, pt - t.a, sgn, aa, (fl & 8u) != 0u);
    float c1 = tri_edge_cov(sgn * edge_side(t.b, t.c, pt) / max(length(e1), 1e-5f), e1, pt - t.b, sgn, aa, (fl & 16u) != 0u);
    float c2 = tri_edge_cov(sgn * edge_side(t.c, t.a, pt) / max(length(e2), 1e-5f), e2, pt - t.c, sgn, aa, (fl & 32u) != 0u);
    float cov = min(c0, min(c1, c2)) * clip_cov;
    if (cov <= 0.0005f) discard_fragment();
    float wa = cross2(e1, pt - t.b) / area2;
    float wc = cross2(e0, pt - t.a) / area2;
    float3 w = max(float3(wa, 1.0f - wa - wc, wc), float3(0.0f));
    w /= max(w.x + w.y + w.z, 1e-6f);
    float4 col = (float4(t.ink_a) * w.x + float4(t.ink_b) * w.y + float4(t.ink_c) * w.z) * cov;
    if (col.a <= 0.0005f) discard_fragment();
    if (!(all(t.ink_a == t.ink_b) && all(t.ink_a == t.ink_c))) {
        col.rgb = dithered(in.pos.xy, col);
    }
    return col;
}

vertex GlyphVOut glyph_vs(
    uint vid [[vertex_id]],
    uint iid [[instance_id]],
    device const GlyphInst *glyphs [[buffer(0)]],
    constant FrameUniforms &u      [[buffer(1)]]
) {
    device const GlyphInst &g = glyphs[iid];
    // Text at rest and every icon sit on whole pixels, where px0 is g.pos and frac and grow are
    // zero. A run in motion (TextRun.shift) sits between pixels: its quad stays on the grid, a
    // pixel wider and taller, and glyph_fs moves the coverage by frac inside it.
    float2 px0 = floor(g.pos);
    float2 frac = g.pos - px0;
    float2 grow = ceil(frac);
    float2 sz  = float2(g.size);
    float2 uv0 = float2(g.uv_pos);
    float2 uvs = float2(g.uv_size);

    float2 offs[6] = {
        float2(0.0f, 0.0f), float2(1.0f, 0.0f), float2(0.0f, 1.0f),
        float2(1.0f, 0.0f), float2(1.0f, 1.0f), float2(0.0f, 1.0f)
    };
    float2 o = offs[vid];
    if (g.size.x < 0.0f) {
        // Zoomed (View.zoom): exactly where it belongs, with a pixel around it for the soft edge.
        sz = abs(sz);
        float2 at = o * (sz + 2.0f) - 1.0f;
        GlyphVOut z;
        z.pt = (g.pos + at) / max(u.scale, 1e-4f);
        z.pos = float4(to_ndc_pt(z.pt, u.viewport_pt), 0.0f, 1.0f);
        z.uv = uv0 + at / max(sz, float2(1e-3f)) * uvs;
        z.cell = float2(0.0f);
        z.color = g.color;
        z.clip_ix = g.clip_ix;
        z.frac = float2(0.0f);
        z.size = sz;
        z.box = float4(uv0, uvs);
        return z;
    }
    float2 px = px0 + o * sz + o * grow;
    float2 pt = px / max(u.scale, 1e-4f);
    float2 ndc = to_ndc_pt(pt, u.viewport_pt);
    GlyphVOut out;
    out.pos = float4(ndc, 0.0f, 1.0f);
    out.uv = uv0 + o * uvs + o * grow * (uvs / max(sz, float2(1.0f)));
    out.pt = pt;
    out.cell = o * sz + o * grow;
    out.color = g.color;
    out.clip_ix = g.clip_ix;
    out.frac = frac;
    out.size = sz;
    out.box = float4(0.0f);
    return out;
}

// One texel of a zoomed glyph. Outside its own bitmap the atlas holds something else, which counts as empty.
static inline float glyph_texel(texture2d<float> atlas, float2 t, float2 size, float2 origin) {
    if (t.x < 0.0f || t.y < 0.0f || t.x >= size.x || t.y >= size.y) return 0.0f;
    return atlas.read(uint2(origin + t)).r;
}

fragment float4 glyph_fs(
    GlyphVOut in                  [[stage_in]],
    constant FrameUniforms &u     [[buffer(1)]],
    texture2d<float> atlas        [[texture(0)]],
    device const ClipRect *clips  [[buffer(2)]],
    constant float2 &target_px    [[buffer(4)]]
) {
    float coverage_scale = 1.0f;
    // Bits 0..15 select one of MAX_CLIPS (0xFFFF = none); bits 16..29 carry a 14-bit vertical
    // edge feather in 1/64 pt.
    uint slot = in.clip_ix & 0xFFFFu;
    if (slot < 16384u) {
        float2 pt = frag_pt(in.pos, u.viewport_pt, target_px, u.scale);
        ClipRect cr = clips[slot];
        float aa = 0.5f / max(u.scale, 1.0f);
        float cc = clip_coverage(cr, pt, aa);
        if (cc <= 0.0005f) discard_fragment();
        coverage_scale = cc;
        float4 box = cr.rect;
        uint feather = (in.clip_ix >> 16) & 0x3FFFu;
        if (feather != 0u) {
            float edge = min(pt.y - box.y, box.y + box.w - pt.y);
            coverage_scale *= saturate(edge * (64.0f / float(feather)));
        }
    }
    constexpr sampler s(mag_filter::nearest, min_filter::nearest, address::clamp_to_edge);
    float cov;
    if (in.box.z > 0.0f) {
        float2 dim = float2(atlas.get_width(), atlas.get_height());
        float2 origin = round(in.box.xy * dim), size = round(in.box.zw * dim);
        float2 t = in.uv * dim - origin - 0.5f;
        float2 t0 = floor(t), f = t - t0;
        cov = mix(mix(glyph_texel(atlas, t0, size, origin), glyph_texel(atlas, t0 + float2(1.0f, 0.0f), size, origin), f.x),
                  mix(glyph_texel(atlas, t0 + float2(0.0f, 1.0f), size, origin), glyph_texel(atlas, t0 + 1.0f, size, origin), f.x), f.y);
    } else {
        cov = atlas.sample(s, in.uv).r;
    }
    if (in.frac.x > 0.0f || in.frac.y > 0.0f) {
        // The glyph is frac of a pixel right of and below this pixel grid, so each pixel takes its
        // own texel and the ones to the left and above, weighted by frac: the bitmap moved by a
        // fraction of a pixel. A texel outside the glyph's own bitmap counts as empty, whatever
        // the atlas holds there.
        float2 texel = 1.0f / float2(atlas.get_width(), atlas.get_height());
        float2 here = step(in.cell, in.size);
        float2 back = step(float2(1.0f), in.cell);
        float c00 = cov * here.x * here.y;
        float c10 = atlas.sample(s, in.uv - float2(texel.x, 0.0f)).r * back.x * here.y;
        float c01 = atlas.sample(s, in.uv - float2(0.0f, texel.y)).r * here.x * back.y;
        float c11 = atlas.sample(s, in.uv - texel).r * back.x * back.y;
        cov = mix(mix(c00, c10, in.frac.x), mix(c01, c11, in.frac.x), in.frac.y);
    }
    if (cov <= 0.002f) discard_fragment();
    cov *= coverage_scale;
    if (cov <= 0.002f) discard_fragment();
    return float4(in.color) * cov;
}

// One icon instance from the premultiplied BGRA8 icon atlas, positioned by glyph_vs: positive color.a
// tints an alpha-mask symbol with a premultiplied color; negative color.a scales a full-color
// icon's opacity by -color.a; zero draws the texel at full opacity.
fragment float4 icon_fs(
    GlyphVOut in                  [[stage_in]],
    constant FrameUniforms &u     [[buffer(1)]],
    texture2d<float> icon_atlas   [[texture(0)]],
    device const ClipRect *clips  [[buffer(2)]],
    constant float2 &target_px    [[buffer(4)]]
) {
    float clip_cov = 1.0f;
    if (in.clip_ix != 0xFFFFFFFFu && in.clip_ix < 16384u) {
        float aa = 0.5f / max(u.scale, 1.0f);
        clip_cov = clip_coverage(clips[in.clip_ix], frag_pt(in.pos, u.viewport_pt, target_px, u.scale), aa);
        if (clip_cov <= 0.0005f) discard_fragment();
    }
    constexpr sampler s(mag_filter::linear, min_filter::linear, address::clamp_to_edge);
    float2 uv = in.uv;
    if (in.box.z > 0.0f) {
        float2 half_texel = 0.5f / float2(icon_atlas.get_width(), icon_atlas.get_height());
        float2 lo = in.box.xy, hi = in.box.xy + in.box.zw;
        if (any(uv < lo) || any(uv > hi)) discard_fragment();
        uv = clamp(uv, lo + half_texel, hi - half_texel);
    }
    float4 tex = icon_atlas.sample(s, uv);
    if (tex.a <= 0.002f) discard_fragment();
    float4 tint = float4(in.color);
    if (tint.a > 0.001f) {
        return tint * (tex.a * clip_cov);
    }
    float op = tint.a < -0.001f ? -tint.a : 1.0f;
    return tex * (op * clip_cov);
}

// One stroke instance covers its curve's bounding box plus a point of feather; the fragment shader
// keeps only what lies within half_width of the centre line and inside the arc window.
vertex StrokeVOut stroke_vs(
    uint vid [[vertex_id]],
    uint iid [[instance_id]],
    device const StrokeInst *strokes [[buffer(0)]],
    constant FrameUniforms &u      [[buffer(1)]]
) {
    device const StrokeInst &s = strokes[iid];
    float pad = float(s.end_w.z) + 2.0f;
    float2 lo;
    float2 hi;
    if (s.meta.w == 2u) {
        // Only the part of the circle that is drawn: its two ends, and every side of the circle it passes.
        float2 c = s.ctrl.xy;
        float r = float(s.end_w.x), sweep = s.ctrl.w - s.ctrl.z;
        float a = s.ctrl.z + sweep * float(s.arc.x), b = s.ctrl.z + sweep * float(s.arc.y);
        float from = min(a, b), to = max(a, b);
        float2 e0 = float2(cos(from), sin(from)), e1 = float2(cos(to), sin(to));
        lo = min(e0, e1);
        hi = max(e0, e1);
        for (int k = 0; k < 4; k++) {
            float side = float(k) * 1.5707963f;
            if (side + 6.2831853f * ceil((from - side) / 6.2831853f) > to) continue;
            float2 at = k == 0 ? float2(1.0f, 0.0f) : k == 1 ? float2(0.0f, 1.0f) : k == 2 ? float2(-1.0f, 0.0f) : float2(0.0f, -1.0f);
            lo = min(lo, at);
            hi = max(hi, at);
        }
        lo = c + lo * r - pad;
        hi = c + hi * r + pad;
    } else {
        float2 p0 = s.ctrl.xy;
        float2 p1 = s.ctrl.zw;
        float2 p2 = s.end_w.xy;
        lo = min(p0, min(p1, p2)) - pad;
        hi = max(p0, max(p1, p2)) + pad;
    }
    float2 corners[6] = {
        float2(lo.x, lo.y), float2(hi.x, lo.y), float2(lo.x, hi.y),
        float2(hi.x, lo.y), float2(hi.x, hi.y), float2(lo.x, hi.y)
    };
    float2 pt = corners[vid];
    float2 ndc = to_ndc_pt(pt, u.viewport_pt);
    StrokeVOut out;
    out.pos = float4(ndc, 0.0f, 1.0f);
    out.pt = pt;
    out.iid = iid;
    return out;
}

static inline float2 bezier_at(float2 p0, float2 p1, float2 p2, float t) {
    float m = 1.0f - t;
    return m * m * p0 + 2.0f * m * t * p1 + t * t * p2;
}

// The t on a quadratic Bézier nearest p, by five Newton steps from the midpoint.
static inline float bezier_t(float2 p, float2 p0, float2 p1, float2 p2) {
    float t = 0.5f;
    for (int i = 0; i < 5; i++) {
        float u = 1.0f - t;
        float2 b = bezier_at(p0, p1, p2, t);
        float2 db = 2.0f * u * (p1 - p0) + 2.0f * t * (p2 - p1);
        t = clamp(t - dot(b - p, db) / (dot(db, db) + 1e-5f), 0.0f, 1.0f);
    }
    return t;
}

// Antiderivative of sqrt(u^2 + d2) for exact quadratic Bézier arc length (factor of 2 cancels).
static inline float bezier_speed_int(float u, float d2, float eps) {
    float r = sqrt(u * u + d2);
    float lt = (d2 > eps) ? (d2 * sign(u) * log(max((abs(u) + r) / sqrt(d2), 1.0f))) : 0.0f;
    return 0.5f * (u * r + lt);
}

// Half-arc-length integral int_0^t |a + x*b| dx where a = p1 - p0, b = p0 - 2*p1 + p2.
static inline float bezier_arc_len(float2 a, float2 b, float t) {
    float c2 = dot(a, a);
    float a2 = dot(b, b);
    if (a2 <= 1e-4f * c2) return t * length(a + (0.5f * t) * b);
    float sa = sqrt(a2);
    float u0 = dot(a, b) / sa;
    float u1 = u0 + sa * t;
    float d2 = max(c2 - u0 * u0, 0.0f);
    float eps = 1e-10f * max(c2, a2);
    return max((bezier_speed_int(u1, d2, eps) - bezier_speed_int(u0, d2, eps)) / sa, 0.0f);
}

// Safeguarded Newton inversion of normalized arc length target in (0, 1) to parameter t.
static inline float bezier_t_for_s(float2 a, float2 b, float total, float target) {
    if (target <= 0.0f || target >= 1.0f || total <= 1e-6f) return target;
    float goal = target * total;
    float lo = 0.0f;
    float hi = 1.0f;
    float t = target;
    for (int i = 0; i < 6; i++) {
        float err = bezier_arc_len(a, b, t) - goal;
        if (abs(err) <= 1e-5f * total) return t;
        if (err < 0.0f) { lo = t; } else { hi = t; }
        float spd = length(a + t * b);
        float cand = (spd > 1e-5f) ? (t - err / spd) : (0.5f * (lo + hi));
        t = (cand > lo && cand < hi) ? cand : (0.5f * (lo + hi));
    }
    return t;
}

fragment float4 stroke_fs(
    StrokeVOut in                    [[stage_in]],
    device const StrokeInst *strokes [[buffer(0)]],
    constant FrameUniforms &u        [[buffer(1)]],
    device const ClipRect *clips     [[buffer(2)]],
    constant float2 &target_px       [[buffer(4)]]
) {
    device const StrokeInst &s = strokes[in.iid];
    float aa = 0.75f / max(u.scale, 1.0f);
    float clip_cov = 1.0f;
    uint cix = s.meta.x;
    float2 pt = frag_pt(in.pos, u.viewport_pt, target_px, u.scale);
    if (cix != 0xFFFFFFFFu && cix < 16384u) {
        clip_cov = clip_coverage(clips[cix], pt, 0.5f / max(u.scale, 1.0f));
        if (clip_cov <= 0.0005f) discard_fragment();
    }
    float hw = float(s.end_w.z);
    float len = float(s.end_w.w);
    float2 p = pt;
    float s0 = float(s.arc.x);
    float s1 = float(s.arc.y);
    float feather = float(s.arc.z);
    float period = float(s.arc.w);
    bool dashed = (s.meta.z & 16u) != 0u && period > 0.01f;
    bool is_arc = (s.meta.w == 2u);
    float d;
    float t;
    if (is_arc) {
        // Where p falls along the swept angle, as a fraction of the sweep. Wrapping forward into
        // [0, 2*pi), or back into (-2*pi, 0] when the sweep runs the other way, keeps a sweep past
        // 180 degrees whole: rounding to the nearest full turn folds anything wider than a half
        // circle back on itself and cuts its far side off.
        float2 c = s.ctrl.xy;
        float2 v = p - c;
        d = abs(length(v) - float(s.end_w.x));
        float a0 = s.ctrl.z;
        float sweep = s.ctrl.w - a0;
        float ang = (dot(v, v) < 1e-12f) ? a0 : atan2(v.y, v.x);
        float rel = fmod(ang - a0, 6.2831853f);
        if (sweep >= 0.0f) {
            if (rel < 0.0f) rel += 6.2831853f;
        } else if (rel > 0.0f) {
            rel -= 6.2831853f;
        }
        t = (sweep == 0.0f) ? 0.0f : rel / sweep;
    } else {
        float2 p0 = s.ctrl.xy;
        float2 p1 = s.ctrl.zw;
        float2 p2 = s.end_w.xy;
        t = bezier_t(p, p0, p1, p2);
        d = length(p - bezier_at(p0, p1, p2, t));
    }
    bool use_arc_len = false;
    float2 ba = float2(0.0f);
    float2 bb = float2(0.0f);
    float bez_total = 0.0f;
    float t_raw = t;
    if (!is_arc && (s0 > 0.0f || s1 < 1.0f || feather > 0.01f || dashed)) {
        float2 p0 = s.ctrl.xy;
        float2 p1 = s.ctrl.zw;
        float2 p2 = s.end_w.xy;
        ba = p1 - p0;
        bb = p0 - 2.0f * p1 + p2;
        if (dot(bb, bb) > 1e-4f * dot(ba, ba)) {
            bez_total = bezier_arc_len(ba, bb, 1.0f);
            if (bez_total > 1e-6f) {
                use_arc_len = true;
                t = (t_raw <= 0.0f) ? 0.0f : ((t_raw >= 1.0f) ? 1.0f : clamp(bezier_arc_len(ba, bb, t_raw) / bez_total, 0.0f, 1.0f));
            }
        }
    }
    // A round cap is a disc of the half width at each end of the visible window, so its distance
    // folds in before the window discards anything: a sliced line and a ring alike keep a clean
    // round end instead of a butt cut, and only the ends the window actually shows get a cap.
    if ((s.meta.z & 1u) != 0u) {
        float2 e0;
        float2 e1;
        if (is_arc) {
            float2 c = s.ctrl.xy;
            float r = float(s.end_w.x);
            float a0 = s.ctrl.z;
            float sweep = s.ctrl.w - a0;
            e0 = c + r * float2(cos(a0 + sweep * s0), sin(a0 + sweep * s0));
            e1 = c + r * float2(cos(a0 + sweep * s1), sin(a0 + sweep * s1));
        } else {
            float2 p0 = s.ctrl.xy;
            float2 p1 = s.ctrl.zw;
            float2 p2 = s.end_w.xy;
            float t0 = use_arc_len ? bezier_t_for_s(ba, bb, bez_total, s0) : s0;
            float t1 = use_arc_len ? bezier_t_for_s(ba, bb, bez_total, s1) : s1;
            e0 = bezier_at(p0, p1, p2, t0);
            e1 = bezier_at(p0, p1, p2, t1);
        }
        float d0 = length(p - e0);
        float d1 = length(p - e1);
        float cap_d = min(d0, d1);
        if (t < s0 || t > s1) {
            if (cap_d > hw + aa) discard_fragment();
            d = cap_d;
            t = (d0 <= d1) ? s0 : s1;
        } else {
            d = min(d, cap_d);
        }
    } else {
        if (t < s0 || t > s1) discard_fragment();
        if (!is_arc) {
            float2 p0 = s.ctrl.xy;
            float2 p1 = s.ctrl.zw;
            float2 p2 = s.end_w.xy;
            if (s0 <= 0.0f && t_raw <= 0.0f) {
                float2 tg0 = p1 - p0;
                if (dot(tg0, tg0) < 1e-8f) tg0 = p2 - p0;
                if (dot(p - p0, tg0) < 0.0f) discard_fragment();
            }
            if (s1 >= 1.0f && t_raw >= 1.0f) {
                float2 tg1 = p2 - p1;
                if (dot(tg1, tg1) < 1e-8f) tg1 = p2 - p0;
                if (dot(p - p2, tg1) > 0.0f) discard_fragment();
            }
        }
    }
    float cov = clamp((hw + 0.5f * aa - d) / max(aa, 1e-4f), 0.0f, 1.0f) * clip_cov;
    if (cov <= 0.002f) discard_fragment();
    float fade = 1.0f;
    if (feather > 0.01f) {
        float span = max(len * u.scale, 1e-3f);
        fade = clamp((t - s0) * span / feather, 0.0f, 1.0f);
        fade = fade * fade;
    }
    if (dashed) {
        float duty = float(s.meta.y) / 255.0f;
        if (fract(t * len / period) > duty) discard_fragment();
    }
    float4 ink = float4(s.ink);
    float a = ink.a * cov * fade;
    if (a <= 0.0005f) discard_fragment();
    float4 out_col = float4(ink.rgb * cov * fade, a);
    if (feather > 0.01f) {
        out_col.rgb = dithered(in.pos.xy, out_col);
    }
    return out_col;
}

// One image instance is its rect as two triangles, its texture coordinates spread across it.
vertex ImageVOut image_vs(
    uint vid [[vertex_id]],
    uint iid [[instance_id]],
    device const ImageInst *images [[buffer(0)]],
    constant FrameUniforms &u      [[buffer(1)]]
) {
    device const ImageInst &m = images[iid];
    float2 offs[6] = {
        float2(0.0f, 0.0f), float2(1.0f, 0.0f), float2(0.0f, 1.0f),
        float2(1.0f, 0.0f), float2(1.0f, 1.0f), float2(0.0f, 1.0f)
    };
    float2 o = offs[vid];
    float2 pt = m.rect.xy + o * m.rect.zw;
    float2 ndc = to_ndc_pt(pt, u.viewport_pt);
    ImageVOut out;
    out.pos = float4(ndc, 0.0f, 1.0f);
    out.pt = pt;
    out.uv = mix(m.uv.xy, m.uv.zw, o);
    out.iid = iid;
    return out;
}

// The texture has straight alpha unless bit 0 of `texels` says an external texture's are premultiplied already: premultiply, then tint.
fragment float4 image_fs(
    ImageVOut in                   [[stage_in]],
    device const ImageInst *images [[buffer(0)]],
    constant uint &texels          [[buffer(1)]],
    device const ClipRect *clips   [[buffer(2)]],
    constant FrameUniforms &u      [[buffer(3)]],
    constant float2 &target_px     [[buffer(4)]],
    texture2d<float> tex           [[texture(0)]]
) {
    device const ImageInst &m = images[in.iid];
    float clip_cov = 1.0f;
    float2 pt = frag_pt(in.pos, u.viewport_pt, target_px, u.scale);
    if ((m.flags & 32u) != 0u) {
        uint cslot = m.flags >> 16u;
        if (cslot >= 16384u) discard_fragment();
        clip_cov = clip_coverage(clips[cslot], pt, 0.5f / max(u.scale, 1.0f));
        if (clip_cov <= 0.0005f) discard_fragment();
    } else if (clip_reject(m.clip, pt)) {
        discard_fragment();
    }
    constexpr sampler s(mag_filter::linear, min_filter::linear, address::clamp_to_edge);
    float4 c = tex.sample(s, in.uv);
    float4 pm = (texels & 1u) != 0u ? c : float4(c.rgb * c.a, c.a);
    float4 out_col = pm * float4(m.tint) * clip_cov;
    if (out_col.a <= 0.0005f) discard_fragment();
    return out_col;
}

constant float3 LUMA = float3(0.2126390f, 0.7151687f, 0.0721923f);

// Frosted backdrop. The screen is shrunk to half-point pixels, then blurred by a 9-tap separable Gaussian four times, at
// two spacings (horizontal then vertical each), for a wide, smooth blur.
struct GlassStep { uint2 from; float2 apart; };

constant float BLUR_WEIGHTS[5] = { 0.2270270270f, 0.1945945946f, 0.1216216216f, 0.0540540541f, 0.0162162162f };

// Each pixel is the average of four taps. `apart` 0 puts them between the four pixels it covers, for half the size.
kernel void glass_shrink(
    uint2 i                           [[thread_position_in_grid]],
    constant GlassStep &at            [[buffer(0)]],
    texture2d<float> src              [[texture(0)]],
    texture2d<float, access::write> dst [[texture(1)]]
) {
    constexpr sampler s(mag_filter::linear, min_filter::linear, address::clamp_to_edge);
    uint2 px = at.from + i, size = uint2(dst.get_width(), dst.get_height());
    if (any(px >= size)) return;
    float2 uv = (float2(px) + 0.5f) / float2(size), o = at.apart;
    if (o.x == 0.0f) { dst.write(src.sample(s, uv, level(0.0f)), px); return; }
    dst.write(0.25f * (src.sample(s, uv + o, level(0.0f)) + src.sample(s, uv - o, level(0.0f)) +
                       src.sample(s, uv + float2(o.x, -o.y), level(0.0f)) + src.sample(s, uv - float2(o.x, -o.y), level(0.0f))), px);
}

kernel void glass_blur(
    uint2 i                           [[thread_position_in_grid]],
    constant GlassStep &at            [[buffer(0)]],
    texture2d<float> src              [[texture(0)]],
    texture2d<float, access::write> dst [[texture(1)]]
) {
    constexpr sampler s(mag_filter::linear, min_filter::linear, address::clamp_to_edge);
    uint2 px = at.from + i, size = uint2(dst.get_width(), dst.get_height());
    if (any(px >= size)) return;
    float2 uv = (float2(px) + 0.5f) / float2(size);
    float4 acc = src.sample(s, uv, level(0.0f)) * BLUR_WEIGHTS[0];
    for (uint k = 1u; k < 5u; k++) {
        float2 o = at.apart * float(k);
        acc += (src.sample(s, uv + o, level(0.0f)) + src.sample(s, uv - o, level(0.0f))) * BLUR_WEIGHTS[k];
    }
    dst.write(acc, px);
}

struct FrostedVOut {
    float4 pos [[position]];
    float2 pt;
};

// Dual-source output: color(0) index(0) is the frosted color at coverage k, index(1) carries the
// blurred alpha so the alpha channel blends to mix(dst.a, blurred.a, k) instead of saturating to opaque.
struct FrostedFOut {
    float4 color  [[color(0), index(0)]];
    float4 source [[color(0), index(1)]];
};

vertex FrostedVOut vs_frosted(
    uint vid [[vertex_id]],
    constant FrostUniforms &f [[buffer(0)]]
) {
    float2 lo = f.rect.xy - 1.0f - f.pad.x;
    float2 hi = f.rect.xy + f.rect.zw + 1.0f + f.pad.x;
    float2 corners[6] = {
        float2(lo.x, lo.y), float2(hi.x, lo.y), float2(lo.x, hi.y),
        float2(hi.x, lo.y), float2(hi.x, hi.y), float2(lo.x, hi.y)
    };
    float2 pt = corners[vid];
    FrostedVOut out;
    out.pos = float4(to_ndc_pt(pt, f.viewport_pt), 0.0f, 1.0f);
    out.pt = pt;
    return out;
}

// What is behind glass, from sharp to widely blurred, `soft` has it at half and a quarter of the size,
// `widest` is the blur of `wide` in points.
struct Behind { texture2d<float> sharp, soft, light, wide; float widest; };

// What is at `uv`, blurred by about `sigma` points.
static inline float3 behind(Behind b, float2 uv, float sigma) {
    constexpr sampler s(mag_filter::linear, min_filter::linear, mip_filter::linear, address::clamp_to_edge);
    if (sigma >= 5.0f) return mix(b.light.sample(s, uv, level(0.0f)).rgb, b.wide.sample(s, uv, level(0.0f)).rgb, saturate((sigma - 5.0f) / (b.widest - 5.0f)));
    if (sigma < 0.35f) return mix(b.sharp.sample(s, uv, level(0.0f)).rgb, b.soft.sample(s, uv, level(0.0f)).rgb, saturate(sigma / 0.35f));
    // Nine taps of a picture that is already a little soft.
    float fine = min(sigma, 2.0f), lod = saturate(fine * 1.2f - 0.5f);
    float2 o = 1.3f * fine / (float2(b.light.get_width(), b.light.get_height()) * 2.0f);
    float3 c = b.soft.sample(s, uv, level(lod)).rgb * 0.4444444f;
    c += (b.soft.sample(s, uv + float2(o.x, 0.0f), level(lod)).rgb + b.soft.sample(s, uv - float2(o.x, 0.0f), level(lod)).rgb
        + b.soft.sample(s, uv + float2(0.0f, o.y), level(lod)).rgb + b.soft.sample(s, uv - float2(0.0f, o.y), level(lod)).rgb) * 0.1111111f;
    c += (b.soft.sample(s, uv + o, level(lod)).rgb + b.soft.sample(s, uv - o, level(lod)).rgb
        + b.soft.sample(s, uv + float2(o.x, -o.y), level(lod)).rgb + b.soft.sample(s, uv - float2(o.x, -o.y), level(lod)).rgb) * 0.0277778f;
    return sigma > 2.0f ? mix(c, b.light.sample(s, uv, level(0.0f)).rgb, (sigma - 2.0f) / 3.0f) : c;
}

// Liquid glass (QuadInst kind 6): a clear pane whose edge curves away like a lens. The numbers come from measuring the
// glass of iOS 27 over plain colors, ramps and lines.
//   border: how wide the curved edge is, how far it bends light, the blur (all in points), opacity.
//   A blur below 0 makes it the lens of a control: minus the size it shows things at, and 2 more for each quarter point of blur.
//   shadow: the drop shadow's blur, color dispersion, how much color comes through, the shadow's opacity.
//   radii: the corners, then how much the middle grays are lifted, how much light (or below 0 dark) detail stays sharp, how dark the
//   hairline around it is over white.
//   fill: what it adds, and how much of the light behind it it takes away. 2 and more is colored glass: 2 for none of
//   what is behind it, more to darken over something dark, less to pale over something light.
//   second_ink: the light its edge catches from above and below, then the radius of the lower corners. Below 0 there is a
//   tail instead: -1 to -2 is where along the lower side, -3 to -4 along the upper one.
struct Glass {
    float2 n;      // the way out
    float d;       // to the edge, negative inside
    float alpha;
    float shade;   // of the drop shadow
    float bezel, lens, sigma, spread, vivid, bow, clarity, edge;
    float thick;   // from its middle to its nearest edge
    float stain, solid;
    float low;     // to its lower side
    float held;    // 1 for the lens of a control
    float under;   // how deep it is inside the same shape 6 points further down
    float2 away;   // how much further from its middle it shows what is behind it, at this point
    float4 fill, ink;
};

// The point of a popover, 32 points wide and 13 high, grown out of the edge at `mid`. `side` is 1 below and -1 above.
static inline Glass tailed(Glass g, float2 p, float mid, float half_h, float side) {
    float2 at = float2(p.x - mid, p.y * side - half_h);
    float x = sqrt(at.x * at.x + 1.7f);
    float d = max(dot(float2(x, at.y - 14.4f), float2(0.734f, 0.679f)), -16.0f - at.y);
    float h = saturate(0.5f + 0.125f * (g.d - d));
    g.d = mix(g.d, d, h) - 4.0f * h * (1.0f - h);
    float2 n = mix(g.n, float2(0.734f * at.x / x, 0.679f * side), h);
    g.n = n / max(length(n), 0.35f);
    return g;
}

static inline Glass glass_of(device const QuadInst &q, float2 pt, float aa) {
    float2 half_sz = q.rect.zw * 0.5f;
    float2 p = pt - (q.rect.xy + half_sz);
    float low = float(q.second_ink.w);
    float rad = max(p.y > 0.0f && low > 0.0f ? low : float(q.radii.x), 0.0f);
    Glass g;
    g.d = sdf_rrect(p, half_sz, rad, (q.flags & 1u) != 0u);
    g.alpha = clamp(float(q.border.w), 0.0f, 1.0f);
    g.thick = min(half_sz.x, half_sz.y);
    g.low = half_sz.y - p.y;
    float turn = min(rad, g.thick);
    float2 below = abs(p - float2(0.0f, 6.0f)) - (half_sz - turn);
    g.under = turn - length(max(below, float2(0.0f))) - min(max(below.x, below.y), 0.0f);
    // Small glass is thinner: its edge is narrower and bends less.
    g.bezel = clamp(float(q.border.x), 0.5f, max(g.thick * 0.6666667f, 0.5f));
    // Except the lens of a control, whose edge is always the same.
    float z = -float(q.border.z);
    g.held = z > 0.0f ? 1.0f : 0.0f;
    g.lens = float(q.border.y) * (z > 0.0f ? 1.0f : min(g.thick / 45.0f, 1.0f));
    float2 corner = abs(p) - (half_sz - float2(min(max(rad, g.bezel), g.thick)));
    g.n = (corner.x > 0.0f && corner.y > 0.0f) ? normalize(corner)
        : (corner.x > corner.y ? float2(1.0f, 0.0f) : float2(0.0f, 1.0f));
    g.n *= sign(p);
    g.sigma = z > 0.0f ? floor(z * 0.5f) * 0.25f : -z;
    float size = z > 0.0f ? clamp(z - 2.0f * floor(z * 0.5f), 0.2f, 2.0f) : 1.0f;
    g.away = p * (1.0f / size - 1.0f);
    g.lens /= size;
    g.spread = float(q.shadow.y);
    g.vivid = float(q.shadow.z);
    g.bow = float(q.radii.y);
    g.clarity = float(q.radii.z);
    g.edge = float(q.radii.w);
    g.fill = float4(q.fill);
    g.solid = g.fill.a > 1.01f ? 1.0f : 0.0f;
    g.stain = g.solid * (g.fill.a - 2.0f);
    g.fill.a = min(g.fill.a, 1.0f);
    g.ink = float4(q.second_ink);
    float sb = float(q.shadow.x);
    g.shade = (sb > 0.01f && float(q.shadow.w) > 0.001f && g.d > -aa)
        ? shadow_rounded_box(p - float2(0.0f, sb * 0.24f), half_sz, rad, sb, false) * float(q.shadow.w) : 0.0f;
    if (low < 0.0f) g = tailed(g, p, (fract(-low) - 0.5f) * q.rect.z, half_sz.y, low < -2.5f ? -1.0f : 1.0f);
    return g;
}

// A piece that is more see-through than its group, `most`, is smaller instead, so that it can grow out of another.
static inline Glass thinned(Glass g, float most) {
    float part = saturate(g.alpha / max(most, 1e-3f));
    g.d += (1.0f - part) * g.thick;
    g.under -= (1.0f - part) * g.thick;
    g.shade *= part;
    g.alpha = most;
    return g;
}

// Two pieces of glass as one body. Closer than half of `melt` a neck grows between them, everything in it changes
// smoothly from one to the other. Edges that run side by side don't pull on each other, so two pieces in the same
// place are not thicker than one.
static inline Glass melted(Glass a, Glass b, float melt) {
    float k = melt * saturate(1.0f - dot(a.n, b.n)) + 1e-3f;
    float h = saturate(0.5f + 0.5f * (a.d - b.d) / k);
    Glass g;
    g.d = mix(a.d, b.d, h) - k * h * (1.0f - h);
    float2 n = mix(a.n, b.n, h);
    // It fades where the two pull opposite ways: the middle of a neck is flat.
    g.n = n / max(length(n), 0.35f);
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

// How much of the light from above and below an edge that faces `n` catches: none at the sides.
static inline float facing(float2 n) {
    return pow(atan2(abs(n.y), abs(n.x) + 1e-4f) * 0.6366198f, 1.25f) * min(length(n), 1.0f);
}

// The hairline of shade right outside the edge, darkest where the edge is not lit and what is around it is dark. Around
// colored glass that darkens it is a deeper shade of that color.
static inline float4 outline(Glass q, float2 pt, float2 viewport, Behind b) {
    float line = saturate(1.25f - 1.5f * max(q.d, 0.0f));
    if (line <= 0.0f || q.edge <= 0.0f) return float4(0.0f);
    float around = saturate(dot(behind(b, (pt + q.n) / max(viewport, float2(1.0f)), 0.35f), LUMA));
    float top = 0.3f * saturate((dot(q.fill.rgb, LUMA) - 0.13f) / 0.39f);
    float shade = line * mix(0.9f, q.edge, around) * mix(1.0f, top, facing(q.n));
    float own = q.solid * (q.stain > 0.0f ? 1.0f : 0.0f);
    return float4(q.fill.rgb * (own * (0.57f + 0.29f * around)), mix(shade, line, own) * saturate(q.edge * 8.0f));
}

static inline float3 liquid(Glass q, float2 pt, float2 viewport, Behind b) {
    float inset = max(-q.d, 0.0f);
    float2 n = q.n;
    float u = 1.0f - saturate(inset / q.bezel);
    float bend = (1.0f - sqrt(max(1.0f - u * u, 0.0f))) * q.lens;
    float2 vp = max(viewport, float2(1.0f)), from = pt + q.away, at = (from - n * bend) / vp;
    float3 c = behind(b, at, q.sigma);
    if (q.spread > 0.001f && bend > 0.05f) {
        c.r = behind(b, (from - n * (bend * (1.0f + q.spread))) / vp, q.sigma).r;
        c.b = behind(b, (from - n * (bend * (1.0f - q.spread))) / vp, q.sigma).b;
    }
    if (abs(q.clarity) > 0.001f) {
        // Light glass keeps the detail that is lighter than what is around it, dark glass what is darker. From 1 on it is
        // both: a little soft along its lower side, and softer higher up.
        bool even = q.clarity >= 1.0f;
        float3 more = behind(b, at, even ? clamp(1.2f + 0.117f * (q.low - 16.0f), 1.2f, 5.0f) : 0.35f) - c;
        c += even ? more * (q.clarity - 1.0f) : more * abs(q.clarity) * select(float3(0.15f), float3(1.0f), (more > 0.0f) == (q.clarity > 0.0f));
    }
    // The edge catches light: a bright line a point wide, and a glow that fades over the next few.
    // A lens over a control catches less in the dark.
    float lit = (max(0.41f - 0.34f * inset, 0.0f) + max(0.11f * exp(-inset / 2.7f) - 0.004f, 0.0f)) * facing(n);
    float base = saturate(dot(c, LUMA));
    c += q.ink.rgb * (lit * q.held) * (c * 1.6f + 0.13f);
    float l = saturate(dot(c, LUMA));
    float curve = 4.0f * q.bow * l * (1.0f - l);
    float3 pane = q.fill.rgb + (1.0f - q.fill.a) * l + curve + (c - l) * (q.vivid * (1.0f - min(3.0f * q.bow, 0.35f) * l));
    // A soft shade falls into it from above, a little from the sides and not from below: that of its own shape, 6 points
    // further down. So the middle, where words are, is its lightest part.
    float past = q.under - 3.0f, bright = dot(pane, LUMA);
    float fall = past < 0.0f ? 1.0f + 0.089f * past : pow(max(1.0f - past * past / 144.0f, 0.0f), 1.5f);
    pane -= (0.004f + 0.015f * bright) * max(fall, 0.0f) * saturate(q.low / 16.0f) * min(q.lens, 1.0f) * (1.0f - q.held);
    // The light on its edge is about as strong over anything, less on large dark glass, and fades where the glass is white.
    // Large light glass also catches some along its lower side, which reaches further in.
    float night = 1.0f - saturate((dot(q.fill.rgb, LUMA) - 0.13f) / 0.39f), large = saturate((q.thick - 35.0f) / 32.0f);
    float line = max(1.18f - 0.98f * inset, 0.0f);
    float glow = (line + 0.44f * exp(-inset / 1.5f)) * facing(n) * (0.05f + 0.09f * saturate(2.2f * bright)) * (1.0f - 0.3f * night * large)
        + large * (1.0f - night) * max(n.y, 0.0f) * (0.2f * line + 0.05f * exp(-inset / 11.0f));
    glow *= saturate((1.0f - bright) / 0.06f) * (1.0f - q.held);
    pane = sqrt(max(pane * pane + q.ink.rgb * glow, float3(0.0f)));
    if (q.solid > 0.0f) {
        float pale = max(-q.stain, 0.0f), deep = max(q.stain, 0.0f);
        // White stays white.
        deep *= 1.0f - smoothstep(0.85f, 1.0f, dot(q.fill.rgb, LUMA));
        // It gets darker, not duller.
        float own = dot(q.fill.rgb, LUMA);
        float3 color = mix(max(q.fill.rgb - own * deep * (1.0f - base), float3(0.0f)), float3(0.8f), pale * base);
        pane = mix(pane, color + q.ink.rgb * lit * (0.55f * q.fill.rgb + max(0.54f - 0.93f * own, 0.0f)), q.solid);
    }
    // The rim of a control's lens throws a soft shade into it from above, deepest 9.5 points in.
    float deep_in = max(inset - 9.5f, 0.0f) * 0.2f;
    pane -= (0.5f + 0.5f * l) * q.held * 0.088f * pow(0.5f - 0.5f * n.y, 1.5f) * (inset < 9.5f ? 0.4f + 0.063f * inset : exp(-deep_in * deep_in));
    return min(pane, float3(1.0f));
}

struct MeldUniforms { uint n; float melt; uint quads[32]; };

// How bright it is behind each glass, as the eye sees it: 0 to 1, over a grid of 8 by 4 points of the wide blur.
kernel void glass_probe(
    uint i                    [[thread_position_in_grid]],
    constant float4 *rects    [[buffer(0)]],
    device float *out         [[buffer(1)]],
    texture2d<float> wide     [[texture(0)]]
) {
    // One that nobody sees.
    if (!(rects[i].z > 0.0f)) return;
    constexpr sampler s(mag_filter::linear, min_filter::linear, address::clamp_to_edge);
    float sum = 0.0f;
    for (uint k = 0u; k < 32u; k++) {
        float2 at = (float2(float(k % 8u), float(k / 8u)) + 0.5f) / float2(8.0f, 4.0f);
        sum += saturate(dot(wide.sample(s, rects[i].xy + rects[i].zw * at, level(0.0f)).rgb, LUMA));
    }
    out[i] = sum / 32.0f;
}

// The blur under the panel, bent toward its centre within a few points of the rim the way a thick
// pane refracts, its chroma scattered a little, with a soft frost lift toward the top and a thin
// specular rim lit from above.
fragment FrostedFOut fs_frosted(
    FrostedVOut in               [[stage_in]],
    constant FrostUniforms &f    [[buffer(0)]],
    device const QuadInst *quads [[buffer(1)]],
    device const ClipRect *clips [[buffer(2)]],
    constant uint &quad_ix       [[buffer(3)]],
    constant float2 &target_px   [[buffer(4)]],
    constant MeldUniforms &meld  [[buffer(5)]],
    texture2d<float> blurred     [[texture(0)]],
    texture2d<float> light       [[texture(1)]],
    texture2d<float> sharp       [[texture(2)]],
    texture2d<float> soft        [[texture(3)]]
) {
    Behind from = { sharp, soft, light, blurred, max(f.pad.y, 6.0f) };
    device const QuadInst &q = quads[quad_ix];
    float2 pt = frag_pt(in.pos, f.viewport_pt, target_px, f.scale);
    float aa = 0.5f / max(f.scale, 1.0f);
    float clip_cov = 1.0f;
    if ((q.flags & 32u) != 0u) {
        uint cslot = q.flags >> 16u;
        if (cslot >= 16384u) discard_fragment();
        clip_cov = clip_coverage(clips[cslot], pt, aa);
        if (clip_cov <= 0.0005f) discard_fragment();
    } else if (clip_reject(q.clip, pt)) {
        discard_fragment();
    }
    if (q.kind == 6u) {
        FrostedFOut out;
        out.source = float4(0.0f, 0.0f, 0.0f, 1.0f);
        Glass g = glass_of(quads[quad_ix], pt, aa);
        if (meld.n > 0u) g = thinned(g, f.alpha);
        for (uint i = 1u; i < min(meld.n, 32u); i++) g = melted(g, thinned(glass_of(quads[meld.quads[i]], pt, aa), f.alpha), meld.melt);
        float cov = clamp(0.5f - g.d / (2.0f * aa), 0.0f, 1.0f);
        float k = cov * clip_cov * g.alpha;
        // Outside there is only shade: a hairline of it along the edge, and the soft shadow.
        float4 edge = k < clip_cov ? outline(g, pt, f.viewport_pt, from) : float4(0.0f);
        float dark = (1.0f - cov) * clip_cov * (1.0f - (1.0f - g.shade) * (1.0f - edge.a * g.alpha));
        if (k + dark <= 0.0005f) discard_fragment();
        float3 c = k > 0.0f ? liquid(g, pt, f.viewport_pt, from) : float3(0.0f);
        out.color = float4(c * k + edge.rgb * dark, k + dark);
        out.color.rgb = dithered(in.pos.xy, out.color);
        return out;
    }
    float2 half_sz = f.rect.zw * 0.5f;
    float2 p = pt - (f.rect.xy + half_sz);
    float rad = quad_corner_radius(p, q.radii);
    float max_rad = max(max(float(q.radii.x), float(q.radii.y)), max(float(q.radii.z), float(q.radii.w)));
    float d = sdf_rrect(p, half_sz, rad, f.squircle != 0u);
    float cov = (max_rad <= 0.01f)
        ? ((pt.x >= f.rect.x && pt.x < f.rect.x + f.rect.z &&
            pt.y >= f.rect.y && pt.y < f.rect.y + f.rect.w) ? 1.0f : 0.0f)
        : clamp(0.5f - d / (2.0f * aa), 0.0f, 1.0f);
    float k = cov * clip_cov * clamp(f.alpha, 0.0f, 1.0f);
    FrostedFOut out;
    out.source = float4(0.0f, 0.0f, 0.0f, 1.0f);
    if (k <= 0.0005f) discard_fragment();
    // Under a gradient the blur grows with the gradient's opacity, so content dissolves toward an edge.
    if (q.kind == 5u) {
        float t = (float(q.shadow.x) > 0.5f) ? saturate((pt.y - f.rect.y) / max(f.rect.w, 1.0f)) : saturate((pt.x - f.rect.x) / max(f.rect.z, 1.0f));
        float most = max(max(float(q.fill.a), float(q.second_ink.a)), 1e-4f);
        float m = saturate(mix(float(q.fill.a), float(q.second_ink.a), t) / most);
        k *= saturate(m * 3.0f);
        out.color = float4(behind(from, pt / max(f.viewport_pt, float2(1.0f)), m * m * 14.0f) * k, k);
        return out;
    }
    float edge = exp(-max(-d, 0.0f) / 5.0f);
    float2 across = p / max(half_sz, float2(1.0f));
    float2 bent = pt - across * (edge * 3.0f);
    constexpr sampler s(mag_filter::linear, min_filter::linear, address::clamp_to_edge);
    float4 b = blurred.sample(s, bent / max(f.viewport_pt, float2(1.0f)));
    float lum = dot(b.rgb, LUMA);
    float3 scattered = mix(b.rgb, float3(lum), 0.28f);
    float top_t = clamp(1.0f - (pt.y - f.rect.y) / max(f.rect.w, 1.0f), 0.0f, 1.0f);
    float frost_lift = (0.008f + 0.012f * top_t * top_t) * b.a;
    float spec = edge * edge * (0.25f + 0.75f * clamp(-across.y, 0.0f, 1.0f)) * 0.06f;
    float3 frosted = scattered + float3(frost_lift + spec);
    out.color = float4(frosted * k, k);
    out.source = float4(0.0f, 0.0f, 0.0f, b.a);
    return out;
}
