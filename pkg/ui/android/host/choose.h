// Which backend an Android app's painter draws with: OpenGL ES, or with `"painter": "auto"` in app.json Vulkan where it
// can be trusted.
#pragma once
#include "gpu.h"
#include <memory>
#include <string>

/// What an app that says nothing gets. Once a real phone has shown its numbers, a camera and a video, this one line
/// makes it "auto".
inline constexpr const char *DEFAULT_PAINTER = "opengl";

/// Starts getting a backend ready, before there is a window. `asked` is what app.json says: "auto", "opengl" or "" for
/// the default. `adb shell setprop debug.vein.painter` goes before it, and can also force "vulkan". `folder` is the
/// app's code cache, and `build` names this version of the app on this version of the phone's system.
void ready_backend(const std::string &asked, const std::string &folder, const std::string &build);
/// False after `adb shell setprop debug.vein.inside 0`, which `vein measure` says to compare a phone without `Painter::split`.
bool split_wanted();
/// `adb shell setprop debug.vein.soften 1` blurs under bars whatever the chip is, 0 never does: to see it, and to compare
/// a phone. -1, with nothing set, leaves it to the chip (`Gl::blurring`).
int soften_wanted();
/// The app left the screen in good order. Before a first frame that says nothing about Vulkan, so no note stays.
void backend_left();
/// For `Painter`: the backend to begin with, or with `failed` the one for when that could not go on.
std::unique_ptr<Gpu> choose_backend(bool failed);
