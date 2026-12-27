// Camera and video frames for the Vulkan backend. Android hands them to an OpenGL texture, so a GL context with no window
// draws each one into a hardware buffer, which Vulkan reads. The pixels never pass through the processor.
#pragma once
#include <cstdint>
#include <memory>

struct AHardwareBuffer;

class Moving {
public:
    Moving();
    ~Moving();
    /// A texture for a camera or a video decoder to fill, current on this thread as they need it. 0 where it cannot be had.
    uint32_t texture();
    void untexture(uint32_t);
    /// Its newest frame, turned by `matrix`, drawn into a buffer and finished. The slot's four buffers take turns, so
    /// that what the chip still reads is not written over. Null where this phone cannot.
    AHardwareBuffer *take(uint32_t slot, uint32_t texture, const float matrix[16], int w, int h);
    void forget(uint32_t slot);

private:
    struct State;
    std::unique_ptr<State> state;
};
