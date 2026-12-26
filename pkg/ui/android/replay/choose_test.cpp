// Which backend an app gets over several starts: choose.cpp and trust.cpp with a Vulkan that only does what the real
// one does with its note. Each start is a process of its own, as on a phone, where one that dies says nothing more.
// Run by scripts/test/android-painter-test.sh.
#include "choose.h"
#include "egl.h"
#include "vulkan_draw.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <sys/wait.h>
#include <unistd.h>
#include <utility>

void say(bool, const char *, ...) {}

namespace {
ANativeWindow *const WINDOW = reinterpret_cast<ANativeWindow *>(1);
std::string folder, set;  // the app's code cache, and debug.vein.painter
bool vulkan_cannot = false, dies_making = false;
bool chip_draws = true;   // whether waiting for the chip after a frame succeeds
int slow = 0;             // microseconds the device takes to be made
const Gpu *made_vulkan = nullptr;
int tell = -1;            // where a start says what it got

struct Nothing : Gpu {
    Window window(ANativeWindow *) override { return Window::Fresh; }
    bool ready() const override { return true; }
    int most() const override { return 4096; }
    void sheet(Sheet, int) override {}
    void upload(Sheet, int, int, const Drawn &) override {}
    void picture(uint32_t, const uint8_t *, int, int) override {}
    uint32_t texture() override { return 0; }
    void untexture(uint32_t) override {}
    void take(uint32_t, uint32_t, const float *, int, int) override {}
    Shown present(const Composed &) override { return Shown::Yes; }
    bool read(const Composed &, std::vector<uint8_t> &) override { return false; }
};

/// Vulkan as far as its note goes: what vulkan_draw.cpp tells it, when.
struct Noted final : Nothing {
    Note *note;
    bool reached = false, moving = false;
    explicit Noted(Note *n) : note(n) {}
    Window window(ANativeWindow *to) override { return to && !reached && !note->starting() ? Window::Failed : Window::Fresh; }
    void take(uint32_t, uint32_t, const float *, int, int) override { moving = note->importing(); }
    Shown present(const Composed &) override { reached = true; note->showed(std::exchange(moving, false), [] { return chip_draws; }); return Shown::Yes; }
};

void shows(Gpu &gpu) { gpu.present(Composed{}); }
void films(Gpu &gpu) { gpu.take(1, 1, nullptr, 8, 8); }
[[noreturn]] void dies() { _exit(0); }

/// In a start: the backend the app gets, which is also said to the test.
std::unique_ptr<Gpu> painting(bool failed = false) {
    auto gpu = choose_backend(failed);
    const char which = gpu.get() == made_vulkan ? 'V' : 'G';
    if (write(tell, &which, 1) != 1) _exit(2);
    return gpu;
}

/// One start of an app whose app.json says `app`. What it was painted with, in turn: V for Vulkan, G for OpenGL ES.
template <class Then> std::string start(const char *app, const char *build, Then then) {
    int ends[2];
    if (pipe(ends)) exit(2);
    fflush(nullptr);
    if (!fork()) {
        close(ends[0]);
        tell = ends[1];
        ready_backend(app, folder, build);
        then();
        dies();
    }
    close(ends[1]);
    std::string got;
    for (char c; read(ends[0], &c, 1) == 1;) got += c;
    close(ends[0]);
    int status = 0;
    wait(&status);
    if (!WIFEXITED(status) || WEXITSTATUS(status)) got += '!';
    return got;
}
/// The next start, which only looks and is left in good order.
std::string next(const char *app = "auto", const char *build = "1") { return start(app, build, [] { painting(); backend_left(); }); }

int failed;
void fresh() {
    // In the folder of the run, which the script takes away.
    const char *in = std::getenv("TMPDIR");
    std::string name = std::string(in ? in : "/tmp") + "/vein-choose-XXXXXX";
    folder = mkdtemp(name.data());
    set = "";
    vulkan_cannot = dies_making = false;
    chip_draws = true;
    slow = 0;
}
#define SO(got, want) do { const std::string g = (got); if (g != (want)) { failed++; fprintf(stderr, "%s:%d: %s, not %s: %s\n", __FILE__, __LINE__, g.c_str(), want, #got); } } while (0)
}

extern "C" int __system_property_get(const char *name, char *value) {
    strcpy(value, strcmp(name, "debug.vein.painter") ? "" : set.c_str());
    return (int)strlen(value);
}
std::unique_ptr<Gpu> vulkan(const VulkanOptions &options, std::string &why) {
    usleep(slow);
    if (dies_making) _exit(0);
    if (vulkan_cannot) { why = "it cannot"; return nullptr; }
    auto made = std::make_unique<Noted>(options.note);
    made_vulkan = made.get();
    return made;
}
Chip chip_of(const Gpu &) { return { "fake" }; }
std::unique_ptr<Gpu> openGl() { return std::make_unique<Nothing>(); }

int main() {
    // The default where app.json says nothing, and nothing that ships forces Vulkan.
    fresh();
    SO(next(""), strcmp(DEFAULT_PAINTER, "auto") ? "G" : "V");
    SO(next("opengl"), "G");
    SO(next("vulkan"), "G");
    SO(next("auto"), "V");

    // Woken and left before any surface, then killed: nothing crashed.
    fresh();
    SO(start("auto", "1", [] { auto gpu = painting(); backend_left(); }), "V");
    SO(next(), "V");

    // Left while the device is still being made, and killed once it is.
    fresh();
    slow = 200000;
    SO(start("auto", "1", [] { backend_left(); usleep(2 * slow); }), "");
    slow = 0;
    SO(next(), "V");

    // The driver takes the process with it before a first frame: not again with this build, again with another.
    fresh();
    SO(start("auto", "1", [] { auto gpu = painting(); gpu->window(WINDOW); dies(); }), "V");
    SO(next(), "G");
    SO(next(), "G");
    SO(next("auto", "2"), "V");

    // The driver takes the process while the device is being made.
    fresh();
    dies_making = true;
    SO(start("auto", "1", [] { painting(); }), "");
    dies_making = false;
    SO(next(), "G");

    // A frame is handed to the screen and the chip never finishes it.
    fresh();
    chip_draws = false;
    SO(start("auto", "1", [] { auto gpu = painting(); gpu->window(WINDOW); shows(*gpu); dies(); }), "V");
    SO(next(), "G");

    // No note can be written: nothing unproved is begun.
    fresh();
    folder += "/not-there";
    SO(next(), "G");

    // It shows frames and dies at the first camera picture.
    fresh();
    SO(start("auto", "1", [] { auto gpu = painting(); gpu->window(WINDOW); shows(*gpu); films(*gpu); dies(); }), "V");
    SO(next(), "G");

    // A camera picture reached the screen: what dies later is not Vulkan's doing.
    fresh();
    SO(start("auto", "1", [] { auto gpu = painting(); gpu->window(WINDOW); shows(*gpu); films(*gpu); shows(*gpu); films(*gpu); dies(); }), "V");
    SO(next(), "V");

    // One failure that was no crash (no memory, no camera buffer, a second lost device): this process only.
    for (const bool filming : { false, true }) {
        fresh();
        static bool camera;
        camera = filming;
        SO(start("auto", "1", [] { auto gpu = painting(); gpu->window(WINDOW); shows(*gpu); if (camera) films(*gpu); auto other = painting(true); dies(); }), "VG");
        SO(next(), "V");
    }

    // Away and back before the first frame: the note is written again when Vulkan is handed over.
    fresh();
    SO(start("auto", "1", [] { auto gpu = painting(); backend_left(); gpu->window(WINDOW); dies(); }), "V");
    SO(next(), "G");

    // Vulkan says no without crashing: asked again next time.
    fresh();
    vulkan_cannot = true;
    SO(next(), "G");
    vulkan_cannot = false;
    SO(next(), "V");

    // The developer's property: "vulkan" forces past a note, "opengl" goes before app.json's "auto", "auto" tries it.
    fresh();
    SO(start("auto", "1", [] { auto gpu = painting(); gpu->window(WINDOW); dies(); }), "V");
    set = "vulkan";
    SO(next(), "V");
    SO(next("opengl"), "V");
    set = "opengl";
    SO(next(), "G");
    fresh();
    set = "auto";
    SO(next("opengl"), "V");
    set = "app";
    SO(next("opengl"), "G");

    if (failed) fprintf(stderr, "%d checks failed\n", failed);
    else puts("The choice of backend: every check holds.");
    return failed ? 1 : 0;
}
