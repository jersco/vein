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

    Program programs[KINDS + 1];  // one for each kind, and `inside`, which reads quads
    Batch batches[KINDS];
    GLuint sheets[2] = {}, empty = 0, clips = 0, copier = 0;
    int clipRows = 0;
    std::unordered_map<uint32_t, Target> pictures;
};
