// `View.door` with OpenGL ES 3: the shaders an app or a package brings, in the web's GLSL, painted in the place of a
// picture among the others. `ui.engine.Decl.door_calls` (pkg/ui/ext/door_engine.blood) says what comes; what a shader is
// given is in docs/design/door.md. It does what web/door.js does.
#include "gl.h"
#include <EGL/egl.h>
#include <GLES2/gl2ext.h>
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
/// The pixels of `within` that a door may paint: false for none.
bool pixels(const float *scissor, float scale, const Box &within, Box &box) {
    box = { std::max((int)std::floor(scissor[0] * scale), within.x0), std::max((int)std::floor(scissor[1] * scale), within.y0),
            std::min((int)std::ceil((scissor[0] + scissor[2]) * scale), within.x1), std::min((int)std::ceil((scissor[1] + scissor[3]) * scale), within.y1) };
    return box.x1 > box.x0 && box.y1 > box.y0;
}
/// In a frame's bytes, a count of instances or corners that the painter takes from a file's size.
constexpr uint32_t FROM_FILE = 0xFFFFFFFF;
bool meet(const Box &a, const Box &b) { return a.x0 < b.x1 && b.x0 < a.x1 && a.y0 < b.y1 && b.y0 < a.y1; }
/// What a phone's chip has that keeps the samples of a pixel in its tiles and writes out their mean alone, so that they
/// take no memory: null where there is none, as on Google's emulator.
struct Tiles { PFNGLFRAMEBUFFERTEXTURE2DMULTISAMPLEEXTPROC attach; PFNGLRENDERBUFFERSTORAGEMULTISAMPLEEXTPROC store; };
const Tiles *tiles() {
    static const bool has = strstr((const char *)glGetString(GL_EXTENSIONS), "GL_EXT_multisampled_render_to_texture");
    static const Tiles found = { (PFNGLFRAMEBUFFERTEXTURE2DMULTISAMPLEEXTPROC)eglGetProcAddress("glFramebufferTexture2DMultisampleEXT"),
                                 (PFNGLRENDERBUFFERSTORAGEMULTISAMPLEEXTPROC)eglGetProcAddress("glRenderbufferStorageMultisampleEXT") };
    return has && found.attach && found.store ? &found : nullptr;
}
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
        if (old != kept.end()) { glDeleteBuffers(1, &old->second.buffer); kept.erase(old); }
        return;
    }
    Kept &one = kept[id];
    if (!one.buffer) glGenBuffers(1, &one.buffer);
    one.size = size;
    one.times++;
    one.file.clear();
    one.said = false;
    glBindBuffer(GL_ARRAY_BUFFER, one.buffer);
    // The top bit of a name says the bytes are written anew each frame.
    glBufferData(GL_ARRAY_BUFFER, (GLsizeiptr)size, data, id >> 63 ? GL_STREAM_DRAW : GL_STATIC_DRAW);
}

void Gl::Doors::read(uint64_t id, const std::string &name, bool indices) {
    const bool found = Gl::asset && Gl::asset(name, [&](const uint8_t *data, size_t size) {
        keep(id, data, size);
        Kept &one = kept[id];
        one.file = name;
        one.last = 0;
        if (indices) for (size_t i = 0; i + 1 < size; i += 2) one.last = std::max(one.last, (uint32_t)(data[i] | data[i + 1] << 8));
    });
    if (!found) say(true, "A door cannot read assets/%s: it is missing or empty.", name.c_str());
}

bool Gl::Doors::counts(const Program &p, Kept *records, Kept *vertices, Kept *indices, uint32_t &instances, uint32_t &corners) {
    const auto file = [](const Kept *k) { return k && !k->file.empty(); };
    const auto wrong = [](Kept *k, const std::string &words) {
        if (!k->said) say(true, "assets/%s is %zu bytes: %s", k->file.c_str(), k->size, words.c_str());
        k->said = true;
        return false;
    };
    const size_t record = (size_t)p.record, shape = (size_t)p.shape;
    if (file(records) && record && records->size % record) return wrong(records, "not a whole number of records of " + std::to_string(record) + ".");
    if (file(vertices) && shape && vertices->size % shape) return wrong(vertices, "not a whole number of corners of " + std::to_string(shape) + ".");
    if (file(indices)) {
        if (indices->size % 2) return wrong(indices, "indices are 2 bytes each.");
        if (vertices && shape && indices->last >= vertices->size / shape)
            return wrong(indices, "one of them points at corner " + std::to_string(indices->last) + ", and there are " + std::to_string(vertices->size / shape) + ".");
    }
    if (instances == FROM_FILE) instances = records && record ? (uint32_t)(records->size / record) : 0;
    if (corners == FROM_FILE) corners = indices ? (uint32_t)(indices->size / 2) : vertices && shape ? (uint32_t)(vertices->size / shape) : 0;
    return true;
}

void Gl::Doors::frame(const uint8_t *data, size_t size) {
    Reader in{ data, size };
    places.clear();
    // The blocks of numbers that came with this frame, in their order: a later draw with the same names one.
    std::vector<std::vector<float>> blocks;
    for (uint32_t p = in.word(); p > 0 && in.more(); p--) {
        Place place{};
        for (float &x : place.uniforms) x = in.real();
        for (float &x : place.scissor) x = in.real();
        place.samples = in.word();
        place.dots = in.real();
        for (uint32_t n = in.word(); n > 0 && in.more(); n--) {
            Call call;
            call.shader = in.name(); call.records = in.name(); call.vertices = in.name(); call.indices = in.name();
            call.instances = in.word(); call.corners = in.word();
            const uint32_t numbers = in.word(), textures = in.word();
            const uint32_t how = in.word();
            call.cull = how & 1;
            call.sheer = how & 2;
            call.blend = how & 4;
            // A draw that casts is not seen: nothing of it is left out, and nothing blends.
            const uint32_t casts = how >> 8;
            if (casts) { call.cull = call.sheer = call.blend = false; place.side = std::max(place.side, casts); }
            if (how & 8) {
                if (numbers < blocks.size()) call.numbers = blocks[numbers];
            } else if (numbers) {
                for (uint32_t i = 0; i < numbers && in.more(); i++) call.numbers.push_back(in.real());
                // A uniform block ends at a whole row of four.
                call.numbers.resize((call.numbers.size() + 3) / 4 * 4, 0.f);
                blocks.push_back(call.numbers);
            }
            for (uint32_t i = 0; i < textures && in.more(); i++) {
                call.textures.push_back({ in.word(), in.word(), in.word() });
                in.word();
            }
            (casts ? place.casting : place.calls).push_back(std::move(call));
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
    GLuint array = 0, from = 0, by = 0;
    GLint read = 0;
    glGetIntegerv(GL_READ_FRAMEBUFFER_BINDING, &read);
    glActiveTexture(GL_TEXTURE6);
    glGenTextures(1, &array);
    glBindTexture(GL_TEXTURE_2D_ARRAY, array);
    glTexStorage3D(GL_TEXTURE_2D_ARRAY, levels, GL_RGBA8, w, h, across * down);
    glGenFramebuffers(1, &from);
    glBindFramebuffer(GL_READ_FRAMEBUFFER, from);
    glFramebufferTexture2D(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, picture, 0);
    // Each square goes through a buffer of the chip's: Google's emulator takes glCopyTexSubImage3D into a layer, says
    // nothing and writes nothing, and every layer stays black.
    glGenBuffers(1, &by);
    glBindBuffer(GL_PIXEL_PACK_BUFFER, by);
    glBufferData(GL_PIXEL_PACK_BUFFER, (GLsizeiptr)w * h * 4, nullptr, GL_STREAM_COPY);
    for (int i = 0; i < across * down; i++) {
        glBindBuffer(GL_PIXEL_PACK_BUFFER, by);
        glReadPixels(i % across * w, i / across * h, w, h, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
        glBindBuffer(GL_PIXEL_UNPACK_BUFFER, by);
        glTexSubImage3D(GL_TEXTURE_2D_ARRAY, 0, 0, 0, i, w, h, 1, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        glBindBuffer(GL_PIXEL_UNPACK_BUFFER, 0);
    }
    glDeleteBuffers(1, &by);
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

void Gl::Doors::hold(size_t count, int w, int h, bool plain, bool four) {
    const auto wanted = count ? std::pair{ w, h } : std::pair<int, int>{};
    while (surfaces.size() > (wanted == holds ? count : 0)) {
        glDeleteTextures(1, &surfaces.back().color);
        glDeleteFramebuffers(1, &surfaces.back().frame);
        surfaces.pop_back();
    }
    if (wanted != holds) {
        for (GLuint *buffer : { &deep, &fine, &colors }) { glDeleteRenderbuffers(1, buffer); *buffer = 0; }
        glDeleteFramebuffers(1, &smooth);
        smooth = 0;
        holds = wanted;
    }
    if (!count) return;
    const auto buffer = [&](GLenum format, GLsizei samples) {
        GLuint made = 0;
        glGenRenderbuffers(1, &made);
        glBindRenderbuffer(GL_RENDERBUFFER, made);
        if (samples && tiles()) tiles()->store(GL_RENDERBUFFER, samples, format, w, h);
        else glRenderbufferStorageMultisample(GL_RENDERBUFFER, samples, format, w, h);
        return made;
    };
    if (plain && !deep) deep = buffer(GL_DEPTH_COMPONENT24, 0);
    if (four && !fine) {
        fine = buffer(GL_DEPTH_COMPONENT24, 4);
        if (!tiles()) {
            colors = buffer(GL_RGBA8, 4);
            glGenFramebuffers(1, &smooth);
            glBindFramebuffer(GL_FRAMEBUFFER, smooth);
            glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, colors);
            glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_RENDERBUFFER, fine);
        }
    }
    while (surfaces.size() < count) {
        Surface s{};
        glGenTextures(1, &s.color);
        glActiveTexture(GL_TEXTURE6);
        glBindTexture(GL_TEXTURE_2D, s.color);
        glTexStorage2D(GL_TEXTURE_2D, 1, GL_RGBA8, w, h);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
        glBindTexture(GL_TEXTURE_2D, 0);
        glGenFramebuffers(1, &s.frame);
        glBindFramebuffer(GL_FRAMEBUFFER, s.frame);
        glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, s.color, 0);
        surfaces.push_back(s);
    }
}

void Gl::Doors::open(size_t n, bool four) {
    glBindFramebuffer(GL_FRAMEBUFFER, four && smooth ? smooth : surfaces[n].frame);
    if (four && smooth) return;
    // A layer's frame takes one sample or, in the tiles, four: whichever this door asks for this time.
    if (four) tiles()->attach(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, surfaces[n].color, 0, 4);
    else glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, surfaces[n].color, 0);
    glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_RENDERBUFFER, four ? fine : deep);
}

bool Gl::door(uint32_t op, uint64_t id, const uint8_t *data, size_t size) {
    if (!ready()) return true;
    if (op == 0) doors.compile(id, { (const char *)data, size });
    else if (op == 1 || op == 3) doors.keep(id, data, size);
    else if (op == 2) doors.frame(data, size);
    else if (op == 4 || op == 5) doors.read(id, { (const char *)data, size }, op == 5);
    return true;
}

void Gl::door_one(const Doors::Call &call, bool solid) {
    const auto p = doors.programs.find(call.shader);
    if (p == doors.programs.end() || !p->second.id || !call.instances || !call.corners) return;
    const Doors::Program &program = p->second;
    const auto buffer = [&](uint64_t id) -> Doors::Kept * { auto i = id ? doors.kept.find(id) : doors.kept.end(); return i == doors.kept.end() ? nullptr : &i->second; };
    Doors::Kept *records = buffer(call.records), *vertices = buffer(call.vertices), *indices = buffer(call.indices);
    if ((!program.fields.empty() && !records) || (!program.shapes.empty() && !vertices) || (call.indices && !indices)) return;
    uint32_t instances = call.instances, corners = call.corners;
    if (!Doors::counts(program, records, vertices, indices, instances, corners) || !instances || !corners) return;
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
    attributes(program.fields, records ? records->buffer : 0, program.record, 1);
    attributes(program.shapes, vertices ? vertices->buffer : 0, program.shape, 0);
    // The front is what goes anticlockwise on screen, as OpenGL has it from the start.
    if (call.cull) glEnable(GL_CULL_FACE);
    if (call.sheer) glDepthMask(GL_FALSE);
    if (solid) glDisable(GL_BLEND);
    if (indices) {
        glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, indices->buffer);
        glDrawElementsInstanced(GL_TRIANGLES, (GLsizei)corners, GL_UNSIGNED_SHORT, nullptr, (GLsizei)instances);
    } else glDrawArraysInstanced(GL_TRIANGLES, 0, (GLsizei)corners, (GLsizei)instances);
    if (call.cull) glDisable(GL_CULL_FACE);
    if (call.sheer) glDepthMask(GL_TRUE);
    if (solid) glEnable(GL_BLEND);
}

/// Runs the draws of one door, inside `box`, into what is bound.
void Gl::door_paint(const Composed &c, const Doors::Place &place, const Box &box) {
    door_run(place.calls, place, { box.x0, c.h - box.y1, box.x1 - box.x0, box.y1 - box.y0 }, { c.width, c.height, c.scale }, place.samples);
}

void Gl::door_run(const std::vector<Doors::Call> &calls, const Doors::Place &place, const int (&box)[4], const float (&screen)[3], bool deep) {
    glScissor(box[0], box[1], box[2], box[3]);
    if (!doors.uncast) doors.uncast = Doors::nearness(0);
    glActiveTexture(GL_TEXTURE10);
    glBindTexture(GL_TEXTURE_2D, place.cast ? place.cast : doors.uncast);
    float uniforms[28];
    memcpy(uniforms, place.uniforms, sizeof uniforms);
    memcpy(uniforms, screen, sizeof screen);
    if (!doors.uniforms) { glGenBuffers(1, &doors.uniforms); glGenBuffers(1, &doors.numbers); }
    glBindBuffer(GL_UNIFORM_BUFFER, doors.uniforms);
    glBufferData(GL_UNIFORM_BUFFER, sizeof uniforms, uniforms, GL_STREAM_DRAW);
    glBindBufferBase(GL_UNIFORM_BUFFER, 0, doors.uniforms);
    // Only in a door with depth: one painted straight into the frame writes what its box's round corners cut away too.
    for (const Doors::Call &call : calls) door_one(call, !call.blend && deep);
}

GLuint Gl::Doors::nearness(GLsizei side) {
    GLuint depth = 0;
    const uint16_t far = 65535;
    glGenTextures(1, &depth);
    glActiveTexture(GL_TEXTURE10);
    glBindTexture(GL_TEXTURE_2D, depth);
    if (side) glTexStorage2D(GL_TEXTURE_2D, 1, GL_DEPTH_COMPONENT16, side, side);
    else glTexImage2D(GL_TEXTURE_2D, 0, GL_DEPTH_COMPONENT16, 1, 1, 0, GL_DEPTH_COMPONENT, GL_UNSIGNED_SHORT, &far);
    const std::pair<GLenum, GLint> how[] = { { GL_TEXTURE_MIN_FILTER, GL_LINEAR }, { GL_TEXTURE_MAG_FILTER, GL_LINEAR }, { GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE },
        { GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE }, { GL_TEXTURE_COMPARE_MODE, GL_COMPARE_REF_TO_TEXTURE }, { GL_TEXTURE_COMPARE_FUNC, GL_LEQUAL } };
    for (const auto &[what, as] : how) glTexParameteri(GL_TEXTURE_2D, what, as);
    glBindTexture(GL_TEXTURE_2D, 0);
    return depth;
}

/// Paints the cast picture of each door that has draws for one. The door those are given is as large as the picture and has
/// no camera, so that a picture whose draws are as they were serves again however the ground is dragged.
void Gl::doors_cast() {
    size_t n = 0;
    for (Doors::Place &place : doors.places) {
        if (!place.side) continue;
        if (n == doors.casts.size()) doors.casts.emplace_back();
        Doors::Cast &cast = doors.casts[n++];
        const GLsizei side = (GLsizei)place.side;
        if (cast.side != place.side) {
            if (cast.depth) glDeleteTextures(1, &cast.depth);
            if (!cast.frame) glGenFramebuffers(1, &cast.frame);
            cast.depth = Doors::nearness(side);
            cast.side = place.side;
            cast.sign.clear();
            glBindFramebuffer(GL_FRAMEBUFFER, cast.frame);
            glFramebufferTexture2D(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_TEXTURE_2D, cast.depth, 0);
        }
        std::string sign;
        const auto add = [&](const void *data, size_t size) { sign.append((const char *)data, size); };
        for (const Doors::Call &call : place.casting) {
            for (uint64_t name : { call.shader, call.records, call.vertices, call.indices }) {
                const auto found = doors.kept.find(name);
                const uint32_t times = found == doors.kept.end() ? 0 : found->second.times;
                add(&name, sizeof name); add(&times, sizeof times);
            }
            add(&call.instances, 4); add(&call.corners, 4);
            for (const Doors::Cut &t : call.textures) { const uint32_t there = (uint32_t)pictures.count(t.slot); add(&t, sizeof t); add(&there, 4); }
            add(call.numbers.data(), call.numbers.size() * 4);
        }
        if (sign != cast.sign) {
            glBindFramebuffer(GL_FRAMEBUFFER, cast.frame);
            glViewport(0, 0, side, side);
            glDepthFunc(GL_LEQUAL);
            glEnable(GL_DEPTH_TEST);
            glDisable(GL_SCISSOR_TEST);
            glClearDepthf(1);
            glClear(GL_DEPTH_BUFFER_BIT);
            // A little farther than it is, more on a slope: else what faces the light lies in its own shadow in stripes.
            glEnable(GL_POLYGON_OFFSET_FILL);
            glPolygonOffset(1.5f, 4.f);
            Doors::Place plain{};
            door_run(place.casting, plain, { 0, 0, side, side }, { (float)side, (float)side, 1.f }, true);
            glDisable(GL_POLYGON_OFFSET_FILL);
            glDisable(GL_DEPTH_TEST);
            cast.sign = std::move(sign);
        }
        place.cast = cast.depth;
    }
    for (; doors.casts.size() > n; doors.casts.pop_back()) {
        glDeleteTextures(1, &doors.casts.back().depth);
        glDeleteFramebuffers(1, &doors.casts.back().frame);
    }
}

/// Each door with depth, and each that is drawn coarser, is painted into a layer as large as the frame ahead of it. A
/// coarser door fills only the layer's lower left, and is stretched from there. Doors that do not meet there and are alike
/// share a layer. Without one, nothing is held.
void Gl::doors_prepare(const Composed &c) {
    // Every picture is cut before anything is bound to paint into: cutting one copies out of another framebuffer.
    for (const Doors::Place &place : doors.places)
        for (const auto *calls : { &place.casting, &place.calls })
            for (const Doors::Call &call : *calls)
                for (const Doors::Cut &t : call.textures)
                    if (t.across && pictures.count(t.slot)) doors.cut(t, pictures[t.slot].texture, pictures[t.slot].w, pictures[t.slot].h);
    doors_cast();
    // One sample, where a chip has no four.
    GLint samples_most = 0;
    glGetIntegerv(GL_MAX_SAMPLES, &samples_most);
    std::vector<std::pair<uint32_t, float>> layers;  // the samples of each, and how fine it is
    // The frame as a layer's doors see it: smaller where they are coarser.
    const auto seen = [&](float fine) {
        Composed in;
        in.w = (int)std::lround((float)c.w * fine); in.h = (int)std::lround((float)c.h * fine);
        in.width = c.width; in.height = c.height; in.scale = c.scale * fine;
        return in;
    };
    for (size_t i = 0; i < doors.places.size(); i++) {
        Doors::Place &place = doors.places[i];
        place.layer = -1;
        // At most `dots` pixels to a point.
        place.fine = place.dots > 0.f ? std::min(1.f, place.dots / c.scale) : 1.f;
        Box full;
        if ((!place.samples && place.fine >= 1.f) || !pixels(place.scissor, c.scale, { 0, 0, c.w, c.h }, full)) continue;
        const Composed in = seen(place.fine);
        const float x = (float)in.w / (float)c.w, y = (float)in.h / (float)c.h;
        // From the bottom, as OpenGL counts.
        const float left = (float)full.x0 * x, right = (float)full.x1 * x, bottom = (float)(c.h - full.y1) * y, top = (float)(c.h - full.y0) * y;
        place.box = { (int)std::floor(left), in.h - (int)std::ceil(top), (int)std::ceil(right), in.h - (int)std::floor(bottom) };
        place.by[0] = x; place.by[1] = y;
        place.inner[0] = std::ceil(left - .5f) + .5f; place.inner[1] = std::ceil(bottom - .5f) + .5f;
        place.inner[2] = std::floor(right - .5f) + .5f; place.inner[3] = std::floor(top - .5f) + .5f;
        const std::pair<uint32_t, float> kind{ !place.samples ? 0 : place.samples > 1 && samples_most >= 4 ? 4 : 1, place.fine };
        size_t n = 0;
        for (bool taken = true; taken && n < layers.size(); n += taken) {
            taken = layers[n] != kind;
            for (size_t j = 0; j < i && !taken; j++) taken = doors.places[j].layer == (int)n && meet(doors.places[j].box, place.box);
        }
        if (n == layers.size()) layers.push_back(kind);
        place.layer = (int)n;
    }
    const auto any = [&](uint32_t samples) { return std::any_of(layers.begin(), layers.end(), [&](const auto &l) { return l.first == samples; }); };
    doors.hold(layers.size(), c.w, c.h, any(1), any(4));
    if (layers.empty()) return;
    glEnable(GL_BLEND);
    glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
    glDepthFunc(GL_LEQUAL);
    for (size_t n = 0; n < layers.size(); n++) {
        const auto [samples, fine] = layers[n];
        const bool four = samples == 4;
        const Composed in = seen(fine);
        doors.open(n, four);
        glViewport(0, 0, in.w, in.h);
        glDisable(GL_SCISSOR_TEST);
        glClearColor(0, 0, 0, 0);
        glClearDepthf(1);
        glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
        glEnable(GL_SCISSOR_TEST);
        if (samples) glEnable(GL_DEPTH_TEST);
        for (const Doors::Place &place : doors.places) if (place.layer == (int)n) door_paint(in, place, place.box);
        glDisable(GL_DEPTH_TEST);
        // Nothing reads them again: a chip that works in tiles need not write them out.
        const GLenum gone[] = { GL_DEPTH_ATTACHMENT, GL_COLOR_ATTACHMENT0 };
        if (!four || !doors.smooth) { glInvalidateFramebuffer(GL_FRAMEBUFFER, 1, gone); continue; }
        // The samples of each pixel of a door become the layer's one.
        glDisable(GL_SCISSOR_TEST);
        glBindFramebuffer(GL_DRAW_FRAMEBUFFER, doors.surfaces[n].frame);
        for (const Doors::Place &place : doors.places) {
            const Box &b = place.box;
            if (place.layer == (int)n) glBlitFramebuffer(b.x0, in.h - b.y1, b.x1, in.h - b.y0, b.x0, in.h - b.y1, b.x1, in.h - b.y0, GL_COLOR_BUFFER_BIT, GL_NEAREST);
        }
        glInvalidateFramebuffer(GL_READ_FRAMEBUFFER, 2, gone);
    }
    glDisable(GL_SCISSOR_TEST);
    glViewport(0, 0, c.w, c.h);
}

/// Lays what its layer holds of one door into the frame.
void Gl::door_lay(const Composed &c, const Doors::Place &place, const Box &box) {
    if (!doors.laid) {
        doors.laid = glCreateProgram();
        for (GLuint s : { stage(GL_VERTEX_SHADER, "#version 300 es\nvoid main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); }"),
                          stage(GL_FRAGMENT_SHADER, "#version 300 es\nprecision highp float;\nuniform highp sampler2D layer;\nuniform vec2 fine;\nuniform vec4 inner;\nout vec4 color;\n"
                                                     "void main() { color = texture(layer, clamp(gl_FragCoord.xy * fine, inner.xy, inner.zw) / vec2(textureSize(layer, 0))); }") }) {
            glAttachShader(doors.laid, s);
            glDeleteShader(s);
        }
        glLinkProgram(doors.laid);
        glUseProgram(doors.laid);
        glUniform1i(glGetUniformLocation(doors.laid, "layer"), 3);
    }
    glScissor(box.x0, c.h - box.y1, box.x1 - box.x0, box.y1 - box.y0);
    glUseProgram(doors.laid);
    glUniform2fv(glGetUniformLocation(doors.laid, "fine"), 1, place.by);
    glUniform4fv(glGetUniformLocation(doors.laid, "inner"), 1, place.inner);
    glActiveTexture(GL_TEXTURE3);
    glBindTexture(GL_TEXTURE_2D, doors.surfaces[(size_t)place.layer].color);
    glBindVertexArray(empty);
    glDrawArrays(GL_TRIANGLES, 0, 3);
    // Not bound while the next frame paints into it.
    glBindTexture(GL_TEXTURE_2D, 0);
}

/// Door number `at` of the frame, inside `only`.
void Gl::door_at(const Composed &c, uint32_t at, const Box &only) {
    if (at >= doors.places.size()) return;
    const Doors::Place &place = doors.places[at];
    Box box;
    if (!pixels(place.scissor, c.scale, only, box)) return;
    if (!place.samples && place.fine >= 1.f) door_paint(c, place, box);
    else if (place.layer >= 0 && (size_t)place.layer < doors.surfaces.size()) door_lay(c, place, box);
}
