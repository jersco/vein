// The frames of the Gallery's pictures, as `vein test --pictures` leaves them in `.vein/pictures/NAME/frames`: one
// `VEINPIC wide high dark|words|frame|files|families|` line each, the frame in base64 with every run of zeroes as a
// zero and its length (pkg/testing/pictures.blood).
#pragma once
#include "painter.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <string>

struct Saved {
    std::string name;
    int wide = 0, high = 0;  // points
    std::vector<uint8_t> bytes;
    Frame frame() const {
        uint32_t n[8];
        memcpy(n, bytes.data(), 32);
        const uint8_t *at = bytes.data() + 32;
        auto take = [&](uint64_t count, size_t size) { const uint8_t *p = at; at += count * size; return p; };
        Frame f{};
        f.quads = take(f.quadCount = n[0], 80);
        f.tris = take(f.triCount = n[1], 64);
        f.icons = take(f.iconCount = n[2], 48);
        f.runs = take(f.runCount = n[3], 64);
        f.strokes = take(f.strokeCount = n[4], 64);
        f.images = take(f.imageCount = n[5], 64);
        f.clips = take(f.clipCount = n[6], 32);
        f.text = take(f.textSize = n[7], 1);
        return f;
    }
    /// Gives `painter` what `View.mesh` would have sent it: after the text, from the next whole word, how many calls,
    /// and each call's mesh, piece, size and data (pkg/ui/ios/picture.blood). False where the frame has no mesh.
    bool meshes(Painter &painter) const {
        const Frame f = frame();
        size_t at = ((size_t)(f.text - bytes.data()) + f.textSize + 3) & ~(size_t)3;
        if (at + 4 > bytes.size()) return false;
        uint32_t calls;
        memcpy(&calls, bytes.data() + at, 4);
        at += 4;
        bool lost = false;
        for (uint32_t i = 0; i < calls && at + 12 <= bytes.size(); i++) {
            uint32_t head[3];
            memcpy(head, bytes.data() + at, 12);
            if (at + 12 + head[2] > bytes.size()) break;
            painter.mesh(head[0], head[1], bytes.data() + at + 12, head[2], lost);
            at += 12 + head[2];
        }
        return calls > 0;
    }
};

inline std::vector<uint8_t> unpacked(std::string_view words) {
    std::vector<uint8_t> packed, out;
    uint32_t have = 0, bits = 0;
    for (char c : words) {
        const int v = c >= 'A' && c <= 'Z' ? c - 'A' : c >= 'a' && c <= 'z' ? c - 'a' + 26 : c >= '0' && c <= '9' ? c - '0' + 52 : c == '+' ? 62 : c == '/' ? 63 : -1;
        if (v < 0) continue;
        have = have << 6 | (uint32_t)v;
        if ((bits += 6) >= 8) packed.push_back((uint8_t)(have >> (bits -= 8)));
    }
    for (size_t i = 0; i < packed.size(); i++) {
        if (packed[i]) out.push_back(packed[i]);
        else if (++i < packed.size()) out.insert(out.end(), packed[i], 0);
    }
    return out;
}

inline std::vector<Saved> frames(const char *path) {
    std::ifstream file(path);
    std::vector<Saved> all;
    for (std::string line; std::getline(file, line);) {
        const size_t at = line.find("VEINPIC ");
        if (at == std::string::npos) continue;
        Saved s;
        int dark = 0, read = 0;
        if (sscanf(line.c_str() + at, "VEINPIC %d %d %d|%n", &s.wide, &s.high, &dark, &read) != 3 || !read) continue;
        const size_t name = at + (size_t)read, data = line.find('|', name) + 1, end = line.find('|', data);
        s.name = line.substr(name, data - 1 - name);
        for (char &c : s.name) if (strchr("/\\:|\"*?<> ,", c)) c = '-';
        s.bytes = unpacked(std::string_view(line).substr(data, end - data));
        if (s.bytes.size() >= 32) all.push_back(std::move(s));
    }
    return all;
}

/// Something to show in every slot a frame asks for: squares of color, partly clear, so that sampling shows.
inline void stand_ins(Painter &painter, const Frame &f) {
    constexpr int W = 64, H = 48;
    std::vector<uint8_t> rgba(W * H * 4);
    for (uint64_t i = 0; i < f.imageCount; i++) {
        uint32_t slot;
        memcpy(&slot, f.images + i * 64 + 56, 4);
        for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
            uint8_t *p = rgba.data() + (y * W + x) * 4;
            const bool dark = (x / 8 + y / 8 + slot) % 2;
            p[0] = (uint8_t)(x * 4); p[1] = (uint8_t)(y * 5); p[2] = dark ? 40 : 220; p[3] = x + y < 20 ? 96 : 255;
        }
        painter.picture(slot, rgba.data(), W, H);
    }
}
