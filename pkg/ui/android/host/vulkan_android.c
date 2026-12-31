#define _POSIX_C_SOURCE 200809L
#include "vulkan_android.h"

#include <dlfcn.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define BLOOD_VK_ACQUIRE_TIMEOUT_NS         1000000000uLL
#define BLOOD_VK_MAX_RECREATE_FAILS         3u

#define BLOOD_VK_GLOBAL_FNS(X) \
    X(EnumerateInstanceVersion) X(EnumerateInstanceExtensionProperties) X(CreateInstance)

#define BLOOD_VK_INSTANCE_FNS(X) \
    X(DestroyInstance) X(GetDeviceProcAddr) X(EnumeratePhysicalDevices) \
    X(GetPhysicalDeviceProperties) X(GetPhysicalDeviceQueueFamilyProperties) \
    X(EnumerateDeviceExtensionProperties) X(CreateDevice)

// Only where there is a window to draw into.
#define BLOOD_VK_SURFACE_FNS(X) \
    X(GetPhysicalDeviceSurfaceSupportKHR) X(GetPhysicalDeviceSurfaceCapabilitiesKHR) \
    X(GetPhysicalDeviceSurfaceFormatsKHR) X(CreateAndroidSurfaceKHR) X(DestroySurfaceKHR)

#define BLOOD_VK_DEVICE_FNS(X) \
    X(DestroyDevice) X(DeviceWaitIdle) X(GetDeviceQueue) \
    X(CreateImageView) X(DestroyImageView) \
    X(CreateRenderPass) X(DestroyRenderPass) \
    X(CreateFramebuffer) X(DestroyFramebuffer) \
    X(CreateCommandPool) X(DestroyCommandPool) X(ResetCommandPool) \
    X(AllocateCommandBuffers) X(BeginCommandBuffer) X(EndCommandBuffer) \
    X(QueueSubmit) X(CreateSemaphore) X(DestroySemaphore) \
    X(CreateFence) X(DestroyFence) X(WaitForFences) X(ResetFences)

#define BLOOD_VK_SWAPCHAIN_FNS(X) \
    X(CreateSwapchainKHR) X(DestroySwapchainKHR) X(GetSwapchainImagesKHR) \
    X(AcquireNextImageKHR) X(QueuePresentKHR)

typedef struct BloodVkDispatch {
    PFN_vkGetInstanceProcAddr GetInstanceProcAddr;
#define BLOOD_VK_FIELD(s) PFN_vk##s s;
    BLOOD_VK_GLOBAL_FNS(BLOOD_VK_FIELD)
    BLOOD_VK_INSTANCE_FNS(BLOOD_VK_FIELD)
    BLOOD_VK_SURFACE_FNS(BLOOD_VK_FIELD)
    BLOOD_VK_DEVICE_FNS(BLOOD_VK_FIELD)
    BLOOD_VK_SWAPCHAIN_FNS(BLOOD_VK_FIELD)
#undef BLOOD_VK_FIELD
} BloodVkDispatch;

typedef struct BloodVkFrame {
    VkCommandPool cmd_pool;
    VkCommandBuffer cmd_buf;
    VkSemaphore image_available;
    VkFence in_flight;
    VkFence acquire_fence;
    bool acquire_fence_pending;
} BloodVkFrame;

struct BloodAndroidRenderer {
    void *vk_lib;
    BloodVkDispatch vk;
    struct ANativeWindow *window;
    bool windowed;
    uint32_t width_px, height_px, queue_family, image_count, frame_index;
    uint32_t recreate_fails;
    VkInstance instance;
    VkSurfaceKHR surface;
    VkPhysicalDevice phys_device;
    VkDevice device;
    VkQueue queue;
    VkSurfaceTransformFlagBitsKHR pre_transform;
    VkExtent2D extent;
    bool swapchain_dirty;
    bool surface_lost, surface_recreate_pending, device_lost;
    VkSwapchainKHR swapchain;
    VkImageView *image_views;
    VkFramebuffer *framebuffers;
    VkSemaphore *render_finished;
    VkFence *images_in_flight;
    VkRenderPass render_pass;
    BloodVkFrame frames[BLOOD_VK_FRAMES];
    uint64_t wait_ns;
};

// Always assigns every resolving entry (no early return) so destroy pointers stay
// populated even if an unrelated entrypoint fails to resolve.
#define BLOOD_VK_LOAD_ONE(s)                                                    \
    do {                                                                        \
        _Static_assert(sizeof(r->vk.s) == sizeof(PFN_vkVoidFunction), "pfn");   \
        PFN_vkVoidFunction fn_ = loader_(handle_, "vk" #s);                     \
        if (fn_ == NULL) ok_ = false; else memcpy(&r->vk.s, &fn_, sizeof(fn_)); \
    } while (0);

static void *vk_alloc_n(uint32_t n, size_t sz) {
    return (n == 0u || sz == 0u || (size_t)n > SIZE_MAX / sz) ? NULL : calloc((size_t)n, sz);
}

static uint32_t vk_clamp_u32(uint32_t v, uint32_t lo, uint32_t hi) { return v < lo ? lo : (v > hi ? hi : v); }
static void vk_note_err(BloodAndroidRenderer *r, VkResult rc) {
    if (rc == VK_ERROR_DEVICE_LOST) {
        r->device_lost = true;
    } else if (rc == VK_ERROR_SURFACE_LOST_KHR) {
        r->surface_lost = true;
        r->swapchain_dirty = true;
        if (r->recreate_fails >= BLOOD_VK_MAX_RECREATE_FAILS) r->device_lost = true;
    }
}

// Waits for every frame slot's pending acquire fence without resetting it (callers reset
// before re-acquiring). Returns false and latches device_lost if any wait fails unexpectedly.
static bool vk_wait_all_acquire_fences(BloodAndroidRenderer *r) {
    for (uint32_t i = 0u; i < BLOOD_VK_FRAMES; i++) {
        const BloodVkFrame *f = &r->frames[i];
        if (!f->acquire_fence_pending || f->acquire_fence == VK_NULL_HANDLE) continue;
        if (r->vk.WaitForFences == NULL) { r->device_lost = true; return false; }
        VkResult rc = r->vk.WaitForFences(r->device, 1u, &f->acquire_fence, VK_TRUE, UINT64_MAX);
        if (rc == VK_ERROR_DEVICE_LOST) { r->device_lost = true; continue; }
        if (rc != VK_SUCCESS) { r->device_lost = true; return false; }
    }
    return true;
}

static bool vk_transform_swaps_axes(VkSurfaceTransformFlagBitsKHR t) {
    return t == VK_SURFACE_TRANSFORM_ROTATE_90_BIT_KHR || t == VK_SURFACE_TRANSFORM_ROTATE_270_BIT_KHR;
}

static uint32_t vk_transform_rot_bits(VkSurfaceTransformFlagBitsKHR t) {
    switch (t) {
        case VK_SURFACE_TRANSFORM_ROTATE_90_BIT_KHR:  return 1u;
        case VK_SURFACE_TRANSFORM_ROTATE_180_BIT_KHR: return 2u;
        case VK_SURFACE_TRANSFORM_ROTATE_270_BIT_KHR: return 3u;
        default:                                      return 0u;
    }
}

static uint64_t vk_now_ns(void) {
    struct timespec ts = { 0 };
    if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0) return 0uLL;
    return (uint64_t)ts.tv_sec * 1000000000uLL + (uint64_t)ts.tv_nsec;
}

static void vk_add_wait_ns(BloodAndroidRenderer *r, uint64_t start_ns) {
    if (start_ns == 0uLL) return;
    uint64_t end_ns = vk_now_ns();
    if (end_ns <= start_ns) return;
    uint64_t delta = end_ns - start_ns;
    r->wait_ns = (UINT64_MAX - r->wait_ns < delta) ? UINT64_MAX : (r->wait_ns + delta);
}


static bool vk_pick_pre_transform(
    const VkSurfaceCapabilitiesKHR *caps, VkSurfaceTransformFlagBitsKHR *out) {
    const VkSurfaceTransformFlagsKHR k_rot =
        VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR | VK_SURFACE_TRANSFORM_ROTATE_90_BIT_KHR |
        VK_SURFACE_TRANSFORM_ROTATE_180_BIT_KHR | VK_SURFACE_TRANSFORM_ROTATE_270_BIT_KHR;
    VkSurfaceTransformFlagsKHR cur = (VkSurfaceTransformFlagsKHR)caps->currentTransform;
    if (cur != 0u && (cur & (cur - 1u)) == 0u && (cur & k_rot) != 0u &&
        (caps->supportedTransforms & cur) == cur) {
        *out = caps->currentTransform;
        return true;
    }
    if ((caps->supportedTransforms & VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR) != 0u) {
        *out = VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR;
        return true;
    }
    return false;
}

// Match the window size used for layout, even if currentExtent still reports the
// previous size. A quarter-turn pre-transform swaps the buffer axes.
static VkExtent2D vk_pick_extent(
    const VkSurfaceCapabilitiesKHR *caps, VkSurfaceTransformFlagBitsKHR transform,
    uint32_t width_px, uint32_t height_px) {
    if (!width_px || !height_px || !caps->currentExtent.width || !caps->currentExtent.height)
        return (VkExtent2D){ 0u, 0u };
    bool swap_axes = vk_transform_swaps_axes(transform);
    uint32_t phys_w = swap_axes ? height_px : width_px;
    uint32_t phys_h = swap_axes ? width_px : height_px;
    return (VkExtent2D){
        vk_clamp_u32(phys_w, caps->minImageExtent.width, caps->maxImageExtent.width),
        vk_clamp_u32(phys_h, caps->minImageExtent.height, caps->maxImageExtent.height),
    };
}

// Keep triple-buffering when minImageCount < 3 without allocating an extra
// buffer on drivers that already require 3 or more (e.g. 4 on Adreno).
static uint32_t vk_pick_image_count(const VkSurfaceCapabilitiesKHR *caps) {
    uint32_t want = caps->minImageCount < 3u ? 3u : caps->minImageCount;
    if (caps->maxImageCount > 0u && want > caps->maxImageCount) want = caps->maxImageCount;
    if (want < caps->minImageCount) want = caps->minImageCount;
    return want;
}

static bool vk_has_ext(const VkExtensionProperties *exts, uint32_t n, const char *name) {
    for (uint32_t i = 0u; i < n; i++) {
        if (strcmp(exts[i].extensionName, name) == 0) return true;
    }
    return false;
}

static bool vk_load_global(BloodAndroidRenderer *r) {
    r->vk_lib = dlopen("libvulkan.so", RTLD_NOW | RTLD_LOCAL);
    if (r->vk_lib == NULL) return false;
    void *sym = dlsym(r->vk_lib, "vkGetInstanceProcAddr");
    if (sym == NULL) return false;
    memcpy(&r->vk.GetInstanceProcAddr, &sym, sizeof(sym));
    // Per Vulkan 1.1 spec, a NULL `vkEnumerateInstanceVersion` indicates Vulkan 1.0.
    bool ok_ = true;
    PFN_vkGetInstanceProcAddr loader_ = r->vk.GetInstanceProcAddr;
    VkInstance handle_ = VK_NULL_HANDLE;
    BLOOD_VK_GLOBAL_FNS(BLOOD_VK_LOAD_ONE)
    uint32_t ver = 0u;
    return ok_ && r->vk.EnumerateInstanceVersion(&ver) == VK_SUCCESS && ver >= VK_API_VERSION_1_1;
}

static bool vk_load_instance(BloodAndroidRenderer *r) {
    bool ok_ = true;
    PFN_vkGetInstanceProcAddr loader_ = r->vk.GetInstanceProcAddr;
    VkInstance handle_ = r->instance;
    BLOOD_VK_INSTANCE_FNS(BLOOD_VK_LOAD_ONE)
    if (r->windowed) { BLOOD_VK_SURFACE_FNS(BLOOD_VK_LOAD_ONE) }
    return ok_;
}

static bool vk_load_device(BloodAndroidRenderer *r) {
    bool ok_ = true;
    PFN_vkGetDeviceProcAddr loader_ = r->vk.GetDeviceProcAddr;
    VkDevice handle_ = r->device;
    BLOOD_VK_DEVICE_FNS(BLOOD_VK_LOAD_ONE)
    if (r->windowed) { BLOOD_VK_SWAPCHAIN_FNS(BLOOD_VK_LOAD_ONE) }
    return ok_;
}

static bool vk_create_instance(BloodAndroidRenderer *r) {
    static const char *const k_exts[] = { VK_KHR_SURFACE_EXTENSION_NAME, VK_KHR_ANDROID_SURFACE_EXTENSION_NAME };
    if (r->windowed) {
        uint32_t n = 0u;
        if (r->vk.EnumerateInstanceExtensionProperties(NULL, &n, NULL) != VK_SUCCESS || n == 0u) return false;
        VkExtensionProperties *exts = vk_alloc_n(n, sizeof(*exts));
        if (exts == NULL) return false;
        VkResult res = r->vk.EnumerateInstanceExtensionProperties(NULL, &n, exts);
        bool have = (res == VK_SUCCESS || res == VK_INCOMPLETE) &&
                    vk_has_ext(exts, n, k_exts[0]) && vk_has_ext(exts, n, k_exts[1]);
        free(exts);
        if (!have) return false;
    }
    const VkApplicationInfo app = { .sType = VK_STRUCTURE_TYPE_APPLICATION_INFO, .pApplicationName = "Blood", .pEngineName = "BloodUI", .apiVersion = VK_API_VERSION_1_1 };
    const VkInstanceCreateInfo ci = { .sType = VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO, .pApplicationInfo = &app, .enabledExtensionCount = r->windowed ? 2u : 0u, .ppEnabledExtensionNames = k_exts };
    VkInstance tmp = VK_NULL_HANDLE;
    if (r->vk.CreateInstance(&ci, NULL, &tmp) != VK_SUCCESS) return false;
    r->instance = tmp;
    return true;
}

static VkResult vk_create_surface(BloodAndroidRenderer *r) {
    const VkAndroidSurfaceCreateInfoKHR surf_ci = { .sType = VK_STRUCTURE_TYPE_ANDROID_SURFACE_CREATE_INFO_KHR, .window = r->window };
    VkSurfaceKHR tmp = VK_NULL_HANDLE;
    VkResult rc = r->vk.CreateAndroidSurfaceKHR(r->instance, &surf_ci, NULL, &tmp);
    if (rc == VK_SUCCESS) r->surface = tmp;
    return rc;
}

// What a device must have to draw into a window: the swapchain, and Android's buffers as textures, for the camera's
// pictures.
static const char *const k_dev_exts[] = {
    VK_KHR_SWAPCHAIN_EXTENSION_NAME,
    VK_ANDROID_EXTERNAL_MEMORY_ANDROID_HARDWARE_BUFFER_EXTENSION_NAME,
    VK_EXT_QUEUE_FAMILY_FOREIGN_EXTENSION_NAME,
};
#define BLOOD_VK_DEV_EXTS (uint32_t)(sizeof(k_dev_exts) / sizeof(k_dev_exts[0]))

static bool vk_dev_check_exts(const BloodAndroidRenderer *r, VkPhysicalDevice pd) {
    if (!r->windowed) return true;
    uint32_t n = 0u;
    if (r->vk.EnumerateDeviceExtensionProperties(pd, NULL, &n, NULL) != VK_SUCCESS || n == 0u) return false;
    VkExtensionProperties *exts = vk_alloc_n(n, sizeof(*exts));
    if (exts == NULL) return false;
    VkResult res = r->vk.EnumerateDeviceExtensionProperties(pd, NULL, &n, exts);
    bool found = res == VK_SUCCESS || res == VK_INCOMPLETE;
    for (uint32_t i = 0u; i < BLOOD_VK_DEV_EXTS; i++) found = found && vk_has_ext(exts, n, k_dev_exts[i]);
    free(exts);
    return found;
}

// On Android every queue family can present to every window, so none has to be asked about before there is one.
static bool vk_pick_physical_device(BloodAndroidRenderer *r) {
    uint32_t n = 0u;
    if (r->vk.EnumeratePhysicalDevices(r->instance, &n, NULL) != VK_SUCCESS || n == 0u) return false;
    VkPhysicalDevice *devs = vk_alloc_n(n, sizeof(*devs));
    if (devs == NULL) return false;
    VkResult res = r->vk.EnumeratePhysicalDevices(r->instance, &n, devs);
    if (res != VK_SUCCESS && res != VK_INCOMPLETE) { free(devs); return false; }

    int best_score = -1;
    VkPhysicalDevice best_pd = VK_NULL_HANDLE;
    uint32_t best_qf = UINT32_MAX;
    for (uint32_t i = 0u; i < n; i++) {
        VkPhysicalDeviceProperties props;
        r->vk.GetPhysicalDeviceProperties(devs[i], &props);
        int score = props.deviceType == VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU ? 4
                  : props.deviceType == VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU ? 3
                  : props.deviceType == VK_PHYSICAL_DEVICE_TYPE_VIRTUAL_GPU ? 2
                  : props.deviceType == VK_PHYSICAL_DEVICE_TYPE_OTHER ? 1 : 0;
        if (props.apiVersion < VK_API_VERSION_1_1 || score <= best_score || !vk_dev_check_exts(r, devs[i])) continue;
        uint32_t qn = 0u;
        r->vk.GetPhysicalDeviceQueueFamilyProperties(devs[i], &qn, NULL);
        VkQueueFamilyProperties *qfs = vk_alloc_n(qn, sizeof(*qfs));
        if (qfs == NULL) continue;
        r->vk.GetPhysicalDeviceQueueFamilyProperties(devs[i], &qn, qfs);
        for (uint32_t qi = 0u; qi < qn; qi++) {
            if (qfs[qi].queueCount > 0u && (qfs[qi].queueFlags & VK_QUEUE_GRAPHICS_BIT) != 0u) {
                best_score = score; best_pd = devs[i]; best_qf = qi;
                break;
            }
        }
        free(qfs);
    }
    free(devs);
    if (best_pd == VK_NULL_HANDLE) return false;
    r->phys_device = best_pd;
    r->queue_family = best_qf;
    return true;
}

static VkRenderPass vk_create_render_pass(BloodAndroidRenderer *r, VkImageLayout final_layout) {
    const VkAttachmentDescription att = {
        .format = BLOOD_VK_FORMAT, .samples = VK_SAMPLE_COUNT_1_BIT,
        .loadOp = VK_ATTACHMENT_LOAD_OP_CLEAR, .storeOp = VK_ATTACHMENT_STORE_OP_STORE,
        .stencilLoadOp = VK_ATTACHMENT_LOAD_OP_DONT_CARE, .stencilStoreOp = VK_ATTACHMENT_STORE_OP_DONT_CARE,
        .initialLayout = VK_IMAGE_LAYOUT_UNDEFINED, .finalLayout = final_layout,
    };
    const VkAttachmentReference ref = { .layout = VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL };
    const VkSubpassDescription sub = { .pipelineBindPoint = VK_PIPELINE_BIND_POINT_GRAPHICS, .colorAttachmentCount = 1u, .pColorAttachments = &ref };
    // The second is for a picture that is copied out afterwards: the copy waits for the drawing. The window's pass has it
    // too, as a pipeline made for one pass is taken in another only when their dependencies are the same.
    const VkSubpassDependency deps[2] = {
        { .srcSubpass = VK_SUBPASS_EXTERNAL, .srcStageMask = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT,
          .dstStageMask = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT, .dstAccessMask = VK_ACCESS_COLOR_ATTACHMENT_WRITE_BIT },
        { .dstSubpass = VK_SUBPASS_EXTERNAL, .srcStageMask = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT, .srcAccessMask = VK_ACCESS_COLOR_ATTACHMENT_WRITE_BIT,
          .dstStageMask = VK_PIPELINE_STAGE_TRANSFER_BIT, .dstAccessMask = VK_ACCESS_TRANSFER_READ_BIT },
    };
    const VkRenderPassCreateInfo ci = {
        .sType = VK_STRUCTURE_TYPE_RENDER_PASS_CREATE_INFO,
        .attachmentCount = 1u, .pAttachments = &att, .subpassCount = 1u, .pSubpasses = &sub,
        .dependencyCount = 2u, .pDependencies = deps,
    };
    VkRenderPass tmp = VK_NULL_HANDLE;
    VkResult rc = r->vk.CreateRenderPass(r->device, &ci, NULL, &tmp);
    if (rc != VK_SUCCESS) { vk_note_err(r, rc); return VK_NULL_HANDLE; }
    return tmp;
}

// Whether the window takes the one format drawn in.
static bool vk_choose_format(BloodAndroidRenderer *r, VkColorSpaceKHR *out) {
    uint32_t n = 0u;
    VkResult res = r->vk.GetPhysicalDeviceSurfaceFormatsKHR(r->phys_device, r->surface, &n, NULL);
    if (res != VK_SUCCESS || n == 0u) {
        if (res != VK_SUCCESS) vk_note_err(r, res);
        return false;
    }
    VkSurfaceFormatKHR *fmts = vk_alloc_n(n, sizeof(*fmts));
    if (fmts == NULL) return false;
    res = r->vk.GetPhysicalDeviceSurfaceFormatsKHR(r->phys_device, r->surface, &n, fmts);
    bool found = false;
    if (res != VK_SUCCESS && res != VK_INCOMPLETE) vk_note_err(r, res);
    else for (uint32_t i = 0u; i < n && !found; i++) {
        if (fmts[i].format == BLOOD_VK_FORMAT && fmts[i].colorSpace == VK_COLOR_SPACE_SRGB_NONLINEAR_KHR) { *out = fmts[i].colorSpace; found = true; }
    }
    free(fmts);
    return found;
}

// The window is see-through where nothing is drawn: Android's own views lie behind it. Never an opaque one.
static bool vk_choose_alpha(VkCompositeAlphaFlagsKHR sup, VkCompositeAlphaFlagBitsKHR *out) {
    static const VkCompositeAlphaFlagBitsKHR k_order[] = { VK_COMPOSITE_ALPHA_PRE_MULTIPLIED_BIT_KHR, VK_COMPOSITE_ALPHA_INHERIT_BIT_KHR };
    for (uint32_t i = 0u; i < 2u; i++) {
        if ((sup & k_order[i]) != 0u) { *out = k_order[i]; return true; }
    }
    return false;
}

// Caller must ensure the device is idle (or lost) before calling.
static void vk_destroy_swapchain(BloodAndroidRenderer *r) {
    for (uint32_t i = 0u; i < r->image_count; i++) {
        if (r->framebuffers && r->framebuffers[i] != VK_NULL_HANDLE) r->vk.DestroyFramebuffer(r->device, r->framebuffers[i], NULL);
        if (r->image_views && r->image_views[i] != VK_NULL_HANDLE) r->vk.DestroyImageView(r->device, r->image_views[i], NULL);
        if (r->render_finished && r->render_finished[i] != VK_NULL_HANDLE) r->vk.DestroySemaphore(r->device, r->render_finished[i], NULL);
    }
    free(r->framebuffers); free(r->image_views); free(r->render_finished); free(r->images_in_flight);
    r->framebuffers = NULL; r->image_views = NULL; r->render_finished = NULL; r->images_in_flight = NULL;
    r->image_count = 0u; r->extent = (VkExtent2D){ 0u, 0u };
    if (r->swapchain != VK_NULL_HANDLE) {
        r->vk.DestroySwapchainKHR(r->device, r->swapchain, NULL);
        r->swapchain = VK_NULL_HANDLE;
    }
}

// Caller must destroy the swapchain first while the device is idle.
static bool vk_recreate_surface(BloodAndroidRenderer *r) {
    if (r->surface != VK_NULL_HANDLE) {
        r->vk.DestroySurfaceKHR(r->instance, r->surface, NULL);
        r->surface = VK_NULL_HANDLE;
    }
    VkResult rc = vk_create_surface(r);
    if (rc != VK_SUCCESS) {
        if (rc == VK_ERROR_DEVICE_LOST) r->device_lost = true;
        return false;
    }
    VkBool32 sup = VK_FALSE;
    rc = r->vk.GetPhysicalDeviceSurfaceSupportKHR(r->phys_device, r->queue_family, r->surface, &sup);
    if (rc != VK_SUCCESS || sup != VK_TRUE) {
        r->vk.DestroySurfaceKHR(r->instance, r->surface, NULL);
        r->surface = VK_NULL_HANDLE;
        if (rc == VK_ERROR_DEVICE_LOST) r->device_lost = true;
        return false;
    }
    r->surface_lost = false;
    return true;
}

static bool vk_recreate_swapchain(BloodAndroidRenderer *r) {
    VkImage *imgs = NULL;
    if (r->device == VK_NULL_HANDLE || r->device_lost) return false;
    bool need_surface = r->surface_lost || r->surface == VK_NULL_HANDLE;
    bool counted = r->surface_recreate_pending && !need_surface;
    if (r->recreate_fails >= BLOOD_VK_MAX_RECREATE_FAILS && !counted) {
        r->device_lost = true;
        return false;
    }
    if (!vk_wait_all_acquire_fences(r)) return false;
    VkResult wait_rc = r->vk.DeviceWaitIdle(r->device);
    if (wait_rc == VK_ERROR_DEVICE_LOST || (wait_rc == VK_SUCCESS && r->device_lost)) {
        vk_destroy_swapchain(r);
        r->device_lost = true;
        return false;
    }
    if (wait_rc != VK_SUCCESS) {
        r->device_lost = true;
        return false;
    }
    vk_destroy_swapchain(r);
    if (need_surface) {
        r->surface_recreate_pending = false;
        counted = true;
        r->recreate_fails++;
        if (!vk_recreate_surface(r)) goto fail;
    }

    VkSurfaceCapabilitiesKHR caps;
    VkResult rc = r->vk.GetPhysicalDeviceSurfaceCapabilitiesKHR(r->phys_device, r->surface, &caps);
    if (rc != VK_SUCCESS) { vk_note_err(r, rc); goto fail; }
    if ((caps.supportedUsageFlags & VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT) == 0u) {
        r->surface_lost = true;
        goto fail;
    }
    VkSurfaceTransformFlagBitsKHR pre_transform = VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR;
    if (!vk_pick_pre_transform(&caps, &pre_transform)) {
        r->surface_lost = true;
        goto fail;
    }
    VkExtent2D extent = vk_pick_extent(&caps, pre_transform, r->width_px, r->height_px);
    if (extent.width == 0u || extent.height == 0u) {
        r->surface_recreate_pending = counted;
        return false;
    }
    VkColorSpaceKHR color_space;
    VkCompositeAlphaFlagBitsKHR alpha;
    if (!vk_choose_format(r, &color_space) || !vk_choose_alpha(caps.supportedCompositeAlpha, &alpha)) {
        if (!r->device_lost) r->surface_lost = true;
        goto fail;
    }

    uint32_t req_imgs = vk_pick_image_count(&caps);
    if (req_imgs == 0u) {
        r->surface_lost = true;
        goto fail;
    }

    const VkSwapchainCreateInfoKHR sci = {
        .sType = VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR,
        .surface = r->surface, .minImageCount = req_imgs,
        .imageFormat = BLOOD_VK_FORMAT, .imageColorSpace = color_space, .imageExtent = extent,
        .imageArrayLayers = 1u, .imageUsage = VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT,
        .imageSharingMode = VK_SHARING_MODE_EXCLUSIVE, .preTransform = pre_transform,
        .compositeAlpha = alpha, .presentMode = VK_PRESENT_MODE_FIFO_KHR, .clipped = VK_TRUE,
    };
    VkSwapchainKHR sc_tmp = VK_NULL_HANDLE;
    rc = r->vk.CreateSwapchainKHR(r->device, &sci, NULL, &sc_tmp);
    if (rc != VK_SUCCESS) { vk_note_err(r, rc); goto fail; }
    r->swapchain = sc_tmp;

    uint32_t n = 0u;
    rc = r->vk.GetSwapchainImagesKHR(r->device, r->swapchain, &n, NULL);
    if (rc != VK_SUCCESS || n == 0u) { if (rc != VK_SUCCESS) vk_note_err(r, rc); goto fail; }

    imgs = vk_alloc_n(n, sizeof(*imgs));
    r->image_views = vk_alloc_n(n, sizeof(*r->image_views));
    r->framebuffers = vk_alloc_n(n, sizeof(*r->framebuffers));
    r->render_finished = vk_alloc_n(n, sizeof(*r->render_finished));
    r->images_in_flight = vk_alloc_n(n, sizeof(*r->images_in_flight));
    r->image_count = n;
    if (!imgs || !r->image_views || !r->framebuffers || !r->render_finished || !r->images_in_flight) goto fail;
    rc = r->vk.GetSwapchainImagesKHR(r->device, r->swapchain, &n, imgs);
    if (rc != VK_SUCCESS || n != r->image_count) { if (rc != VK_SUCCESS) vk_note_err(r, rc); goto fail; }

    const VkSemaphoreCreateInfo sem_ci = { .sType = VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO };
    for (uint32_t i = 0u; i < n; i++) {
        const VkImageViewCreateInfo iv = {
            .sType = VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO, .image = imgs[i],
            .viewType = VK_IMAGE_VIEW_TYPE_2D, .format = BLOOD_VK_FORMAT,
            .subresourceRange = { .aspectMask = VK_IMAGE_ASPECT_COLOR_BIT, .levelCount = 1u, .layerCount = 1u },
        };
        VkImageView iv_tmp = VK_NULL_HANDLE;
        rc = r->vk.CreateImageView(r->device, &iv, NULL, &iv_tmp);
        if (rc != VK_SUCCESS) { vk_note_err(r, rc); goto fail; }
        r->image_views[i] = iv_tmp;

        const VkFramebufferCreateInfo fb = {
            .sType = VK_STRUCTURE_TYPE_FRAMEBUFFER_CREATE_INFO, .renderPass = r->render_pass,
            .attachmentCount = 1u, .pAttachments = &r->image_views[i],
            .width = extent.width, .height = extent.height, .layers = 1u,
        };
        VkFramebuffer fb_tmp = VK_NULL_HANDLE;
        rc = r->vk.CreateFramebuffer(r->device, &fb, NULL, &fb_tmp);
        if (rc != VK_SUCCESS) { vk_note_err(r, rc); goto fail; }
        r->framebuffers[i] = fb_tmp;

        VkSemaphore sem_tmp = VK_NULL_HANDLE;
        rc = r->vk.CreateSemaphore(r->device, &sem_ci, NULL, &sem_tmp);
        if (rc != VK_SUCCESS) { vk_note_err(r, rc); goto fail; }
        r->render_finished[i] = sem_tmp;
    }
    free(imgs);
    r->pre_transform = pre_transform;
    r->extent = extent;
    r->surface_recreate_pending = false;
    r->swapchain_dirty = false;
    return true;
fail:
    free(imgs);
    vk_destroy_swapchain(r);
    r->surface_recreate_pending = false;
    if (!counted && !r->device_lost) r->recreate_fails++;
    if (r->recreate_fails >= BLOOD_VK_MAX_RECREATE_FAILS) r->device_lost = true;
    return false;
}

static bool vk_check_suboptimal(BloodAndroidRenderer *r) {
    VkSurfaceCapabilitiesKHR caps;
    VkResult rc = r->vk.GetPhysicalDeviceSurfaceCapabilitiesKHR(r->phys_device, r->surface, &caps);
    if (rc == VK_ERROR_SURFACE_LOST_KHR || rc == VK_ERROR_DEVICE_LOST) {
        vk_note_err(r, rc);
        return !r->device_lost;
    }
    if (rc != VK_SUCCESS) return false;
    VkSurfaceTransformFlagBitsKHR want_t = VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR;
    if (!vk_pick_pre_transform(&caps, &want_t)) {
        r->surface_lost = true;
        r->swapchain_dirty = true;
        if (r->recreate_fails >= BLOOD_VK_MAX_RECREATE_FAILS) {
            r->device_lost = true;
            return false;
        }
        return true;
    }
    VkExtent2D want_e = vk_pick_extent(&caps, want_t, r->width_px, r->height_px);
    if (want_t != r->pre_transform || want_e.width != r->extent.width || want_e.height != r->extent.height) {
        r->swapchain_dirty = true;
        return true;
    }
    return false;
}

static bool vk_create_frames(BloodAndroidRenderer *r) {
    const VkCommandPoolCreateInfo pci = { .sType = VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO, .flags = VK_COMMAND_POOL_CREATE_TRANSIENT_BIT, .queueFamilyIndex = r->queue_family };
    const VkSemaphoreCreateInfo sci = { .sType = VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO };
    const VkFenceCreateInfo fci = { .sType = VK_STRUCTURE_TYPE_FENCE_CREATE_INFO, .flags = VK_FENCE_CREATE_SIGNALED_BIT };
    const VkFenceCreateInfo afci = { .sType = VK_STRUCTURE_TYPE_FENCE_CREATE_INFO };
    for (uint32_t i = 0u; i < BLOOD_VK_FRAMES; i++) {
        BloodVkFrame *f = &r->frames[i];
        VkCommandPool cp_tmp = VK_NULL_HANDLE;
        if (r->vk.CreateCommandPool(r->device, &pci, NULL, &cp_tmp) != VK_SUCCESS) return false;
        f->cmd_pool = cp_tmp;
        const VkCommandBufferAllocateInfo aci = { .sType = VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO, .commandPool = f->cmd_pool, .level = VK_COMMAND_BUFFER_LEVEL_PRIMARY, .commandBufferCount = 1u };
        VkCommandBuffer cb_tmp = VK_NULL_HANDLE;
        if (r->vk.AllocateCommandBuffers(r->device, &aci, &cb_tmp) != VK_SUCCESS) return false;
        f->cmd_buf = cb_tmp;
        VkSemaphore sem_tmp = VK_NULL_HANDLE;
        if (r->vk.CreateSemaphore(r->device, &sci, NULL, &sem_tmp) != VK_SUCCESS) return false;
        f->image_available = sem_tmp;
        VkFence fen_tmp = VK_NULL_HANDLE;
        if (r->vk.CreateFence(r->device, &fci, NULL, &fen_tmp) != VK_SUCCESS) return false;
        f->in_flight = fen_tmp;
        VkFence acq_tmp = VK_NULL_HANDLE;
        if (r->vk.CreateFence(r->device, &afci, NULL, &acq_tmp) != VK_SUCCESS) return false;
        f->acquire_fence = acq_tmp;
        f->acquire_fence_pending = false;
    }
    return true;
}

// Caller must have already observed f->acquire_fence signaled (WaitForFences == VK_SUCCESS).
static bool vk_reset_acquire_fence(BloodAndroidRenderer *r, BloodVkFrame *f) {
    VkResult rc = r->vk.ResetFences(r->device, 1u, &f->acquire_fence);
    if (rc == VK_SUCCESS) return true;
    vk_note_err(r, rc);
    r->vk.DestroyFence(r->device, f->acquire_fence, NULL);
    f->acquire_fence = VK_NULL_HANDLE;
    if (r->device_lost) return false;
    const VkFenceCreateInfo afci = { .sType = VK_STRUCTURE_TYPE_FENCE_CREATE_INFO };
    VkFence acq_tmp = VK_NULL_HANDLE;
    if (r->vk.CreateFence(r->device, &afci, NULL, &acq_tmp) != VK_SUCCESS) {
        r->device_lost = true;
        return false;
    }
    f->acquire_fence = acq_tmp;
    return true;
}

static bool vk_recover_sync(BloodAndroidRenderer *r, BloodVkFrame *f, bool reset_fence) {
    bool waited_acq = false;
    if (f->acquire_fence_pending && f->acquire_fence != VK_NULL_HANDLE) {
        VkResult acq_wait = r->vk.WaitForFences(r->device, 1u, &f->acquire_fence, VK_TRUE, UINT64_MAX);
        if (acq_wait == VK_SUCCESS) {
            waited_acq = true;
            f->acquire_fence_pending = false;
        } else if (acq_wait == VK_ERROR_DEVICE_LOST) {
            f->acquire_fence_pending = false;
            r->device_lost = true;
        } else {
            // Async acquire signal may still be pending; leave image_available and acquire_fence intact.
            r->device_lost = true;
            return false;
        }
    }
    VkResult wait_rc = r->vk.DeviceWaitIdle(r->device);
    if (wait_rc != VK_SUCCESS && wait_rc != VK_ERROR_DEVICE_LOST) {
        // In-flight sync objects may still be referenced by the device; leave them for teardown.
        r->device_lost = true;
        return false;
    }
    if (f->image_available != VK_NULL_HANDLE) {
        r->vk.DestroySemaphore(r->device, f->image_available, NULL);
        f->image_available = VK_NULL_HANDLE;
    }
    if (reset_fence) {
        VkFence old = f->in_flight;
        if (r->images_in_flight != NULL) {
            for (uint32_t i = 0u; i < r->image_count; i++) {
                if (r->images_in_flight[i] == old) r->images_in_flight[i] = VK_NULL_HANDLE;
            }
        }
        if (old != VK_NULL_HANDLE) {
            r->vk.DestroyFence(r->device, old, NULL);
            f->in_flight = VK_NULL_HANDLE;
        }
    }
    if (wait_rc == VK_ERROR_DEVICE_LOST || r->device_lost) {
        r->device_lost = true;
        return false;
    }
    if (waited_acq && !vk_reset_acquire_fence(r, f)) return false;
    const VkSemaphoreCreateInfo sci = { .sType = VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO };
    VkSemaphore sem_tmp = VK_NULL_HANDLE;
    if (r->vk.CreateSemaphore(r->device, &sci, NULL, &sem_tmp) != VK_SUCCESS) {
        r->device_lost = true;
        return false;
    }
    f->image_available = sem_tmp;
    if (reset_fence) {
        const VkFenceCreateInfo fci = { .sType = VK_STRUCTURE_TYPE_FENCE_CREATE_INFO, .flags = VK_FENCE_CREATE_SIGNALED_BIT };
        VkFence fen_tmp = VK_NULL_HANDLE;
        if (r->vk.CreateFence(r->device, &fci, NULL, &fen_tmp) != VK_SUCCESS) {
            r->device_lost = true;
            return false;
        }
        f->in_flight = fen_tmp;
    }
    return true;
}

void blood_vk_destroy(BloodAndroidRenderer *r) {
    if (r == NULL) return;
    bool safe_to_destroy = true;
    if (r->device != VK_NULL_HANDLE) {
        if (r->vk.DestroyDevice == NULL) {
            safe_to_destroy = false;
        } else if (r->queue != VK_NULL_HANDLE) {
            bool acq_ok = vk_wait_all_acquire_fences(r);
            VkResult wait_rc = (r->vk.DeviceWaitIdle != NULL)
                ? r->vk.DeviceWaitIdle(r->device)
                : VK_ERROR_OUT_OF_HOST_MEMORY;
            safe_to_destroy = acq_ok && (wait_rc == VK_SUCCESS || wait_rc == VK_ERROR_DEVICE_LOST);
        }
        if (safe_to_destroy) {
            vk_destroy_swapchain(r);
            if (r->render_pass != VK_NULL_HANDLE && r->vk.DestroyRenderPass != NULL) r->vk.DestroyRenderPass(r->device, r->render_pass, NULL);
            for (uint32_t i = 0u; i < BLOOD_VK_FRAMES; i++) {
                BloodVkFrame *f = &r->frames[i];
                if (f->in_flight != VK_NULL_HANDLE && r->vk.DestroyFence != NULL) r->vk.DestroyFence(r->device, f->in_flight, NULL);
                if (f->acquire_fence != VK_NULL_HANDLE && r->vk.DestroyFence != NULL) r->vk.DestroyFence(r->device, f->acquire_fence, NULL);
                if (f->image_available != VK_NULL_HANDLE && r->vk.DestroySemaphore != NULL) r->vk.DestroySemaphore(r->device, f->image_available, NULL);
                if (f->cmd_pool != VK_NULL_HANDLE && r->vk.DestroyCommandPool != NULL) r->vk.DestroyCommandPool(r->device, f->cmd_pool, NULL);
            }
            if (r->vk.DestroyDevice != NULL) r->vk.DestroyDevice(r->device, NULL);
        } else {
            free(r->framebuffers);
            free(r->image_views);
            free(r->render_finished);
            free(r->images_in_flight);
        }
    }
    if (safe_to_destroy) {
        if (r->surface != VK_NULL_HANDLE && r->instance != VK_NULL_HANDLE && r->vk.DestroySurfaceKHR != NULL)
            r->vk.DestroySurfaceKHR(r->instance, r->surface, NULL);
        if (r->instance != VK_NULL_HANDLE && r->vk.DestroyInstance != NULL) r->vk.DestroyInstance(r->instance, NULL);
        if (r->vk_lib != NULL) (void)dlclose(r->vk_lib);
    }
    free(r);
}

BloodAndroidRenderer *blood_vk_create(bool window, const char **why) {
    const char *unused;
    if (why == NULL) why = &unused;
    BloodAndroidRenderer *r = calloc(1u, sizeof(*r));
    if (r == NULL) { *why = "no memory"; return NULL; }
    r->windowed = window;
    r->pre_transform = VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR;
    r->queue_family = UINT32_MAX;

    *why = "no Vulkan 1.1 loader";
    if (!vk_load_global(r)) goto fail;
    *why = "no Vulkan instance with a window surface";
    if (!vk_create_instance(r) || !vk_load_instance(r)) goto fail;
    *why = "no Vulkan 1.1 device with the extensions";
    if (!vk_pick_physical_device(r)) goto fail;

    const float prio = 1.0f;
    const VkDeviceQueueCreateInfo qci = { .sType = VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO, .queueFamilyIndex = r->queue_family, .queueCount = 1u, .pQueuePriorities = &prio };
    const VkDeviceCreateInfo dci = {
        .sType = VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO, .queueCreateInfoCount = 1u, .pQueueCreateInfos = &qci,
        .enabledExtensionCount = window ? BLOOD_VK_DEV_EXTS : 0u, .ppEnabledExtensionNames = k_dev_exts,
    };
    VkDevice dev_tmp = VK_NULL_HANDLE;
    *why = "the Vulkan device cannot be made";
    if (r->vk.CreateDevice(r->phys_device, &dci, NULL, &dev_tmp) != VK_SUCCESS) goto fail;
    r->device = dev_tmp;
    if (!vk_load_device(r)) goto fail;
    r->vk.GetDeviceQueue(r->device, r->queue_family, 0u, &r->queue);
    if (!vk_create_frames(r)) goto fail;
    if (window && (r->render_pass = vk_create_render_pass(r, VK_IMAGE_LAYOUT_PRESENT_SRC_KHR)) == VK_NULL_HANDLE) goto fail;
    *why = NULL;
    return r;
fail:
    blood_vk_destroy(r);
    return NULL;
}

void blood_vk_handles(const BloodAndroidRenderer *r, BloodVkHandles *out) {
    *out = (BloodVkHandles){ r->instance, r->phys_device, r->device, r->queue, r->queue_family,
                             r->vk.GetInstanceProcAddr, r->vk.GetDeviceProcAddr };
}

VkRenderPass blood_vk_render_pass(BloodAndroidRenderer *r, VkImageLayout final_layout) {
    return vk_create_render_pass(r, final_layout);
}

void blood_vk_detach(BloodAndroidRenderer *r) {
    if (r == NULL || r->surface == VK_NULL_HANDLE) return;
    bool acq_ok = vk_wait_all_acquire_fences(r);
    VkResult wait_rc = r->vk.DeviceWaitIdle(r->device);
    if (!acq_ok || (wait_rc != VK_SUCCESS && wait_rc != VK_ERROR_DEVICE_LOST)) { r->device_lost = true; return; }
    if (wait_rc == VK_ERROR_DEVICE_LOST) r->device_lost = true;
    vk_destroy_swapchain(r);
    r->vk.DestroySurfaceKHR(r->instance, r->surface, NULL);
    r->surface = VK_NULL_HANDLE;
    // Semaphores a present still waits on go with the swapchain; the frames' own are used up by their submits.
    r->window = NULL;
}

bool blood_vk_attach(BloodAndroidRenderer *r, struct ANativeWindow *window) {
    if (r == NULL || !r->windowed || r->device_lost || window == NULL) return false;
    blood_vk_detach(r);
    r->window = window;
    r->surface_lost = false;
    r->recreate_fails = 0u;
    r->swapchain_dirty = true;
    return !r->device_lost && vk_recreate_surface(r);
}

// Records what `paint` draws into the image.
static bool vk_record_frame(BloodAndroidRenderer *r, const BloodVkFrame *f, uint32_t frame_idx, uint32_t img_idx, const BloodVkPaint *paint) {
    const VkCommandBufferBeginInfo bi = { .sType = VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO, .flags = VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT };
    VkResult rc = r->vk.ResetCommandPool(r->device, f->cmd_pool, 0u);
    if (rc != VK_SUCCESS) { vk_note_err(r, rc); return false; }
    rc = r->vk.BeginCommandBuffer(f->cmd_buf, &bi);
    if (rc != VK_SUCCESS) { vk_note_err(r, rc); return false; }
    paint->record(paint->self, f->cmd_buf, frame_idx, r->render_pass, r->framebuffers[img_idx], r->extent, vk_transform_rot_bits(r->pre_transform));
    rc = r->vk.EndCommandBuffer(f->cmd_buf);
    if (rc != VK_SUCCESS) { vk_note_err(r, rc); return false; }
    return true;
}

int blood_vk_present(BloodAndroidRenderer *r, uint32_t width_px, uint32_t height_px, const BloodVkPaint *paint) {
    if (r == NULL || r->device_lost) return -1;
    if (r->window == NULL || width_px == 0u || height_px == 0u) return 0;
    if (width_px != r->width_px || height_px != r->height_px) {
        r->width_px = width_px; r->height_px = height_px; r->swapchain_dirty = true;
    }

    BloodVkFrame *f = &r->frames[r->frame_index];
    if (f->in_flight == VK_NULL_HANDLE || f->image_available == VK_NULL_HANDLE ||
        f->acquire_fence == VK_NULL_HANDLE) {
        r->device_lost = true;
        return -1;
    }
    uint64_t w0 = vk_now_ns();
    VkResult rc = r->vk.WaitForFences(r->device, 1u, &f->in_flight, VK_TRUE, UINT64_MAX);
    vk_add_wait_ns(r, w0);
    if (rc != VK_SUCCESS) { vk_note_err(r, rc); goto drop; }
    if ((r->surface_lost || r->surface == VK_NULL_HANDLE || r->swapchain == VK_NULL_HANDLE || r->swapchain_dirty) &&
        !vk_recreate_swapchain(r)) goto drop;

    // Make room and write before acquiring so OOM never strands an acquired image or semaphore.
    if (!paint->prepare(paint->self, r->frame_index)) goto drop;

    if (f->acquire_fence_pending) {
        w0 = vk_now_ns();
        rc = r->vk.WaitForFences(r->device, 1u, &f->acquire_fence, VK_TRUE, UINT64_MAX);
        vk_add_wait_ns(r, w0);
        if (rc != VK_SUCCESS) { vk_note_err(r, rc); goto drop; }
        f->acquire_fence_pending = false;
        if (!vk_reset_acquire_fence(r, f)) goto drop;
    }
    uint32_t img_idx = 0u;
    w0 = vk_now_ns();
    VkResult acq = r->vk.AcquireNextImageKHR(
        r->device, r->swapchain, BLOOD_VK_ACQUIRE_TIMEOUT_NS, f->image_available, f->acquire_fence, &img_idx);
    vk_add_wait_ns(r, w0);
    if (acq == VK_TIMEOUT || acq == VK_NOT_READY) goto drop;
    if (acq != VK_SUCCESS && acq != VK_SUBOPTIMAL_KHR) {
        vk_note_err(r, acq);
        if (!r->device_lost) r->swapchain_dirty = true;
        goto drop;
    }
    f->acquire_fence_pending = true;
    if (img_idx >= r->image_count) {
        (void)vk_recover_sync(r, f, false);
        if (!r->device_lost) r->swapchain_dirty = true;
        goto drop;
    }
    bool suboptimal = (acq == VK_SUBOPTIMAL_KHR);
    if (r->images_in_flight[img_idx] != VK_NULL_HANDLE && r->images_in_flight[img_idx] != f->in_flight) {
        w0 = vk_now_ns();
        rc = r->vk.WaitForFences(r->device, 1u, &r->images_in_flight[img_idx], VK_TRUE, UINT64_MAX);
        vk_add_wait_ns(r, w0);
        if (rc != VK_SUCCESS) {
            vk_note_err(r, rc);
            (void)vk_recover_sync(r, f, false);
            if (!r->device_lost) r->swapchain_dirty = true;
            goto drop;
        }
    }
    r->images_in_flight[img_idx] = f->in_flight;

    if (!vk_record_frame(r, f, r->frame_index, img_idx, paint)) {
        (void)vk_recover_sync(r, f, false);
        if (!r->device_lost) r->swapchain_dirty = true;
        goto drop;
    }
    rc = r->vk.ResetFences(r->device, 1u, &f->in_flight);
    if (rc != VK_SUCCESS) {
        vk_note_err(r, rc);
        (void)vk_recover_sync(r, f, true);
        if (!r->device_lost) r->swapchain_dirty = true;
        goto drop;
    }
    const VkPipelineStageFlags wait_stage = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT;
    const VkSubmitInfo submit = {
        .sType = VK_STRUCTURE_TYPE_SUBMIT_INFO,
        .waitSemaphoreCount = 1u, .pWaitSemaphores = &f->image_available, .pWaitDstStageMask = &wait_stage,
        .commandBufferCount = 1u, .pCommandBuffers = &f->cmd_buf,
        .signalSemaphoreCount = 1u, .pSignalSemaphores = &r->render_finished[img_idx],
    };
    rc = r->vk.QueueSubmit(r->queue, 1u, &submit, f->in_flight);
    if (rc != VK_SUCCESS) {
        vk_note_err(r, rc);
        (void)vk_recover_sync(r, f, true);
        if (!r->device_lost) r->swapchain_dirty = true;
        goto drop;
    }
    const VkPresentInfoKHR pres_ci = {
        .sType = VK_STRUCTURE_TYPE_PRESENT_INFO_KHR,
        .waitSemaphoreCount = 1u, .pWaitSemaphores = &r->render_finished[img_idx],
        .swapchainCount = 1u, .pSwapchains = &r->swapchain, .pImageIndices = &img_idx,
    };
    w0 = vk_now_ns();
    VkResult pres = r->vk.QueuePresentKHR(r->queue, &pres_ci);
    vk_add_wait_ns(r, w0);
    r->frame_index = (r->frame_index + 1u) % BLOOD_VK_FRAMES;
    if (pres != VK_SUCCESS && pres != VK_SUBOPTIMAL_KHR) {
        vk_note_err(r, pres);
        if (!r->device_lost) r->swapchain_dirty = true;
        goto drop;
    }
    bool need_redraw = false;
    if (pres == VK_SUBOPTIMAL_KHR || suboptimal) need_redraw = vk_check_suboptimal(r);
    if (r->device_lost) return -1;
    if (!r->surface_lost && !r->swapchain_dirty) r->recreate_fails = 0u;
    if (need_redraw) {
        if (r->recreate_fails >= BLOOD_VK_MAX_RECREATE_FAILS) {
            r->device_lost = true;
            return -1;
        }
        return 0;
    }
    return 1;
drop:
    return r->device_lost ? -1 : 0;
}
