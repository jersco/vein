// Paints with Vulkan, with the same shaders compiled to SPIR-V. The instance, device and swapchain are vulkan_android.c's.
#pragma once
#include "gpu.h"
#include "trust.h"
#include <functional>
#include <memory>
#include <string>

struct VulkanOptions {
    bool window = true;          // false: a machine with no screen, which only `read`s.
    std::string cache;           // The folder the compiled pipelines are kept in. "": not kept.
    int turned = 0;              // Quarter turns `read` draws with, as a turned screen would. For tests.
    std::function<const char *(const Chip &)> refuse;  // Why this chip is not to be used, or null.
    Note *note = nullptr;                              // Told what Vulkan has not yet proved here, and when it has.
};

/// Every pipeline is made before this returns: call it where waiting costs nothing. Null, and `why`, where Vulkan
/// cannot paint as it must here.
std::unique_ptr<Gpu> vulkan(const VulkanOptions &, std::string &why);
/// The graphics chip `gpu` paints with.
Chip chip_of(const Gpu &gpu);
