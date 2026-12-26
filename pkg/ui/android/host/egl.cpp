#include "egl.h"
#include "gl.h"
#include <EGL/egl.h>
#include <android/native_window.h>

namespace {
class Egl final : public Gl {
public:
    ~Egl() override {
        window(nullptr);
        if (context != EGL_NO_CONTEXT) eglDestroyContext(display, context);
    }

    bool ready() const override { return surface != EGL_NO_SURFACE; }

    Window window(ANativeWindow *to) override {
        if (surface != EGL_NO_SURFACE) { eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT); eglDestroySurface(display, surface); surface = EGL_NO_SURFACE; }
        if (at) { ANativeWindow_release(at); at = nullptr; }
        if (!to) return Window::Kept;
        const bool fresh = context == EGL_NO_CONTEXT;
        if (!start()) return Window::Failed;
        ANativeWindow_acquire(to);
        at = to;
        surface = eglCreateWindowSurface(display, config, at, nullptr);
        if (!eglMakeCurrent(display, surface, surface, context)) return restart() ? Window::Fresh : Window::Failed;
        if (fresh) setup();
        return fresh ? Window::Fresh : Window::Kept;
    }

    Shown present(const Composed &c) override {
        paint(c, 0);
        if (eglSwapBuffers(display, surface)) return Shown::Yes;
        return eglGetError() == EGL_CONTEXT_LOST && restart() ? Shown::Again : Shown::No;
    }

private:
    bool start() {
        if (context != EGL_NO_CONTEXT) return true;
        display = eglGetDisplay(EGL_DEFAULT_DISPLAY);
        eglInitialize(display, nullptr, nullptr);
        const EGLint wants[] = { EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_SURFACE_TYPE, EGL_WINDOW_BIT, EGL_RED_SIZE, 8, EGL_GREEN_SIZE, 8, EGL_BLUE_SIZE, 8, EGL_ALPHA_SIZE, 8, EGL_NONE };
        EGLint n = 0;
        if (!eglChooseConfig(display, wants, &config, 1, &n) || !n) { say(true, "no OpenGL ES 3 here"); return false; }
        const EGLint version[] = { EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE };
        context = eglCreateContext(display, config, EGL_NO_CONTEXT, version);
        return context != EGL_NO_CONTEXT;
    }
    /// A new GPU context, after Android took the old one away.
    bool restart() {
        eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
        if (surface != EGL_NO_SURFACE) eglDestroySurface(display, surface);
        surface = EGL_NO_SURFACE;
        eglDestroyContext(display, context);
        context = EGL_NO_CONTEXT;
        if (!start()) return false;
        surface = eglCreateWindowSurface(display, config, at, nullptr);
        if (!eglMakeCurrent(display, surface, surface, context)) { say(true, "cannot draw: %x", eglGetError()); return false; }
        setup();
        return true;
    }

    EGLDisplay display = EGL_NO_DISPLAY;
    EGLContext context = EGL_NO_CONTEXT;
    EGLSurface surface = EGL_NO_SURFACE;
    EGLConfig config;
    ANativeWindow *at = nullptr;
};
}

std::unique_ptr<Gpu> openGl() { return std::make_unique<Egl>(); }
