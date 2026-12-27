// Tiles on ground seen 60 degrees from straight down and turned half round, some of them held up from it: each is laid
// so that it comes to lie on its share of the box.
struct Tile {
    @location(0) span: vec2<f32>,  // from and wide, in fractions of the box
    @location(1) tint: vec4<f32>,  // unorm8
    @location(2) up: f32,  // how far above the ground it stands, in heights of the box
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
fn vs(t: Tile, @builtin(vertex_index) i: u32) -> Varying {
    let corner = vec2<f32>(f32(i == 2u || i == 3u || i == 5u), f32(i == 1u || i == 4u || i == 5u));
    let box = door.box_rect.zw;
    // The ground is 400 by 400 with its middle in the box's. At 60 degrees it shows half as deep, and a height as
    // 0.866 of what it is: so much farther back a raised tile stands, to be seen where a flat one is.
    let high = t.up * box.y;
    let x = 200.0 + (t.span.x + corner.x * t.span.y - 0.5) * box.x;
    let y = 200.0 + (corner.y - 0.5) * box.y * 2.0 - high * 1.7320508;
    var out: Varying;
    out.at = door_on_screen(vec3<f32>(x, y, high));
    out.position = door_place(out.at);
    out.tint = vec4<f32>(lit(t.tint.rgb), 1.0);
    return out;
}
@fragment
fn fs(v: Varying) -> @location(0) vec4<f32> { return v.tint * door_cover(v.at); }
