// Slabs in three dimensions: a place across the box, a depth at its left edge and at its right, and a colour.
struct Slab {
    @location(0) span: vec2<f32>,  // from and wide, in fractions of the box
    @location(1) depth: vec2<f32>,
    @location(2) tint: vec4<f32>,  // unorm8
    @location(3) how: u32,  // 1: holes in the box's second and fourth quarter; 2: its back is to the viewer; 4: one triangle; 8: the pixels in a point, as a gray
}
struct Varying {
    @builtin(position) position: vec4<f32>,
    @location(0) @interpolate(flat) tint: vec4<f32>,
    @location(1) at: vec2<f32>,
    @location(2) across: f32,
    @location(3) @interpolate(flat) how: u32,
}
fn lit(c: vec3<f32>) -> vec3<f32> {
    return select(c / 12.92, pow((c + vec3<f32>(0.055)) / 1.055, vec3<f32>(2.4)), c > vec3<f32>(0.04045));
}
@vertex
fn vs(s: Slab, @builtin(vertex_index) i: u32) -> Varying {
    // Two triangles whose corners go anticlockwise on screen: top left, bottom left, top right; and the other half.
    var corner = vec2<f32>(f32(i == 2u || i == 3u || i == 5u), f32(i == 1u || i == 4u || i == 5u));
    // Or one triangle, twice as wide and as high, which the door cuts to its box.
    if ((s.how & 4u) != 0u) { corner = corner * 2.0; }
    var x = corner.x;
    if ((s.how & 2u) != 0u) { x = 1.0 - x; }
    var out: Varying;
    out.across = s.span.x + x * s.span.y;
    out.at = door.box_rect.xy + vec2<f32>(out.across, corner.y) * door.box_rect.zw;
    var at = door_place(out.at);
    at.z = mix(s.depth.x, s.depth.y, corner.x);
    out.position = at;
    out.tint = vec4<f32>(lit(s.tint.rgb), s.tint.a);
    out.how = s.how;
    return out;
}
@fragment
fn fs(v: Varying) -> @location(0) vec4<f32> {
    if ((v.how & 1u) != 0u && (u32(v.across * 4.0) & 1u) == 1u) { discard; }
    var tint = v.tint;
    if ((v.how & 8u) != 0u) { tint = vec4<f32>(vec3<f32>(door.scale / 4.0), 1.0); }
    return vec4<f32>(tint.rgb * tint.a, tint.a) * door_cover(v.at);
}
