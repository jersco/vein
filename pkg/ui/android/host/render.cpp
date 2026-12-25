#include "render.h"
#include "shaders.h"
#include <GLES2/gl2ext.h>
#include <algorithm>
#include <android/log.h>
#include <cmath>
#include <cstring>

namespace {
constexpr uint32_t LAYER = 256;  // A key is a layer (0 or 256) and a band in it.
constexpr uint32_t NONE = 0xFFFFFFFF;

template <class T> T at(const uint8_t *p, size_t offset) { T x; memcpy(&x, p + offset, sizeof x); return x; }
uint32_t u32(const uint8_t *p, size_t o) { return at<uint32_t>(p, o); }
float f32(const uint8_t *p, size_t o) { return at<float>(p, o); }
float half(const uint8_t *p, size_t o) {
    const uint16_t h = at<uint16_t>(p, o);
    const int e = h >> 10 & 31, m = h & 1023;
    const float s = h & 0x8000 ? -1 : 1;
    return e == 0 ? s * ldexpf((float)m, -24) : e == 31 ? (m ? NAN : s * INFINITY) : s * ldexpf(1 + m / 1024.f, e - 15);
}
void halves(const uint8_t *p, size_t o, float (&out)[4]) { for (int i = 0; i < 4; i++) out[i] = half(p, o + i * 2); }
constexpr GLenum F = GL_FLOAT, H = GL_HALF_FLOAT, U = GL_UNSIGNED_INT;
constexpr Batch::Part QUAD[] = { { 4, F, 0 }, { 4, F, 16 }, { 2, U, 32 }, { 4, H, 40 }, { 4, H, 48 }, { 4, H, 56 }, { 4, H, 64 }, { 4, H, 72 } };
constexpr Batch::Part TRIANGLE[] = { { 4, F, 0 }, { 2, F, 16 }, { 4, H, 24 }, { 4, H, 32 }, { 4, H, 40 }, { 4, U, 48 } };
constexpr Batch::Part STROKE[] = { { 4, F, 0 }, { 4, F, 16 }, { 4, H, 32 }, { 4, H, 40 }, { 4, U, 48 } };
constexpr Batch::Part IMAGE[] = { { 4, F, 0 }, { 4, F, 16 }, { 4, F, 32 }, { 4, H, 48 }, { 2, U, 56 } };
constexpr Batch::Part GLYPH[] = { { 4, F, 0 }, { 4, F, 16 }, { 4, F, 32 }, { 4, U, 48 } };

const char *COPY_VERTEX = R"(#version 300 es
uniform mat4 turn; out vec2 uv;
void main() { vec2 p = vec2(gl_VertexID == 1 ? 2.0 : 0.0, gl_VertexID == 2 ? 2.0 : 0.0); gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0); uv = (turn * vec4(p.x, 1.0 - p.y, 0.0, 1.0)).xy; })";
const char *COPY_FRAGMENT = R"(#version 300 es
#extension GL_OES_EGL_image_external_essl3 : require
precision mediump float; uniform samplerExternalOES from; in vec2 uv; out vec4 ink;
void main() { ink = vec4(texture(from, uv).rgb, 1.0); })";

/// Hands one over to the driver without waiting for it.
GLuint start(const char *vertex, const char *fragment) {
    GLuint p = glCreateProgram();
    for (auto [kind, source] : { std::pair{ GL_VERTEX_SHADER, vertex }, std::pair{ GL_FRAGMENT_SHADER, fragment } }) {
        GLuint s = glCreateShader(kind);
        glShaderSource(s, 1, &source, nullptr);
        glCompileShader(s);
        glAttachShader(p, s);
        glDeleteShader(s);
    }
    glLinkProgram(p);
    return p;
}
/// Waits for it, and says what was wrong with it.
GLuint finish(const char *name, GLuint p) {
    GLint ok = 0;
    glGetProgramiv(p, GL_LINK_STATUS, &ok);
    if (ok) return p;
    GLuint parts[2]; GLsizei n = 0; char log[2048] = {};
    glGetAttachedShaders(p, 2, &n, parts);
    for (GLsizei i = 0; i < n; i++) {
        glGetShaderInfoLog(parts[i], sizeof log, nullptr, log);
        if (*log) __android_log_print(ANDROID_LOG_ERROR, "Blood", "shader %s: %s", name, log);
    }
    glGetProgramInfoLog(p, sizeof log, nullptr, log);
    __android_log_print(ANDROID_LOG_ERROR, "Blood", "program %s: %s", name, log);
    return p;
}
void smooth(GLint filter) {
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
}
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

// MARK: Instances

void Batch::make(int s, const Part *p, int n) {
    stride = s; parts = p; attributes = n; at = -1;
    glGenVertexArrays(1, &vao);
    glGenBuffers(1, &buffer);
    glBindVertexArray(vao);
    for (int i = 0; i < n; i++) { glEnableVertexAttribArray(i); glVertexAttribDivisor(i, 1); }
}
/// Uploads `n` instances, those with lower keys first. `key` gives NONE for one to leave out.
template <class Key> void Batch::load(const uint8_t *from, uint32_t n, Key key) {
    ranges.clear();
    at = -1;
    count = 0;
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
        from = staged.data();
    }
    data = from;
    count = start;
    glBindBuffer(GL_ARRAY_BUFFER, buffer);
    glBufferData(GL_ARRAY_BUFFER, (GLsizeiptr)start * stride, from, GL_STREAM_DRAW);
}
void Batch::draw(uint32_t start, uint32_t n) {
    if (!n) return;
    glBindVertexArray(vao);
    if (at != start) {
        at = start;
        glBindBuffer(GL_ARRAY_BUFFER, buffer);
        for (int i = 0; i < attributes; i++) {
            const auto offset = (const void *)((uintptr_t)start * stride + parts[i].offset);
            if (parts[i].type == GL_UNSIGNED_INT) glVertexAttribIPointer(i, parts[i].size, parts[i].type, stride, offset);
            else glVertexAttribPointer(i, parts[i].size, parts[i].type, GL_FALSE, stride, offset);
        }
    }
    glDrawArraysInstanced(GL_TRIANGLES, 0, 6, (GLsizei)n);
}

// MARK: Bitmaps

void Atlas::make(int s, bool c) {
    side = s; color = c;
    glGenTextures(1, &texture);
    glActiveTexture(GL_TEXTURE6);
    glBindTexture(GL_TEXTURE_2D, texture);
    glTexStorage2D(GL_TEXTURE_2D, 1, c ? GL_RGBA8 : GL_R8, s, s);
    smooth(GL_NEAREST);
    clear();
}
bool Atlas::grow(int most) {
    if (!over || side >= most) return false;
    glDeleteTextures(1, &texture);
    make(std::min(most, side * 2), color);
    return true;
}
bool Atlas::keep(const Drawn &d, Placed &out) {
    // The lowest row this fits in without much waste.
    Shelf *best = nullptr;
    for (auto &s : shelves) if (s.h >= d.h && s.h <= d.h * 1.3 + 2 && s.x + d.w <= side && (!best || s.h < best->h)) best = &s;
    if (!best) {
        const int tall = std::min((d.h + 3) / 4 * 4, side - top);
        if (tall < d.h || d.w > side) { over = true; return false; }
        shelves.push_back({ 0, top, tall });
        best = &shelves.back();
        top += tall;
    }
    out = { best->x, best->y, d.w, d.h, d.left, d.up, color };
    best->x += d.w;
    glActiveTexture(GL_TEXTURE6);
    glBindTexture(GL_TEXTURE_2D, texture);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
    glPixelStorei(GL_UNPACK_ROW_LENGTH, color ? d.stride / 4 : d.stride);
    glTexSubImage2D(GL_TEXTURE_2D, 0, out.x, out.y, d.w, d.h, color ? GL_RGBA : GL_RED, GL_UNSIGNED_BYTE, d.pixels);
    glPixelStorei(GL_UNPACK_ROW_LENGTH, 0);
    return true;
}

/// Finds a drawing, or has it made. Null when there is nothing to draw, or no room.
template <class Draw> const Placed *Renderer::bitmap(std::string key, Draw draw) {
    if (auto i = found.find(key); i != found.end()) return i->second.there ? &i->second.at : nullptr;
    Drawn d;
    Bitmap b;
    if (draw(d)) {
        b.there = (d.color ? colors : masks).keep(d, b.at);
        letters.done(d);
        if (!b.there) return nullptr;
    }
    // References into this map stay good while it grows.
    Bitmap &kept = found[std::move(key)] = b;
    return kept.there ? &kept.at : nullptr;
}
const Placed *Renderer::line(uint32_t face, float size, std::string_view words, uint32_t rgb) {
    char head[64];
    snprintf(head, sizeof head, "%x|%u|%.4g|", special(words) ? rgb : 0u, face, size);
    return bitmap(head + std::string(words), [&](Drawn &d) { return letters.line(face, size, words, scale, rgb, d) && d.w <= most; });
}
const Placed *Renderer::symbol(std::string_view name, int weight, float size, int bw, int bh) {
    char head[64];
    snprintf(head, sizeof head, "s%d|%.4g|%d|%d|", weight, size, bw, bh);
    return bitmap(head + std::string(name), [&](Drawn &d) { return letters.symbol(name, weight, size, bw, bh, scale, d); });
}
const Placed *Renderer::emoji(std::string_view words, int side) {
    return bitmap("e" + std::to_string(side) + "|" + std::string(words), [&](Drawn &d) { return letters.emoji(words, side, d); });
}
void Renderer::clearText() { clearBitmaps(); wrapped.clear(); }

// MARK: Setting up

void Renderer::setup() {
    // Whatever was there went with the old context.
    programs.clear(); found.clear(); wrapped.clear(); pictures.clear();
    clipRows = 0; copier = 0;
    // All of them first: a phone's driver compiles several at once.
    std::vector<GLuint> started;
    for (const auto &s : SHADERS) started.push_back(start(s.vertex, s.fragment));
    size_t next = 0;
    for (const auto &s : SHADERS) {
        Program p{ finish(s.name, started[next++]), {} };
        GLint n = 0;
        glGetProgramiv(p.id, GL_ACTIVE_UNIFORMS, &n);
        for (GLint i = 0; i < n; i++) {
            char name[64]; GLsizei len; GLint size; GLenum type;
            glGetActiveUniform(p.id, i, sizeof name, &len, &size, &type, name);
            const GLint place = glGetUniformLocation(p.id, name);
            if (char *b = strchr(name, '[')) *b = 0;
            p.at[name] = place;
        }
        glUseProgram(p.id);
        for (auto [unit, at] : { std::pair{ "clips", 0 }, { "picture", 1 }, { "masks", 1 }, { "colors", 2 } })
            if (GLint u = p.of(unit); u >= 0) glUniform1i(u, at);
        programs[s.name] = std::move(p);
    }
    quad.make(80, QUAD, 8);
    triangle.make(64, TRIANGLE, 6);
    stroke.make(64, STROKE, 5);
    image.make(64, IMAGE, 5);
    glyph.make(64, GLYPH, 4);
    glGenVertexArrays(1, &empty);
    GLint largest = 0;
    glGetIntegerv(GL_MAX_TEXTURE_SIZE, &largest);
    biggest = std::min(4096, (int)largest);
    masks.make(biggest, false);
    // Color takes four times the memory, so it starts at half the side and grows if a screen needs it.
    colors.make(std::min(2048, biggest), true);
    most = biggest - 8;
    clipData.resize(256 * 8);
}
void Renderer::resize(int wide, int high, float s) {
    if (s != scale) clearBitmaps();
    w = wide; h = high; scale = s;
    width = (float)wide / s; height = (float)high / s;
}
Target Renderer::target(int tw, int th, GLenum format) {
    Target t{ 0, 0, tw, th };
    glGenTextures(1, &t.texture);
    glGenFramebuffers(1, &t.frame);
    glActiveTexture(GL_TEXTURE6);
    glBindTexture(GL_TEXTURE_2D, t.texture);
    glTexStorage2D(GL_TEXTURE_2D, 1, format, tw, th);
    smooth(GL_LINEAR);
    glBindFramebuffer(GL_FRAMEBUFFER, t.frame);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, t.texture, 0);
    return t;
}
void Renderer::drop(Target &t) {
    if (t.texture) glDeleteTextures(1, &t.texture);
    if (t.frame) glDeleteFramebuffers(1, &t.frame);
    t = {};
}
const Program &Renderer::use(const char *name) {
    const Program &p = programs[name];
    glUseProgram(p.id);
    if (GLint u = p.of("view"); u >= 0) glUniform2f(u, width, height);
    if (GLint u = p.of("scale"); u >= 0) glUniform1f(u, scale);
    if (GLint u = p.of("flip"); u >= 0) glUniform1f(u, (float)h);
    return p;
}

// MARK: Pictures

void Renderer::picture(uint32_t slot, const uint8_t *rgba, int pw, int ph) {
    if (auto i = pictures.find(slot); i != pictures.end()) { drop(i->second); pictures.erase(i); }
    if (!rgba) return;
    Target t{ 0, 0, pw, ph };
    glGenTextures(1, &t.texture);
    glActiveTexture(GL_TEXTURE6);
    glBindTexture(GL_TEXTURE_2D, t.texture);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, pw, ph, 0, GL_RGBA, GL_UNSIGNED_BYTE, rgba);
    smooth(GL_LINEAR);
    pictures[slot] = t;
}
Target &Renderer::moving(uint32_t slot, int pw, int ph) {
    Target &t = pictures[slot];
    if (!t.frame || t.w != pw || t.h != ph) { drop(t); t = target(pw, ph, GL_RGBA8); }
    return t;
}
void Renderer::take(uint32_t slot, GLuint external, const float matrix[16], int pw, int ph) {
    if (!copier) copier = finish("copy", start(COPY_VERTEX, COPY_FRAGMENT));
    Target &t = moving(slot, pw, ph);
    glBindFramebuffer(GL_FRAMEBUFFER, t.frame);
    glViewport(0, 0, pw, ph);
    glDisable(GL_BLEND);
    glDisable(GL_SCISSOR_TEST);
    glUseProgram(copier);
    glUniformMatrix4fv(glGetUniformLocation(copier, "turn"), 1, GL_FALSE, matrix);
    glUniform1i(glGetUniformLocation(copier, "from"), 7);
    glActiveTexture(GL_TEXTURE7);
    glBindTexture(GL_TEXTURE_EXTERNAL_OES, external);
    glBindVertexArray(empty);
    glDrawArrays(GL_TRIANGLES, 0, 3);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
}

// MARK: A frame

void Renderer::present(const Frame &a) {
    if (!w || !h || programs.empty()) return;
    const auto clipLimit = (uint32_t)a.clipCount;
    auto layered = [](uint32_t v) { return (v & 4 ? LAYER : 0) | (v >> 8 & 255); };
    auto byFlags = [&](const uint8_t *p, int stride, int flags) { return [=](uint32_t i) { const uint32_t v = u32(p, (size_t)i * stride + flags); return v & 32 && v >> 16 >= clipLimit ? NONE : layered(v); }; };
    auto byMeta = [&](const uint8_t *p, int lane) { return [=](uint32_t i) { const uint8_t *m = p + (size_t)i * 64 + 48; const uint32_t c = u32(m, 0); return c == NONE || c < clipLimit ? layered(u32(m, lane * 4)) : NONE; }; };
    quad.load(a.quads, (uint32_t)a.quadCount, byFlags(a.quads, 80, 36));
    triangle.load(a.tris, (uint32_t)a.triCount, byMeta(a.tris, 1));
    stroke.load(a.strokes, (uint32_t)a.strokeCount, byMeta(a.strokes, 2));
    image.load(a.images, (uint32_t)a.imageCount, byFlags(a.images, 64, 60));

    // Frame clips first: strokes and triangles name them by number. Text adds its own.
    const size_t room = (a.clipCount + a.runCount + a.iconCount) * 8;
    if (clipData.size() < room) clipData.resize(room * 2);
    if (a.clipCount) memcpy(clipData.data(), a.clips, a.clipCount * 32);
    // Full, the atlases start over with what this frame shows. What does not fit even so gets a bigger atlas.
    for (bool again = false; ; again = true) {
        glyphKeys.clear();
        glyphData.clear();
        clipCount = clipLimit;
        for (uint64_t i = 0; i < a.iconCount; i++) icon(a.icons + i * 48, a);
        for (uint64_t i = 0; i < a.runCount; i++) run(a.runs + i * 64, a);
        if (!masks.over && !colors.over) break;
        const bool stuck = again && !(masks.grow(biggest) | colors.grow(biggest));
        clearBitmaps();
        if (stuck) break;
    }
    glyph.load(glyphData.data(), (uint32_t)glyphKeys.size(), [&](uint32_t i) { return glyphKeys[i]; });
    loadClips();

    findSpecial();
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glViewport(0, 0, w, h);
    glDisable(GL_SCISSOR_TEST);
    glClearColor(0, 0, 0, 0); glClear(GL_COLOR_BUFFER_BIT);
    glEnable(GL_BLEND); glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
    glActiveTexture(GL_TEXTURE0); glBindTexture(GL_TEXTURE_2D, clips);

    std::vector<uint32_t> bands;
    for (const Batch *b : { &quad, &triangle, &stroke, &image, &glyph }) for (auto &[k, r] : b->ranges) if (r.second) bands.push_back(k);
    std::sort(bands.begin(), bands.end());
    bands.erase(std::unique(bands.begin(), bands.end()), bands.end());
    for (uint32_t k : bands) {
        const bool under = k < hidesKey;
        if (under && hidesY <= 0) continue;
        if (under) { const int rows = std::min((int)ceilf((hidesY + 1) * (float)h / height), h); glEnable(GL_SCISSOR_TEST); glScissor(0, h - rows, w, rows); }
        band(k);
        if (under) glDisable(GL_SCISSOR_TEST);
    }
    glDisable(GL_BLEND);
}

void Renderer::loadClips() {
    const int rows = std::max(1, ((int)clipCount + 255) / 256);
    glActiveTexture(GL_TEXTURE0);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    if (rows > clipRows) {
        clipRows = std::max(4, rows * 2);
        if (clips) glDeleteTextures(1, &clips);
        glGenTextures(1, &clips);
        glBindTexture(GL_TEXTURE_2D, clips);
        glTexStorage2D(GL_TEXTURE_2D, 1, GL_RGBA32F, 512, clipRows);
        smooth(GL_NEAREST);
    } else glBindTexture(GL_TEXTURE_2D, clips);
    for (int y = 0; y < rows && clipCount; y++) glTexSubImage2D(GL_TEXTURE_2D, 0, 0, y, std::min(256, (int)clipCount - y * 256) * 2, 1, GL_RGBA, GL_FLOAT, clipData.data() + y * 2048);
}

/// Finds the quads that are not simply painted: holes for Android's own views. And an opaque page or sheet over the screen's
/// whole width: from `hidesY` down nothing with a key below `hidesKey` shows.
void Renderer::findSpecial() {
    holes.clear();
    hidesKey = 0;
    for (auto &[key, r] : quad.ranges) for (uint32_t i = r.first; i < r.first + r.second; i++) {
        const uint8_t *q = quad.data + (size_t)i * 80;
        const uint32_t all = u32(q, 32), kind = all & 255, flags = u32(q, 36);
        if (kind == 1) { holes.push_back(i); continue; }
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

void Renderer::band(uint32_t key) {
    auto range = [&](Batch &b, uint32_t &start, uint32_t &n) { auto i = b.ranges.find(key); if (i == b.ranges.end()) return false; start = i->second.first; n = i->second.second; return n > 0; };
    uint32_t start, n;
    if (range(quad, start, n)) {
        use("quad");
        uint32_t from = start;
        const uint32_t end = start + n;
        for (uint32_t i : holes) {
            if (i < from || i >= end) continue;
            quad.draw(from, i - from);
            glBlendFuncSeparate(GL_ONE, GL_ONE_MINUS_SRC_ALPHA, GL_ZERO, GL_ONE_MINUS_SRC_ALPHA);
            quad.draw(i, 1);
            glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
            from = i + 1;
        }
        quad.draw(from, end - from);
    }
    if (range(triangle, start, n)) { use("triangle"); triangle.draw(start, n); }
    if (range(image, start, n)) {
        use("image");
        glActiveTexture(GL_TEXTURE1);
        for (uint32_t i = start, end = start + n; i < end;) {
            const uint32_t slot = u32(image.data, (size_t)i * 64 + 56);
            uint32_t some = 1;
            while (i + some < end && u32(image.data, (size_t)(i + some) * 64 + 56) == slot) some++;
            if (auto p = pictures.find(slot); p != pictures.end()) { glBindTexture(GL_TEXTURE_2D, p->second.texture); image.draw(i, some); }
            i += some;
        }
    }
    if (range(stroke, start, n)) { use("stroke"); stroke.draw(start, n); }
    if (range(glyph, start, n)) {
        use("glyph");
        glActiveTexture(GL_TEXTURE1);
        glBindTexture(GL_TEXTURE_2D, masks.texture);
        glActiveTexture(GL_TEXTURE2);
        glBindTexture(GL_TEXTURE_2D, colors.texture);
        glyph.draw(start, n);
    }
}

// MARK: Text and icons

void Renderer::push(uint32_t key, float x, float y, float pw, float ph, const Placed &b, uint32_t rgba, uint32_t look, uint32_t clip, uint32_t feather) {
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
bool Renderer::clipOf(const uint8_t *p, bool indexed, const Frame &a, uint32_t &slot, float (&rect)[4]) {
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
std::pair<float, float> Renderer::turned_shows(uint32_t slot, bool has, float ry, float rh) const {
    const float *t = clipData.data() + (slot + 1) * 8, c = t[0], s = t[1], tx = t[2], ty = t[3];
    const float a = -c * ty, b = c * (height - ty), e = -s * tx, f = s * (width - tx);
    const float from = std::min(a, b) - std::max(e, f), to = std::max(a, b) - std::min(e, f);
    return has ? std::pair{ std::max(from, ry), std::min(to, ry + rh) } : std::pair{ from, to };
}
uint32_t Renderer::addClip(float x, float y, float cw, float ch, uint32_t like) {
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

void Renderer::icon(const uint8_t *p, const Frame &a) {
    const uint32_t kinds = p[42], weight = p[43], kind = kinds & 3, rgba = u32(p, 44), packed = u32(p, 36), len = packed & 0xFFFF, from = u32(p, 32);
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
    const Placed *b = symbol(words, weight & 7, at<uint16_t>(p, 40) / 16.f, pw, ph);
    if (!b) return;
    if (zoom == 1) push(key, roundf(x * scale), roundf(y * scale), (float)pw, (float)ph, *b, rgba, 1, slot, 0);
    else push(key, x * scale, y * scale, iw * scale, ih * scale, *b, rgba, 1, slot, 0);
}

/// The lines of `words`, where a word comes down to a last word that would be alone: `ui.engine.moves_down` in
/// pkg/ui/text/settle.blood.
std::vector<std::string> Renderer::settle(uint32_t face, float size, std::string_view words, float room) {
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
std::string Renderer::more(uint32_t face, float size, std::string_view words, float room) {
    std::string shown(words);
    auto trim = [&] { while (!shown.empty() && shown.back() == ' ') shown.pop_back(); };
    for (trim(); letters.width(face, size, shown + "\xE2\x80\xA6") > room; trim()) {
        const size_t gap = shown.rfind(' ');
        if (gap == std::string::npos || gap == 0 || letters.width(face, size, std::string_view(shown).substr(0, gap)) < room * 0.5f) return letters.cut(face, size, shown, room);
        shown.resize(gap);
    }
    return shown + "\xE2\x80\xA6";
}

void Renderer::run(const uint8_t *p, const Frame &a) {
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
