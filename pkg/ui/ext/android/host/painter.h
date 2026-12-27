// Turns Blood's frames into what a Gpu paints: what pkg/ui/ext/web/render.js does in a browser, in the same order.
#pragma once
#include "gpu.h"
#include <array>
#include <functional>
#include <map>
#include <set>
#include <memory>
#include <string>
#include <string_view>
#include <unordered_map>
#include <utility>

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

/// Where a bitmap is kept in a sheet.
struct Placed { int x, y, w, h, left, up; bool color; };

/// A sheet filled row by row. Full, it starts over, and what is on screen is drawn into it again.
struct Atlas {
    int side = 0, top = 0; bool over = false;  // over: something found no room
    struct Shelf { int x, y, h; };
    std::vector<Shelf> shelves;
    void clear() { shelves.clear(); top = 0; over = false; }
    /// Finds room for a bitmap of this size.
    bool keep(int w, int h, int &x, int &y);
};

/// Gives the Gpu to paint with: the first one, or, with `failed`, the one to go on with when that could not.
using Choose = std::function<std::unique_ptr<Gpu>(bool failed)>;

/// The colors behind the system's buttons, as 0xRRGGBB: `ground` along all of their strip, and over it, unless -1, the
/// `card`, a sheet that stands off the edges: a box in the strip's own points, which reaches past it, with round corners.
struct Behind { int ground = -1, card = -1; float left = 0, top = 0, right = 0, foot = 0, radius = 0; };

class Painter {
public:
    Painter(Letters &letters, Choose choose) : letters(letters), choose(std::move(choose)) {}

    /// The place to draw, or null when it goes. True when the pictures have to be loaded again. `window` is kept until
    /// the next call.
    bool window(ANativeWindow *);
    void resize(int pixelsWide, int pixelsHigh, float scale);
    /// Paints a frame. True when the pictures have to be loaded again.
    bool present(const Frame &);
    /// The frame as `present` would paint it, and into memory: see Gpu::read.
    const Composed &compose(const Frame &);
#ifndef __ANDROID__
    bool read(const Frame &f, std::vector<uint8_t> &into) { return ready() && gpu->read(compose(f), into); }
#endif
    bool ready() const { return gpu && gpu->ready(); }
    void picture(uint32_t slot, const uint8_t *rgba, int w, int h) { if (gpu) gpu->picture(slot, rgba, w, h); }
    /// `WindowHost.door`: how often all it held of doors has been lost. `lost`: the pictures have to be loaded again.
    uint64_t door(uint32_t op, uint64_t id, const uint8_t *data, size_t size, bool &lost);
    // A texture's number means nothing to the next backend, so only this one's are passed on.
    uint32_t texture() { const uint32_t t = gpu ? gpu->texture() : 0; if (t) textures.insert(t); return t; }
    void untexture(uint32_t t) { if (gpu && textures.erase(t)) gpu->untexture(t); }
    void take(uint32_t slot, uint32_t texture, const float matrix[16], int w, int h) { if (gpu && textures.count(texture)) gpu->take(slot, texture, matrix, w, h); }
    void clearText();
    /// What stands behind the system's buttons, which lie `deep` points along a `side` of the screen (0 the foot, 1 the
    /// left, 2 the right): `ground`, what fills the screen, until something dims the page, then `ground` dimmed with it,
    /// or the sheet that stands over that. `quads` are a frame's.
    Behind behind(const uint8_t *quads, uint64_t count, int ground, int side, float deep) const;
    float width = 0, height = 0, scale = 1;
    /// Whether the plain inside of a large quad gets a program of its own. Off only to compare the two on a phone.
    bool split = true;
    /// Whether a gradient that asks for it blurs what lies behind it: not while the phone saves power. Asked only for a
    /// frame that has one.
    std::function<bool()> blurs = [] { return true; };

private:
    struct Bitmap { bool there = false; Placed at{}; };
    /// The instances of one kind, those with lower keys first.
    struct Sorted {
        std::map<uint32_t, std::pair<uint32_t, uint32_t>> ranges;  // key: first, count
        std::vector<uint8_t> staged; std::vector<uint32_t> keys;
        const uint8_t *data = nullptr; uint32_t count = 0;
        template <class Key> void load(const uint8_t *from, uint32_t n, uint32_t stride, Key key);
    };

    void begin();
    bool fail_over();
    void clearBitmaps() { found.clear(); masks.clear(); colors.clear(); }
    void findSpecial();
    bool inside(const uint8_t *quad, Box &) const;
    void band(uint32_t key, const Box &only);

    // text.cpp
    void icon(const uint8_t *, const Frame &);
    void run(const uint8_t *, const Frame &);
    void push(uint32_t key, float x, float y, float w, float h, const Placed &, uint32_t rgba, uint32_t look, uint32_t clip, uint32_t feather);
    bool clipOf(const uint8_t *, bool indexed, const Frame &, uint32_t &slot, float (&rect)[4]);
    std::pair<float, float> turned_shows(uint32_t slot, bool has, float ry, float rh) const;
    std::vector<std::string> settle(uint32_t face, float size, std::string_view words, float room);
    std::string more(uint32_t face, float size, std::string_view words, float room);
    uint32_t addClip(float x, float y, float w, float h, uint32_t like);
    const Placed *line(uint32_t face, float size, std::string_view, uint32_t rgb);
    const Placed *symbol(std::string_view, int weight, float size, int w, int h);
    const Placed *emoji(std::string_view, int side);
    template <class Make> const Placed *bitmap(std::string key, Make make);

    Letters &letters;
    Choose choose;
    std::unique_ptr<Gpu> gpu;
    std::set<uint32_t> textures;
    ANativeWindow *target = nullptr;
    Sorted sorted[KINDS];
    Composed out;
    uint32_t clipCount = 0;
    std::vector<float> clipData;
    std::vector<uint8_t> glyphData; std::vector<uint32_t> glyphKeys;
    std::unordered_map<std::string, Bitmap> found;
    std::unordered_map<std::string, std::vector<std::string>> wrapped;
    Atlas masks, colors; int most = 0, biggest = 0;
    uint64_t losses = 0;
    bool doored = false, dropped = false;
    int w = 0, h = 0;
    /// The quads not drawn in one call with their neighbors: holes, gradients that blur what lies behind them, and those
    /// with a `plain` inside worth a program.
    enum class Why : uint8_t { Hole, Blurs, Plain };
    struct Apart { uint32_t at; Why why; Box plain; };
    std::vector<Apart> apart;
    uint32_t hidesKey = 0; float hidesY = 0;
};
