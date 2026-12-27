#include "choose.h"
#include "egl.h"
#include "trust.h"
#include "vulkan_draw.h"
#include <cstdlib>
#include <future>
#include <sys/system_properties.h>

namespace {
std::string folder;
Note note;  // One death that leaves it behind is enough.
std::future<std::unique_ptr<Gpu>> coming;
bool vulkan_runs = false;

std::string property(const char *name) {
    char value[PROP_VALUE_MAX] = "";
    __system_property_get(name, value);
    return value;
}

/// The Vulkan backend, or null with the reason said. `forced` asks no note and no list: for a developer who has to see.
std::unique_ptr<Gpu> try_vulkan(bool forced) {
    if (!forced && note.left_behind()) { say(false, "Painting with OpenGL ES, because Vulkan failed here before"); return nullptr; }
    VulkanOptions options;
    options.cache = folder;
    options.note = &note;
    if (!forced) options.refuse = [](const Chip &chip) {
        const Phone phone{ property("ro.product.board"), property("ro.com.google.clientidbase"), property("ro.vendor.mediatek.platform"), atoi(property("ro.vendor.build.version.sdk").c_str()) };
        return distrusted(chip, phone);
    };
    // Before there is an instance, since a driver can take the process with it from there on. With no note, no Vulkan.
    if (!note.starting()) { say(false, "Painting with OpenGL ES, because Vulkan's note cannot be written"); note.stood_down(); return nullptr; }
    std::string why;
    auto made = vulkan(options, why);
    // No crash, so nothing to remember: the next start asks again, and hears the same at no risk.
    if (!made) { say(false, "Painting with OpenGL ES, because %s", why.c_str()); note.stood_down(); return nullptr; }
    say(false, "Painting with Vulkan on %s", chip_of(*made).name.c_str());
    return made;
}
}

void ready_backend(const std::string &app, const std::string &in, const std::string &build) {
    if (!folder.empty()) return;  // once a process
    folder = in;
    const std::string set = property("debug.vein.painter");
    const bool forced = set == "vulkan";
    const std::string asked = forced || set == "opengl" || set == "auto" ? set : app.empty() ? DEFAULT_PAINTER : app;
    // Only the property forces, so what ships cannot.
    if (!forced && asked != "auto") { say(false, "Painting with OpenGL ES"); return; }
    note.file = in + "/vulkan-begun";
    note.build = build;
    coming = std::async(std::launch::async, try_vulkan, forced);
}

bool split_wanted() { return property("debug.vein.inside") != "0"; }

int soften_wanted() {
    const std::string set = property("debug.vein.soften");
    return set == "1" ? 1 : set == "0" ? 0 : -1;
}

void backend_left() {
    // Whoever leaves before the first frame did not crash. The thread first: it may be about to write.
    if (coming.valid()) coming.wait();
    note.stood_down();
}

std::unique_ptr<Gpu> choose_backend(bool failed) {
    if (!failed && coming.valid()) {
        if (auto made = coming.get()) {
            vulkan_runs = true;
            return made;
        }
    } else if (failed && vulkan_runs) {
        // Nothing died: low memory, a buffer that cannot be shared, a device lost twice. The next start asks again.
        vulkan_runs = false;
        note.stood_down();
        say(true, "Painting with OpenGL ES for the rest of this process, because Vulkan could not go on");
    }
    return openGl();
}
