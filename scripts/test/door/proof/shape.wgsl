// A shape of points with colours of their own, once for each record.
struct Place { @location(0) at: vec2<f32>, }
struct Corner {
    @location(1) spot: vec2<u32>,  // u16: thousandths of the box
    @location(2) tint: vec4<f32>,  // unorm8
}
struct Varying {
    @builtin(position) position: vec4<f32>,
    @location(0) @interpolate(flat) tint: vec4<f32>,
    @location(1) at: vec2<f32>,
}
fn lit(c: vec3<f32>) -> vec3<f32> {
    return select(c / 12.92, pow((c + vec3<f32>(0.055)) / 1.055, vec3<f32>(2.4)), c > vec3<f32>(0.04045));
}
@vertex
fn vs(p: Place, shape: Corner) -> Varying {
    var out: Varying;
    out.at = door.box_rect.xy + (p.at + vec2<f32>(shape.spot) / 1000.0) * door.box_rect.zw;
    out.position = door_place(out.at);
    out.tint = vec4<f32>(lit(shape.tint.rgb), 1.0);
    return out;
}
@fragment
fn fs(v: Varying) -> @location(0) vec4<f32> { return v.tint * door_cover(v.at); }
