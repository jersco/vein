// How the instances of each kind lie in memory, in the order their shaders name the attributes. Both backends read this.
#pragma once
#include "gpu.h"

/// `count` numbers of a type at this many bytes into an instance. A count of 0 ends a kind's list.
struct Part { uint8_t count; enum Type : uint8_t { FLOAT, HALF, UINT } type; uint8_t offset; };
constexpr Part LAYOUT[KINDS][9] = {
    { { 4, Part::FLOAT, 0 }, { 4, Part::FLOAT, 16 }, { 2, Part::UINT, 32 }, { 4, Part::HALF, 40 }, { 4, Part::HALF, 48 }, { 4, Part::HALF, 56 }, { 4, Part::HALF, 64 }, { 4, Part::HALF, 72 } },
    { { 4, Part::FLOAT, 0 }, { 2, Part::FLOAT, 16 }, { 4, Part::HALF, 24 }, { 4, Part::HALF, 32 }, { 4, Part::HALF, 40 }, { 4, Part::UINT, 48 } },
    { { 4, Part::FLOAT, 0 }, { 4, Part::FLOAT, 16 }, { 4, Part::FLOAT, 32 }, { 4, Part::HALF, 48 }, { 2, Part::UINT, 56 } },
    { { 4, Part::FLOAT, 0 }, { 4, Part::FLOAT, 16 }, { 4, Part::HALF, 32 }, { 4, Part::HALF, 40 }, { 4, Part::UINT, 48 } },
    { { 4, Part::FLOAT, 0 }, { 4, Part::FLOAT, 16 }, { 4, Part::FLOAT, 32 }, { 4, Part::UINT, 48 } },
};
/// The shader of each kind.
constexpr const char *KIND_NAMES[KINDS] = { "quad", "triangle", "image", "stroke", "glyph" };
