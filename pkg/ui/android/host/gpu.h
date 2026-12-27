// The one seam of Android's painting: what the Painter asks of a graphics API. gl.cpp is the backend for OpenGL ES.
//
// Everything about a frame that is not the graphics API, such as where a line breaks, what its clip is and which instance
// is drawn before which, is above this seam and written once. A backend keeps textures and draws what it is told.
#pragma once
#include <cstdint>
#include <vector>

struct ANativeWindow;

/// A drawing of a line, a symbol or an emoji, in the memory of one of Android's bitmaps until `done`.
struct Drawn { int w = 0, h = 0, left = 0, up = 0; bool color = false; const uint8_t *pixels = nullptr; int stride = 0; };

/// What an instance is, in the order a band is painted. An instance of each is read by the shader of that name.
enum Kind : uint8_t { QUADS, TRIANGLES, IMAGES, STROKES, GLYPHS, KINDS };
constexpr uint32_t STRIDE[KINDS] = { 80, 64, 64, 64, 64 };  // bytes, as pkg/ui/mac/ui_types.h lays them out

/// The two textures bitmaps are kept in: one byte a pixel for letters and symbols, four for what has its own colors.
enum Sheet : int { MASKS, COLORS };

/// Pixels from the top left, up to but not with `x1` and `y1`.
struct Box { int x0, y0, x1, y1; };

/// Instances `[first, first + count)` of a kind, in one call.
struct Draw {
    Kind kind;
    bool hole;         // Takes the color away under it and leaves a hole, for a view of Android's behind.
    bool plain;        // QUADS with nothing to work out in `only`: the program `inside`, not the kind's own.
    uint32_t first, count;
    uint32_t picture;  // IMAGES: the slot they show, or with `door` which of the frame's doors
    Box only;          // Nothing is painted outside it.
    bool door = false; // IMAGES: one instance that stands for a door, painted in its place.
    bool soft = false; // QUADS: one gradient that blurs what lies behind it, where the backend can.
};

/// A frame ready to be painted. The memory is the Painter's and Blood's, good until the next frame.
struct Composed {
    int w = 0, h = 0;                           // pixels
    float width = 0, height = 0, scale = 1;     // points, and pixels to a point
    struct Instances { const uint8_t *data; uint32_t count; } of[KINDS]{};
    const float *clips = nullptr;               // 8 floats each: the rectangle, then its corners
    uint32_t clipCount = 0;
    std::vector<Draw> draws;                    // in order
};

struct Gpu {
    virtual ~Gpu() = default;

    /// Where to draw, or null when that goes. `Fresh`: nothing it was given before is left, neither sheets nor pictures.
    enum class Window { Kept, Fresh, Failed };
    virtual Window window(ANativeWindow *) = 0;
    /// Whether `present` has somewhere to go.
    virtual bool ready() const = 0;
    /// The longest side a texture may have here.
    virtual int most() const = 0;

    /// A new, empty sheet of this many pixels square.
    virtual void sheet(Sheet, int side) = 0;
    virtual void upload(Sheet, int x, int y, const Drawn &) = 0;
    /// What `View.door` needs, as `ui.engine.Decl.door_calls` gives it. False where this backend paints no doors.
    virtual bool door(uint32_t, uint64_t, const uint8_t *, size_t) { return false; }
    /// Straight RGBA in sRGB. Null empties the slot.
    virtual void picture(uint32_t slot, const uint8_t *rgba, int w, int h) = 0;
    /// A texture for a camera or a video decoder to fill. 0 when there is none to give.
    virtual uint32_t texture() = 0;
    virtual void untexture(uint32_t) = 0;
    /// Its newest frame, turned upright by `matrix`, becomes the picture in the slot.
    virtual void take(uint32_t slot, uint32_t texture, const float matrix[16], int w, int h) = 0;

    /// `Again`: the frame did not get there and everything was lost. Give it the sheets and the same frame once more.
    /// `Gone`: this one cannot paint here any more. Take another.
    enum class Shown { Yes, No, Again, Gone };
    virtual Shown present(const Composed &) = 0;
#ifndef __ANDROID__
    /// The same frame into memory: RGBA multiplied with its alpha, top row first. For the tests that compare two
    /// backends, which are not run on a phone.
    virtual bool read(const Composed &, std::vector<uint8_t> &) = 0;
#endif
};

/// Says what went wrong, in the phone's log.
void say(bool error, const char *format, ...) __attribute__((format(printf, 2, 3)));
