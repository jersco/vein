// What vulkan_android.c does when a frame cannot be shown, and when the surface or the device goes: a driver that
// answers as told stands in for a real one. After the renderer tests of Blood's vulkan_android_test.c, of which only the
// lifecycle is ours. Run by scripts/test/android-backends.sh.
#include "../../../android/host/vulkan_android.c"
#include <stdio.h>
#include <string.h>

static int failed;
#define CHECK(x) do { if (!(x)) { fprintf(stderr, "vulkan_android_test.c:%d: %s\n", __LINE__, #x); failed++; } } while (0)
#define HANDLE(T, n) ((T)(uintptr_t)(n))

// What the fake driver answers next, and what it was asked.
static VkResult on_acquire, on_submit, on_present, on_idle;
static int acquired, submitted, presented, recorded, devices_destroyed, swapchains_destroyed, surfaces_destroyed;
static uint32_t turned;
static bool ready;

static VKAPI_ATTR VkResult VKAPI_CALL wait_fences(VkDevice d, uint32_t n, const VkFence *f, VkBool32 all, uint64_t t) { (void)d; (void)n; (void)f; (void)all; (void)t; return VK_SUCCESS; }
static VKAPI_ATTR VkResult VKAPI_CALL reset_fences(VkDevice d, uint32_t n, const VkFence *f) { (void)d; (void)n; (void)f; return VK_SUCCESS; }
static VKAPI_ATTR VkResult VKAPI_CALL acquire(VkDevice d, VkSwapchainKHR s, uint64_t t, VkSemaphore a, VkFence f, uint32_t *i) { (void)d; (void)s; (void)t; (void)a; (void)f; acquired++; *i = 0; return on_acquire; }
static VKAPI_ATTR VkResult VKAPI_CALL submit(VkQueue q, uint32_t n, const VkSubmitInfo *s, VkFence f) { (void)q; (void)n; (void)s; (void)f; submitted++; return on_submit; }
static VKAPI_ATTR VkResult VKAPI_CALL present_queue(VkQueue q, const VkPresentInfoKHR *p) { (void)q; (void)p; presented++; return on_present; }
static VKAPI_ATTR VkResult VKAPI_CALL reset_pool(VkDevice d, VkCommandPool p, VkCommandPoolResetFlags f) { (void)d; (void)p; (void)f; return VK_SUCCESS; }
static VKAPI_ATTR VkResult VKAPI_CALL begin(VkCommandBuffer c, const VkCommandBufferBeginInfo *i) { (void)c; (void)i; return VK_SUCCESS; }
static VKAPI_ATTR VkResult VKAPI_CALL end(VkCommandBuffer c) { (void)c; return VK_SUCCESS; }
static VKAPI_ATTR VkResult VKAPI_CALL idle(VkDevice d) { (void)d; return on_idle; }
static VKAPI_ATTR VkResult VKAPI_CALL new_semaphore(VkDevice d, const VkSemaphoreCreateInfo *i, const VkAllocationCallbacks *a, VkSemaphore *out) { (void)d; (void)i; (void)a; *out = HANDLE(VkSemaphore, 40); return VK_SUCCESS; }
static VKAPI_ATTR VkResult VKAPI_CALL new_fence(VkDevice d, const VkFenceCreateInfo *i, const VkAllocationCallbacks *a, VkFence *out) { (void)d; (void)i; (void)a; *out = HANDLE(VkFence, 41); return VK_SUCCESS; }
static VKAPI_ATTR void VKAPI_CALL drop_semaphore(VkDevice d, VkSemaphore s, const VkAllocationCallbacks *a) { (void)d; (void)s; (void)a; }
static VKAPI_ATTR void VKAPI_CALL drop_fence(VkDevice d, VkFence f, const VkAllocationCallbacks *a) { (void)d; (void)f; (void)a; }
static VKAPI_ATTR void VKAPI_CALL drop_pool(VkDevice d, VkCommandPool p, const VkAllocationCallbacks *a) { (void)d; (void)p; (void)a; }
static VKAPI_ATTR void VKAPI_CALL drop_framebuffer(VkDevice d, VkFramebuffer f, const VkAllocationCallbacks *a) { (void)d; (void)f; (void)a; }
static VKAPI_ATTR void VKAPI_CALL drop_view(VkDevice d, VkImageView v, const VkAllocationCallbacks *a) { (void)d; (void)v; (void)a; }
static VKAPI_ATTR void VKAPI_CALL drop_pass(VkDevice d, VkRenderPass p, const VkAllocationCallbacks *a) { (void)d; (void)p; (void)a; }
static VKAPI_ATTR void VKAPI_CALL drop_swapchain(VkDevice d, VkSwapchainKHR s, const VkAllocationCallbacks *a) { (void)d; (void)s; (void)a; swapchains_destroyed++; }
static VKAPI_ATTR void VKAPI_CALL drop_surface(VkInstance i, VkSurfaceKHR s, const VkAllocationCallbacks *a) { (void)i; (void)s; (void)a; surfaces_destroyed++; }
static VKAPI_ATTR void VKAPI_CALL drop_device(VkDevice d, const VkAllocationCallbacks *a) { (void)d; (void)a; devices_destroyed++; }

static VkRenderPassCreateInfo pass;
static VkAttachmentDescription attachment;
static VkSubpassDependency waits[4];
static VKAPI_ATTR VkResult VKAPI_CALL new_pass(VkDevice d, const VkRenderPassCreateInfo *i, const VkAllocationCallbacks *a, VkRenderPass *out) {
    (void)d; (void)a;
    pass = *i; attachment = i->pAttachments[0];
    memcpy(waits, i->pDependencies, i->dependencyCount * sizeof *waits);
    *out = HANDLE(VkRenderPass, 42);
    return VK_SUCCESS;
}

static bool prepare(void *self, uint32_t slot) { (void)self; (void)slot; return ready; }
static void record(void *self, VkCommandBuffer c, uint32_t slot, VkRenderPass p, VkFramebuffer f, VkExtent2D e, uint32_t rotation) {
    (void)self; (void)c; (void)slot; (void)p; (void)f; (void)e;
    recorded++; turned = rotation;
}
static const BloodVkPaint PAINT = { NULL, prepare, record };

/// A renderer with a window and a swapchain of one image, all of it made up.
static BloodAndroidRenderer *renderer(void) {
    on_acquire = on_submit = on_present = on_idle = VK_SUCCESS;
    acquired = submitted = presented = recorded = devices_destroyed = swapchains_destroyed = surfaces_destroyed = 0;
    ready = true;
    BloodAndroidRenderer *r = calloc(1, sizeof *r);
    r->windowed = true;
    r->device = HANDLE(VkDevice, 1); r->queue = HANDLE(VkQueue, 2); r->surface = HANDLE(VkSurfaceKHR, 3); r->swapchain = HANDLE(VkSwapchainKHR, 4);
    r->window = HANDLE(struct ANativeWindow *, 5);
    r->pre_transform = VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR;
    r->width_px = r->height_px = 64; r->extent = (VkExtent2D){ 64, 64 };
    r->image_count = 1;
    r->framebuffers = calloc(1, sizeof *r->framebuffers); r->image_views = calloc(1, sizeof *r->image_views);
    r->render_finished = calloc(1, sizeof *r->render_finished); r->images_in_flight = calloc(1, sizeof *r->images_in_flight);
    for (uint32_t i = 0; i < BLOOD_VK_FRAMES; i++)
        r->frames[i] = (BloodVkFrame){ HANDLE(VkCommandPool, 10 + i), HANDLE(VkCommandBuffer, 12 + i), HANDLE(VkSemaphore, 14 + i), HANDLE(VkFence, 16 + i), HANDLE(VkFence, 18 + i), false };
    r->vk.WaitForFences = wait_fences; r->vk.ResetFences = reset_fences; r->vk.AcquireNextImageKHR = acquire; r->vk.QueueSubmit = submit;
    r->vk.QueuePresentKHR = present_queue; r->vk.ResetCommandPool = reset_pool; r->vk.BeginCommandBuffer = begin; r->vk.EndCommandBuffer = end;
    r->vk.DeviceWaitIdle = idle; r->vk.CreateSemaphore = new_semaphore; r->vk.CreateFence = new_fence; r->vk.DestroySemaphore = drop_semaphore;
    r->vk.DestroyFence = drop_fence; r->vk.DestroyCommandPool = drop_pool; r->vk.DestroyFramebuffer = drop_framebuffer; r->vk.DestroyImageView = drop_view;
    r->vk.DestroyRenderPass = drop_pass; r->vk.DestroySwapchainKHR = drop_swapchain; r->vk.DestroySurfaceKHR = drop_surface; r->vk.DestroyDevice = drop_device;
    return r;
}
static int show(BloodAndroidRenderer *r) { return blood_vk_present(r, 64, 64, &PAINT); }

int main(void) {
    BloodAndroidRenderer *r = renderer();
    CHECK(show(r) == 1);
    CHECK(recorded == 1 && submitted == 1 && presented == 1 && turned == 0);

    // A turned screen is drawn turned.
    r->pre_transform = VK_SURFACE_TRANSFORM_ROTATE_90_BIT_KHR;
    CHECK(show(r) == 1 && turned == 1);
    r->pre_transform = VK_SURFACE_TRANSFORM_ROTATE_270_BIT_KHR;
    CHECK(show(r) == 1 && turned == 3);

    // The pipelines are made for the pass that draws off screen and used in the window's: a driver takes that only when
    // the two differ in nothing but the layout the picture ends in.
    r->vk.CreateRenderPass = new_pass;
    CHECK(blood_vk_render_pass(r, VK_IMAGE_LAYOUT_PRESENT_SRC_KHR) != VK_NULL_HANDLE);
    const uint32_t count = pass.dependencyCount;
    VkSubpassDependency in_window[4];
    memcpy(in_window, waits, sizeof waits);
    const VkAttachmentDescription shown = attachment;
    CHECK(blood_vk_render_pass(r, VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL) != VK_NULL_HANDLE);
    CHECK(pass.dependencyCount == count && !memcmp(waits, in_window, count * sizeof *waits));
    CHECK(attachment.format == shown.format && attachment.samples == shown.samples);

    // What cannot be written is not asked for: no image is taken and none is left hanging.
    ready = false;
    CHECK(show(r) == 0 && acquired == 3);
    ready = true;

    // No image in time: try again, with the same swapchain.
    on_acquire = VK_TIMEOUT;
    CHECK(show(r) == 0 && !r->swapchain_dirty && !r->device_lost);
    // The window changed size: a new swapchain next time.
    on_acquire = VK_ERROR_OUT_OF_DATE_KHR;
    CHECK(show(r) == 0 && r->swapchain_dirty && !r->surface_lost);
    free(r->framebuffers); free(r->image_views); free(r->render_finished); free(r->images_in_flight); free(r);

    // The surface went: it is made again next time.
    r = renderer();
    on_acquire = VK_ERROR_SURFACE_LOST_KHR;
    CHECK(show(r) == 0 && r->surface_lost && r->swapchain_dirty && !r->device_lost);
    blood_vk_destroy(r);

    // A lost device stays lost, and the driver is not asked again.
    r = renderer();
    on_submit = VK_ERROR_DEVICE_LOST;
    on_idle = VK_ERROR_DEVICE_LOST;
    CHECK(show(r) == -1);
    const int asked = acquired;
    CHECK(show(r) == -1 && acquired == asked);
    blood_vk_destroy(r);
    CHECK(devices_destroyed == 1);

    // The window goes and the device stays: nothing is drawn until another comes.
    r = renderer();
    blood_vk_detach(r);
    CHECK(swapchains_destroyed == 1 && surfaces_destroyed == 1 && devices_destroyed == 0);
    CHECK(show(r) == 0 && acquired == 0 && !r->device_lost);
    blood_vk_destroy(r);
    CHECK(devices_destroyed == 1);

    // A device that does not come to rest is left alone: tearing it down could crash in the driver.
    r = renderer();
    on_idle = VK_ERROR_OUT_OF_HOST_MEMORY;
    blood_vk_destroy(r);
    CHECK(devices_destroyed == 0 && swapchains_destroyed == 0);

    if (failed) fprintf(stderr, "%d checks failed\n", failed);
    else puts("vulkan_android.c: every check holds.");
    return failed ? 1 : 0;
}
