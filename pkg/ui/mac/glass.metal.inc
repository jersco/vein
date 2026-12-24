// Frosted and liquid glass, after shaders.metal.inc, whose helpers it uses.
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
