// The header of the screen "A shader": slow bands of two colours behind its words.
struct Colors { a: vec4<f32>, b: vec4<f32> }
@group(0) @binding(3) var<uniform> colors: Colors;

struct Varying {
    @builtin(position) position: vec4<f32>,
    @location(0) at: vec2<f32>,
}

@vertex
fn vs(@builtin(vertex_index) i: u32) -> Varying {
    let corner = vec2<f32>(f32(i == 1u || i == 3u || i == 4u), f32(i == 2u || i == 4u || i == 5u));
    let at = door.box_rect.xy + corner * door.box_rect.zw;
    var out: Varying;
    out.position = door_place(at);
    out.at = at;
    return out;
}

@fragment
fn fs(v: Varying) -> @location(0) vec4<f32> {
    let p = (v.at - door.box_rect.xy) / max(door.box_rect.w, 1.0);
    let wave = sin(p.x * 5.0 + door.time * 0.7) + sin(p.y * 9.0 - door.time * 0.5 + p.x * 3.0);
    let c = mix(colors.a, colors.b, clamp(0.5 + wave * 0.35, 0.0, 1.0));
    return vec4<f32>(c.rgb * c.a, c.a) * door_cover(v.at);
}
