#include "trust.h"
#include <cstdio>
#include <fcntl.h>
#include <unistd.h>

namespace {
constexpr uint32_t ARM_HUAWEI = 0x19E5, IMAGINATION = 0x1010, SAMSUNG = 0x144D;
constexpr uint32_t version(int major, int minor) { return (uint32_t)major << 22 | (uint32_t)minor << 12; }
}

// Each entry is a driver somebody saw crash or draw wrongly. The sources are Flutter's lists at flutter/flutter bc1f407e:
// (D) engine/src/flutter/impeller/renderer/backend/vulkan/driver_info_vk.cc,
// (A) engine/src/flutter/shell/platform/android/android_context_dynamic_impeller.cc.
// Left out on purpose: old Adreno (D: flutter#178285, #178498), where the trouble is in how Impeller draws, not ours.
const char *distrusted(const Chip &c, const Phone &p) {
    auto named = [&](const char *part) { return c.name.find(part) != std::string::npos; };
    // Such as SwiftShader: slower than any driver's OpenGL ES.
    if (c.software) return "this Vulkan draws with the processor";
    // (D) kPixel10MinDriverVersion: driver 25.1 is the first that works.
    if (c.vendor == IMAGINATION && c.device == 0x71061212 && c.driver < 6794074) return "this Pixel 10 driver is older than 25.1";
    // (D) powervr_gpu_ < kCXT: flutter#161122, #160960, #160866, #160804, #160406.
    if (c.vendor == IMAGINATION && !named("CXT") && !named("DXT")) return "PowerVR before CXT draws wrongly";
    // (D) kG72: flutter#186067, #192798.
    if (named("Mali-G72")) return "Mali-G72 draws pictures from Android wrongly";
    // (D) kHuawei: flutter#156623.
    if (c.vendor == ARM_HUAWEI) return "Maleoon drivers fail";
    // (D) kSamsung: flutter#161334, the first Xclipse drivers, which report Vulkan below 1.3.
    if (c.vendor == SAMSUNG && c.api < version(1, 3)) return "the first Xclipse driver fails";
    // (A) kBadSocs: crashes on importing hardware buffers, and on exynos9820 and 9825 wrong pictures (flutter#171992);
    // rk30sdk is flutter#183510.
    for (const char *bad : { "exynos7870", "exynos7872", "exynos7880", "exynos7884", "exynos7885", "exynos7904", "exynos8890",
                             "exynos8895", "exynos9609", "exynos9610", "exynos9611", "exynos9810", "exynos9820", "exynos9825", "rk30sdk" })
        if (p.board == bad) return "this system on a chip is known to crash or draw wrongly";
    // (A) android-huawei: importing hardware buffers does not work reliably.
    if (p.client == "android-huawei") return "Huawei's drivers do not import pictures reliably";
    // (A) kMinimumAndroidApiLevelForMediaTekVulkan: flutter#193148.
    if (!p.mediatek.empty() && p.vendor_sdk < 31) return "MediaTek drivers from before Android 12 crash";
    return nullptr;
}

bool Note::left_behind() const {
    FILE *f = fopen(file.c_str(), "r");
    if (!f) return false;
    std::string by(build.size() + 1, '\0');
    by.resize(fread(by.data(), 1, by.size(), f));
    fclose(f);
    return by == build;
}

bool Note::settle() {
    const bool wanted = first || moving;
    if (wanted == written) return true;
    if (!wanted) remove(file.c_str());
    else {
        FILE *f = fopen(file.c_str(), "w");
        if (!f) return false;
        const bool put = fputs(build.c_str(), f) >= 0 && !fflush(f) && !fsync(fileno(f));
        if (fclose(f) || !put) { remove(file.c_str()); return false; }
    }
    written = wanted;
    // The name is on disk only when its folder is.
    if (const int folder = open(file.substr(0, file.find_last_of('/')).c_str(), O_RDONLY); folder >= 0) {
        fsync(folder);
        close(folder);
    }
    return true;
}
