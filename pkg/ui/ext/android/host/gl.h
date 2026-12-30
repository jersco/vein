// Paints with OpenGL ES 3, with the web's shaders. Where the context and its window come from is a subclass's: egl.cpp
// on a phone, pkg/ui/android/replay on a Linux machine with no screen.
#pragma once
#include "gpu.h"
#include <GLES3/gl3.h>
#include <functional>
#include <string>
#include <string_view>
#include <map>
#include <tuple>
#include <unordered_map>
#include <vector>

/// Draws Android's texture of a camera or a video, turned by `matrix`, over all of the framebuffer that is bound.
/// `copier` is 0 at first and kept for the next time; `empty` is a vertex array with nothing in it.
void copy_external(GLuint &copier, GLuint empty, GLuint external, const float matrix[16], int w, int h);

class Gl : public Gpu {
public:
    /// Before the first frame: 1 to blur whatever the chip is, 0 never to. -1 leaves it to the chip's own version.
    static int blurring;
    /// Hands `use` the bytes of a file of the app's assets/, for a door (`ui.Kept.asset`): false when there is none, or
    /// it is empty. The host says how; where none has, there are no files.
    static bool (*asset)(const std::string &name, const std::function<void(const uint8_t *, size_t)> &use);
    int most() const override;
    void sheet(Sheet, int side) override;
    void upload(Sheet, int x, int y, const Drawn &) override;
    void picture(uint32_t slot, const uint8_t *rgba, int w, int h) override;
    uint32_t texture() override;
    void untexture(uint32_t) override;
    void take(uint32_t slot, uint32_t texture, const float matrix[16], int w, int h) override;
    bool door(uint32_t op, uint64_t id, const uint8_t *data, size_t size) override;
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
    /// The smaller copies of what lies under one box that blurs it, kept while its size is.
    enum Piece { COPY, ACROSS, HALF, SMALL, ACROSS4, FULL, EIGHTH, SIXTEENTH, ACROSS16, WASH, PIECES };
    struct Strip { int w = 0, h = 0; Target piece[PIECES]; };
    enum Pass { COMPOSITE, GAUSS, COPIED, PASSES };  // as shaders.h lists SOFTENS

    /// What `View.door` was sent: see door_gl.cpp.
    struct Doors {
        struct Field { GLuint at; GLint count; GLenum type; bool whole, normalized; uint32_t offset; };
        struct Program { GLuint id = 0, vao = 0; GLsizei record = 0, shape = 0; std::vector<Field> fields, shapes; };
        /// A picture as a door asks for it: whole, or with `across` cut into layers.
        struct Cut { uint32_t slot, across, down; bool operator<(const Cut &o) const { return std::tie(slot, across, down) < std::tie(o.slot, o.across, o.down); } };
        struct Call { uint64_t shader, records, vertices, indices; uint32_t instances, corners; bool cull, sheer, blend; std::vector<float> numbers; std::vector<Cut> textures; };
        /// `samples` are those of the layer a door with depth is painted in, and 0 without depth; `dots` as `door_calls`
        /// says it, and `fine` what that makes of this screen: the share of its pixels across that it is painted with. `layer` and `box` are where it has been painted ahead of the frame, and `by` and `inner` what stretches it from there: the layer's pixels to one of the screen, and the
        /// middles of the first and last filled.
        struct Place { float uniforms[28], scissor[4]; uint32_t samples; float dots, fine; std::vector<Call> calls; int layer; Box box; float by[2], inner[4];
            /// The draws of its cast picture (`ui.Draw.casts`), how many pixels a side that has, and the picture: 0 for none.
            std::vector<Call> casting; uint32_t side = 0; GLuint cast = 0; };
        /// A layer that doors with depth or drawn coarser are painted in, as large as the frame.
        struct Surface { GLuint color, frame; };
        /// The cast picture of a door: how near the nearest thing is, and `sign`, the draws it was painted from. Empty: it
        /// has to be painted.
        struct Cast { uint32_t side = 0; GLuint depth = 0, frame = 0; std::string sign; };
        /// Bytes it was sent, or with `file` those of a file of assets/: `last` is then the highest corner that indices
        /// point at, and `said` that it has been said not to fit.
        struct Kept { GLuint buffer = 0; size_t size = 0; std::string file; uint32_t last = 0; bool said = false; uint32_t times = 0; };

        void compile(uint64_t id, std::string_view code);
        void keep(uint64_t id, const uint8_t *data, size_t size);
        void read(uint64_t id, const std::string &name, bool indices);
        /// How many instances and corners a draw has: what the frame says, or what its files hold. False, said once, for
        /// a file that does not fit.
        static bool counts(const Program &, Kept *records, Kept *vertices, Kept *indices, uint32_t &instances, uint32_t &corners);
        void frame(const uint8_t *data, size_t size);
        GLuint cut(const Cut &, GLuint picture, int wide, int high);
        /// A picture of how near things are, which a shader compares with: with no `side`, one in which nothing is near.
        static GLuint nearness(GLsizei side);
        /// The picture in the slot is another one now.
        void forget(uint32_t slot);
        /// All of it went with the context.
        void lost();
        /// Has `count` layers of `w` by `h` pixels and what they are painted with: a depth buffer for those of one sample
        /// (`plain`), four samples for the others (`smooth`). With 0 it lets all of it go. What has been made stays while
        /// the frame keeps its size, so that the pace can take smoothing off and put it back without a slow frame.
        void hold(size_t count, int w, int h, bool plain, bool smooth);
        /// Binds what layer `n` is painted into, with one sample a pixel or four.
        void open(size_t n, bool four);

        std::unordered_map<uint64_t, Program> programs;
        std::unordered_map<uint64_t, Kept> kept;
        std::map<Cut, GLuint> layers;
        std::vector<Place> places;
        GLuint uniforms = 0, numbers = 0;
        std::vector<Surface> surfaces;
        std::vector<Cast> casts;
        GLuint uncast = 0;
        /// `deep` is the depth of one sample a pixel and `fine` of four. `smooth` is what four are painted in and
        /// `colors` its pixels; both are 0 where the chip keeps samples in its tiles and each layer's frame takes them.
        GLuint deep = 0, fine = 0, smooth = 0, colors = 0, laid = 0;
        /// What all of it was made for.
        std::pair<int, int> holds{};
    };
    /// Before the frame's own drawing: paints each door with depth, or drawn coarser, into a layer, which `door_at`
    /// then lays in its place.
    void doors_prepare(const Composed &);
    void door_at(const Composed &, uint32_t at, const Box &only);
    void doors_cast();
    void door_paint(const Composed &, const Doors::Place &, const Box &);
    /// `x`, `y`, `w`, `h` of the box count from the bottom. `screen` is its width and height in points and how many pixels one is.
    void door_run(const std::vector<Doors::Call> &, const Doors::Place &, const int (&box)[4], const float (&screen)[3], bool deep);
    void door_lay(const Composed &, const Doors::Place &, const Box &);
    void door_one(const Doors::Call &, bool solid);

    Doors doors;
    Target target(int w, int h);
    void drop(Target &);
    void use(int program, const Composed &);
    void draw(Kind, uint32_t first, uint32_t count);
    void loadClips(const Composed &);
    /// Draws the softening quad of `d` over a blurred copy of what `into` has under it. False, with nothing done, where
    /// this chip does not blur: it is then drawn like any quad.
    bool soften(const Composed &, const Draw &d, GLuint into);
    const Strip &strip(int w, int h);

    Program programs[KINDS + 1];  // one for each kind, and `inside`, which reads quads
    Program passes[PASSES];
    std::vector<Strip> strips;
    bool softens = false;  // whether this chip blurs
    Batch batches[KINDS];
    GLuint sheets[2] = {}, empty = 0, clips = 0, copier = 0;
    int clipRows = 0;
    std::unordered_map<uint32_t, Target> pictures;
};
