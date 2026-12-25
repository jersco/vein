#include "headless.h"
#include <EGL/egl.h>
#include <EGL/eglext.h>

namespace {
class Headless final : public Gl {
public:
    bool ready() const override { return context != EGL_NO_CONTEXT; }
    Window window(ANativeWindow *) override {
        if (ready()) return Window::Kept;
        const EGLDisplay display = eglGetPlatformDisplay(EGL_PLATFORM_SURFACELESS_MESA, EGL_DEFAULT_DISPLAY, nullptr);
        eglInitialize(display, nullptr, nullptr);
        eglBindAPI(EGL_OPENGL_ES_API);
        const EGLint wants[] = { EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_SURFACE_TYPE, EGL_PBUFFER_BIT, EGL_NONE };
        EGLConfig config;
        EGLint n = 0;
        const EGLint version[] = { EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE };
        if (eglChooseConfig(display, wants, &config, 1, &n) && n) context = eglCreateContext(display, config, EGL_NO_CONTEXT, version);
        if (context == EGL_NO_CONTEXT || !eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, context)) { say(true, "no OpenGL ES 3 here: %x", eglGetError()); context = EGL_NO_CONTEXT; return Window::Failed; }
        setup();
        return Window::Fresh;
    }
    Shown present(const Composed &) override { return Shown::No; }
private:
    EGLContext context = EGL_NO_CONTEXT;
};
}

std::unique_ptr<Gpu> headlessGl() { return std::make_unique<Headless>(); }
