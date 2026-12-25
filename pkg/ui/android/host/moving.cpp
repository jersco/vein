#include "moving.h"
#include "gl.h"
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES2/gl2ext.h>
#include <android/hardware_buffer.h>
#include <unordered_map>

namespace {
constexpr int TURNS = 4;  // one read by each of two frames in flight, one shown and not yet drawn, and one to write
struct Frame { AHardwareBuffer *buffer = nullptr; EGLImageKHR image = EGL_NO_IMAGE_KHR; GLuint texture = 0, framebuffer = 0; };
struct Slot { Frame frames[TURNS]; int w = 0, h = 0, next = 0; };
}

struct Moving::State {
    EGLDisplay display = EGL_NO_DISPLAY;
    EGLContext context = EGL_NO_CONTEXT;
    EGLSurface surface = EGL_NO_SURFACE;
    PFNEGLGETNATIVECLIENTBUFFERANDROIDPROC buffer_of = nullptr;
    PFNEGLCREATEIMAGEKHRPROC image_of = nullptr;
    PFNEGLDESTROYIMAGEKHRPROC forget_image = nullptr;
    PFNGLEGLIMAGETARGETTEXTURE2DOESPROC fill = nullptr;
    GLuint copier = 0, empty = 0;
    std::unordered_map<uint32_t, Slot> slots;

    bool current() {
        if (context != EGL_NO_CONTEXT) return eglMakeCurrent(display, surface, surface, context);
        display = eglGetDisplay(EGL_DEFAULT_DISPLAY);
        eglInitialize(display, nullptr, nullptr);
        const EGLint wants[] = { EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_SURFACE_TYPE, EGL_PBUFFER_BIT, EGL_NONE };
        const EGLint version[] = { EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE }, small[] = { EGL_WIDTH, 1, EGL_HEIGHT, 1, EGL_NONE };
        EGLConfig config;
        EGLint n = 0;
        buffer_of = (PFNEGLGETNATIVECLIENTBUFFERANDROIDPROC)eglGetProcAddress("eglGetNativeClientBufferANDROID");
        image_of = (PFNEGLCREATEIMAGEKHRPROC)eglGetProcAddress("eglCreateImageKHR");
        forget_image = (PFNEGLDESTROYIMAGEKHRPROC)eglGetProcAddress("eglDestroyImageKHR");
        fill = (PFNGLEGLIMAGETARGETTEXTURE2DOESPROC)eglGetProcAddress("glEGLImageTargetTexture2DOES");
        if (!buffer_of || !image_of || !forget_image || !fill || !eglChooseConfig(display, wants, &config, 1, &n) || !n) return false;
        context = eglCreateContext(display, config, EGL_NO_CONTEXT, version);
        surface = eglCreatePbufferSurface(display, config, small);
        if (!eglMakeCurrent(display, surface, surface, context)) return false;
        glGenVertexArrays(1, &empty);
        return true;
    }
    void drop(Slot &s) {
        for (Frame &f : s.frames) {
            if (f.framebuffer) glDeleteFramebuffers(1, &f.framebuffer);
            if (f.texture) glDeleteTextures(1, &f.texture);
            if (f.image != EGL_NO_IMAGE_KHR) forget_image(display, f.image);
            if (f.buffer) AHardwareBuffer_release(f.buffer);  // Whoever imported it keeps it until they are done.
            f = {};
        }
        s.w = s.h = 0;
    }
    bool make(Frame &f, int w, int h) {
        const AHardwareBuffer_Desc wanted{ (uint32_t)w, (uint32_t)h, 1, AHARDWAREBUFFER_FORMAT_R8G8B8A8_UNORM,
                                           AHARDWAREBUFFER_USAGE_GPU_SAMPLED_IMAGE | AHARDWAREBUFFER_USAGE_GPU_COLOR_OUTPUT, 0, 0, 0 };
        if (AHardwareBuffer_allocate(&wanted, &f.buffer)) return false;
        f.image = image_of(display, EGL_NO_CONTEXT, EGL_NATIVE_BUFFER_ANDROID, buffer_of(f.buffer), nullptr);
        if (f.image == EGL_NO_IMAGE_KHR) return false;
        glGenTextures(1, &f.texture);
        glBindTexture(GL_TEXTURE_2D, f.texture);
        fill(GL_TEXTURE_2D, f.image);
        glGenFramebuffers(1, &f.framebuffer);
        glBindFramebuffer(GL_FRAMEBUFFER, f.framebuffer);
        glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, f.texture, 0);
        return glCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE;
    }
};

Moving::Moving() : state(std::make_unique<State>()) {}
Moving::~Moving() {
    State &s = *state;
    if (s.context == EGL_NO_CONTEXT) return;
    if (s.current()) for (auto &[slot, held] : s.slots) s.drop(held);
    eglMakeCurrent(s.display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
    eglDestroySurface(s.display, s.surface);
    eglDestroyContext(s.display, s.context);
}
uint32_t Moving::texture() {
    if (!state->current()) { say(true, "moving pictures cannot be had here: %x", eglGetError()); return 0; }
    GLuint t;
    glGenTextures(1, &t);
    return t;
}
void Moving::untexture(uint32_t t) { auto x = (GLuint)t; if (state->context != EGL_NO_CONTEXT && state->current()) glDeleteTextures(1, &x); }
AHardwareBuffer *Moving::take(uint32_t slot, uint32_t external, const float matrix[16], int w, int h) {
    State &s = *state;
    if (!s.current()) return nullptr;
    Slot &held = s.slots[slot];
    if (held.w != w || held.h != h) {
        s.drop(held);
        for (Frame &f : held.frames) if (!s.make(f, w, h)) { s.drop(held); return nullptr; }
        held.w = w; held.h = h;
    }
    Frame &f = held.frames[held.next];
    held.next = (held.next + 1) % TURNS;
    glBindFramebuffer(GL_FRAMEBUFFER, f.framebuffer);
    copy_external(s.copier, s.empty, external, matrix, w, h);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    // Waited for here: Vulkan does not wait for what OpenGL has queued.
    glFinish();
    return f.buffer;
}
void Moving::forget(uint32_t slot) {
    auto i = state->slots.find(slot);
    if (i == state->slots.end()) return;
    if (state->current()) state->drop(i->second);
    state->slots.erase(i);
}
