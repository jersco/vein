// Text without Android, the same on every machine: every character is as wide as the next, and its bitmap is a block
// with soft and hard edges, so that where and how a bitmap is drawn shows in the picture.
#pragma once
#include "painter.h"
#include <algorithm>
#include <cmath>
#include <cstring>

struct Blocks final : Letters {
    std::vector<uint8_t> pixels;
    static size_t count(std::string_view s) { size_t n = 0; for (unsigned char c : s) n += (c & 0xC0) != 0x80; return n; }
    /// The first `n` characters.
    static std::string_view head(std::string_view s, size_t n) {
        size_t end = 0;
        while (end < s.size() && (n > 0 || (s[end] & 0xC0) == 0x80)) { if ((s[end] & 0xC0) != 0x80) n--; end++; }
        return s.substr(0, end);
    }
    static float advance(uint32_t face, float size) { return size * (face % 2 ? 0.56f : 0.52f); }

    std::array<float, 4> metrics(uint32_t) override { return { 0.95f, 0.25f, 0.05f, 0.72f }; }
    float measure(uint32_t face, float size, std::string_view s) override { return (float)count(s) * advance(face, size); }
    std::vector<std::string> wrap(uint32_t face, float size, std::string_view s, float room) override {
        std::vector<std::string> lines;
        const size_t fits = std::max<size_t>(1, (size_t)(room / advance(face, size)));
        for (size_t from = 0; from <= s.size();) {
            const size_t end = std::min(s.find('\n', from), s.size());
            std::string_view left = s.substr(from, end - from);
            from = end + 1;
            while (count(left) > fits) {
                std::string_view part = head(left, fits);
                if (const size_t gap = left.substr(0, part.size() + 1).rfind(' '); gap != std::string_view::npos && gap > 0) part = left.substr(0, gap + 1);
                lines.emplace_back(part);
                left.remove_prefix(part.size());
            }
            lines.emplace_back(left);
        }
        return lines;
    }
    std::string cut(uint32_t face, float size, std::string_view s, float room) override {
        const float one = advance(face, size);
        if ((float)count(s) * one <= room) return std::string(s);
        return std::string(head(s, (size_t)std::max(0.f, room / one - 1))) + "\xE2\x80\xA6";
    }
    std::array<float, 2> ink(uint32_t face, float size, std::string_view s) override { return { size * 0.04f, (float)count(s) * advance(face, size) - size * 0.04f }; }

    bool line(uint32_t face, float size, std::string_view s, float scale, uint32_t rgb, Drawn &out) override {
        const int one = std::max(2, (int)lroundf(advance(face, size) * scale)), high = std::max(2, (int)lroundf(size * 1.2f * scale));
        const int wide = one * (int)count(s) + 4;
        if (!(wide > 4) || wide > 8192 || high > 2048) return false;
        const bool color = false;
        (void)rgb;
        pixels.assign((size_t)wide * high, 0);
        size_t i = 0;
        for (size_t at = 0; at < s.size(); at++) {
            const unsigned char c = s[at];
            if ((c & 0xC0) == 0x80) continue;
            if (c != ' ') for (int y = high / 5; y < high * 4 / 5; y++) for (int x = 1; x < one - 1; x++)
                pixels[(size_t)y * wide + 2 + (size_t)one * i + x] = (uint8_t)(x == 1 || y == high / 5 ? 255 : 40 + (c * 7 + x * 23 + y * 11) % 200);
            i++;
        }
        out = { wide, high, 2, high * 4 / 5, color, pixels.data(), wide };
        return true;
    }
    bool round(int w, int h, bool color, Drawn &out) {
        if (w < 1 || h < 1 || w > 2048 || h > 2048) return false;
        const int bytes = color ? 4 : 1;
        pixels.assign((size_t)w * h * bytes, 0);
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
            const float dx = (x + 0.5f) / w - 0.5f, dy = (y + 0.5f) / h - 0.5f;
            const float in = std::clamp((0.46f - std::sqrt(dx * dx + dy * dy)) * w, 0.f, 1.f);
            uint8_t *p = pixels.data() + ((size_t)y * w + x) * bytes;
            if (!color) { p[0] = (uint8_t)(in * 255); continue; }
            p[0] = (uint8_t)(in * x * 255 / w); p[1] = (uint8_t)(in * y * 255 / h); p[2] = (uint8_t)(in * 128); p[3] = (uint8_t)(in * 255);
        }
        out = { w, h, 0, 0, color, pixels.data(), w * bytes };
        return true;
    }
    bool symbol(std::string_view, int, float, int w, int h, float, Drawn &out) override { return round(w, h, false, out); }
    bool emoji(std::string_view, int side, Drawn &out) override { return round(side, side, true, out); }
    void done(const Drawn &) override {}
};
