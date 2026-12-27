// What every door's shader starts with: `node scripts/shaders.mjs FOLDER` puts it in front of each .wgsl file there.
// docs/design/door.md has the whole of it.
//
// A file declares `@vertex fn vs(...)` and `@fragment fn fs(...)`. One struct that `vs` takes is one record, its fields
// at `@location(n)` one after another; one named `shape` is a vertex of the shape instead. A field is f32, u32 or i32
// unless a comment after it says otherwise: `// u16`, `// i16`, `// u8`, `// i8`, `// unorm8`, `// snorm8`,
// `// unorm16`, `// f16`. The package's own values are a uniform struct at binding 3 (`ui.Draw.numbers`), its pictures
// stand at bindings 4 and on, in the order of `ui.Draw.textures`. A colour leaves `fs` multiplied by its own alpha, and
// by `door_cover` of the pixel's place.

struct Door {
    view: vec2<f32>,      // the screen, in points
    scale: f32,           // pixels in a point
    time: f32,            // seconds, within the hour; 0 where motion is reduced or power saved
    origin: vec2<f32>,    // where the world's 0, 0 is on screen
    zoom: f32,            // points of the screen to one of the world
    opacity: f32,
    box_rect: vec4<f32>,  // x, y, w, h in points
    clip: vec4<f32>,      // what cuts it: x, y, w, h; a width under 0 cuts nothing
    radii: vec4<f32>,     // of the clip: top left, top right, bottom right, bottom left
    turn: vec4<f32>,      // cos, sin, x, y
}

@group(0) @binding(0) var<uniform> door: Door;
// For pictures: one that is cut at its edges, and one that repeats.
@group(0) @binding(1) var door_edge: sampler;
@group(0) @binding(2) var door_round: sampler;

// Where the point `p` of the screen goes, for `@builtin(position)`. Its z is 0, the nearest: in a door with `depth`,
// set your own from 0 (nearest) to 1 (farthest), `var at = door_place(p); at.z = depth;`. What lies before 0 or behind 1
// is not drawn, and a pixel `discard`ed in `fs` writes no depth.
fn door_place(p: vec2<f32>) -> vec4<f32> {
    let t = vec2<f32>(door.turn.x * p.x - door.turn.y * p.y, door.turn.y * p.x + door.turn.x * p.y) + door.turn.zw;
    return vec4<f32>((t / max(door.view, vec2<f32>(1.0)) * 2.0 - 1.0) * vec2<f32>(1.0, -1.0), 0.0, 1.0);
}

// How much of the pixel at `p` shows: the rounded corners of what cuts the door, and its opacity.
fn door_cover(p: vec2<f32>) -> f32 {
    let c = door.clip;
    if (c.z < 0.0) { return door.opacity; }
    let h = c.zw * 0.5;
    let at = p - c.xy - h;
    var pair = door.radii.xw;
    if (at.x > 0.0) { pair = door.radii.yz; }
    var r = pair.x;
    if (at.y > 0.0) { r = pair.y; }
    r = min(max(r, 0.0), min(h.x, h.y));
    let q = abs(at) - (h - vec2<f32>(r));
    let d = length(max(q, vec2<f32>(0.0))) + min(max(q.x, q.y), 0.0) - r;
    return door.opacity * clamp(0.5 - d * max(door.scale, 1.0), 0.0, 1.0);
}
