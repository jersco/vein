// What is known about a phone's Vulkan before it is used: who makes it, and what went wrong with it here.
#pragma once
#include <cstdint>
#include <string>

/// The graphics chip and its driver, as Vulkan names them.
struct Chip { std::string name; uint32_t vendor = 0, device = 0, driver = 0, api = 0; bool software = false; };  // software: draws with the processor
/// The phone around it, as its system properties name it.
struct Phone {
    std::string board;     // ro.product.board
    std::string client;    // ro.com.google.clientidbase
    std::string mediatek;  // ro.vendor.mediatek.platform, empty on other makes
    int vendor_sdk = 0;    // ro.vendor.build.version.sdk
};
/// Why this phone's Vulkan is not to be used, or null.
const char *distrusted(const Chip &chip, const Phone &phone);

/// Says on disk, while it is so, that Vulkan is doing something it has not yet proved on this phone: getting a first
/// frame drawn, or a first camera or video picture into one. A process that dies meanwhile leaves the note behind, and
/// it holds until the app or the phone's system changes.
class Note {
public:
    std::string file;   // "": nothing has been asked of Vulkan
    std::string build;  // the app's version and the phone's build: what a note left behind is true of
    /// An earlier process died with this build.
    bool left_behind() const;
    /// A device is about to be made, or to draw its first frame. False: the note could not be put on disk, so nothing
    /// unproved is to be begun.
    [[nodiscard]] bool starting() { first = true; return settle(); }
    /// A camera's or a video's buffer is about to be shared with it. False as above.
    [[nodiscard]] bool importing() { moving = !moving_proved; return settle(); }
    /// A frame was handed to the screen, `drew_moving` if a camera or a video was in it. `drawn` waits until the chip
    /// has done it and says whether it could: asked only of a frame that would prove something.
    template <class Drawn> void showed(bool drew_moving, Drawn drawn) {
        const bool filmed = drew_moving && moving;
        if ((!first && !filmed) || !drawn()) return;
        first = false;
        if (filmed) { moving = false; moving_proved = true; }
        settle();
    }
    /// The app left the screen, or gave Vulkan up: nothing died.
    void stood_down() { first = moving = false; settle(); }
private:
    /// The file as the two above say, on disk before anything else is done. Only what this process wrote is erased.
    bool settle();
    bool first = false, moving = false, moving_proved = false, written = false;
};
