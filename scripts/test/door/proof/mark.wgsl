// A rectangle of one colour: its place in fractions of the box, moved along by thousandths of it.
struct Mark {
    @location(0) rect: vec4<f32>,
    @location(1) tint: vec4<f32>,  // unorm8
    @location(2) move_by: vec2<u32>,  // u16
}
struct Numbers { tint: vec4<f32> }
@group(0) @binding(3) var<uniform> numbers: Numbers;
struct Varying {
    @builtin(position) position: vec4<f32>,
    @location(0) @interpolate(flat) tint: vec4<f32>,
    @location(1) at: vec2<f32>,
}
fn lit(c: vec3<f32>) -> vec3<f32> {
    return select(c / 12.92, pow((c + vec3<f32>(0.055)) / 1.055, vec3<f32>(2.4)), c > vec3<f32>(0.04045));
}
@vertex
fn vs(m: Mark, @builtin(vertex_index) i: u32) -> Varying {
    let corner = vec2<f32>(f32(i == 1u || i == 3u || i == 4u), f32(i == 2u || i == 4u || i == 5u));
    var out: Varying;
    out.at = door.box_rect.xy + (m.rect.xy + vec2<f32>(m.move_by) / 1000.0 + corner * m.rect.zw) * door.box_rect.zw;
    out.position = door_place(out.at);
    out.tint = vec4<f32>(lit(m.tint.rgb), m.tint.a) * numbers.tint;
    return out;
}
@fragment
fn fs(v: Varying) -> @location(0) vec4<f32> {
    return vec4<f32>(v.tint.rgb * v.tint.a, v.tint.a) * door_cover(v.at);
}
