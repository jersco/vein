// The same picture cut into four layers, one after another, each looked up past its edge, where it repeats.
@group(0) @binding(4) var art: texture_2d_array<f32>;
struct Varying { @builtin(position) position: vec4<f32>, @location(0) spot: vec2<f32>, @location(1) at: vec2<f32>, }
@vertex
fn vs(@builtin(vertex_index) i: u32) -> Varying {
    let corner = vec2<f32>(f32(i == 1u || i == 3u || i == 4u), f32(i == 2u || i == 4u || i == 5u));
    var out: Varying;
    out.at = door.box_rect.xy + corner * door.box_rect.zw;
    out.position = door_place(out.at);
    out.spot = corner;
    return out;
}
@fragment
fn fs(v: Varying) -> @location(0) vec4<f32> {
    let n = u32(min(floor(v.spot.x * 4.0), 3.0));
    let c = textureSampleLevel(art, door_round, vec2<f32>(7.5, -3.5), n, 0.0);
    return vec4<f32>(c.rgb, 1.0) * door_cover(v.at);
}
