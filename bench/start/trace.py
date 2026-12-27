"""Adds time stamps to Vein's Android host for one measurement of the start. Run in BloodApp; undo with git checkout."""


def edit(path, pairs):
    s = open(path).read()
    for old, new in pairs:
        assert s.count(old) == 1, (path, old, s.count(old))
        s = s.replace(old, new)
    open(path, "w").write(s)


H = "pkg/ui/ext/android/host/host.cpp"
R = "pkg/ui/android/host/render.cpp"

TRACE = """#include <ctime>
double trace_now() { timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec * 1e3 + (double)t.tv_nsec / 1e6; }
void trace(const char *what, const char *name, double v) { __android_log_print(ANDROID_LOG_INFO, "BloodTrace", "%s %s %.2f", what, name, v); }
int pipe_on = 0; double pipe_last = 0;
void pipe(const char *name) { if (!pipe_on) return; glFinish(); const double t = trace_now(); trace("pipe", name, t - pipe_last); pipe_last = t; }
double text_ms = 0, measure_ms = 0; int text_n = 0, measure_n = 0;
"""

edit(R, [
    ('#include <cstring>\n', '#include <cstring>\n' + TRACE),
    ("    if (draw(d)) {\n        b.there", "    const double t0 = trace_now();\n    const bool made = draw(d);\n    text_ms += trace_now() - t0; text_n++;\n    if (made) {\n        b.there"),
    ("    for (const auto &s : SHADERS) started.push_back(start(s.vertex, s.fragment));\n",
     """    trace("at", "setup-in", trace_now());
    for (const auto &s : SHADERS) {
        double t0 = trace_now();
        GLuint p = glCreateProgram();
        for (auto [kind, source] : { std::pair{ GL_VERTEX_SHADER, s.vertex }, std::pair{ GL_FRAGMENT_SHADER, s.fragment } }) {
            GLuint sh = glCreateShader(kind);
            glShaderSource(sh, 1, &source, nullptr);
            glCompileShader(sh);
            GLint done = 0;
            glGetShaderiv(sh, GL_COMPILE_STATUS, &done);
            glAttachShader(p, sh);
            glDeleteShader(sh);
        }
        const double t1 = trace_now();
        glLinkProgram(p);
        GLint linked = 0;
        glGetProgramiv(p, GL_LINK_STATUS, &linked);
        trace("compile", s.name, t1 - t0);
        trace("link", s.name, trace_now() - t1);
        started.push_back(p);
    }
    trace("at", "shaders", trace_now());
"""),
    ("    colors.make(std::min(2048, biggest), true);\n", "    colors.make(std::min(2048, biggest), true);\n    trace(\"at\", \"atlases\", trace_now());\n"),
])

edit(H, [
    ('#include <jni.h>\n', '#include <jni.h>\n#include <GLES3/gl3.h>\nvoid trace(const char *what, const char *name, double v);\ndouble trace_now();\nextern int pipe_on; extern double pipe_last;\nextern double text_ms, measure_ms; extern int text_n, measure_n;\n'),
    ("    display = eglGetDisplay(EGL_DEFAULT_DISPLAY);\n    eglInitialize(display, nullptr, nullptr);\n",
     "    trace(\"at\", \"egl-in\", trace_now());\n    display = eglGetDisplay(EGL_DEFAULT_DISPLAY);\n    eglInitialize(display, nullptr, nullptr);\n    trace(\"at\", \"egl-initialized\", trace_now());\n"),
    ("    context = eglCreateContext(display, config, EGL_NO_CONTEXT, version);\n",
     "    context = eglCreateContext(display, config, EGL_NO_CONTEXT, version);\n    trace(\"at\", \"context\", trace_now());\n"),
    ("    if (!eglMakeCurrent(display, surface, surface, context)) { if (!restart()) FAIL(\"cannot draw: %x\", eglGetError()); return true; }\n    if (fresh) renderer.setup();\n",
     "    trace(\"at\", \"window-surface\", trace_now());\n    if (!eglMakeCurrent(display, surface, surface, context)) { if (!restart()) FAIL(\"cannot draw: %x\", eglGetError()); return true; }\n    trace(\"at\", \"current\", trace_now());\n    if (fresh) renderer.setup();\n    trace(\"at\", \"setup-out\", trace_now());\n"),
    ("    renderer.present({ quads, nq, tris, nt, icons, ni, runs, nr, text, nb, strokes, ns, images, nm, clips, nc });\n",
     "    static int shown_n = 0;\n    const bool traced = shown_n++ < 8;\n    if (traced) { trace(\"at\", \"present-in\", trace_now()); trace(\"sum\", \"measure-before-ms\", measure_ms); trace(\"sum\", \"measure-before-n\", measure_n); text_ms = 0; text_n = 0; pipe_on = 1; glFinish(); trace(\"at\", \"idle\", trace_now()); glClear(GL_COLOR_BUFFER_BIT); glFinish(); trace(\"at\", \"cleared\", trace_now()); trace(\"sum\", \"wide\", renderer.width); trace(\"sum\", \"high\", renderer.height); }\n    renderer.present({ quads, nq, tris, nt, icons, ni, runs, nr, text, nb, strokes, ns, images, nm, clips, nc });\n    if (traced) { trace(\"at\", \"drawn\", trace_now()); glFinish(); trace(\"at\", \"finished\", trace_now()); trace(\"sum\", \"quads\", (double)nq); trace(\"sum\", \"tris\", (double)nt); trace(\"sum\", \"pictures\", (double)nm); trace(\"sum\", \"runs\", (double)nr); trace(\"sum\", \"icons\", (double)ni); trace(\"sum\", \"letters-ms\", text_ms); trace(\"sum\", \"letters-n\", text_n); }\n"),
    ("    presented = true;\n    return 1;\n", "    presented = true;\n    if (traced) trace(\"at\", \"swapped\", trace_now());\n    return 1;\n"),
    ("float size, uint64_t face, const uint8_t *, uint64_t) { return n ? letters.width((uint32_t)face, size, { (const char *)p, n }) : 0; }",
     "float size, uint64_t face, const uint8_t *, uint64_t) { const double t0 = trace_now(); const float w = n ? letters.width((uint32_t)face, size, { (const char *)p, n }) : 0; measure_ms += trace_now() - t0; measure_n++; return w; }"),
    ("    void *lib = dlopen(p, RTLD_NOW | RTLD_LOCAL);\n", "    trace(\"at\", \"dlopen-in\", trace_now());\n    void *lib = dlopen(p, RTLD_NOW | RTLD_LOCAL);\n    trace(\"at\", \"dlopen-out\", trace_now());\n"),
    ("JAVA(jlong, open)(JNIEnv *e, jclass, jbyteArray saved) { const std::string s = words(e, saved); return (jlong)code.open((const uint8_t *)s.data(), s.size()); }",
     "JAVA(jlong, open)(JNIEnv *e, jclass, jbyteArray saved) { const std::string s = words(e, saved); trace(\"at\", \"open-in\", trace_now()); const auto h = (jlong)code.open((const uint8_t *)s.data(), s.size()); trace(\"at\", \"open-out\", trace_now()); return h; }"),
    ("    return (jlong)code.event((uint64_t)handle, (uint32_t)kind, (uint32_t)mods, a, b, (uint64_t)t, reduce, (const uint8_t *)s.data(), s.size());\n",
     "    static int events = 0;\n    const int n_ = events++;\n    if (n_ < 8) { trace(\"event-in\", std::to_string(kind).c_str(), trace_now()); }\n    const auto r_ = (jlong)code.event((uint64_t)handle, (uint32_t)kind, (uint32_t)mods, a, b, (uint64_t)t, reduce, (const uint8_t *)s.data(), s.size());\n    if (n_ < 8) { trace(\"event-out\", std::to_string(kind).c_str(), trace_now()); }\n    return r_;\n"),
])

edit("pkg/ui/ext/android/Start.kt", [
    ("        mark(\"frame\")\n", "        mark(\"frame\")\n        Log.i(\"BloodTrace\", \"base process ${Process.getStartUptimeMillis()}\")\n"),
])
edit("pkg/ui/ext/android/BloodActivity.kt", [
    ("        super.onCreate(saved)\n        Start.mark(\"activity\")\n", "        Start.mark(\"oncreate\")\n        super.onCreate(saved)\n        Start.mark(\"activity\")\n"),
    ("        edges()\n", "        Start.mark(\"config\")\n        edges()\n        Start.mark(\"edges\")\n"),
    ("        view = BloodView(this, config)\n        setContentView(view)\n", "        view = BloodView(this, config)\n        Start.mark(\"view\")\n        setContentView(view)\n        Start.mark(\"content\")\n"),
])
edit("pkg/ui/ext/android/Host.kt", [
    ('    init { System.loadLibrary("veinhost") }', '    init { Start.mark("hostlib-in"); System.loadLibrary("veinhost"); Start.mark("hostlib") }'),
])
edit("pkg/ui/ext/android/BloodView.kt", [
    ("        if (again) { native.pictures.reload(); native.views.reload() }\n", "        Start.mark(\"sized\")\n        if (again) { native.pictures.reload(); native.views.reload() }\n        Start.mark(\"reloaded\")\n"),
    ("        redraw()\n        Start.drawn(activity)\n", "        Start.mark(\"traits\")\n        redraw()\n        Start.drawn(activity)\n"),
])
edit(R, [
    ("    std::vector<uint32_t> bands;\n", "    if (pipe_on) { pipe_last = trace_now(); pipe(\"clear\"); }\n    std::vector<uint32_t> bands;\n"),
    ("        quad.draw(from, end - from);\n", "        quad.draw(from, end - from);\n        pipe(\"quad\");\n"),
    ("    if (range(triangle, start, n)) { use(\"triangle\"); triangle.draw(start, n); }\n", "    if (range(triangle, start, n)) { use(\"triangle\"); triangle.draw(start, n); pipe(\"triangle\"); }\n"),
    ("            i += some;\n        }\n", "            i += some;\n            pipe(\"image\");\n        }\n"),
    ("    if (range(stroke, start, n)) { use(\"stroke\"); stroke.draw(start, n); }\n", "    if (range(stroke, start, n)) { use(\"stroke\"); stroke.draw(start, n); pipe(\"stroke\"); }\n"),
    ("        glyph.draw(start, n);\n", "        glyph.draw(start, n);\n        pipe(\"glyph\");\n"),
])
print("traced")
