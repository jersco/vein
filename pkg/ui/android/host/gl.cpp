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
    meshes.clear();
    cuts.clear();
    clips = copier = white = 0;
    clipRows = 0;
    sheets[0] = sheets[1] = 0;
    // All of them first: a phone's driver compiles several at once.
    constexpr int MESH = KINDS + 1;
    GLuint started[MESH + 1] = {};
    auto source = [](const char *name) { for (const auto &s : SHADERS) if (!strcmp(s.name, name)) return &s; return &SHADERS[0]; };
    auto name = [](int program) { return program < KINDS ? KIND_NAMES[program] : program == KINDS ? "inside" : "mesh"; };
    for (int i = 0; i <= MESH; i++) started[i] = start(source(name(i))->vertex, source(name(i))->fragment);
    for (int i = 0; i <= MESH; i++) {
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
        for (auto [unit, at] : { std::pair{ "clips", 0 }, { "picture", 1 }, { "masks", 1 }, { "colors", 2 }, { "textures", 3 } })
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
    if (auto i = cuts.find(slot); i != cuts.end()) { glDeleteTextures(1, &i->second.texture); cuts.erase(i); }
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

// MARK: Meshes

void Gl::drop(Piece &p) {
    glDeleteVertexArrays(1, &p.vao);
    glDeleteBuffers(1, &p.points);
    glDeleteBuffers(1, &p.indices);
}
bool Gl::mesh(uint32_t number, uint32_t piece, const uint8_t *data, size_t size) {
    if (!ready()) return true;
    Mesh &m = meshes[number];
    if (piece == 0xFFFFFFFFu) {
        uint32_t head[4] = {};
        if (size >= sizeof head) memcpy(head, data, sizeof head);
        m.across = std::max(head[0], 1u); m.down = std::max(head[1], 1u);
        memset(m.look, 0, sizeof m.look);
        const size_t paints = std::min<size_t>(head[2], 16);
        if (size >= 16 + paints * 48) memcpy(m.look, data + 16, paints * 48);
        return true;
    }
    if (auto i = m.pieces.find(piece); i != m.pieces.end()) { drop(i->second); m.pieces.erase(i); }
    uint32_t head[5] = {};
    if (size >= 24) memcpy(head, data, sizeof head);
    const size_t points = head[0], count = head[1], end = 24 + points * 16;
    if (!count || size < end + count * 2) {
        if (m.pieces.empty()) meshes.erase(number);
        return true;
    }
    Piece p;
    p.count = (GLsizei)count;
    memcpy(p.places, head + 2, sizeof p.places);
    glGenVertexArrays(1, &p.vao);
    glBindVertexArray(p.vao);
    glGenBuffers(1, &p.points);
    glBindBuffer(GL_ARRAY_BUFFER, p.points);
    glBufferData(GL_ARRAY_BUFFER, (GLsizeiptr)(points * 16), data + 24, GL_STATIC_DRAW);
    glVertexAttribIPointer(0, 4, GL_UNSIGNED_SHORT, 16, (const void *)0);
    glVertexAttribPointer(1, 4, GL_UNSIGNED_BYTE, GL_TRUE, 16, (const void *)8);
    glVertexAttribIPointer(2, 1, GL_UNSIGNED_BYTE, 16, (const void *)12);
    for (int i = 0; i < 8; i++) { glEnableVertexAttribArray(i); glVertexAttribDivisor(i, i < 3 ? 0 : 1); }
    glGenBuffers(1, &p.indices);
    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, p.indices);
    glBufferData(GL_ELEMENT_ARRAY_BUFFER, (GLsizeiptr)(count * 2), data + end, GL_STATIC_DRAW);
    glBindVertexArray(0);
    m.pieces[piece] = p;
    return true;
}
/// Repeating and with mipmaps, or plain white until the picture is there.
GLuint Gl::textures(uint32_t slot, uint32_t across, uint32_t down) {
    if (auto i = cuts.find(slot); i != cuts.end()) {
        if (i->second.across == across && i->second.down == down) return i->second.texture;
        glDeleteTextures(1, &i->second.texture);
        cuts.erase(i);
    }
    glActiveTexture(GL_TEXTURE3);
    const auto picture = pictures.find(slot);
    if (picture == pictures.end() || picture->second.w < (int)across) {
        if (!white) {
            const uint8_t plain[4] = { 255, 255, 255, 128 };
            glGenTextures(1, &white);
            glBindTexture(GL_TEXTURE_2D_ARRAY, white);
            glTexImage3D(GL_TEXTURE_2D_ARRAY, 0, GL_RGBA8, 1, 1, 1, 0, GL_RGBA, GL_UNSIGNED_BYTE, plain);
            glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
        }
        return white;
    }
    const int side = picture->second.w / (int)across;
    int levels = 1;
    while (side >> levels) levels++;
    GLuint t, from, painted;
    glGenTextures(1, &t);
    glBindTexture(GL_TEXTURE_2D_ARRAY, t);
    glTexStorage3D(GL_TEXTURE_2D_ARRAY, levels, GL_RGBA8, side, side, (GLsizei)(across * down));
    glGetIntegerv(GL_DRAW_FRAMEBUFFER_BINDING, (GLint *)&painted);
    glGenFramebuffers(1, &from);
    glBindFramebuffer(GL_READ_FRAMEBUFFER, from);
    glFramebufferTexture2D(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, picture->second.texture, 0);
    for (uint32_t i = 0; i < across * down; i++) glCopyTexSubImage3D(GL_TEXTURE_2D_ARRAY, 0, 0, 0, (GLint)i, (GLint)(i % across) * side, (GLint)(i / across) * side, side, side);
    glBindFramebuffer(GL_READ_FRAMEBUFFER, painted);
    glDeleteFramebuffers(1, &from);
    glGenerateMipmap(GL_TEXTURE_2D_ARRAY);
    glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR);
    cuts[slot] = { t, across, down };
    return t;
}
/// One piece: its points from its own buffers, its place from the instance the frame has for it.
void Gl::mesh(const Composed &c, const Draw &d) {
    const uint8_t *instance = c.of[IMAGES].data + (size_t)d.first * STRIDE[IMAGES];
    float number, piece;
    memcpy(&number, instance + 40, 4);
    memcpy(&piece, instance + 44, 4);
    const auto m = meshes.find((uint32_t)number);
    if (m == meshes.end()) return;
    const auto p = m->second.pieces.find((uint32_t)piece);
    if (p == m->second.pieces.end()) return;
    const GLuint layers = textures(d.picture, m->second.across, m->second.down);
    const Program &program = programs[KINDS + 1];
    use(KINDS + 1, c);
    glActiveTexture(GL_TEXTURE3);
    glBindTexture(GL_TEXTURE_2D_ARRAY, layers);
    glUniform4fv(program.of("look"), 48, &m->second.look[0][0]);
    glUniform3fv(program.of("places"), 1, p->second.places);
    glBindVertexArray(p->second.vao);
    glBindBuffer(GL_ARRAY_BUFFER, batches[IMAGES].buffer);
    const uintptr_t at = (uintptr_t)d.first * STRIDE[IMAGES];
    for (int i = 0; i < 3; i++) glVertexAttribPointer(3 + i, 4, GL_FLOAT, GL_FALSE, 64, (const void *)(at + i * 16));
    glVertexAttribPointer(6, 4, GL_HALF_FLOAT, GL_FALSE, 64, (const void *)(at + 48));
    glVertexAttribIPointer(7, 2, GL_UNSIGNED_INT, 64, (const void *)(at + 56));
    glDrawElementsInstanced(GL_TRIANGLES, p->second.count, GL_UNSIGNED_SHORT, (const void *)0, 1);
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
        glScissor(d.only.x0, c.h - d.only.y1, d.only.x1 - d.only.x0, d.only.y1 - d.only.y0);
        if (d.mesh) { mesh(c, d); program = -1; continue; }
        if (const int want = d.plain ? KINDS : d.kind; want != program) use(program = want, c);
        if (d.kind == IMAGES) {
            auto p = pictures.find(d.picture);
            if (p == pictures.end()) continue;
            glActiveTexture(GL_TEXTURE1);
            glBindTexture(GL_TEXTURE_2D, p->second.texture);
        }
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
