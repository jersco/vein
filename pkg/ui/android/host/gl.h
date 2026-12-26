// Paints with OpenGL ES 3, with the web's shaders. Where the context and its window come from is a subclass's: egl.cpp
// on a phone, pkg/ui/android/replay on a Linux machine with no screen.
#pragma once
#include "gpu.h"
#include <GLES3/gl3.h>
#include <string>
#include <unordered_map>

/// Draws Android's texture of a camera or a video, turned by `matrix`, over all of the framebuffer that is bound.
/// `copier` is 0 at first and kept for the next time; `empty` is a vertex array with nothing in it.
void copy_external(GLuint &copier, GLuint empty, GLuint external, const float matrix[16], int w, int h);

class Gl : public Gpu {
public:
    int most() const override;
    void sheet(Sheet, int side) override;
    void upload(Sheet, int x, int y, const Drawn &) override;
    void picture(uint32_t slot, const uint8_t *rgba, int w, int h) override;
    bool mesh(uint32_t mesh, uint32_t piece, const uint8_t *data, size_t size) override;
    uint32_t texture() override;
    void untexture(uint32_t) override;
    void take(uint32_t slot, uint32_t texture, const float matrix[16], int w, int h) override;
#ifndef __ANDROID__
    bool read(const Composed &, std::vector<uint8_t> &) override;
#endif

protected:
    /// Once the context is current: at the start, and after it was lost.
    void setup();
    /// Into the framebuffer, which is as large as the frame.
    void paint(const Composed &, GLuint into);

private:
    struct Target { GLuint texture = 0, frame = 0; int w = 0, h = 0; };
    struct Program { GLuint id = 0; std::unordered_map<std::string, GLint> at; GLint of(const char *n) const { auto i = at.find(n); return i == at.end() ? -1 : i->second; } };
    struct Batch { GLuint vao = 0, buffer = 0; int64_t at = -1; };

    Target target(int w, int h);
    void drop(Target &);
    void use(int program, const Composed &);
    void draw(Kind, uint32_t first, uint32_t count);
    void loadClips(const Composed &);

    struct Piece { GLuint vao = 0, points = 0, indices = 0; GLsizei count = 0; float places[3] = {}; };
    struct Mesh { std::unordered_map<uint32_t, Piece> pieces; float look[48][4] = {}; uint32_t across = 1, down = 1; };
    /// A mesh's textures: the picture in a slot, cut into a layer each.
    struct Cut { GLuint texture = 0; uint32_t across = 0, down = 0; };

    void drop(Piece &);
    GLuint textures(uint32_t slot, uint32_t across, uint32_t down);
    void mesh(const Composed &, const Draw &);

    std::unordered_map<uint32_t, Mesh> meshes;
    std::unordered_map<uint32_t, Cut> cuts;
    GLuint white = 0;
    Program programs[KINDS + 2];  // one for each kind, `inside`, which reads quads, and `mesh`
    Batch batches[KINDS];
    GLuint sheets[2] = {}, empty = 0, clips = 0, copier = 0;
    int clipRows = 0;
    std::unordered_map<uint32_t, Target> pictures;
};
