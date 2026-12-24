// Draws Blood's frames with OpenGL ES 3: what pkg/ui/web/render.js does in a browser, in the same order and with the same shaders.
#pragma once
#include <GLES3/gl3.h>
#include <array>
#include <cstdint>
#include <functional>
#include <map>
#include <string>
#include <string_view>
#include <unordered_map>
#include <vector>

/// One frame, as `blood_ui_present_frame` gets it. The layouts are in pkg/ui/mac/ui_types.h.
struct Frame {
    const uint8_t *quads; uint64_t quadCount;
    const uint8_t *tris; uint64_t triCount;
    const uint8_t *icons; uint64_t iconCount;
    const uint8_t *runs; uint64_t runCount;
    const uint8_t *text; uint64_t textSize;
    const uint8_t *strokes; uint64_t strokeCount;
    const uint8_t *images; uint64_t imageCount;
    const uint8_t *clips; uint64_t clipCount;
};

/// A drawing of a line, a symbol or an emoji, in the memory of one of Android's bitmaps until `done`.
struct Drawn { int w = 0, h = 0, left = 0, up = 0; bool color = false; const uint8_t *pixels = nullptr; int stride = 0; };

/// Text as Android sets it: host.cpp asks Kotlin.
struct Letters {
    virtual ~Letters() = default;
    /// Ascent, descent, leading and cap height of a font one point high.
    virtual std::array<float, 4> metrics(uint32_t face) = 0;
    virtual float measure(uint32_t face, float size, std::string_view words) = 0;
    virtual std::vector<std::string> wrap(uint32_t face, float size, std::string_view words, float room) = 0;
    virtual std::string cut(uint32_t face, float size, std::string_view words, float room) = 0;
    /// Where the ink of a word begins and ends.
    virtual std::array<float, 2> ink(uint32_t face, float size, std::string_view words) = 0;
    virtual bool line(uint32_t face, float size, std::string_view words, float scale, uint32_t rgb, Drawn &out) = 0;
    virtual bool symbol(std::string_view name, int weight, float size, int w, int h, float scale, Drawn &out) = 0;
    virtual bool emoji(std::string_view words, int side, Drawn &out) = 0;
    virtual void done(const Drawn &) = 0;

    float width(uint32_t face, float size, std::string_view words);
    const std::array<float, 4> &of(uint32_t face);
    void forget() { widths.clear(); known.clear(); }
private:
    std::unordered_map<uint64_t, std::unordered_map<std::string, float>> widths;
    std::unordered_map<uint32_t, std::array<float, 4>> known;
};

struct Placed { int x, y, w, h, left, up; bool color; };

/// A texture filled row by row. Full, it starts over, and what is on screen is drawn into it again.
struct Atlas {
    GLuint texture = 0; int side = 0, top = 0; bool color = false;
    struct Shelf { int x, y, h; };
    std::vector<Shelf> shelves;
    void make(int side, bool color);
    void clear() { shelves.clear(); top = 0; }
    bool keep(const Drawn &, Placed &);
};

struct Batch {
    int stride = 0, attributes = 0;
    struct Part { int size; GLenum type; int offset; };
    const Part *parts = nullptr;
    GLuint vao = 0, buffer = 0;
    int64_t at = -1; uint32_t count = 0;
    std::map<uint32_t, std::pair<uint32_t, uint32_t>> ranges;
    std::vector<uint8_t> staged; std::vector<uint32_t> keys;
    const uint8_t *data = nullptr;
    void make(int stride, const Part *parts, int n);
    template <class Key> void load(const uint8_t *from, uint32_t n, Key key);
    void draw(uint32_t start, uint32_t n);
};

struct Target { GLuint texture = 0, frame = 0; int w = 0, h = 0; };
struct Program { GLuint id = 0; std::unordered_map<std::string, GLint> at; GLint of(const char *n) const { auto i = at.find(n); return i == at.end() ? -1 : i->second; } };

class Renderer {
public:
    explicit Renderer(Letters &letters) : letters(letters) {}
    /// Once the GPU's context is current: at the start, and after it was lost.
    void setup();
    void resize(int pixelsWide, int pixelsHigh, float scale);
    void present(const Frame &);
    /// Straight RGBA in sRGB. Null empties the slot.
    void picture(uint32_t slot, const uint8_t *rgba, int w, int h);
    /// A texture for frames of a moving picture, to be drawn into.
    Target &moving(uint32_t slot, int w, int h);
    /// Draws an external texture, such as a camera's, into the one for the slot.
    void take(uint32_t slot, GLuint external, const float matrix[16], int w, int h);
    void clearText();
    /// Looks at the answer about what is behind glass. True when there is news.
    bool settle();

    bool night = false;
    uint8_t glasses[64] = {};
    float width = 0, height = 0, scale = 1;
private:
    struct Glass { float rect[4], radii[4], border[4], fill[4], second[4], shadow[4], clip[4]; uint32_t kind, flags, slot, gap, group; float alpha, pad; };
    struct Bitmap { bool there = false; Placed at{}; };
    struct Area { float l, t, r, b; };

    const Program &use(const char *name);
    Target target(int w, int h, GLenum format);
    void drop(Target &);
    void loadClips();
    void findSpecial();
    void band(uint32_t key);
    void icon(const uint8_t *, const Frame &);
    void run(const uint8_t *, const Frame &);
    void push(uint32_t key, float x, float y, float w, float h, const Placed &, uint32_t rgba, uint32_t look, uint32_t clip, uint32_t feather);
    bool clipOf(const uint8_t *, bool indexed, const Frame &, uint32_t &slot, float (&rect)[4]);
    std::vector<std::string> settle(uint32_t face, float size, std::string_view words, float room);
    uint32_t addClip(float x, float y, float w, float h, uint32_t like);
    const Placed *line(uint32_t face, float size, std::string_view, uint32_t rgb);
    const Placed *symbol(std::string_view, int weight, float size, int w, int h);
    const Placed *emoji(std::string_view, int side);
    template <class Draw> const Placed *bitmap(std::string key, Draw draw);
    std::vector<Area> areas(const std::vector<Glass> &);
    std::array<int, 4> pixels(const Area &, const Target &);
    bool look(const std::vector<Glass> &);
    void lay(const std::vector<Glass> &, const std::vector<Glass> *fresh);
    std::map<uint32_t, std::vector<Glass>> plan();
    bool between(uint32_t from, uint32_t to, const std::vector<Glass> &seen, const std::vector<Glass> &next);
    void ask();

    Letters &letters;
    std::unordered_map<std::string, Program> programs;
    Batch quad, triangle, stroke, image, glyph;
    GLuint empty = 0, clips = 0, dots = 0, copier = 0;
    int clipRows = 0; uint32_t clipCount = 0;
    std::vector<float> clipData;
    std::vector<uint8_t> glyphData; std::vector<uint32_t> glyphKeys;
    std::unordered_map<std::string, Bitmap> found;
    std::unordered_map<std::string, std::vector<std::string>> wrapped;
    Atlas masks, colors; int most = 0; bool full = false;
    std::unordered_map<uint32_t, Target> pictures;
    Target scene, sharp, soft0, soft1, light, wide, spare, dotsTarget; bool behind = false; int w = 0, h = 0; float flip = 0;
    std::map<uint32_t, std::vector<Glass>> frosted; std::vector<uint32_t> holes;
    uint32_t hidesKey = 0; float hidesY = 0;
    struct Probe { uint32_t slot; float area; };
    std::vector<Probe> probes, asked; GLsync answer = nullptr;
    float widest = 0; bool blurred = false;
};
