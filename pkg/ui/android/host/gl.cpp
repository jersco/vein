#include "gl.h"
#include "layout.h"
#include "shaders.h"
#include <GLES2/gl2ext.h>
#include <algorithm>
#include <cstring>

namespace {
constexpr GLenum TYPES[] = { GL_FLOAT, GL_HALF_FLOAT, GL_UNSIGNED_INT };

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
        if (*log) say(true, "shader %s: %s", name, log);
    }
    glGetProgramInfoLog(p, sizeof log, nullptr, log);
    say(true, "program %s: %s", name, log);
    return p;
}
void smooth(GLint filter) {
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
}
/// A new texture, bound to the unit no frame paints with.
GLuint bound() {
    GLuint t;
    glGenTextures(1, &t);
    glActiveTexture(GL_TEXTURE6);
    glBindTexture(GL_TEXTURE_2D, t);
    return t;
}
void paintOver() { glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA); }
}

void copy_external(GLuint &copier, GLuint empty, GLuint external, const float matrix[16], int w, int h) {
    if (!copier) copier = finish("copy", start(COPY_VERTEX, COPY_FRAGMENT));
    glViewport(0, 0, w, h);
    glDisable(GL_BLEND);
    glDisable(GL_SCISSOR_TEST);
    glUseProgram(copier);
    glUniformMatrix4fv(glGetUniformLocation(copier, "turn"), 1, GL_FALSE, matrix);
    glUniform1i(glGetUniformLocation(copier, "from"), 7);
    glActiveTexture(GL_TEXTURE7);
    glBindTexture(GL_TEXTURE_EXTERNAL_OES, external);
    glBindVertexArray(empty);
    glDrawArrays(GL_TRIANGLES, 0, 3);
}

// MARK: Setting up

void Gl::setup() {
    // Whatever was there went with the old context.
    pictures.clear();
    doors.lost();
    clips = copier = 0;
    clipRows = 0;
    sheets[0] = sheets[1] = 0;
    // All of them first: a phone's driver compiles several at once.
    GLuint started[KINDS + 1] = {};
    auto source = [](const char *name) { for (const auto &s : SHADERS) if (!strcmp(s.name, name)) return &s; return &SHADERS[0]; };
    auto name = [](int program) { return program < KINDS ? KIND_NAMES[program] : "inside"; };
    for (int i = 0; i <= KINDS; i++) started[i] = start(source(name(i))->vertex, source(name(i))->fragment);
    for (int i = 0; i <= KINDS; i++) {
        Program &p = programs[i] = { finish(name(i), started[i]), {} };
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
    }
    for (int k = 0; k < KINDS; k++) {
        Batch &b = batches[k] = {};
        glGenVertexArrays(1, &b.vao);
        glGenBuffers(1, &b.buffer);
        glBindVertexArray(b.vao);
        for (int i = 0; i < 9 && LAYOUT[k][i].count; i++) { glEnableVertexAttribArray(i); glVertexAttribDivisor(i, 1); }
    }
    glGenVertexArrays(1, &empty);
}
int Gl::most() const { GLint n = 0; glGetIntegerv(GL_MAX_TEXTURE_SIZE, &n); return n; }
Gl::Target Gl::target(int tw, int th) {
    Target t{ bound(), 0, tw, th };
    glTexStorage2D(GL_TEXTURE_2D, 1, GL_RGBA8, tw, th);
    smooth(GL_LINEAR);
    glGenFramebuffers(1, &t.frame);
    glBindFramebuffer(GL_FRAMEBUFFER, t.frame);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, t.texture, 0);
    return t;
}
void Gl::drop(Target &t) {
    if (t.texture) glDeleteTextures(1, &t.texture);
    if (t.frame) glDeleteFramebuffers(1, &t.frame);
    t = {};
}

// MARK: Bitmaps and pictures

void Gl::sheet(Sheet which, int side) {
    if (sheets[which]) glDeleteTextures(1, &sheets[which]);
    sheets[which] = bound();
    glTexStorage2D(GL_TEXTURE_2D, 1, which == COLORS ? GL_RGBA8 : GL_R8, side, side);
    smooth(GL_NEAREST);
}
void Gl::upload(Sheet which, int x, int y, const Drawn &d) {
    const bool color = which == COLORS;
    glActiveTexture(GL_TEXTURE6);
    glBindTexture(GL_TEXTURE_2D, sheets[which]);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
    glPixelStorei(GL_UNPACK_ROW_LENGTH, color ? d.stride / 4 : d.stride);
    glTexSubImage2D(GL_TEXTURE_2D, 0, x, y, d.w, d.h, color ? GL_RGBA : GL_RED, GL_UNSIGNED_BYTE, d.pixels);
    glPixelStorei(GL_UNPACK_ROW_LENGTH, 0);
}
void Gl::picture(uint32_t slot, const uint8_t *rgba, int pw, int ph) {
    if (auto i = pictures.find(slot); i != pictures.end()) { drop(i->second); pictures.erase(i); }
    doors.forget(slot);
    if (!rgba) return;
    Target t{ bound(), 0, pw, ph };
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, pw, ph, 0, GL_RGBA, GL_UNSIGNED_BYTE, rgba);
    smooth(GL_LINEAR);
    pictures[slot] = t;
}
uint32_t Gl::texture() { if (!ready()) return 0; GLuint t; glGenTextures(1, &t); return t; }
void Gl::untexture(uint32_t t) { auto x = (GLuint)t; if (ready()) glDeleteTextures(1, &x); }
void Gl::take(uint32_t slot, uint32_t external, const float matrix[16], int pw, int ph) {
    Target &t = pictures[slot];
    if (!t.frame || t.w != pw || t.h != ph) { drop(t); t = target(pw, ph); }
    glBindFramebuffer(GL_FRAMEBUFFER, t.frame);
    copy_external(copier, empty, external, matrix, pw, ph);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
}

// MARK: A frame

void Gl::use(int program, const Composed &c) {
    const Program &p = programs[program];
    glUseProgram(p.id);
    if (GLint u = p.of("view"); u >= 0) glUniform2f(u, c.width, c.height);
    if (GLint u = p.of("scale"); u >= 0) glUniform1f(u, c.scale);
    if (GLint u = p.of("flip"); u >= 0) glUniform1f(u, (float)c.h);
    if (program == GLYPHS) {
        glActiveTexture(GL_TEXTURE1);
        glBindTexture(GL_TEXTURE_2D, sheets[MASKS]);
        glActiveTexture(GL_TEXTURE2);
        glBindTexture(GL_TEXTURE_2D, sheets[COLORS]);
    }
}
void Gl::draw(Kind k, uint32_t first, uint32_t count) {
    Batch &b = batches[k];
    glBindVertexArray(b.vao);
    // OpenGL ES 3.0 cannot begin a draw at a later instance: the attributes start there instead.
    if (b.at != first) {
        b.at = first;
        glBindBuffer(GL_ARRAY_BUFFER, b.buffer);
        for (int i = 0; i < 9 && LAYOUT[k][i].count; i++) {
            const Part &part = LAYOUT[k][i];
            const auto offset = (const void *)((uintptr_t)first * STRIDE[k] + part.offset);
            if (part.type == Part::UINT) glVertexAttribIPointer(i, part.count, TYPES[part.type], (GLsizei)STRIDE[k], offset);
            else glVertexAttribPointer(i, part.count, TYPES[part.type], GL_FALSE, (GLsizei)STRIDE[k], offset);
        }
    }
    glDrawArraysInstanced(GL_TRIANGLES, 0, 6, (GLsizei)count);
}
void Gl::loadClips(const Composed &c) {
    const int rows = std::max(1, ((int)c.clipCount + 255) / 256);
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
    for (int y = 0; y < rows && c.clipCount; y++) glTexSubImage2D(GL_TEXTURE_2D, 0, 0, y, std::min(256, (int)c.clipCount - y * 256) * 2, 1, GL_RGBA, GL_FLOAT, c.clips + y * 2048);
}

void Gl::paint(const Composed &c, GLuint into) {
    for (int k = 0; k < KINDS; k++) {
        if (!c.of[k].count) continue;
        batches[k].at = -1;
        glBindBuffer(GL_ARRAY_BUFFER, batches[k].buffer);
        glBufferData(GL_ARRAY_BUFFER, (GLsizeiptr)c.of[k].count * STRIDE[k], c.of[k].data, GL_STREAM_DRAW);
    }
    loadClips(c);
    glBindFramebuffer(GL_FRAMEBUFFER, into);
    glViewport(0, 0, c.w, c.h);
    glDisable(GL_SCISSOR_TEST);
    glClearColor(0, 0, 0, 0); glClear(GL_COLOR_BUFFER_BIT);
    glEnable(GL_BLEND); paintOver();
    glActiveTexture(GL_TEXTURE0); glBindTexture(GL_TEXTURE_2D, clips);
    glEnable(GL_SCISSOR_TEST);
    int program = -1;
    for (const Draw &d : c.draws) {
        // A door sets its own program, textures and scissor.
        if (d.door) { door_at(c, d.picture, d.only); program = -1; continue; }
        if (const int want = d.plain ? KINDS : d.kind; want != program) use(program = want, c);
        if (d.kind == IMAGES) {
            auto p = pictures.find(d.picture);
            if (p == pictures.end()) continue;
            glActiveTexture(GL_TEXTURE1);
            glBindTexture(GL_TEXTURE_2D, p->second.texture);
        }
        glScissor(d.only.x0, c.h - d.only.y1, d.only.x1 - d.only.x0, d.only.y1 - d.only.y0);
        if (d.hole) glBlendFuncSeparate(GL_ONE, GL_ONE_MINUS_SRC_ALPHA, GL_ZERO, GL_ONE_MINUS_SRC_ALPHA);
        draw(d.kind, d.first, d.count);
        if (d.hole) paintOver();
    }
    glDisable(GL_SCISSOR_TEST);
    glDisable(GL_BLEND);
}

#ifndef __ANDROID__
bool Gl::read(const Composed &c, std::vector<uint8_t> &into) {
    Target t = target(c.w, c.h);
    paint(c, t.frame);
    into.resize((size_t)c.w * c.h * 4);
    std::vector<uint8_t> upside(into.size());
    glPixelStorei(GL_PACK_ALIGNMENT, 4);
    glReadPixels(0, 0, c.w, c.h, GL_RGBA, GL_UNSIGNED_BYTE, upside.data());
    const size_t row = (size_t)c.w * 4;
    for (int y = 0; y < c.h; y++) memcpy(into.data() + y * row, upside.data() + (c.h - 1 - y) * row, row);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    drop(t);
    return glGetError() == GL_NO_ERROR;
}
#endif
