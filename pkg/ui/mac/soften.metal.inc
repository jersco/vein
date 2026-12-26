// A gradient that softens what lies behind it (`Gradient.soften`): soften.inc copies what is under it at half size, blurs
// it there and lays it back with soften_fs, as much as the curve says at each point, with the gradient on it.
// pkg/ui/web/soften.js is the same.
// Joined after shaders.metal.inc, whose QuadVOut, quad_vs and clips these use.

struct SoftenCorner {
    float4 pos [[position]];
    float2 uv;
};

vertex SoftenCorner soften_corner(uint vid [[vertex_id]]) {
    SoftenCorner out;
    out.uv = float2(vid == 1 ? 2.0f : 0.0f, vid == 2 ? 2.0f : 0.0f);
    out.pos = float4(out.uv.x * 2.0f - 1.0f, 1.0f - out.uv.y * 2.0f, 0.0f, 1.0f);
    return out;
}

constexpr sampler soften_sampler(filter::linear, address::clamp_to_edge);

// `part` is the part of `from` that is read, as parts of it: x, y, width, height.
fragment float4 soften_copy(SoftenCorner in [[stage_in]], texture2d<float> from [[texture(0)]], constant float4 &part [[buffer(0)]]) {
    return from.sample(soften_sampler, part.xy + in.uv * part.zw);
}

// One way of a Gaussian, two texels to a fetch. `step` is one texel along that way; `sigma` is in texels.
fragment float4 soften_gauss(SoftenCorner in [[stage_in]], texture2d<float> from [[texture(0)]], constant float4 &way [[buffer(0)]]) {
    float2 step = way.xy;
    float sigma = way.z;
    float4 sum = from.sample(soften_sampler, in.uv);
    float total = 1.0f;
    for (float i = 1.0f; i < 2.5f * sigma; i += 2.0f) {
        float a = exp(-0.5f * i * i / (sigma * sigma)), b = exp(-0.5f * (i + 1.0f) * (i + 1.0f) / (sigma * sigma)), w = a + b;
        float2 off = step * (i + b / w);
        sum += (from.sample(soften_sampler, in.uv + off) + from.sample(soften_sampler, in.uv - off)) * w;
        total += 2.0f * w;
    }
    return sum / total;
}

// The quad's shadow: x upright, y the blur's sigma, w the opacity. The strong end is the one with more alpha, and the
// curve is the painters' eased one. The gradient is laid at six tenths, the blur carrying the rest of the way, and as much
// of a very wide wash is mixed in at the strong end: both measured against iOS's soft scroll edge. `area` is the copied
// part of the target in pixels.
constant float SOFTEN_VEIL = 0.58f, SOFTEN_WASH = 0.6f;
fragment float4 soften_fs(
    QuadVOut in                    [[stage_in]],
    device const QuadInst *quads   [[buffer(0)]],
    constant FrameUniforms &u      [[buffer(1)]],
    device const ClipRect *clips   [[buffer(2)]],
    constant float4 &area          [[buffer(3)]],
    constant float2 &target_px     [[buffer(4)]],
    texture2d<float> half_way      [[texture(0)]],
    texture2d<float> all_way       [[texture(1)]],
    texture2d<float> wash          [[texture(2)]]
) {
    device const QuadInst &q = quads[in.iid];
    float2 pt = frag_pt(in.pos, u.viewport_pt, target_px, u.scale);
    float aa = 0.5f / max(u.scale, 1.0f);
    float cover = 1.0f;
    if ((q.flags & 32u) != 0u) {
        uint cslot = q.flags >> 16u;
        if (cslot >= 16384u) discard_fragment();
        cover = is_turned(clips, cslot) ? turned_clip(clips, cslot, pt, aa) : clip_coverage(clips[cslot], pt, aa);
    } else if (clip_reject(q.clip, pt)) {
        discard_fragment();
    }
    float2 half_sz = q.rect.zw * 0.5f, p = pt - (q.rect.xy + half_sz);
    float4 radii = float4(q.radii);
    if (max(max(radii.x, radii.y), max(radii.z, radii.w)) > 0.01f) cover *= saturate(0.5f - sdf_rrect(p, half_sz, quad_corner_radius(p, q.radii), (q.flags & 1u) != 0u) / (2.0f * aa));
    else if (!(within(pt.x, q.rect.x, q.rect.z, u.scale) && within(pt.y, q.rect.y, q.rect.w, u.scale))) discard_fragment();
    if (cover <= 0.0005f) discard_fragment();
    float t = float(q.shadow.x) > 0.5f ? saturate((pt.y - q.rect.y) / max(q.rect.w, 1.0f)) : saturate((pt.x - q.rect.x) / max(q.rect.z, 1.0f));
    float4 from = float4(q.fill), to = float4(q.second_ink);
    bool back = from.a < to.a;
    float x = back ? 1.0f - t : t;
    float much = 1.0f - smoothstep(0.0f, 1.0f, x * x);
    float4 veil = mix(back ? from : to, back ? to : from, much) * (SOFTEN_VEIL * cover);
    float on = saturate(much * 2.0f) * float(q.shadow.w) * cover;
    float2 at = (in.pos.xy - area.xy) / area.zw;
    float3 c = mix(half_way.sample(soften_sampler, at).rgb, all_way.sample(soften_sampler, at).rgb, saturate(much * 2.0f - 1.0f));
    c = mix(c, wash.sample(soften_sampler, at).rgb, SOFTEN_WASH * much);
    float4 ink = veil + float4(c * on, on) * (1.0f - veil.a);
    return float4(dithered(in.pos.xy, ink), ink.a);
}
