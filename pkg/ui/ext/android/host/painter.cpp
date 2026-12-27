#include "painter.h"
#include "frame.h"
#include <algorithm>

float Letters::width(uint32_t face, float size, std::string_view words) {
    auto &all = widths[(uint64_t)face << 32 | (uint32_t)lroundf(size * 16)];
    std::string key(words);
    if (auto i = all.find(key); i != all.end()) return i->second;
    if (all.size() > 4096) all.clear();
    return all[std::move(key)] = measure(face, size, words);
}
const std::array<float, 4> &Letters::of(uint32_t face) {
    auto i = known.find(face);
    return i != known.end() ? i->second : known[face] = metrics(face);
}

bool Atlas::keep(int w, int h, int &x, int &y) {
    // The lowest row this fits in without much waste.
    Shelf *best = nullptr;
    for (auto &s : shelves) if (s.h >= h && s.h <= h * 1.3 + 2 && s.x + w <= side && (!best || s.h < best->h)) best = &s;
    if (!best) {
        const int tall = std::min((h + 3) / 4 * 4, side - top);
        if (tall < h || w > side) { over = true; return false; }
        shelves.push_back({ 0, top, tall });
        best = &shelves.back();
        top += tall;
    }
    x = best->x; y = best->y;
    best->x += w;
    return true;
}

/// Puts `n` instances in order, those with lower keys first. `key` gives NONE for one to leave out.
template <class Key> void Painter::Sorted::load(const uint8_t *from, uint32_t n, uint32_t stride, Key key) {
    ranges.clear();
    count = 0;
    data = from;
    if (!n) return;
    if (keys.size() < n) keys.resize(n * 2);
    uint32_t last = 0;
    bool sorted = true;
    for (uint32_t i = 0; i < n; i++) {
        const uint32_t k = keys[i] = key(i);
        if (k < last || k == NONE) sorted = false;
        last = k;
        if (k != NONE) ranges[k].second++;
    }
    uint32_t start = 0;
    for (auto &[k, r] : ranges) { r.first = start; start += r.second; if (!sorted) r.second = 0; }
    if (!sorted) {
        if (staged.size() < (size_t)start * stride) staged.resize((size_t)start * stride * 2);
        for (uint32_t i = 0; i < n; i++) {
            if (keys[i] == NONE) continue;
            auto &r = ranges[keys[i]];
            memcpy(staged.data() + (size_t)(r.first + r.second++) * stride, from + (size_t)i * stride, stride);
        }
        data = staged.data();
    }
    count = start;
}

// MARK: The surface

/// Nothing that was there is left: the sheets are made again, and filled by the frames to come.
void Painter::begin() {
    biggest = std::min(4096, gpu->most());
    masks.side = biggest;
    // Color takes four times the memory, so it starts at half the side and grows if a screen needs it.
    colors.side = std::min(2048, biggest);
    most = biggest - 8;
    clearBitmaps();
    wrapped.clear();
    textures.clear();
    // What it held of doors is gone: the app is told, and sends it all again.
    if (doored) { doored = false; losses++; }
    gpu->sheet(MASKS, masks.side);
    gpu->sheet(COLORS, colors.side);
}
bool Painter::window(ANativeWindow *to) {
    target = to;
    if (!gpu) {
        if (!to) return false;
        gpu = choose(false);
    }
    switch (gpu->window(to)) {
        case Gpu::Window::Fresh: begin(); return true;
        case Gpu::Window::Failed: return fail_over();
        default: return false;
    }
}
/// The one painting could not go on: the other takes the window. What it was given is to be loaded again.
bool Painter::fail_over() {
    gpu.reset();  // Lets go of the window before another takes it.
    gpu = choose(true);
    if (gpu->window(target) != Gpu::Window::Fresh) return false;
    begin();
    return true;
}
void Painter::resize(int wide, int high, float s) {
    if (s != scale) clearBitmaps();
    w = wide; h = high; scale = s;
    width = (float)wide / s; height = (float)high / s;
}
void Painter::clearText() { clearBitmaps(); wrapped.clear(); }

uint64_t Painter::door(uint32_t op, uint64_t id, const uint8_t *data, size_t size, bool &lost) {
    // With nowhere to draw, what comes is dropped: once there is, it is asked for again.
    if (!ready()) { dropped = true; return losses; }
    if (dropped) { dropped = false; losses++; }
    // A backend that paints no doors hands the window over to the one that does.
    if (!gpu->door(op, id, data, size)) {
        if (!fail_over() || !gpu->door(op, id, data, size)) return losses;
        lost = true;
        losses++;
    }
    doored = true;
    return losses;
}

// MARK: A frame

bool Painter::present(const Frame &a) {
    if (!w || !h || !ready()) return false;
    switch (gpu->present(compose(a))) {
        case Gpu::Shown::Again: begin(); break;
        case Gpu::Shown::Gone: if (!fail_over()) return true; break;
        default: return false;
    }
    gpu->present(compose(a));
    return true;
}

namespace {
/// The key of what has these flags: those with a lower one are painted first.
uint32_t layered(uint32_t flags) { return (flags & 4 ? LAYER : 0) | (flags >> 8 & 255); }
}

Behind Painter::behind(const uint8_t *quads, uint64_t count, int ground, int side, float deep) const {
    if (ground < 0) return { ground };
    const bool flat = side == 0;
    // The middle of the strip the buttons lie on.
    const float mx = flat ? width / 2 : side == 1 ? deep / 2 : width - deep / 2, my = flat ? height - deep / 2 : height / 2;
    std::vector<std::pair<uint32_t, const uint8_t *>> there;  // the plain quads over it
    for (uint64_t i = 0; i < count; i++) {
        const uint8_t *q = quads + i * 80;
        const uint32_t flags = u32(q, 36);
        const float x = f32(q, 0), y = f32(q, 4);
        if ((u32(q, 32) & 255) || (flags & 32) || half(q, 62) <= 0 || x > mx || y > my || x + f32(q, 8) < mx || y + f32(q, 12) < my) continue;
        float cut[4];
        memcpy(cut, q + 16, 16);
        if ((cut[2] != 0 || cut[3] != 0) && (cut[0] > mx || cut[1] > my || cut[0] + cut[2] < mx || cut[1] + cut[3] < my)) continue;
        there.push_back({ layered(flags), q });
    }
    std::stable_sort(there.begin(), there.end(), [](const auto &a, const auto &b) { return a.first < b.first; });
    using Color = std::array<float, 3>;
    Color color = { (float)(ground >> 16 & 255) / 255, (float)(ground >> 8 & 255) / 255, (float)(ground & 255) / 255 }, card{};
    const uint8_t *stands = nullptr;  // the sheet that stands off an edge
    bool dimmed = false, fresh = false;  // fresh: a dim was painted, and no sheet over it yet
    const float length = flat ? width : height;
    for (const auto &[key, q] : there) {
        const float x = f32(q, 0), y = f32(q, 4), right = x + f32(q, 8), foot = y + f32(q, 12), alpha = half(q, 62);
        // A dim lies over all of the screen and is seen through. Only a sheet reaches nearly all the way along the strip.
        const bool dim = alpha < 0.999f && x <= 0.5f && y <= 0.5f && right >= width - 0.5f && foot >= height - 0.5f;
        const float from = std::max(flat ? x : y, 0.f), to = std::min(flat ? right : foot, length);
        if (dim) dimmed = fresh = true;
        else if (!dimmed || to - from < 0.94f * length) continue;
        // A fill's color comes multiplied by its alpha.
        const auto under = [&](Color &c) { for (int k = 0; k < 3; k++) c[(size_t)k] = half(q, 56 + k * 2) + c[(size_t)k] * (1 - alpha); };
        // What fills the strip from end to end and to the screen's edge colors all of it, a card under it too.
        const bool edge = flat ? foot >= height - 0.5f : side == 1 ? x <= 0.5f : right >= width - 0.5f;
        if (dim || (edge && from <= 0.5f && to >= length - 0.5f)) {
            under(color);
            if (dim) under(card);
            else { stands = nullptr; fresh = false; }
            continue;
        }
        if (!stands) card = color;
        under(card);
        // The first after a dim is the sheet itself. What comes later lies in it, such as rows scrolled past its foot, and
        // leaves its shape.
        if (!stands || fresh) stands = q;
        fresh = false;
    }
    const auto packed = [](const Color &c) {
        int all = 0;
        for (float v : c) all = all << 8 | (int)std::lround(255 * std::clamp(v, 0.f, 1.f));
        return all;
    };
    Behind at{ packed(color) };
    if (!stands) return at;
    at.card = packed(card);
    at.left = f32(stands, 0) - (side == 2 ? width - deep : 0);
    at.top = f32(stands, 4) - (flat ? height - deep : 0);
    at.right = at.left + f32(stands, 8);
    at.foot = at.top + f32(stands, 12);
    at.radius = std::min(std::max({ half(stands, 40), half(stands, 42), half(stands, 44), half(stands, 46), 0.f }), std::min(f32(stands, 8), f32(stands, 12)) / 2);
    return at;
}

const Composed &Painter::compose(const Frame &a) {
    const auto clipLimit = (uint32_t)a.clipCount;
    auto byFlags = [&](const uint8_t *p, int stride, int flags) { return [=](uint32_t i) { const uint32_t v = u32(p, (size_t)i * stride + flags); return v & 32 && v >> 16 >= clipLimit ? NONE : layered(v); }; };
    auto byMeta = [&](const uint8_t *p, int lane) { return [=](uint32_t i) { const uint8_t *m = p + (size_t)i * 64 + 48; const uint32_t c = u32(m, 0); return c == NONE || c < clipLimit ? layered(u32(m, lane * 4)) : NONE; }; };
    sorted[QUADS].load(a.quads, (uint32_t)a.quadCount, 80, byFlags(a.quads, 80, 36));
    sorted[TRIANGLES].load(a.tris, (uint32_t)a.triCount, 64, byMeta(a.tris, 1));
    sorted[STROKES].load(a.strokes, (uint32_t)a.strokeCount, 64, byMeta(a.strokes, 2));
    sorted[IMAGES].load(a.images, (uint32_t)a.imageCount, 64, byFlags(a.images, 64, 60));

    // Frame clips first: strokes and triangles name them by number. Text adds its own.
    const size_t room = std::max<size_t>(256, a.clipCount + a.runCount + a.iconCount) * 8;
    if (clipData.size() < room) clipData.resize(room * 2);
    if (a.clipCount) memcpy(clipData.data(), a.clips, a.clipCount * 32);
    // Full, the sheets start over with what this frame shows. What does not fit even so gets a bigger one.
    for (bool again = false; ; again = true) {
        glyphKeys.clear();
        glyphData.clear();
        clipCount = clipLimit;
        for (uint64_t i = 0; i < a.iconCount; i++) icon(a.icons + i * 48, a);
        for (uint64_t i = 0; i < a.runCount; i++) run(a.runs + i * 64, a);
        if (!masks.over && !colors.over) break;
        bool grown = false;
        if (again) for (auto [sheet, atlas] : { std::pair{ MASKS, &masks }, { COLORS, &colors } }) {
            if (!atlas->over || atlas->side >= biggest) continue;
            atlas->side = std::min(biggest, atlas->side * 2);
            gpu->sheet(sheet, atlas->side);
            grown = true;
        }
        clearBitmaps();
        if (again && !grown) break;
    }
    sorted[GLYPHS].load(glyphData.data(), (uint32_t)glyphKeys.size(), 64, [&](uint32_t i) { return glyphKeys[i]; });

    out.w = w; out.h = h;
    out.width = width; out.height = height; out.scale = scale;
    for (int k = 0; k < KINDS; k++) out.of[k] = { sorted[k].data, sorted[k].count };
    out.clips = clipData.data();
    out.clipCount = clipCount;
    out.draws.clear();

    findSpecial();
    std::vector<uint32_t> bands;
    for (const auto &s : sorted) for (auto &[k, r] : s.ranges) if (r.second) bands.push_back(k);
    std::sort(bands.begin(), bands.end());
    bands.erase(std::unique(bands.begin(), bands.end()), bands.end());
    for (uint32_t k : bands) {
        const bool under = k < hidesKey;
        if (under && hidesY <= 0) continue;
        band(k, { 0, 0, w, under ? std::min((int)ceilf((hidesY + 1) * (float)h / height), h) : h });
    }
    return out;
}

/// The pixels of a quad that have its fill and nothing else: away from its sides, where it may be rounded, outlined or
/// cut off, and from the sides of what cuts it. False when a small program could not paint them, or they are too few to be
/// worth five draws.
///
/// A 32nd of the screen is a guess, made on a GPU that draws in software, where a pixel costs far more and a draw far less
/// than on a phone. To choose it on a phone, run `VEIN_INSIDE=compare vein measure APP android` with larger and smaller
/// numbers and see both times of a frame: the processor's grows with each split, the whole one should shrink by more.
bool Painter::inside(const uint8_t *q, Box &plain) const {
    float fill[4], radii[4], rect[4], cut[4], rounded[4] = {};
    halves(q, 56, fill);
    halves(q, 40, radii);
    memcpy(rect, q, 16);
    const uint32_t flags = u32(q, 36);
    const bool shadow = half(q, 72) > 0.01f && half(q, 78) > 0.001f;
    // A shadow shows through a fill that is not opaque.
    if (!(fill[3] > 0.0005f) || (shadow && fill[3] < 0.9999f)) return false;
    if (flags & 32) {
        const float *c = clipData.data() + (size_t)(flags >> 16) * 8;
        if (c[4] < 0) return false;  // turned
        memcpy(cut, c, 16);
        memcpy(rounded, c + 4, 16);
        if (!(cut[2] < 1e9f && cut[3] < 1e9f)) return false;  // such a clip shows nothing
    } else memcpy(cut, q + 16, 16);
    const float most = std::max({ radii[0], radii[1], radii[2], radii[3], 0.f });
    const float in = std::min(most, std::min(rect[2], rect[3]) / 2) * 1.02f + std::max(half(q, 48), 0.f) + 2 / scale;
    float x0 = (rect[0] + in) * scale, y0 = (rect[1] + in) * scale, x1 = (rect[0] + rect[2] - in) * scale, y1 = (rect[1] + rect[3] - in) * scale;
    if (cut[0] != 0 || cut[1] != 0 || cut[2] != 0 || cut[3] != 0) {
        float round = 0;
        for (float r : rounded) if (r > 0.01f && r < 1e9f) round = std::max(round, r);
        const float left = (cut[0] + round) * scale + 1, top = (cut[1] + round) * scale + 1;
        const float right = (cut[0] + cut[2] - round) * scale - 1, foot = (cut[1] + cut[3] - round) * scale - 1;
        x0 = std::max(x0, left); y0 = std::max(y0, top); x1 = std::min(x1, right); y1 = std::min(y1, foot);
    }
    // Also false for what is not a number, which no comparison holds for.
    if (!(x1 > x0 && y1 > y0)) return false;
    plain = { (int)ceilf(std::clamp(x0, 0.f, (float)w)), (int)ceilf(std::clamp(y0, 0.f, (float)h)),
              (int)floorf(std::clamp(x1, 0.f, (float)w)), (int)floorf(std::clamp(y1, 0.f, (float)h)) };
    return plain.x1 > plain.x0 && plain.y1 > plain.y0 && (int64_t)(plain.x1 - plain.x0) * (plain.y1 - plain.y0) * 32 >= (int64_t)w * h;
}

/// Finds the quads that are not drawn in one call with their neighbors: holes for Android's own views, gradients that
/// blur what lies behind them, and large plain ones. And an opaque page or sheet over the screen's whole width: from `hidesY` down nothing with a key below `hidesKey`
/// shows.
void Painter::findSpecial() {
    apart.clear();
    hidesKey = 0;
    const Sorted &quads = sorted[QUADS];
    for (auto &[key, r] : quads.ranges) for (uint32_t i = r.first; i < r.first + r.second; i++) {
        const uint8_t *q = quads.data + (size_t)i * 80;
        const uint32_t all = u32(q, 32), kind = all & 255, flags = u32(q, 36);
        if (kind == 1) { apart.push_back({ i, Why::Hole, {} }); continue; }
        // QUAD_SOFTEN: the second of its shadow's numbers is how wide it blurs, the fourth how much of it there is.
        if (kind == 6) { if (half(q, 74) > 0.004f && half(q, 78) > 0.004f && blurs()) apart.push_back({ i, Why::Blurs, {} }); continue; }
        if (Box plain; split && kind == 0 && inside(q, plain)) apart.push_back({ i, Why::Plain, plain });
        const float x = f32(q, 0), top = f32(q, 4);
        if (kind == 0 && key && !(flags & 32) && x <= 0 && x + f32(q, 8) >= width && half(q, 62) >= 0.9999f && !(half(q, 48) > 0.01f && half(q, 70) > 0.001f)) {
            float round[4], clip[4];
            halves(q, 40, round); memcpy(clip, q + 16, 16);
            const float y = std::max(top + std::max(round[0], round[1]), 0.f), foot = top + f32(q, 12) - std::max(round[2], round[3]);
            const bool whole = (clip[2] == 0 && clip[3] == 0) || (clip[0] <= 0 && clip[0] + clip[2] >= width && clip[1] <= y && clip[1] + clip[3] >= height);
            if (whole && foot >= height && y < height * 0.9f && (!hidesKey || y < hidesY || (y == hidesY && key > hidesKey))) { hidesKey = key; hidesY = y; }
        }
    }
}

/// What has this key: quads with their holes, then triangles, pictures, strokes and last the letters on them.
void Painter::band(uint32_t key, const Box &only) {
    for (int k = 0; k < KINDS; k++) {
        const Sorted &s = sorted[k];
        auto i = s.ranges.find(key);
        if (i == s.ranges.end() || !i->second.second) continue;
        const uint32_t start = i->second.first, end = start + i->second.second;
        auto draw = [&](uint32_t first, uint32_t n, uint32_t picture = 0) { if (n) out.draws.push_back({ (Kind)k, false, false, first, n, picture, only }); };
        // In five: what is around the plain inside by the quad's own program, then the inside by the small one.
        auto five = [&](const Apart &a) {
            const Box &in = a.plain;
            const Box parts[] = { { 0, 0, w, in.y0 }, { 0, in.y1, w, h }, { 0, in.y0, in.x0, in.y1 }, { in.x1, in.y0, w, in.y1 }, in };
            for (int i = 0; i < 5; i++) {
                Box p = parts[i];
                p.y1 = std::min(p.y1, only.y1);
                if (p.x1 > p.x0 && p.y1 > p.y0) out.draws.push_back({ QUADS, false, i == 4, a.at, 1, 0, p });
            }
        };
        if (k == QUADS) {
            uint32_t from = start;
            for (const Apart &a : apart) {
                if (a.at < from || a.at >= end) continue;
                draw(from, a.at - from);
                if (a.why == Why::Plain) five(a);
                else {
                    draw(a.at, 1);
                    (a.why == Why::Hole ? out.draws.back().hole : out.draws.back().soft) = true;
                }
                from = a.at + 1;
            }
            draw(from, end - from);
        } else if (k == IMAGES) {
            for (uint32_t first = start; first < end;) {
                // A door's marker stands among the pictures (64), and what follows it only has its textures loaded (128).
                const auto marks = [&](uint32_t i) { return u32(s.data, (size_t)i * 64 + 60) & 192; };
                if (const uint32_t mark = marks(first); mark) {
                    float door;
                    memcpy(&door, s.data + (size_t)first * 64 + 32, sizeof door);
                    if (mark & 64) { draw(first, 1, (uint32_t)door); out.draws.back().door = true; }
                    first++;
                    continue;
                }
                const uint32_t slot = u32(s.data, (size_t)first * 64 + 56);
                uint32_t some = 1;
                while (first + some < end && !marks(first + some) && u32(s.data, (size_t)(first + some) * 64 + 56) == slot) some++;
                draw(first, some, slot);
                first += some;
            }
        } else draw(start, end - start);
    }
}
