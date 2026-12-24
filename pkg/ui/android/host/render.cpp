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
bool Atlas::keep(const Drawn &d, Placed &out) {
    // The lowest row this fits in without much waste.
    Shelf *best = nullptr;
    for (auto &s : shelves) if (s.h >= d.h && s.h <= d.h * 1.3 + 2 && s.x + d.w <= side && (!best || s.h < best->h)) best = &s;
    if (!best) {
        const int tall = std::min((d.h + 3) / 4 * 4, side - top);
        if (tall < d.h || d.w > side) return false;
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
        if (!b.there) { full = true; return nullptr; }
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
void Renderer::clearText() { found.clear(); wrapped.clear(); masks.clear(); colors.clear(); full = false; }

// MARK: Setting up

void Renderer::setup() {
    // Whatever was there went with the old context.
    programs.clear(); found.clear(); wrapped.clear(); pictures.clear();
    scene = sharp = soft0 = soft1 = light = wide = spare = dotsTarget = {};
    behind = false; answer = nullptr; asked.clear(); clipRows = 0; dots = copier = 0;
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
        for (auto [unit, at] : { std::pair{ "clips", 0 }, { "picture", 1 }, { "masks", 1 }, { "colors", 2 }, { "from", 1 }, { "sharp", 1 }, { "soft0", 2 }, { "soft1", 3 }, { "light", 4 }, { "wide", 5 } })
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
    const int side = std::min(4096, (int)largest);
    masks.make(side, false);
    colors.make(std::min(2048, side), true);
    most = side - 8;
    clipData.resize(256 * 8);
}
void Renderer::resize(int wide, int high, float s) {
    if (s != scale) { found.clear(); masks.clear(); colors.clear(); }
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
    if (GLint u = p.of("flip"); u >= 0) glUniform1f(u, flip);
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
    if (scene.w && (scene.w != w || scene.h != h)) {
        for (Target *t : { &scene, &sharp, &soft0, &soft1, &light, &wide, &spare, &dotsTarget }) drop(*t);
        behind = false;
        if (answer) { glDeleteSync(answer); answer = nullptr; }
    }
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
    for (int round = 0; round < 2; round++) {
        glyphKeys.clear();
        glyphData.clear();
        clipCount = clipLimit;
        for (uint64_t i = 0; i < a.iconCount; i++) icon(a.icons + i * 48, a);
        for (uint64_t i = 0; i < a.runCount; i++) run(a.runs + i * 64, a);
        if (!full) break;
        clearText();
    }
    glyph.load(glyphData.data(), (uint32_t)glyphKeys.size(), [&](uint32_t i) { return glyphKeys[i]; });
    loadClips();

    // Only glass looks at what is drawn: without it a frame goes straight to the screen, with no texture and no copy.
    findSpecial();
    const bool direct = frosted.empty();
    if (!direct && !scene.frame) scene = target(w, h, GL_RGBA8);
    flip = direct ? (float)h : 0;
    glBindFramebuffer(GL_FRAMEBUFFER, direct ? 0 : scene.frame);
    glViewport(0, 0, w, h);
    glDisable(GL_SCISSOR_TEST);
    glClearColor(0, 0, 0, 0); glClear(GL_COLOR_BUFFER_BIT);
    glEnable(GL_BLEND); glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
    glActiveTexture(GL_TEXTURE0); glBindTexture(GL_TEXTURE_2D, clips);

    std::vector<uint32_t> bands;
    for (const Batch *b : { &quad, &triangle, &stroke, &image, &glyph }) for (auto &[k, r] : b->ranges) if (r.second) bands.push_back(k);
    std::sort(bands.begin(), bands.end());
    bands.erase(std::unique(bands.begin(), bands.end()), bands.end());
    probes.clear();
    for (auto &[k, list] : frosted) if (k < hidesKey) std::erase_if(list, [&](const Glass &one) { return hidesY <= 0 || one.rect[1] - one.pad > hidesY + 8; });
    std::erase_if(frosted, [](const auto &one) { return one.second.empty(); });
    const auto looks = plan();
    for (uint32_t k : bands) {
        const bool under = k < hidesKey;
        if (under && hidesY <= 0) continue;
        if (auto g = frosted.find(k); g != frosted.end()) { auto fresh = looks.find(k); lay(g->second, fresh == looks.end() ? nullptr : &fresh->second); }
        // Glass looks 52 points around itself.
        if (under) { const int rows = std::min((int)ceilf((hidesY + 60) * (float)h / height), h); glEnable(GL_SCISSOR_TEST); glScissor(0, direct ? h - rows : 0, w, rows); }
        band(k);
        if (under) glDisable(GL_SCISSOR_TEST);
    }
    glDisable(GL_BLEND);
    if (!direct) {
        glBindFramebuffer(GL_FRAMEBUFFER, 0); glViewport(0, 0, w, h);
        use("show");
        glActiveTexture(GL_TEXTURE1); glBindTexture(GL_TEXTURE_2D, scene.texture);
        glBindVertexArray(empty); glDrawArrays(GL_TRIANGLES, 0, 3);
    }
    ask();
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

/// Finds the quads that are not simply painted: holes for Android's own views, and glass, by key. And an opaque page or sheet
/// over the screen's whole width: from `hidesY` down nothing with a key below `hidesKey` shows.
void Renderer::findSpecial() {
    frosted.clear();
    holes.clear();
    hidesKey = 0;
    int n = 0;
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
        const float alpha = half(q, 54);
        if (!(flags & 16) || (kind == 0 && half(q, 62) >= 0.996f) || !(alpha > 0.004f) || !(f32(q, 8) >= 1) || !(f32(q, 12) >= 1) || n++ >= 32) continue;
        Glass g{};
        memcpy(g.rect, q, 16);
        memcpy(g.clip, q + 16, 16);
        halves(q, 40, g.radii); halves(q, 48, g.border); halves(q, 56, g.fill); halves(q, 64, g.second); halves(q, 72, g.shadow);
        g.kind = kind; g.flags = flags; g.alpha = std::min(alpha, 1.f);
        g.pad = kind == 6 ? g.shadow[0] * 2.8f + 2 : 0;
        g.slot = all >> 8 & 63; g.gap = all >> 14 & 63; g.group = all >> 20;
        frosted[key].push_back(g);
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
    const bool settled = set >> 15;
    const float leading = (set & 0x7FFF) / 64.f;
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
        const float tall = (up + down + lead) * size;
        int n = 0;
        for (const auto &whole : i->second) {
            std::string_view shown = whole;
            while (!shown.empty() && shown.back() == ' ') shown.remove_suffix(1);
            if (!shown.empty() && (n + 1) * tall + n * leading <= rh0 + tall * 0.5f) { const float tw = letters.width(face, size, shown); lay(shown, placed(tw), y + n * (tall + leading) + up * size, tw); }
            n++;
        }
        return;
    }
    std::string shorter;
    std::string_view shown = words;
    float tw = letters.width(face, size, words);
    if (!slides && tw > rw0 + 1 && rw0 > 20) { shorter = letters.cut(face, size, words, rw0); shown = shorter; tw = letters.width(face, size, shown); }
    float gx = placed(tw);
    if (align == 1 && tw < rw0 && trim && shorter.empty() && len <= 16) {
        const auto [begins, ends] = letters.ink(face, size, words);
        if (ends - begins > 0 && ends - begins < rw0) gx = x + (rw0 - (ends - begins)) / 2 - begins;
    }
    lay(shown, gx, trim && cap > 0 ? y + (rh0 + cap * size) / 2 : y + (rh0 + (up - down) * size) / 2, tw);
}

// MARK: Glass

/// Parts of the screen around some glass, in points. Those that overlap become one.
std::vector<Renderer::Area> Renderer::areas(const std::vector<Glass> &list) {
    constexpr float reach = 52;
    std::vector<Area> out;
    for (const auto &g : list) {
        Area a{ std::max(g.rect[0] - reach, 0.f), std::max(g.rect[1] - reach, 0.f), std::min(g.rect[0] + g.rect[2] + reach, width), std::min(g.rect[1] + g.rect[3] + reach, height) };
        if (!(a.r > a.l) || !(a.b > a.t)) continue;
        for (size_t k = 0; k < out.size();) {
            const Area b = out[k];
            if ((b.l >= a.r || a.l >= b.r || b.t >= a.b || a.t >= b.b) && !(k == 0 && out.size() == 6)) { k++; continue; }
            a = { std::min(a.l, b.l), std::min(a.t, b.t), std::max(a.r, b.r), std::max(a.b, b.b) };
            out.erase(out.begin() + (long)k);
            k = 0;
        }
        out.push_back(a);
    }
    return out;
}
std::array<int, 4> Renderer::pixels(const Area &a, const Target &t) {
    const float kx = t.w / width, ky = t.h / height;
    const int x = std::clamp((int)floorf(a.l * kx), 0, t.w - 1), y = std::clamp((int)floorf(a.t * ky), 0, t.h - 1);
    return { x, y, std::max(std::min((int)ceilf(a.r * kx), t.w), x + 1) - x, std::max(std::min((int)ceilf(a.b * ky), t.h), y + 1) - y };
}

/// Copies what is drawn around some glass and blurs it, a little and a lot.
bool Renderer::look(const std::vector<Glass> &list) {
    const int w2 = std::max((int)width >> 1, 1), h2 = std::max((int)height >> 1, 1);
    if (!behind) {
        behind = true;
        sharp = target(w, h, GL_RGBA8);
        soft0 = target(std::max(w >> 1, 2), std::max(h >> 1, 2), GL_RGBA16F);
        soft1 = target(std::max(w >> 2, 1), std::max(h >> 2, 1), GL_RGBA16F);
        light = target(w2, h2, GL_RGBA16F);
        wide = target(w2, h2, GL_RGBA16F);
        spare = target(w2, h2, GL_RGBA16F);
        dotsTarget = target(32, 1, GL_RGBA8);
    }
    const auto all = areas(list);
    const float sx = 1.f / wide.w, sy = 1.f / wide.h;
    if (all.empty()) return false;
    glDisable(GL_SCISSOR_TEST);
    glBindFramebuffer(GL_READ_FRAMEBUFFER, scene.frame);
    glBindFramebuffer(GL_DRAW_FRAMEBUFFER, sharp.frame);
    for (const auto &a : all) { const auto [x, y, aw, ah] = pixels(a, scene); glBlitFramebuffer(x, y, x + aw, y + ah, x, y, x + aw, y + ah, GL_COLOR_BUFFER_BIT, GL_NEAREST); }
    glDisable(GL_BLEND);
    glEnable(GL_SCISSOR_TEST);
    glActiveTexture(GL_TEXTURE1);
    glBindVertexArray(empty);
    auto step = [&](const Program &p, const Target &from, const Target &to, float x, float y) {
        glBindFramebuffer(GL_FRAMEBUFFER, to.frame);
        glViewport(0, 0, to.w, to.h);
        glBindTexture(GL_TEXTURE_2D, from.texture);
        glUniform2f(p.of("size"), (float)to.w, (float)to.h);
        glUniform2f(p.of("apart"), x, y);
        for (const auto &a : all) { const auto [ax, ay, aw, ah] = pixels(a, to); glScissor(ax, ay, aw, ah); glDrawArrays(GL_TRIANGLES, 0, 3); }
    };
    const Program &shrink = use("shrink");
    step(shrink, sharp, soft0, 0, 0);
    step(shrink, soft0, soft1, 0, 0);
    step(shrink, soft1, wide, 0.25f * sx, 0.25f * sy);
    const Program &blur = use("blur");
    step(blur, wide, spare, 1.5f * sx, 0);
    step(blur, spare, light, 0, 1.5f * sy);
    // Enough for the softest glass here.
    float most_ = 14.5f;
    for (const auto &g : list) if (g.kind == 6) most_ = std::max(most_, g.border[2]);
    const float far = std::min(sqrtf(most_ * most_ / 4 - 6.4f) / 1.69f, 8.f);
    widest = 2 * sqrtf(6.4f + far * far * 2.856f);
    step(blur, light, spare, far * sx, 0);
    step(blur, spare, wide, 0, far * sy);
    if (!answer) {
        const Program *p = nullptr;
        for (const auto &g : list) {
            if (!g.slot || probes.size() == 32) continue;
            if (!p) { p = &use("probe"); glBindFramebuffer(GL_FRAMEBUFFER, dotsTarget.frame); glBindTexture(GL_TEXTURE_2D, wide.texture); }
            const int n = (int)probes.size();
            glViewport(n, 0, 1, 1);
            glScissor(n, 0, 1, 1);
            glUniform4f(p->of("area"), g.rect[0] / width, g.rect[1] / height, g.rect[2] / width, g.rect[3] / height);
            glDrawArrays(GL_TRIANGLES, 0, 3);
            probes.push_back({ g.slot, g.rect[2] * g.rect[3] });
        }
    }
    glDisable(GL_SCISSOR_TEST);
    return true;
}

/// What to blur before which key. Glass that sees nothing new since the last blur is part of that one: blurring anew is most
/// of what glass costs. As `plan_frame` in metal_mac.m.
std::map<uint32_t, std::vector<Renderer::Glass>> Renderer::plan() {
    std::map<uint32_t, std::vector<Glass>> looks;
    auto last = looks.end();
    for (const auto &[k, next] : frosted) {
        if (last != looks.end() && !between(last->first, k, last->second, next)) last->second.insert(last->second.end(), next.begin(), next.end());
        else last = looks.emplace(k, next).first;
    }
    return looks;
}
/// Whether anything drawn from the band `from` up to `to` changes what the glass `next` sees. What lies on the glass `seen`
/// doesn't count: glass doesn't show the glass beside it.
bool Renderer::between(uint32_t from, uint32_t to, const std::vector<Glass> &seen, const std::vector<Glass> &next) {
    auto around = [](const Glass &g, float by) { return Area{ g.rect[0] - by, g.rect[1] - by, g.rect[0] + g.rect[2] + by, g.rect[1] + g.rect[3] + by }; };
    auto meet = [](const Area &a, const Area &b) { return a.l < b.r && b.l < a.r && a.t < b.b && b.t < a.b; };
    std::vector<Area> boxes, near;
    for (const auto &g : seen) boxes.push_back(around(g, 2));
    for (const auto &g : next) {
        near.push_back(around(g, 52));
        for (const auto &b : boxes) if (meet(b, around(g, 0))) return true;
    }
    auto touches = [&](Area it) {
        if (!(it.r > it.l) || !(it.b > it.t) || std::none_of(near.begin(), near.end(), [&](const Area &n) { return meet(n, it); })) return false;
        return std::none_of(boxes.begin(), boxes.end(), [&](const Area &g) { return it.l >= g.l && it.t >= g.t && it.r <= g.r && it.b <= g.b; });
    };
    auto any = [&](const Batch &b, auto look) {
        for (auto i = b.ranges.lower_bound(from); i != b.ranges.end() && i->first < to; ++i)
            for (uint32_t k = i->second.first; k < i->second.first + i->second.second; k++) if (touches(look(b.data + (size_t)k * b.stride))) return true;
        return false;
    };
    const float px = 1 / std::max(scale, 0.01f);
    auto box = [](const uint8_t *p, float by, float k) { return Area{ f32(p, 0) * k - by, f32(p, 4) * k - by, (f32(p, 0) + fabsf(f32(p, 8))) * k + by, (f32(p, 4) + fabsf(f32(p, 12))) * k + by }; };
    // Three points.
    auto bend = [](const uint8_t *p, float by) { return Area{ std::min({ f32(p, 0), f32(p, 8), f32(p, 16) }) - by, std::min({ f32(p, 4), f32(p, 12), f32(p, 20) }) - by, std::max({ f32(p, 0), f32(p, 8), f32(p, 16) }) + by, std::max({ f32(p, 4), f32(p, 12), f32(p, 20) }) + by }; };
    return any(quad, [&](const uint8_t *q) {
        const uint32_t kind = u32(q, 32) & 255, flags = u32(q, 36);
        // Glass itself is among the pieces.
        if (kind == 6) return Area{};
        Area it = box(q, kind == 0 && half(q, 78) > 0.001f ? half(q, 72) * 1.2f + fabsf(half(q, 74)) : 0, 1);
        float c[4];
        memcpy(c, flags & 32 ? (const uint8_t *)(clipData.data() + (flags >> 16) * 8) : q + 16, 16);
        if (c[2] != 0 || c[3] != 0) it = { std::max(it.l, c[0]), std::max(it.t, c[1]), std::min(it.r, c[0] + c[2]), std::min(it.b, c[1] + c[3]) };
        return it;
    }) || any(glyph, [&](const uint8_t *p) { return box(p, 0, px); }) || any(image, [&](const uint8_t *p) { return box(p, 0, 1); }) || any(triangle, [&](const uint8_t *p) { return bend(p, 0); })
        || any(stroke, [&](const uint8_t *p) {
            const float by = f32(p, 24) + 1, far = by + f32(p, 16);
            return u32(p, 60) == 2 ? Area{ f32(p, 0) - far, f32(p, 4) - far, f32(p, 0) + far, f32(p, 4) + far } : bend(p, by);
        });
}

/// Lays glass over what is drawn so far, after blurring what is behind `fresh`, or with the last blur.
void Renderer::lay(const std::vector<Glass> &list, const std::vector<Glass> *fresh) {
    if (fresh) blurred = look(*fresh);
    glBindFramebuffer(GL_FRAMEBUFFER, scene.frame);
    glViewport(0, 0, scene.w, scene.h);
    glEnable(GL_BLEND);
    if (!blurred) return;
    const Program &p = use("glass");
    int unit = 1;
    for (const Target *t : { &sharp, &soft0, &soft1, &light, &wide }) { glActiveTexture(GL_TEXTURE0 + unit++); glBindTexture(GL_TEXTURE_2D, t->texture); }
    glBindVertexArray(empty);
    glUniform1f(p.of("widest"), widest);
    std::vector<uint32_t> groups;
    for (const auto &g : list) {
        std::vector<const Glass *> pieces{ &g };
        float x = g.rect[0], y = g.rect[1], gw = g.rect[2], gh = g.rect[3], pad = g.pad, alpha = g.alpha, gap = 0;
        if (g.group) {
            // The first piece draws the whole group, over the box around it.
            if (std::find(groups.begin(), groups.end(), g.group) != groups.end()) continue;
            groups.push_back(g.group);
            pieces.clear();
            float r = x + gw, d = y + gh;
            for (const auto &o : list) {
                if (o.group != g.group || pieces.size() == PIECES) continue;
                pieces.push_back(&o);
                x = std::min(x, o.rect[0]); y = std::min(y, o.rect[1]);
                r = std::max(r, o.rect[0] + o.rect[2]); d = std::max(d, o.rect[1] + o.rect[3]);
                pad = std::max(pad, o.pad); alpha = std::max(alpha, o.alpha); gap = std::max(gap, (float)o.gap);
            }
            gw = r - x; gh = d - y;
            pad = std::max(pad, gap);
        }
        float data[PIECES * 24];
        uint32_t squircles = 0;
        for (size_t i = 0; i < pieces.size(); i++) { memcpy(data + i * 24, pieces[i]->rect, 96); if (pieces[i]->flags & 1) squircles |= 1u << i; }
        glUniform4fv(p.of("pieces"), (GLsizei)pieces.size() * 6, data);
        glUniform1ui(p.of("squircles"), squircles);
        glUniform1i(p.of("count"), (GLint)pieces.size());
        glUniform1ui(p.of("kind"), g.kind);
        glUniform1f(p.of("opacity"), alpha);
        glUniform1f(p.of("melt"), gap * 2);
        float clip[8] = {};
        if (g.flags & 32) memcpy(clip, clipData.data() + (g.flags >> 16) * 8, 32);
        else for (int i = 0; i < 4; i++) clip[i] = std::min(g.clip[i], 9e8f);
        glUniform4fv(p.of("clip"), 1, clip);
        glUniform4fv(p.of("round"), 1, clip + 4);
        glUniform4f(p.of("box"), x - 1 - pad, y - 1 - pad, gw + 2 + 2 * pad, gh + 2 + 2 * pad);
        glDrawArrays(GL_TRIANGLES, 0, 6);
    }
}

/// Asks the GPU how bright it was behind the glass, without waiting for it.
void Renderer::ask() {
    if (probes.empty() || answer) return;
    if (!dots) { glGenBuffers(1, &dots); glBindBuffer(GL_PIXEL_PACK_BUFFER, dots); glBufferData(GL_PIXEL_PACK_BUFFER, 128, nullptr, GL_STREAM_READ); }
    glBindBuffer(GL_PIXEL_PACK_BUFFER, dots);
    glBindFramebuffer(GL_FRAMEBUFFER, dotsTarget.frame);
    glReadPixels(0, 0, 32, 1, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
    answer = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
    asked = probes;
}
/// Between light and dark is a gap, so glass doesn't flicker, and the system's own mode wins when in doubt.
bool Renderer::settle() {
    if (!answer || glClientWaitSync(answer, GL_SYNC_FLUSH_COMMANDS_BIT, 0) == GL_TIMEOUT_EXPIRED) return false;
    glDeleteSync(answer);
    answer = nullptr;
    glBindBuffer(GL_PIXEL_PACK_BUFFER, dots);
    const auto *got = (const uint8_t *)glMapBufferRange(GL_PIXEL_PACK_BUFFER, 0, 128, GL_MAP_READ_BIT);
    std::map<uint32_t, std::pair<float, float>> sum;
    if (got) for (size_t i = 0; i < asked.size(); i++) { auto &s = sum[asked[i].slot]; s.first += got[i * 4] / 255.f * asked[i].area; s.second += asked[i].area; }
    glUnmapBuffer(GL_PIXEL_PACK_BUFFER);
    glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
    const float toDark = night ? 0.60f : 0.36f, toLight = night ? 0.72f : 0.48f;
    bool news = false;
    for (auto &[slot, s] : sum) {
        const float l = s.first / s.second;
        const uint8_t was = glasses[slot];
        const bool dark = (was ? (was & 3) == 2 : night) ? l < toLight : l < toDark;
        // As in metal_mac.m: 1 for light or 2 for dark, and 4 times how bright it is.
        const float bright = std::clamp(l, 0.f, 1.f) * 63;
        const int level = was && fabsf(bright - (float)(was >> 2)) < 0.8f ? was >> 2 : (int)lroundf(bright);
        const auto now = (uint8_t)(level << 2 | (dark ? 2 : 1));
        if (now != was) { glasses[slot] = now; news = true; }
    }
    return news;
}
