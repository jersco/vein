// Paints the Gallery's frames away from any phone, with OpenGL ES (Mesa) and Vulkan (lavapipe), and compares them.
//   replay FRAMES --both FOLDER [TURNS]   OpenGL against Vulkan, which draws turned by this many quarters; the frames
//                                         that differ most are left in FOLDER. Each backend also paints every frame
//                                         without the split of large plain insides, which may change no pixel
//   replay FRAMES --out FOLDER            OpenGL's pictures, as .pam files
//   replay FRAMES --against FOLDER        how OpenGL's pictures differ from the ones saved there
#include "compare.h"
#include "frames.h"
#include "headless.h"
#include "letters.h"
#include "vulkan_draw.h"
#include <cstdarg>
#include <tuple>

void say(bool, const char *format, ...) {
    va_list a;
    va_start(a, format);
    vfprintf(stderr, format, a);
    fputc('\n', stderr);
    va_end(a);
}

namespace {
/// How far a channel of 255 may be off, and how far all of them may be off on average. Rasterizers round differently;
/// more than this is a difference somebody could see.
constexpr int GREATEST = 2;
constexpr double MEAN = 0.01;

/// Bitmaps of odd sizes uploaded for one frame, as a short word and an emoji are. No picture shows a wrong upload on
/// this driver: Vulkan's validation layers, which scripts/test/android-backends.sh has listening, say it.
bool odd_uploads(Gpu &gpu) {
    static const std::vector<uint8_t> ink(64, 255);
    gpu.sheet(MASKS, 64);
    gpu.sheet(COLORS, 64);
    gpu.upload(MASKS, 0, 0, { 3, 3, 0, 0, false, ink.data(), 3 });
    gpu.upload(COLORS, 0, 0, { 2, 2, 0, 0, true, ink.data(), 8 });
    Composed nothing;
    nothing.w = nothing.h = 8;
    nothing.width = nothing.height = 8;
    std::vector<uint8_t> into;
    return gpu.read(nothing, into);
}

bool painted(Painter &painter, const Saved &s, Picture &out) {
    const Frame frame = s.frame();
    painter.resize(s.wide * 2, s.high * 2, 2);
    stand_ins(painter, frame);
    s.meshes(painter);
    out = { s.wide * 2, s.high * 2, {} };
    return painter.read(frame, out.rgba);
}
}

int main(int argc, char **argv) {
    const std::string mode = argc > 3 ? argv[2] : "";
    if (mode != "--both" && mode != "--out" && mode != "--against") { fprintf(stderr, "replay FRAMES --both FOLDER [TURNS] | --out FOLDER | --against FOLDER\n"); return 2; }
    const std::string folder = argv[3];
    Blocks letters;
    Painter gles(letters, [](bool) { return headlessGl(); });
    // A machine with no screen has no window to give: the backends take one all the same.
    ANativeWindow *const window = reinterpret_cast<ANativeWindow *>(1);
    gles.window(window);
    std::unique_ptr<Painter> vk;
    if (mode == "--both") {
        VulkanOptions options;
        options.window = false;
        options.turned = argc > 4 ? atoi(argv[4]) : 0;
        std::string why;
        auto made = vulkan(options, why);
        if (!made) { fprintf(stderr, "no Vulkan: %s\n", why.c_str()); return 2; }
        fprintf(stderr, "Vulkan on %s\n", chip_of(*made).name.c_str());
        if (!odd_uploads(*made)) { fprintf(stderr, "Vulkan cannot take bitmaps of odd sizes\n"); return 1; }
        auto held = std::make_shared<std::unique_ptr<Gpu>>(std::move(made));
        vk = std::make_unique<Painter>(letters, [held](bool) { return std::move(*held); });
        vk->window(window);
    }

    int count = 0, differing = 0, seen = 0, changed = 0, split = 0, skipped = 0;
    Difference worst;
    for (const Saved &s : frames(argv[1])) {
        Picture now;
        // Vulkan draws no meshes yet: an app's painter goes to OpenGL ES for one.
        if (mode == "--both") {
            const uint8_t *end = s.frame().text + s.frame().textSize;
            if (end + 8 <= s.bytes.data() + s.bytes.size()) { skipped++; continue; }
        }
        if (!painted(gles, s, now)) { fprintf(stderr, "%s: cannot be read back\n", s.name.c_str()); return 1; }
        count++;
        const std::string path = folder + "/" + s.name;
        if (mode == "--out") { if (!now.save(path + ".pam")) { fprintf(stderr, "cannot write %s\n", path.c_str()); return 1; } continue; }
        Picture other;
        if (mode == "--against") other = Picture::load(path + ".pam");
        else if (!painted(*vk, s, other)) { fprintf(stderr, "%s: Vulkan cannot paint it\n", s.name.c_str()); return 1; }
        if (mode == "--both") for (auto [painter, with, title] : { std::tuple{ &gles, &now, "OpenGL ES" }, { vk.get(), &other, "Vulkan" } }) {
            const Frame frame = s.frame();
            for (const Draw &one : painter->compose(frame).draws) split += one.plain;
            painter->split = false;
            Picture whole;
            const bool read = painted(*painter, s, whole);
            painter->split = true;
            if (!read) { fprintf(stderr, "%s: cannot be read back\n", s.name.c_str()); return 1; }
            if (const Difference d = difference(*with, whole); d.most) {
                changed++;
                printf("%s: %s changes with the split: greatest %d, %zu pixels\n", s.name.c_str(), title, d.most, d.pixels);
            }
        }
        const Difference d = difference(now, other);
        const bool far = mode == "--against" ? d.most > 0 : d.most > GREATEST || d.mean > MEAN;
        if (far) {
            differing++;
            printf("%s: greatest %d, mean %.5f, %zu pixels\n", s.name.c_str(), d.most, d.mean, d.pixels);
            if (mode == "--both" && seen++ < 12) { now.save(path + ".gles.pam"); other.save(path + ".vulkan.pam"); }
        }
        worst.most = std::max(worst.most, d.most);
        worst.mean = std::max(worst.mean, d.mean);
    }
    if (mode == "--out") printf("%d frames saved\n", count);
    else printf("%d frames, %d differ. Greatest difference %d of 255, greatest mean %.5f\n", count, differing, worst.most, worst.mean);
    if (mode == "--both") printf("%d plain insides painted apart; %d pictures changed by that; %d with a mesh left out\n", split, changed, skipped);
    return count && !differing && !changed && (mode != "--both" || split) ? 0 : 1;
}
