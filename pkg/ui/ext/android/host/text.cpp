// Where text and icons go: lines broken and cut, clips, and each bitmap drawn once into a sheet.
#include "painter.h"
#include "frame.h"
#include <algorithm>

namespace {
/// Emoji carry their own colors. Kotlin decides; this only says which words might have one.
bool special(std::string_view s) { for (unsigned char c : s) if (c >= 0xE2) return true; return false; }
size_t characters(std::string_view s) { size_t n = 0; for (unsigned char c : s) n += (c & 0xC0) != 0x80; return n; }
/// The lines of a paragraph that can be seen, `[first, end)`. Line `i` has its top at `y + i * pitch`, is drawn `zoom`
/// times as large, moved by `sy` and pressed flat about `mid`, and `[from, to]` of the screen shows. Two lines more above
/// and one below are taken too, for what reaches over its own line, such as accents and tall letters.
std::pair<int, int> seen_lines(int count, float y, float pitch, std::pair<float, float> shows, float zoom, float sy, float flat, float mid) {
    auto line = [&](float at) { return std::clamp(((mid + (at - mid) / flat - sy) / zoom - y) / pitch, -4.f, (float)count + 4.f); };
    return { std::max(0, (int)floorf(line(shows.first)) - 2), std::min(count, (int)ceilf(line(shows.second)) + 1) };
}
}

/// Finds a drawing, or has it made. Null when there is nothing to draw, or no room.
template <class Make> const Placed *Painter::bitmap(std::string key, Make make) {
    if (auto i = found.find(key); i != found.end()) return i->second.there ? &i->second.at : nullptr;
    Drawn d;
    Bitmap b;
    if (make(d)) {
        int x, y;
        b.there = (d.color ? colors : masks).keep(d.w, d.h, x, y);
        if (b.there) {
            b.at = { x, y, d.w, d.h, d.left, d.up, d.color };
            gpu->upload(d.color ? COLORS : MASKS, x, y, d);
        }
        letters.done(d);
        if (!b.there) return nullptr;
    }
    // References into this map stay good while it grows.
    Bitmap &kept = found[std::move(key)] = b;
    return kept.there ? &kept.at : nullptr;
}
const Placed *Painter::line(uint32_t face, float size, std::string_view words, uint32_t rgb) {
    char head[64];
    snprintf(head, sizeof head, "%x|%u|%.4g|", special(words) ? rgb : 0u, face, size);
    return bitmap(head + std::string(words), [&](Drawn &d) { return letters.line(face, size, words, scale, rgb, d) && d.w <= most; });
}
const Placed *Painter::symbol(std::string_view name, int weight, float size, int bw, int bh) {
    char head[64];
    snprintf(head, sizeof head, "s%d|%.4g|%d|%d|", weight, size, bw, bh);
    return bitmap(head + std::string(name), [&](Drawn &d) { return letters.symbol(name, weight, size, bw, bh, scale, d); });
}
const Placed *Painter::emoji(std::string_view words, int side) {
    return bitmap("e" + std::to_string(side) + "|" + std::string(words), [&](Drawn &d) { return letters.emoji(words, side, d); });
}

void Painter::push(uint32_t key, float x, float y, float pw, float ph, const Placed &b, uint32_t rgba, uint32_t look, uint32_t clip, uint32_t feather) {
    const float a = (rgba >> 24) / 255.f;
    const float f[12] = { x, y, pw, ph, (float)b.x, (float)b.y, (float)b.w, (float)b.h, (rgba & 255) / 255.f * a, (rgba >> 8 & 255) / 255.f * a, (rgba >> 16 & 255) / 255.f * a, a };
    const uint32_t u[4] = { clip, b.color ? 2u : look, feather, 0 };
    const size_t at = glyphData.size();
    glyphData.resize(at + 64);
    memcpy(glyphData.data() + at, f, 48);
    memcpy(glyphData.data() + at + 48, u, 16);
    glyphKeys.push_back(key);
}
/// The clip a run or icon names or carries. False when nothing of it shows.
bool Painter::clipOf(const uint8_t *p, bool indexed, const Frame &a, uint32_t &slot, float (&rect)[4]) {
    slot = NONE;
    memset(rect, 0, sizeof rect);
    if (!indexed) { memcpy(rect, p + 16, 16); return true; }
    const uint32_t s = u32(p, 16);
    if (s == NONE) return true;
    if (s >= a.clipCount) return false;
    const float *c = clipData.data() + s * 8;
    if (c[4] < 0 || c[0] != 0 || c[1] != 0 || c[2] != 0 || c[3] != 0) { slot = s; memcpy(rect, c, 16); }  // c[4] < 0: View.turn
    return true;
}
/// What of a turned thing's own coordinates reaches the screen, from top to bottom: the screen turned back, and the
/// thing's own clip.
std::pair<float, float> Painter::turned_shows(uint32_t slot, bool has, float ry, float rh) const {
    const float *t = clipData.data() + (slot + 1) * 8, c = t[0], s = t[1], tx = t[2], ty = t[3];
    const float a = -c * ty, b = c * (height - ty), e = -s * tx, f = s * (width - tx);
    const float from = std::min(a, b) - std::max(e, f), to = std::max(a, b) - std::min(e, f);
    return has ? std::pair{ std::max(from, ry), std::min(to, ry + rh) } : std::pair{ from, to };
}
uint32_t Painter::addClip(float x, float y, float cw, float ch, uint32_t like) {
    if (clipData.size() < (clipCount + 1) * 8) clipData.resize(clipData.size() * 2);
    float *d = clipData.data(), *c = d + clipCount * 8;
    c[0] = x; c[1] = y; c[2] = cw; c[3] = ch;
    c[4] = c[5] = c[6] = c[7] = 0;
    if (like != NONE) {
        // A corner stays round where it is still the same corner.
        const float *o = d + like * 8;
        const bool l = x <= o[0] + 0.01f, t = y <= o[1] + 0.01f, r = x + cw >= o[0] + o[2] - 0.01f, b = y + ch >= o[1] + o[3] - 0.01f;
        if (l && t) c[4] = o[4];
        if (r && t) c[5] = o[5];
        if (r && b) c[6] = o[6];
        if (l && b) c[7] = o[7];
    }
    return clipCount++;
}

void Painter::icon(const uint8_t *p, const Frame &a) {
    const uint32_t kinds = p[42], weight = p[43], kind = kinds & 3, rgba = u32(p, 44), packed = u32(p, 36), len = packed & 0x7FFF, from = u32(p, 32);
    const float zoom = packed >> 16 ? (packed >> 16) / 2048.f : 1, x = f32(p, 0), y = f32(p, 4), iw = f32(p, 8), ih = f32(p, 12);
    if (kind & 1 || !len || !(rgba >> 24) || !(iw > 0.5f) || !(ih > 0.5f) || from + (uint64_t)len > a.textSize) return;
    uint32_t slot; float c[4];
    if (!clipOf(p, kinds & 0x40, a, slot, c)) return;
    if (slot == NONE && (c[0] != 0 || c[1] != 0 || c[2] != 0 || c[3] != 0)) { if (!(c[2] > 0 && c[3] > 0)) return; slot = addClip(c[0], c[1], c[2], c[3], NONE); }
    const std::string_view words((const char *)a.text + from, len);
    const int pw = std::clamp((int)lroundf(iw * scale / zoom), 1, 1024), ph = std::clamp((int)lroundf(ih * scale / zoom), 1, 1024);
    const uint32_t key = (kinds & 0x80 ? LAYER : 0) | (weight & 0xF0) | (kinds >> 2 & 15);
    if (kind == 2) {
        const float side = std::max(iw, ih);
        if (auto b = emoji(words, std::max(pw, ph))) push(key, x * scale + (iw - side) * scale / 2, y * scale + (ih - side) * scale / 2, side * scale, side * scale, *b, rgba, 2, slot, 0);
        return;
    }
    // Bit 3 of the weight asks Letters for it mirrored (IconSpec.faced).
    const Placed *b = symbol(words, (weight & 7) | (packed & 0x8000 ? 8 : 0), at<uint16_t>(p, 40) / 16.f, pw, ph);
    if (!b) return;
    if (zoom == 1) push(key, roundf(x * scale), roundf(y * scale), (float)pw, (float)ph, *b, rgba, 1, slot, 0);
    else push(key, x * scale, y * scale, iw * scale, ih * scale, *b, rgba, 1, slot, 0);
}

/// The lines of `words`, where a word comes down to a last word that would be alone: `ui.engine.moves_down` in
/// pkg/ui/ext/text/settle.blood.
std::vector<std::string> Painter::settle(uint32_t face, float size, std::string_view words, float room) {
    std::vector<std::string> all;
    for (size_t from = 0; from <= words.size();) {
        const size_t end = std::min(words.find('\n', from), words.size());
        auto lines = letters.wrap(face, size, words.substr(from, end - from), room);
        from = end + 1;
        if (lines.size() == 2) {
            std::string over = lines[0];
            const std::string last = lines[1];
            while (!over.empty() && over.back() == ' ') over.pop_back();
            const size_t gap = over.rfind(' ');
            if (!last.empty() && last.find(' ') == std::string::npos && gap != std::string::npos && gap > 0) {
                const std::string kept = over.substr(0, gap), both = over.substr(gap + 1) + " " + last;
                const float first = letters.width(face, size, kept) + letters.width(face, size, " "), wide = letters.width(face, size, both);
                if (characters(last) <= 10 && wide <= room && first >= letters.width(face, size, last) && first >= wide * 0.6f) lines = { kept, both };
            }
        }
        for (auto &line : lines) all.push_back(std::move(line));
    }
    return all;
}

/// `words`, of which more follows, cut to `room` with an ellipsis, at a word; inside one where a word would leave
/// under half the line.
std::string Painter::more(uint32_t face, float size, std::string_view words, float room) {
    std::string shown(words);
    auto trim = [&] { while (!shown.empty() && shown.back() == ' ') shown.pop_back(); };
    for (trim(); letters.width(face, size, shown + "\xE2\x80\xA6") > room; trim()) {
        const size_t gap = shown.rfind(' ');
        if (gap == std::string::npos || gap == 0 || letters.width(face, size, std::string_view(shown).substr(0, gap)) < room * 0.5f) return letters.cut(face, size, shown, room);
        shown.resize(gap);
    }
    return shown + "\xE2\x80\xA6";
}

void Painter::run(const uint8_t *p, const Frame &a) {
    const float size = at<uint16_t>(p, 40) / 16.f, x = f32(p, 0), y = f32(p, 4), rw0 = f32(p, 8), rh0 = f32(p, 12);
    // The face, and above it the letter spacing that came with the length.
    const uint32_t longer = u32(p, 36), len = longer & 0xFFFFFF, rgba = u32(p, 44), face = p[42] | (longer >> 24) << 8, flags = p[43], align = flags & 3, from = u32(p, 32);
    if (!(size > 0) || !len || !(rgba >> 24) || !(rw0 > 1) || !(rh0 > 1) || from + (uint64_t)len > a.textSize) return;
    const bool indexed = flags & 0x40;
    const uint32_t key = (flags & 0x80 ? LAYER : 0) | (indexed && flags & 8 ? u32(p, 20) & 255 : 0);
    uint32_t ref; float r[4];
    if (!clipOf(p, indexed, a, ref, r)) return;
    const bool has = r[0] != 0 || r[1] != 0 || r[2] != 0 || r[3] != 0;
    auto sane = [](float v) { return std::isfinite(v) ? v : 0.f; };
    const float sx = sane(f32(p, 48)), sy = sane(f32(p, 52)), l = sane(f32(p, 56)), zoom = l > 2 ? l - 2 : 1, loose = zoom != 1 ? 0 : std::clamp(l, 0.f, 1.f), flat = l < 0 ? std::min(-l, 1.f) : 1;
    // A soft edge, and how lines are set: the room between them and whether a last word stays alone.
    const uint32_t fade = at<uint16_t>(p, 60), set = at<uint16_t>(p, 62);
    const bool settled = set >> 15, limited = set & 0x4000;
    const float leading = (set & 0x3FFF) / 64.f;
    const float left = x * zoom + sx, top = y * zoom + sy;
    // Text that scrolls sideways in its own box.
    const bool slides = sx < 0 && has && r[2] > 0 && r[3] > 0 && r[0] >= x - 0.5f && zoom == 1 && r[0] + r[2] <= x + rw0 + 0.5f;
    const float reach = slides ? rw0 - sx : rw0 * zoom;
    float x0 = left, y0 = top, x1 = left + reach, y1 = top + rh0 * zoom;
    if (has) { x0 = std::max(x0, r[0]); y0 = std::max(y0, r[1]); x1 = std::min(x1, r[0] + r[2]); y1 = std::min(y1, r[1] + r[3]); }
    if (!(x1 - x0 > 0.5f) || !(y1 - y0 > 0.5f)) return;
    uint32_t feather = 0;
    if (fade > 0 && has && r[2] > 0 && r[3] > 0) { feather = fade; y0 = r[1]; y1 = r[1] + r[3]; }
    const std::string_view words((const char *)a.text + from, len);
    const auto [up, down, lead, cap] = letters.of(face);
    const bool trim = flags & 4;

    // Every line of a run has the same clip, made when one needs it. A turned run keeps the one it names.
    int64_t made = -1; const bool turned = ref != NONE && clipData[ref * 8 + 4] < 0;
    auto emit = [&](std::string_view part, float gx, float gy) {
        gx *= scale;
        gy *= scale;
        const Placed *b = line(face, size, part, (rgba & 255) << 16 | (rgba & 0xFF00) | (rgba >> 16 & 255));
        if (!b) return;
        const float px = roundf(gx), py = roundf(gy);
        const bool moves = sx != 0 || sy != 0 || loose != 0;
        const float bx = zoom != 1 ? px * zoom + sx * scale : px + (moves ? sx * scale + loose * (gx - px) : 0);
        const float by = zoom != 1 ? py * zoom + sy * scale : py + (moves ? sy * scale + loose * (gy - py) : 0);
        const float mid = (top + rh0 / 2) * scale, qx = bx - b->left * zoom, qw = b->w * zoom, qh = b->h * zoom * flat;
        const float qy = flat != 1 ? mid + (by - b->up - mid) * flat : by - b->up * zoom;
        auto within = [&](float le, float t, float ri, float bo) { return qx >= le * scale && qy >= t * scale && qx + qw <= ri * scale && qy + qh <= bo * scale; };
        uint32_t slot = turned ? ref : 0xFFFF;
        if (!turned && (feather || !within(x0, y0, x1, y1))) {
            if (!feather && ref != NONE && within(left, top, left + reach, top + rh0 * zoom)) slot = ref;
            else { if (made < 0) made = addClip(x0, y0, x1 - x0, y1 - y0, ref); slot = (uint32_t)made; }
        }
        push(key, qx, qy, qw, qh, *b, rgba, 0, slot, feather);
    };
    // A bitmap wider than the atlas comes in parts.
    auto lay = [&](std::string_view part, float gx, float gy, float across) {
        if (across * scale < most - 64) { emit(part, gx, gy); return; }
        const size_t n = (size_t)ceilf(characters(part) / ceilf(across * scale / (most / 2.f)));
        float off = 0;
        for (size_t i = 0; i < part.size();) {
            size_t end = i, seen = 0;
            while (end < part.size() && (seen < n || (part[end] & 0xC0) == 0x80)) { if ((part[end] & 0xC0) != 0x80) seen++; end++; }
            const auto piece = part.substr(i, end - i);
            emit(piece, gx + off, gy);
            off += letters.width(face, size, piece);
            i = end;
        }
    };
    auto placed = [&](float tw) { return align == 1 && tw < rw0 ? x + (rw0 - tw) / 2 : align == 2 && tw < rw0 ? x + rw0 - tw : x; };

    if (!trim && rh0 > size * 2.2f) {
        char head[64];
        snprintf(head, sizeof head, "%u|%.4g|%.6g|%d|", face, size, rw0, settled);
        std::string name = head + std::string(words);
        auto i = wrapped.find(name);
        if (i == wrapped.end()) { if (wrapped.size() > 1000) wrapped.clear(); i = wrapped.emplace(std::move(name), settled ? settle(face, size, words, rw0) : letters.wrap(face, size, words, rw0)).first; }
        const float tall = (up + down + lead) * size, pitch = tall + leading;
        const int fits = (int)std::clamp(floorf((rh0 - tall * 0.5f) / pitch) + 1, 0.f, (float)i->second.size());
        std::string shorter;
        // A long text makes a bitmap of only the lines on screen: all of them would not fit in the atlas.
        const auto shows = turned ? turned_shows(ref, has, r[1], r[3]) : std::pair{ std::max(y0, 0.f), std::min(y1, height) };
        const auto [first, end] = seen_lines(fits, y, pitch, shows, zoom, sy, flat, top + rh0 / 2);
        for (int n = first; n < end; n++) {
            std::string_view shown = i->second[n];
            while (!shown.empty() && shown.back() == ' ') shown.remove_suffix(1);
            if (limited && n == fits - 1 && fits < (int)i->second.size()) { shorter = more(face, size, shown, rw0); shown = shorter; }
            if (!shown.empty()) { const float tw = letters.width(face, size, shown); lay(shown, placed(tw), y + n * pitch + up * size, tw); }
        }
        return;
    }
    std::string shorter;
    std::string_view shown = words;
    float tw = letters.width(face, size, words);
    const size_t end = limited ? words.find('\n') : std::string_view::npos;
    if (!slides && (end != std::string_view::npos || (tw > rw0 + 1 && rw0 > 20))) { shorter = limited ? more(face, size, words.substr(0, end), rw0) : letters.cut(face, size, words, rw0); shown = shorter; tw = letters.width(face, size, shown); }
    float gx = placed(tw);
    if (align == 1 && tw < rw0 && trim && shorter.empty() && len <= 16) {
        const auto [begins, ends] = letters.ink(face, size, words);
        if (ends - begins > 0 && ends - begins < rw0) gx = x + (rw0 - (ends - begins)) / 2 - begins;
    }
    lay(shown, gx, trim && cap > 0 ? y + (rh0 + cap * size) / 2 : y + (rh0 + (up - down) * size) / 2, tw);
}
