// Between Blood's code, the renderer and Kotlin. Everything runs on Android's main thread.
#include "render.h"
#include "../../ios/BloodState.h"
#include <EGL/egl.h>
#include <android/bitmap.h>
#include <android/log.h>
#include <android/native_window_jni.h>
#include <cmath>
#include <cstring>
#include <ctime>
#include <dlfcn.h>
#include <jni.h>

namespace {
#define FAIL(...) __android_log_print(ANDROID_LOG_ERROR, "Blood", __VA_ARGS__)

/// The app's code, which `vein dev` can swap while it runs.
struct Code {
    uint64_t (*open)(const uint8_t *, size_t);
    void (*close)(uint64_t);
    uint64_t (*event)(uint64_t, uint32_t, uint32_t, int32_t, int32_t, uint64_t, bool, const uint8_t *, size_t);
    uint64_t (*snapshot)(uint64_t, uint8_t *, size_t);
    int32_t (*trap)();
    const char *(*trapWords)();
    // Only in code that `vein dev` builds.
    uint32_t (*adopt)(uint64_t);
    size_t (*state)(BloodPart *);
} code;

JavaVM *vm;
jclass host;  // blood.Host
jmethodID onMetrics, onMeasure, onWrap, onCut, onInk, onLine, onSymbol, onEmoji, onCall, onNodes, onCursor, onAnnounce;
JNIEnv *env() { JNIEnv *e = nullptr; vm->GetEnv((void **)&e, JNI_VERSION_1_6); return e; }

struct Bytes {  // a jbyteArray for the time of a call
    JNIEnv *e; jbyteArray a;
    Bytes(JNIEnv *e, const void *p, size_t n) : e(e), a(e->NewByteArray((jsize)n)) { e->SetByteArrayRegion(a, 0, (jsize)n, (const jbyte *)p); }
    Bytes(JNIEnv *e, std::string_view s) : Bytes(e, s.data(), s.size()) {}
    ~Bytes() { e->DeleteLocalRef(a); }
};
std::string words(JNIEnv *e, jbyteArray a) {
    if (!a) return {};
    std::string s((size_t)e->GetArrayLength(a), 0);
    e->GetByteArrayRegion(a, 0, (jsize)s.size(), (jbyte *)s.data());
    return s;
}

struct Kotlin final : Letters {
    jobject bitmap = nullptr;  // the one locked for a drawing
    std::array<float, 4> metrics(uint32_t face) override {
        auto e = env();
        auto a = (jfloatArray)e->CallStaticObjectMethod(host, onMetrics, (jint)face);
        std::array<float, 4> m{};
        if (a) { e->GetFloatArrayRegion(a, 0, 4, m.data()); e->DeleteLocalRef(a); }
        return m;
    }
    float measure(uint32_t face, float size, std::string_view s) override { auto e = env(); return e->CallStaticFloatMethod(host, onMeasure, (jint)face, (jfloat)size, Bytes(e, s).a); }
    std::vector<std::string> wrap(uint32_t face, float size, std::string_view s, float room) override {
        auto e = env();
        auto a = (jbyteArray)e->CallStaticObjectMethod(host, onWrap, (jint)face, (jfloat)size, Bytes(e, s).a, (jfloat)room);
        const std::string all = words(e, a);
        e->DeleteLocalRef(a);
        std::vector<std::string> lines;
        for (size_t i = 0;;) { const size_t n = all.find('\n', i); lines.push_back(all.substr(i, n - i)); if (n == std::string::npos) break; i = n + 1; }
        return lines;
    }
    std::string cut(uint32_t face, float size, std::string_view s, float room) override {
        auto e = env();
        auto a = (jbyteArray)e->CallStaticObjectMethod(host, onCut, (jint)face, (jfloat)size, Bytes(e, s).a, (jfloat)room);
        std::string out = words(e, a);
        e->DeleteLocalRef(a);
        return out;
    }
    std::array<float, 2> ink(uint32_t face, float size, std::string_view s) override {
        auto e = env();
        auto a = (jfloatArray)e->CallStaticObjectMethod(host, onInk, (jint)face, (jfloat)size, Bytes(e, s).a);
        std::array<float, 2> m{};
        if (a) { e->GetFloatArrayRegion(a, 0, 2, m.data()); e->DeleteLocalRef(a); }
        return m;
    }
    /// `drawn` is a Bitmap, or null when there is nothing to see. `Host.size` holds its measures.
    bool lock(JNIEnv *e, jobject drawn, Drawn &out) {
        if (!drawn) return false;
        static jfieldID size = e->GetStaticFieldID(host, "size", "[I");
        auto a = (jintArray)e->GetStaticObjectField(host, size);
        jint m[5];
        e->GetIntArrayRegion(a, 0, 5, m);
        e->DeleteLocalRef(a);
        AndroidBitmapInfo info;
        void *pixels = nullptr;
        if (AndroidBitmap_getInfo(e, drawn, &info) || AndroidBitmap_lockPixels(e, drawn, &pixels)) { e->DeleteLocalRef(drawn); return false; }
        out = { m[0], m[1], m[2], m[3], m[4] != 0, (const uint8_t *)pixels, (int)info.stride };
        bitmap = drawn;
        return true;
    }
    bool line(uint32_t face, float size, std::string_view s, float scale, uint32_t rgb, Drawn &out) override { auto e = env(); return lock(e, e->CallStaticObjectMethod(host, onLine, (jint)face, (jfloat)size, Bytes(e, s).a, (jfloat)scale, (jint)rgb), out); }
    bool symbol(std::string_view s, int weight, float size, int w, int h, float scale, Drawn &out) override { auto e = env(); return lock(e, e->CallStaticObjectMethod(host, onSymbol, Bytes(e, s).a, (jint)weight, (jfloat)size, (jint)w, (jint)h, (jfloat)scale), out); }
    bool emoji(std::string_view s, int side, Drawn &out) override { auto e = env(); return lock(e, e->CallStaticObjectMethod(host, onEmoji, Bytes(e, s).a, (jint)side), out); }
    void done(const Drawn &) override { auto e = env(); AndroidBitmap_unlockPixels(e, bitmap); e->DeleteLocalRef(bitmap); bitmap = nullptr; }
} letters;

Renderer renderer(letters);
EGLDisplay display = EGL_NO_DISPLAY;
EGLContext context = EGL_NO_CONTEXT;
EGLSurface surface = EGL_NO_SURFACE;
EGLConfig config;
ANativeWindow *window;
double drawing;   // milliseconds the event under way spent on drawing
bool presented;
int ground = -1;  // what fills the screen, for the system's bars

double now() { timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec * 1e3 + (double)t.tv_nsec / 1e6; }

bool start() {
    if (context != EGL_NO_CONTEXT) return true;
    display = eglGetDisplay(EGL_DEFAULT_DISPLAY);
    eglInitialize(display, nullptr, nullptr);
    const EGLint wants[] = { EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_SURFACE_TYPE, EGL_WINDOW_BIT, EGL_RED_SIZE, 8, EGL_GREEN_SIZE, 8, EGL_BLUE_SIZE, 8, EGL_ALPHA_SIZE, 8, EGL_NONE };
    EGLint n = 0;
    if (!eglChooseConfig(display, wants, &config, 1, &n) || !n) { FAIL("no OpenGL ES 3 here"); return false; }
    const EGLint version[] = { EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE };
    context = eglCreateContext(display, config, EGL_NO_CONTEXT, version);
    return context != EGL_NO_CONTEXT;
}
/// A new GPU context, after Android took the old one away.
bool restart() {
    eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
    if (surface != EGL_NO_SURFACE) eglDestroySurface(display, surface);
    eglDestroyContext(display, context);
    context = EGL_NO_CONTEXT;
    if (!start()) return false;
    surface = eglCreateWindowSurface(display, config, window, nullptr);
    if (!eglMakeCurrent(display, surface, surface, context)) return false;
    renderer.setup();
    return true;
}
}

// MARK: What Blood calls

extern "C" {
#define SEEN __attribute__((visibility("default")))
SEEN float blood_ui_measure_text(uint64_t, const uint8_t *p, uint64_t n, float size, uint64_t face, const uint8_t *, uint64_t) { return n ? letters.width((uint32_t)face, size, { (const char *)p, n }) : 0; }
SEEN uint64_t blood_ui_font_metrics(uint64_t, float size, uint64_t face, float *out, uint64_t room) {
    if (!out || room < 4) return 0;
    const auto &m = letters.of((uint32_t)face);
    for (int i = 0; i < 4; i++) out[i] = m[(size_t)i] * size;
    return 4;
}
SEEN uint64_t blood_ui_toggle_fullscreen(uint64_t) { return 0; }
SEEN uint64_t blood_ui_present_frame(uint64_t, const uint8_t *quads, uint64_t nq, const uint8_t *tris, uint64_t nt, const uint8_t *icons, uint64_t ni, const uint8_t *runs, uint64_t nr, const uint8_t *text, uint64_t nb,
                                     const uint8_t *strokes, uint64_t ns, const uint8_t *images, uint64_t nm, const uint8_t *clips, uint64_t nc, uint64_t, uint64_t) {
    if (surface == EGL_NO_SURFACE) return 1;
    const double began = now();
    if (nq) {
        float at[4]; uint16_t half[4];
        memcpy(at, quads, 16);
        memcpy(half, quads + 56, 8);
        if (half[3] == 0x3C00 && at[2] >= renderer.width - 1 && at[3] >= renderer.height - 1) {
            ground = 0;
            for (int i = 0; i < 3; i++) {
                const int e = half[i] >> 10 & 31, m = half[i] & 1023;
                const float l = std::fmin(1.f, e ? std::ldexp(1 + (float)m / 1024, e - 15) : std::ldexp((float)m, -24));
                ground = ground << 8 | (int)std::lround(255 * l);
            }
        }
    }
    renderer.present({ quads, nq, tris, nt, icons, ni, runs, nr, text, nb, strokes, ns, images, nm, clips, nc });
    drawing += now() - began;
    if (!eglSwapBuffers(display, surface) && eglGetError() == EGL_CONTEXT_LOST) restart();
    presented = true;
    return 1;
}
SEEN uint64_t blood_ui_a11y_update(uint64_t, const uint8_t *nodes, uint64_t n, const uint64_t *, uint64_t, const uint8_t *text, uint64_t size, uint64_t, uint64_t) {
    auto e = env();
    static uint8_t nothing[8];
    jobject a = e->NewDirectByteBuffer((void *)(n ? nodes : nothing), (jlong)n * 64), b = e->NewDirectByteBuffer((void *)(size ? text : nothing), (jlong)size);
    e->CallStaticVoidMethod(host, onNodes, a, b);
    e->DeleteLocalRef(a);
    e->DeleteLocalRef(b);
    return 1;
}
SEEN uint64_t blood_ui_a11y_announce(uint64_t, const uint8_t *p, uint64_t n, uint64_t kind) { if (kind == 2) { __android_log_print(ANDROID_LOG_WARN, "Blood", "%.*s", (int)n, (const char *)p); return 1; } auto e = env(); if (p && n) e->CallStaticVoidMethod(host, onAnnounce, Bytes(e, p, n).a); return 1; }
SEEN uint64_t blood_ui_set_ime_cursor(uint64_t, const uint8_t *c, uint64_t n) {
    if (n != 1 || !c) return 0;
    uint32_t s[2];
    memcpy(s, c + 16, 8);
    env()->CallStaticVoidMethod(host, onCursor, (jint)s[0], (jint)s[1]);
    return 1;
}
SEEN void blood_native_call(uint64_t, uint64_t id, const uint8_t *name, size_t n, const uint8_t *args, size_t size) { auto e = env(); e->CallStaticVoidMethod(host, onCall, (jlong)id, Bytes(e, name, n).a, Bytes(e, args, size).a); }
SEEN double blood_native_now() { timespec t; clock_gettime(CLOCK_REALTIME, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
// Blood's own drawing is above the window, so nothing of Android's can lie on it.
SEEN uint32_t blood_native_over() { return 2; }
SEEN double blood_native_zone() { time_t t = time(nullptr); tm l; localtime_r(&t, &l); return (double)l.tm_gmtoff; }
}

// MARK: What Kotlin calls

#define JAVA(kind, name) extern "C" SEEN JNIEXPORT kind JNICALL Java_blood_Host_##name

extern "C" SEEN jint JNI_OnLoad(JavaVM *v, void *) {
    vm = v;
    auto e = env();
    host = (jclass)e->NewGlobalRef(e->FindClass("blood/Host"));
    auto at = [&](const char *name, const char *kind) { return e->GetStaticMethodID(host, name, kind); };
    onMetrics = at("metrics", "(I)[F"); onMeasure = at("measure", "(IF[B)F"); onWrap = at("wrap", "(IF[BF)[B"); onCut = at("cut", "(IF[BF)[B"); onInk = at("ink", "(IF[B)[F");
    onLine = at("line", "(IF[BFI)Landroid/graphics/Bitmap;"); onSymbol = at("symbol", "([BIFIIF)Landroid/graphics/Bitmap;"); onEmoji = at("emoji", "([BI)Landroid/graphics/Bitmap;");
    onCall = at("called", "(J[B[B)V"); onNodes = at("nodes", "(Ljava/nio/ByteBuffer;Ljava/nio/ByteBuffer;)V"); onCursor = at("cursor", "(II)V"); onAnnounce = at("announce", "([B)V");
    return JNI_VERSION_1_6;
}

/// Loads a library with the app's code, on any thread. 0 when that fails, and `trouble` says why.
std::string trouble;
JAVA(jlong, fetch)(JNIEnv *e, jclass, jstring path) {
    const char *p = e->GetStringUTFChars(path, nullptr);
    // It is never unloaded: text and tables in the running app may still point into it.
    void *lib = dlopen(p, RTLD_NOW | RTLD_LOCAL);
    e->ReleaseStringUTFChars(path, p);
    if (!lib) { trouble = dlerror(); return 0; }
    auto c = new Code{};
    c->open = (decltype(c->open))dlsym(lib, "blood_ios_open");
    c->close = (decltype(c->close))dlsym(lib, "blood_ios_close");
    c->event = (decltype(c->event))dlsym(lib, "blood_ios_event");
    c->snapshot = (decltype(c->snapshot))dlsym(lib, "blood_ios_snapshot");
    c->adopt = (decltype(c->adopt))dlsym(lib, "blood_ios_adopt");
    c->trap = (decltype(c->trap))dlsym(lib, "blood_last_trap_code");
    c->trapWords = (decltype(c->trapWords))dlsym(lib, "blood_last_trap_msg");
    c->state = (decltype(c->state))dlsym(lib, "blood_hot_state");
    if (!c->open || !c->close || !c->event || !c->snapshot) { trouble = "this is not a Blood app"; delete c; return 0; }
    return (jlong)c;
}
JAVA(jstring, trouble)(JNIEnv *e, jclass) { return e->NewStringUTF(trouble.c_str()); }
/// Runs the code from `fetch` from now on.
JAVA(void, use)(JNIEnv *, jclass, jlong next) { code = *(Code *)next; }
/// The same, while the app is open. 2: it goes on where it was. 1: its data does. 0: it has to be opened again from a snapshot.
JAVA(jint, swap)(JNIEnv *, jclass, jlong handle, jlong to) {
    const Code next = *(Code *)to;
    if (!code.state || !next.state || !next.adopt) return 0;
    blood_exchange(code.state, next.state);
    const uint32_t kept = next.adopt((uint64_t)handle);
    // The app's fields changed shape: the old code has to save it.
    if (!kept) { blood_exchange(code.state, next.state); return 0; }
    code = next;
    return (jint)kept;
}
JAVA(jlong, open)(JNIEnv *e, jclass, jbyteArray saved) { const std::string s = words(e, saved); return (jlong)code.open((const uint8_t *)s.data(), s.size()); }
JAVA(void, close)(JNIEnv *, jclass, jlong handle) { code.close((uint64_t)handle); }
JAVA(jlong, event)(JNIEnv *e, jclass, jlong handle, jint kind, jint mods, jint a, jint b, jlong t, jboolean reduce, jbyteArray data) {
    const std::string s = words(e, data);
    drawing = 0;
    presented = false;
    return (jlong)code.event((uint64_t)handle, (uint32_t)kind, (uint32_t)mods, a, b, (uint64_t)t, reduce, (const uint8_t *)s.data(), s.size());
}
JAVA(jstring, trap)(JNIEnv *e, jclass) { return code.trap && code.trap() ? e->NewStringUTF(code.trapWords ? code.trapWords() : "unknown") : nullptr; }
JAVA(jbyteArray, snapshot)(JNIEnv *e, jclass, jlong handle) {
    std::vector<uint8_t> data(8192);
    uint64_t n = code.snapshot((uint64_t)handle, data.data(), data.size());
    if (n > data.size()) { data.resize(n); n = code.snapshot((uint64_t)handle, data.data(), data.size()); }
    if (n > data.size() || (!n && code.trap && code.trap())) return nullptr;
    auto a = e->NewByteArray((jsize)n);
    e->SetByteArrayRegion(a, 0, (jsize)n, (const jbyte *)data.data());
    return a;
}

/// The place to draw, or null when it goes. True when the pictures have to be loaded again.
JAVA(jboolean, surface)(JNIEnv *e, jclass, jobject to) {
    if (surface != EGL_NO_SURFACE) { eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT); eglDestroySurface(display, surface); surface = EGL_NO_SURFACE; }
    if (window) { ANativeWindow_release(window); window = nullptr; }
    if (!to) return false;
    const bool fresh = context == EGL_NO_CONTEXT;
    if (!start()) return false;
    window = ANativeWindow_fromSurface(e, to);
    surface = eglCreateWindowSurface(display, config, window, nullptr);
    if (!eglMakeCurrent(display, surface, surface, context)) { if (!restart()) FAIL("cannot draw: %x", eglGetError()); return true; }
    if (fresh) renderer.setup();
    return fresh;
}
JAVA(void, resize)(JNIEnv *, jclass, jint w, jint h, jfloat scale) { renderer.resize(w, h, scale); }
JAVA(void, night)(JNIEnv *, jclass, jboolean on) { renderer.night = on; }
JAVA(void, forgetText)(JNIEnv *, jclass) { letters.forget(); if (surface != EGL_NO_SURFACE) renderer.clearText(); }
JAVA(jboolean, presented)(JNIEnv *, jclass) { return presented; }
JAVA(jdouble, drawing)(JNIEnv *, jclass) { return drawing; }
JAVA(jint, ground)(JNIEnv *, jclass) { return ground; }
/// What is behind each piece of glass, when that changed.
JAVA(jbyteArray, glass)(JNIEnv *e, jclass) {
    if (surface == EGL_NO_SURFACE || !renderer.settle()) return nullptr;
    auto a = e->NewByteArray(64);
    e->SetByteArrayRegion(a, 0, 64, (const jbyte *)renderer.glasses);
    return a;
}
/// A bitmap with straight alpha, or null to empty the slot.
JAVA(jboolean, picture)(JNIEnv *e, jclass, jint slot, jobject bitmap) {
    if (surface == EGL_NO_SURFACE) return false;
    if (!bitmap) { renderer.picture((uint32_t)slot, nullptr, 0, 0); return true; }
    AndroidBitmapInfo info;
    void *pixels = nullptr;
    if (AndroidBitmap_getInfo(e, bitmap, &info) || info.format != ANDROID_BITMAP_FORMAT_RGBA_8888 || AndroidBitmap_lockPixels(e, bitmap, &pixels)) return false;
    renderer.picture((uint32_t)slot, (const uint8_t *)pixels, (int)info.width, (int)info.height);
    AndroidBitmap_unlockPixels(e, bitmap);
    return true;
}
/// What Android drew, whose colors are multiplied with its alpha.
JAVA(jboolean, copy)(JNIEnv *e, jclass, jint slot, jobject bitmap) {
    if (surface == EGL_NO_SURFACE) return false;
    AndroidBitmapInfo info;
    void *pixels = nullptr;
    if (AndroidBitmap_getInfo(e, bitmap, &info) || info.format != ANDROID_BITMAP_FORMAT_RGBA_8888 || AndroidBitmap_lockPixels(e, bitmap, &pixels)) return false;
    std::vector<uint8_t> plain((size_t)info.width * info.height * 4);
    // Clear pixels take the color beside them: black ones would darken the edges of letters.
    uint8_t ink[3] = {};
    for (uint32_t y = 0, found = 0; y < info.height && !found; y++) {
        const uint8_t *from = (const uint8_t *)pixels + (size_t)y * info.stride;
        for (uint32_t x = 0; x < info.width * 4 && !found; x += 4) if (from[x + 3] > 127) { found = 1; for (int k = 0; k < 3; k++) ink[k] = (uint8_t)std::min(255u, from[x + k] * 255u / from[x + 3]); }
    }
    for (uint32_t y = 0; y < info.height; y++) {
        const uint8_t *from = (const uint8_t *)pixels + (size_t)y * info.stride;
        uint8_t *to = plain.data() + (size_t)y * info.width * 4;
        for (uint32_t x = 0; x < info.width * 4; x += 4) {
            const uint32_t a = from[x + 3];
            if (!a) { memcpy(to + x, ink, 3); continue; }
            for (int k = 0; k < 3; k++) to[x + k] = (uint8_t)std::min(255u, (from[x + k] * 255u + a / 2) / a);
            if (a > 127) memcpy(ink, to + x, 3);
            to[x + 3] = (uint8_t)a;
        }
    }
    AndroidBitmap_unlockPixels(e, bitmap);
    renderer.picture((uint32_t)slot, plain.data(), (int)info.width, (int)info.height);
    return true;
}
/// A texture for a camera or a video decoder to fill.
JAVA(jint, texture)(JNIEnv *, jclass) { if (surface == EGL_NO_SURFACE) return 0; GLuint t; glGenTextures(1, &t); return (jint)t; }
JAVA(void, untexture)(JNIEnv *, jclass, jint t) { auto x = (GLuint)t; if (surface != EGL_NO_SURFACE) glDeleteTextures(1, &x); }
/// Its newest frame, turned upright by `matrix`, becomes the picture in the slot.
JAVA(void, take)(JNIEnv *e, jclass, jint slot, jint texture, jfloatArray matrix, jint w, jint h) {
    if (surface == EGL_NO_SURFACE) return;
    float m[16];
    e->GetFloatArrayRegion(matrix, 0, 16, m);
    renderer.take((uint32_t)slot, (GLuint)texture, m, w, h);
}
