// `View.door` with OpenGL ES 3: the shaders an app or a package brings, in the web's GLSL, painted in the place of a
// picture among the others. `ui.engine.Decl.door_calls` (pkg/ui/door_engine.blood) says what comes; what a shader is
// given is in pkg/ui/door.wgsl. It does what web/door.js does.
#include "gl.h"
#include <algorithm>
#include <cmath>
#include <cstring>
#include <string_view>

namespace {
struct Format { const char *name; GLenum type; bool whole, normalized; };
constexpr Format FORMATS[] = {
    { "float32", GL_FLOAT, false, false }, { "uint32", GL_UNSIGNED_INT, true, false }, { "sint32", GL_INT, true, false },
    { "uint16", GL_UNSIGNED_SHORT, true, false }, { "sint16", GL_SHORT, true, false }, { "uint8", GL_UNSIGNED_BYTE, true, false },
    { "sint8", GL_BYTE, true, false }, { "unorm8", GL_UNSIGNED_BYTE, false, true }, { "snorm8", GL_BYTE, false, true },
    { "unorm16", GL_UNSIGNED_SHORT, false, true }, { "float16", GL_HALF_FLOAT, false, false } };

GLuint stage(GLenum kind, const std::string &source) {
    GLuint s = glCreateShader(kind);
    const char *at = source.c_str();
    glShaderSource(s, 1, &at, nullptr);
    glCompileShader(s);
    GLint ok = 0;
    glGetShaderiv(s, GL_COMPILE_STATUS, &ok);
    if (!ok) { char log[2048] = {}; glGetShaderInfoLog(s, sizeof log, nullptr, log); say(true, "A door's shader: %s", log); }
    return s;
}
/// Reads the calls of a frame, and zeros past their end.
struct Reader {
    const uint8_t *data; size_t size, at = 0;
    template <class T> T take() { T x{}; if (at + sizeof x <= size) memcpy(&x, data + at, sizeof x); at += sizeof x; return x; }
    uint32_t word() { return take<uint32_t>(); }
    uint64_t name() { return take<uint64_t>(); }
    float real() { return take<float>(); }
    bool more() const { return at < size; }
};
}

/// What scripts/shaders.mjs wrote: the layout lines, then each language after its `--- name` line.
void Gl::Doors::compile(uint64_t id, std::string_view code) {
    std::string layout, vertex, fragment, other, *into = &layout;
    for (size_t at = 0; at < code.size();) {
        const size_t end = std::min(code.find('\n', at), code.size());
        const std::string_view line = code.substr(at, end - at);
        if (line.substr(0, 4) == "--- ") into = line == "--- vertex" ? &vertex : line == "--- fragment" ? &fragment : &other;
        else into->append(line).push_back('\n');
        at = end + 1;
    }
    Program &p = programs[id];
    if (p.id) { glDeleteProgram(p.id); glDeleteVertexArrays(1, &p.vao); }
    p = {};
    const GLuint made = glCreateProgram();
    for (GLuint s : { stage(GL_VERTEX_SHADER, vertex), stage(GL_FRAGMENT_SHADER, fragment) }) { glAttachShader(made, s); glDeleteShader(s); }
    glLinkProgram(made);
    GLint ok = 0;
    glGetProgramiv(made, GL_LINK_STATUS, &ok);
    if (!ok) { char log[2048] = {}; glGetProgramInfoLog(made, sizeof log, nullptr, log); say(true, "A door's shader: %s", log); glDeleteProgram(made); return; }
    p.id = made;
    glGenVertexArrays(1, &p.vao);
    glUseProgram(made);
    for (const char *of : { "vs", "fs" }) {
        for (auto [block, at] : { std::pair{ "door_", 0u }, { "numbers_", 1u } }) {
            const GLuint i = glGetUniformBlockIndex(made, (std::string(block) + of).c_str());
            if (i != GL_INVALID_INDEX) glUniformBlockBinding(made, i, at);
        }
        // Units 0 to 2 are the clips and the pictures of everything else.
        for (int n = 0; n < 8; n++) {
            const GLint at = glGetUniformLocation(made, ("picture" + std::to_string(n) + "_" + of).c_str());
            if (at >= 0) glUniform1i(at, 3 + n);
        }
    }
    // `record 32`, `shape 16`, `field 0 float32x4 0`, `shape_field 1 uint16x4 0`.
    for (size_t at = 0; at < layout.size();) {
        const size_t end = layout.find('\n', at);
        const std::string line = layout.substr(at, end - at);
        at = end + 1;
        char what[16] = {}, format[16] = {};
        unsigned a = 0, offset = 0;
        if (sscanf(line.c_str(), "record %u", &a) == 1) p.record = (GLsizei)a;
        else if (sscanf(line.c_str(), "shape %u", &a) == 1) p.shape = (GLsizei)a;
        else if (sscanf(line.c_str(), "%15s %u %15s %u", what, &a, format, &offset) == 4) {
            const char *by = strchr(format, 'x');
            if (!by) continue;
            const std::string_view kind(format, (size_t)(by - format));
            for (const Format &f : FORMATS)
                if (kind == f.name) (strcmp(what, "shape_field") ? p.fields : p.shapes).push_back({ a, atoi(by + 1), f.type, f.whole, f.normalized, offset });
        }
    }
}

void Gl::Doors::keep(uint64_t id, const uint8_t *data, size_t size) {
    // An element buffer's binding is a part of the vertex array that is bound.
    glBindVertexArray(0);
    auto old = kept.find(id);
    if (!size) {
        if (old != kept.end()) { glDeleteBuffers(1, &old->second); kept.erase(old); }
        return;
    }
    GLuint buffer = old != kept.end() ? old->second : 0;
    if (!buffer) { glGenBuffers(1, &buffer); kept[id] = buffer; }
    glBindBuffer(GL_ARRAY_BUFFER, buffer);
    // The top bit of a name says the bytes are written anew each frame.
    glBufferData(GL_ARRAY_BUFFER, (GLsizeiptr)size, data, id >> 63 ? GL_STREAM_DRAW : GL_STATIC_DRAW);
}

void Gl::Doors::frame(const uint8_t *data, size_t size) {
    Reader in{ data, size };
    places.clear();
    for (uint32_t p = in.word(); p > 0 && in.more(); p--) {
        Place place;
        for (float &x : place.uniforms) x = in.real();
        for (float &x : place.scissor) x = in.real();
        place.depth = in.word() == 1;
        for (uint32_t n = in.word(); n > 0 && in.more(); n--) {
            Call call;
            call.shader = in.name(); call.records = in.name(); call.vertices = in.name(); call.indices = in.name();
            call.instances = in.word(); call.corners = in.word();
            const uint32_t numbers = in.word(), textures = in.word();
            call.cull = in.word() == 1;
            for (uint32_t i = 0; i < numbers && in.more(); i++) call.numbers.push_back(in.real());
            // A uniform block ends at a whole row of four.
            call.numbers.resize((call.numbers.size() + 3) / 4 * 4, 0.f);
            for (uint32_t i = 0; i < textures && in.more(); i++) {
                call.textures.push_back({ in.word(), in.word(), in.word() });
                in.word();
            }
            place.calls.push_back(std::move(call));
        }
        places.push_back(std::move(place));
    }
}

void Gl::Doors::forget(uint32_t slot) {
    for (auto i = layers.begin(); i != layers.end();)
        if (i->first.slot == slot) { glDeleteTextures(1, &i->second); i = layers.erase(i); }
        else ++i;
}

/// The squares of a picture as layers that repeat, with smaller copies, made once.
GLuint Gl::Doors::cut(const Cut &of, GLuint picture, int wide, int high) {
    if (auto i = layers.find(of); i != layers.end()) return i->second;
    const int down = (int)std::max(of.down, 1u), across = (int)of.across;
    const int w = std::max(wide / across, 1), h = std::max(high / down, 1);
    int levels = 1;
    while (std::max(w, h) >> levels) levels++;
    GLuint array = 0, from = 0;
    GLint read = 0;
    glGetIntegerv(GL_READ_FRAMEBUFFER_BINDING, &read);
    glActiveTexture(GL_TEXTURE6);
    glGenTextures(1, &array);
    glBindTexture(GL_TEXTURE_2D_ARRAY, array);
    glTexStorage3D(GL_TEXTURE_2D_ARRAY, levels, GL_RGBA8, w, h, across * down);
    glGenFramebuffers(1, &from);
    glBindFramebuffer(GL_READ_FRAMEBUFFER, from);
    glFramebufferTexture2D(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, picture, 0);
    for (int i = 0; i < 8 && glGetError(); i++) {}
    glCopyTexSubImage3D(GL_TEXTURE_2D_ARRAY, 0, 0, 0, 0, 0, 0, w, h);
    // Google's emulator refuses to copy into a layer, and would leave them all black: there they go by way of the memory.
    const bool copies = glGetError() == GL_NO_ERROR;
    std::vector<uint8_t> square(copies ? 0 : (size_t)w * h * 4);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    for (int i = copies ? 1 : 0; i < across * down; i++) {
        const int x = i % across * w, y = i / across * h;
        if (copies) { glCopyTexSubImage3D(GL_TEXTURE_2D_ARRAY, 0, 0, 0, i, x, y, w, h); continue; }
        glReadPixels(x, y, w, h, GL_RGBA, GL_UNSIGNED_BYTE, square.data());
        glTexSubImage3D(GL_TEXTURE_2D_ARRAY, 0, 0, 0, i, w, h, 1, GL_RGBA, GL_UNSIGNED_BYTE, square.data());
    }
    glBindFramebuffer(GL_READ_FRAMEBUFFER, (GLuint)read);
    glDeleteFramebuffers(1, &from);
    glGenerateMipmap(GL_TEXTURE_2D_ARRAY);
    glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR);
    glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_WRAP_S, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_WRAP_T, GL_REPEAT);
    layers[of] = array;
    return array;
}

void Gl::Doors::lost() { *this = {}; }

bool Gl::door(uint32_t op, uint64_t id, const uint8_t *data, size_t size) {
    if (!ready()) return true;
    if (op == 0) doors.compile(id, { (const char *)data, size });
    else if (op == 1 || op == 3) doors.keep(id, data, size);
    else if (op == 2) doors.frame(data, size);
    return true;
}

void Gl::door_one(const Doors::Call &call) {
    const auto p = doors.programs.find(call.shader);
    if (p == doors.programs.end() || !p->second.id || !call.instances || !call.corners) return;
    const Doors::Program &program = p->second;
    const auto buffer = [&](uint64_t id) { auto i = id ? doors.kept.find(id) : doors.kept.end(); return i == doors.kept.end() ? 0u : i->second; };
    const GLuint records = buffer(call.records), vertices = buffer(call.vertices), indices = buffer(call.indices);
    if ((!program.fields.empty() && !records) || (!program.shapes.empty() && !vertices) || (call.indices && !indices)) return;
    // Painted once its pictures are there.
    for (const Doors::Cut &t : call.textures) if (!pictures.count(t.slot)) return;
    glUseProgram(program.id);
    for (size_t i = 0; i < call.textures.size() && i < 8; i++) {
        const Doors::Cut &t = call.textures[i];
        const Target &picture = pictures[t.slot];
        const GLuint array = t.across ? doors.cut(t, picture.texture, picture.w, picture.h) : 0;
        glActiveTexture(GL_TEXTURE3 + (GLenum)i);
        glBindTexture(t.across ? GL_TEXTURE_2D_ARRAY : GL_TEXTURE_2D, t.across ? array : picture.texture);
    }
    if (!call.numbers.empty()) {
        glBindBuffer(GL_UNIFORM_BUFFER, doors.numbers);
        glBufferData(GL_UNIFORM_BUFFER, (GLsizeiptr)(call.numbers.size() * 4), call.numbers.data(), GL_STREAM_DRAW);
        glBindBufferBase(GL_UNIFORM_BUFFER, 1, doors.numbers);
    }
    glBindVertexArray(program.vao);
    const auto attributes = [](const std::vector<Doors::Field> &fields, GLuint from, GLsizei stride, GLuint divisor) {
        if (fields.empty()) return;
        glBindBuffer(GL_ARRAY_BUFFER, from);
        for (const Doors::Field &f : fields) {
            const auto offset = (const void *)(uintptr_t)f.offset;
            glEnableVertexAttribArray(f.at);
            if (f.whole) glVertexAttribIPointer(f.at, f.count, f.type, stride, offset);
            else glVertexAttribPointer(f.at, f.count, f.type, f.normalized, stride, offset);
            glVertexAttribDivisor(f.at, divisor);
        }
    };
    attributes(program.fields, records, program.record, 1);
    attributes(program.shapes, vertices, program.shape, 0);
    // The front is what goes anticlockwise on screen, as OpenGL has it from the start.
    if (call.cull) glEnable(GL_CULL_FACE);
    if (indices) {
        glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, indices);
        glDrawElementsInstanced(GL_TRIANGLES, (GLsizei)call.corners, GL_UNSIGNED_SHORT, nullptr, (GLsizei)call.instances);
    } else glDrawArraysInstanced(GL_TRIANGLES, 0, (GLsizei)call.corners, (GLsizei)call.instances);
    if (call.cull) glDisable(GL_CULL_FACE);
}

/// Door number `at` of the frame, inside `only`.
void Gl::door_at(const Composed &c, uint32_t at, const Box &only) {
    if (at >= doors.places.size()) return;
    const Doors::Place &place = doors.places[at];
    const float *s = place.scissor;
    const int left = std::max((int)std::floor(s[0] * c.scale), only.x0), top = std::max((int)std::floor(s[1] * c.scale), only.y0);
    const int right = std::min((int)std::ceil((s[0] + s[2]) * c.scale), only.x1), bottom = std::min((int)std::ceil((s[1] + s[3]) * c.scale), only.y1);
    if (right <= left || bottom <= top) return;
    glScissor(left, c.h - bottom, right - left, bottom - top);
    float uniforms[24];
    memcpy(uniforms, place.uniforms, sizeof uniforms);
    uniforms[0] = c.width; uniforms[1] = c.height; uniforms[2] = c.scale;
    if (!doors.uniforms) { glGenBuffers(1, &doors.uniforms); glGenBuffers(1, &doors.numbers); }
    glBindBuffer(GL_UNIFORM_BUFFER, doors.uniforms);
    glBufferData(GL_UNIFORM_BUFFER, sizeof uniforms, uniforms, GL_STREAM_DRAW);
    glBindBufferBase(GL_UNIFORM_BUFFER, 0, doors.uniforms);
    for (const Doors::Call &call : place.calls) door_one(call);
}
