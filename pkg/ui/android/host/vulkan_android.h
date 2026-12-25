// Vulkan 1.1 in an Android window: the instance and device, the surface and its swapchain, frames in flight and how
// each failure is recovered from. From Blood's file of the same name (see pkg/ui/BASE), without their shaders, their
// quads and their text: what is drawn is vulkan_draw.cpp's, which this calls.
//
// libvulkan.so is loaded with dlopen, so that nothing is linked against it. The device outlives windows: it and what
// hangs on it, such as pipelines and textures, is kept while the app is in the background.
#pragma once
#include <stdbool.h>
#include <stdint.h>

#ifndef VK_USE_PLATFORM_ANDROID_KHR
#define VK_USE_PLATFORM_ANDROID_KHR
#endif
#define VK_NO_PROTOTYPES
#include <vulkan/vulkan.h>

#ifdef __cplusplus
extern "C" {
#endif

#define BLOOD_VK_FRAMES 2u
// Blending is on the sRGB numbers as the screen shows them, as the web and the OpenGL backend do it.
#define BLOOD_VK_FORMAT VK_FORMAT_R8G8B8A8_UNORM

typedef struct BloodAndroidRenderer BloodAndroidRenderer;

typedef struct BloodVkHandles {
    VkInstance instance;
    VkPhysicalDevice physical;
    VkDevice device;
    VkQueue queue;
    uint32_t queue_family;
    PFN_vkGetInstanceProcAddr instance_proc;
    PFN_vkGetDeviceProcAddr device_proc;
} BloodVkHandles;

// What draws into the images of a window.
typedef struct BloodVkPaint {
    void *self;
    // Once the frame before in this slot is done with: makes room and writes it. False: not this time.
    bool (*prepare)(void *self, uint32_t slot);
    // Records into `cmd` what comes before the render pass, then the pass into `target`. `rotation` is how many
    // quarter turns the picture has to lie for the screen to show it upright.
    void (*record)(void *self, VkCommandBuffer cmd, uint32_t slot, VkRenderPass pass, VkFramebuffer target, VkExtent2D extent, uint32_t rotation);
} BloodVkPaint;

// Without `window` no surface can be attached: for a machine with no screen. On failure NULL, and `why` says why.
BloodAndroidRenderer *blood_vk_create(bool window, const char **why);
void blood_vk_handles(const BloodAndroidRenderer *r, BloodVkHandles *out);
// A render pass that clears, draws and leaves the image in `final`. NULL on failure.
VkRenderPass blood_vk_render_pass(BloodAndroidRenderer *r, VkImageLayout final_layout);
// `window` is the caller's to keep until detach.
bool blood_vk_attach(BloodAndroidRenderer *r, struct ANativeWindow *window);
void blood_vk_detach(BloodAndroidRenderer *r);
// A frame of this many pixels, the right way up. 1: shown. 0: not this time, try again. -1: the device is lost.
int blood_vk_present(BloodAndroidRenderer *r, uint32_t width_px, uint32_t height_px, const BloodVkPaint *paint);
void blood_vk_destroy(BloodAndroidRenderer *r);

#ifdef __cplusplus
}
#endif
