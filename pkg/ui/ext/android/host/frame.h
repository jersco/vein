// Reading the bytes of a frame.
#pragma once
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstring>

constexpr uint32_t LAYER = 256;  // A key is a layer (0 or 256) and a band in it.
constexpr uint32_t NONE = 0xFFFFFFFF;

template <class T> T at(const uint8_t *p, size_t offset) { T x; memcpy(&x, p + offset, sizeof x); return x; }
inline uint32_t u32(const uint8_t *p, size_t o) { return at<uint32_t>(p, o); }
inline float f32(const uint8_t *p, size_t o) { return at<float>(p, o); }
inline float half(const uint8_t *p, size_t o) {
    const uint16_t h = at<uint16_t>(p, o);
    const int e = h >> 10 & 31, m = h & 1023;
    const float s = h & 0x8000 ? -1 : 1;
    return e == 0 ? s * ldexpf((float)m, -24) : e == 31 ? (m ? NAN : s * INFINITY) : s * ldexpf(1 + m / 1024.f, e - 15);
}
inline void halves(const uint8_t *p, size_t o, float (&out)[4]) { for (int i = 0; i < 4; i++) out[i] = half(p, o + i * 2); }
