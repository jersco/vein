// How two pictures differ, channel by channel.
#pragma once
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>

struct Picture {
    int w = 0, h = 0;
    std::vector<uint8_t> rgba;
    bool save(const std::string &path) const {
        FILE *f = fopen(path.c_str(), "wb");
        if (!f) return false;
        fprintf(f, "P7\nWIDTH %d\nHEIGHT %d\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n", w, h);
        const bool all = fwrite(rgba.data(), 1, rgba.size(), f) == rgba.size();
        return fclose(f) == 0 && all;
    }
    static Picture load(const std::string &path) {
        Picture p;
        FILE *f = fopen(path.c_str(), "rb");
        if (!f) return p;
        if (fscanf(f, "P7 WIDTH %d HEIGHT %d DEPTH 4 MAXVAL 255 TUPLTYPE RGB_ALPHA ENDHDR", &p.w, &p.h) == 2 && fgetc(f) == '\n') {
            p.rgba.resize((size_t)p.w * p.h * 4);
            if (fread(p.rgba.data(), 1, p.rgba.size(), f) != p.rgba.size()) p = {};
        }
        fclose(f);
        return p;
    }
};

struct Difference { int most = 0; double mean = 0; size_t pixels = 0; };

inline Difference difference(const Picture &a, const Picture &b) {
    if (a.w != b.w || a.h != b.h) return { 255, 255, (size_t)b.w * b.h };
    Difference d;
    uint64_t sum = 0;
    for (size_t i = 0; i < a.rgba.size(); i += 4) {
        int off = 0;
        for (int k = 0; k < 4; k++) {
            const int by = std::abs(a.rgba[i + k] - b.rgba[i + k]);
            sum += (uint64_t)by;
            off = std::max(off, by);
        }
        if (off) d.pixels++;
        d.most = std::max(d.most, off);
    }
    d.mean = a.rgba.empty() ? 0 : (double)sum / (double)a.rgba.size();
    return d;
}
