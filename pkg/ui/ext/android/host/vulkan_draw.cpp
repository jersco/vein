#include "vulkan_draw.h"
#include "layout.h"
#include "shaders_spv.h"
#include "vulkan_memory.h"
#include <algorithm>
#include <cstdio>
#include <unordered_map>
#include <utility>
#ifdef __ANDROID__
#include "moving.h"
#include <android/native_window.h>
#endif

namespace {
#ifndef __ANDROID__
constexpr uint32_t OFFSCREEN = BLOOD_VK_FRAMES;  // the slot of `read`, after those of the frames in flight
#endif
constexpr VkImageUsageFlags TEXTURE = VK_IMAGE_USAGE_SAMPLED_BIT | VK_IMAGE_USAGE_TRANSFER_DST_BIT;
constexpr VkPipelineStageFlags READERS = VK_PIPELINE_STAGE_VERTEX_SHADER_BIT | VK_PIPELINE_STAGE_FRAGMENT_SHADER_BIT;
/// Every pipeline: the shader of make-shaders.mjs it runs, the instances it reads, and whether it cuts a hole.
struct Recipe { const char *shader; Kind reads; bool hole; };
constexpr Recipe PIPELINES[] = { { "quad", QUADS, false }, { "triangle", TRIANGLES, false }, { "image", IMAGES, false }, { "stroke", STROKES, false },
                                 { "glyph", GLYPHS, false }, { "quad", QUADS, true }, { "inside", QUADS, false } };
/// The one that draws this, by its place above.
constexpr size_t which(const Draw &d) { return d.hole ? KINDS : d.plain ? KINDS + 1 : (size_t)d.kind; }
/// As pkg/ui/ext/web/shaders.js declares it.
struct Push { float view[2], scale, flip, upright[2]; int32_t rotation; };

/// Vulkan copies into a texture from a multiple of its pixel's bytes: every upload begins on a multiple of four.
constexpr size_t four(size_t n) { return (n + 3) & ~(size_t)3; }

/// Pixels waiting for the next command buffer, to be copied into a texture.
struct Pending {
    std::vector<uint8_t> bytes;
    std::vector<VkBufferImageCopy> parts;
    void add(int x, int y, int w, int h, const uint8_t *from, size_t stride, size_t pixel) {
        // Of two copies to the same place only the later one is made: a sheet that started over is written twice.
        std::erase_if(parts, [&](const VkBufferImageCopy &p) {
            return p.imageOffset.x < x + w && x < p.imageOffset.x + (int)p.imageExtent.width && p.imageOffset.y < y + h && y < p.imageOffset.y + (int)p.imageExtent.height;
        });
        const size_t at = four(bytes.size());
        bytes.resize(at + (size_t)w * h * pixel);
        for (int row = 0; row < h; row++) memcpy(bytes.data() + at + (size_t)row * w * pixel, from + (size_t)row * stride, (size_t)w * pixel);
        parts.push_back({ at, 0, 0, { VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1 }, { x, y, 0 }, { (uint32_t)w, (uint32_t)h, 1 } });
    }
    void clear() { bytes.clear(); parts.clear(); }
};
struct Texture {
    Image image;
    Pending pending;
    VkDescriptorSet set = VK_NULL_HANDLE;  // a picture's own
    VkDescriptorPool from = VK_NULL_HANDLE;
};
/// What one frame in flight writes and the chip still reads.
struct Slot {
    Buffer vertices, staging;
    Image clips;
    VkDescriptorSet clips_set = VK_NULL_HANDLE;
    size_t at[KINDS] = {};
};

class Vulkan final : public Gpu {
public:
    explicit Vulkan(VulkanOptions o) : options(std::move(o)) {}
    ~Vulkan() override { end(); release(); }
    Chip chip;

    /// Everything that does not need a window. False and `why` when it cannot be had.
    bool start(std::string &why) {
        const char *trouble = nullptr;
        renderer = blood_vk_create(options.window, &trouble);
        if (!renderer) { why = trouble; return false; }
        blood_vk_handles(renderer, &handles);
        auto properties = (PFN_vkGetPhysicalDeviceProperties)handles.instance_proc(handles.instance, "vkGetPhysicalDeviceProperties");
        if (!properties || !vk.load(handles)) { why = "Vulkan functions are missing"; return false; }
        VkPhysicalDeviceProperties p;
        properties(handles.physical, &p);
        chip = { p.deviceName, p.vendorID, p.deviceID, p.driverVersion, p.apiVersion, p.deviceType == VK_PHYSICAL_DEVICE_TYPE_CPU };
        if (options.refuse) if (const char *bad = options.refuse(chip)) { why = bad; return false; }
        longest = (int)p.limits.maxImageDimension2D;
        memcpy(uuid, p.pipelineCacheUUID, sizeof uuid);
        why = "Vulkan objects cannot be made";
        return (offscreen = blood_vk_render_pass(renderer, VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL)) && layouts() && pipelines() && own();
    }

    Window window(ANativeWindow *to) override {
        if (!options.window) return std::exchange(filled, true) ? Window::Kept : Window::Fresh;
#ifdef __ANDROID__
        if (to) ANativeWindow_acquire(to);
        if (at) { blood_vk_detach(renderer); ANativeWindow_release(at); }
#endif
        at = to;
        if (!to) return Window::Kept;
        if (!reached && options.note && !options.note->starting()) return Window::Failed;
        // A device lost while the app was away shows only now: it gets its second try here.
        if (!blood_vk_attach(renderer, at)) return again() ? Window::Fresh : Window::Failed;
        return std::exchange(filled, true) ? Window::Kept : Window::Fresh;
    }
    bool ready() const override { return !options.window || at; }
    int most() const override { return longest; }

    void sheet(Sheet which, int side) override {
        Texture &t = sheets[which];
        // Frames in flight may be reading the old one.
        vk.DeviceWaitIdle(vk.device);
        t.pending.clear();
        if (!t.image.make(vk, side, side, which == COLORS ? VK_FORMAT_R8G8B8A8_UNORM : VK_FORMAT_R8_UNORM, TEXTURE)) { broken = true; return; }
        write(sheet_set, which, t.image.view, nearest);
    }
    void upload(Sheet which, int x, int y, const Drawn &d) override { sheets[which].pending.add(x, y, d.w, d.h, d.pixels, (size_t)d.stride, which == COLORS ? 4 : 1); }

    void picture(uint32_t slot, const uint8_t *rgba, int w, int h) override {
        still(slot);
        auto i = pictures.find(slot);
        if (i != pictures.end() && (!rgba || i->second.image.w != w || i->second.image.h != h)) {
            retired.push_back({ frames, std::move(i->second) });
            pictures.erase(i);
            i = pictures.end();
        }
        if (!rgba) return;
        if (i == pictures.end()) {
            Texture t;
            if (!t.image.make(vk, w, h, VK_FORMAT_R8G8B8A8_UNORM, TEXTURE) || !(t.set = set(texture_layout, t.from))) { t.image.drop(vk); return; }
            write(t.set, 0, t.image.view, linear);
            i = pictures.emplace(slot, std::move(t)).first;
        }
        i->second.pending.clear();
        i->second.pending.add(0, 0, w, h, rgba, (size_t)w * 4, 4);
    }
#ifdef __ANDROID__
    uint32_t texture() override {
        if (!moving) moving = std::make_unique<Moving>();
        return moving->texture();
    }
    void untexture(uint32_t t) override { if (moving) moving->untexture(t); }
    /// A phone that cannot share a moving picture's buffer is left to OpenGL as a whole.
    void take(uint32_t slot, uint32_t texture, const float *matrix, int w, int h) override {
        if (options.note && !options.note->importing()) { broken = true; return; }
        AHardwareBuffer *buffer = moving ? moving->take(slot, texture, matrix, w, h) : nullptr;
        if (!buffer) { broken = true; return; }
        auto i = shared.find(buffer);
        if (i == shared.end()) {
            // The buffers of another size are gone.
            forget_shared([&](const Shared &s) { return s.slot == slot && (s.texture.image.w != w || s.texture.image.h != h); });
            Shared made{ slot, {} };
            Texture &t = made.texture;
            if (!t.image.import(vk, buffer, w, h) || !(t.set = set(texture_layout, t.from))) { t.image.drop(vk); broken = true; return; }
            write(t.set, 0, t.image.view, linear);
            i = shared.emplace(buffer, std::move(made)).first;
        }
        showing[slot] = buffer;
    }
#else
    uint32_t texture() override { return 0; }
    void untexture(uint32_t) override {}
    void take(uint32_t, uint32_t, const float *, int, int) override {}
#endif

    Shown present(const Composed &c) override {
        if (broken) return Shown::Gone;
        composed = &c;
        const BloodVkPaint paint{ this, [](void *self, uint32_t slot) { return ((Vulkan *)self)->prepare(slot); },
                                  [](void *self, VkCommandBuffer cmd, uint32_t slot, VkRenderPass pass, VkFramebuffer into, VkExtent2D extent, uint32_t rotation) { ((Vulkan *)self)->record(cmd, slot, pass, into, extent, rotation); } };
        int shown = blood_vk_present(renderer, (uint32_t)c.w, (uint32_t)c.h, &paint);
        // Not this time: a turned or resized window asks for new images first. Once more, so no frame comes late.
        if (shown == 0) shown = blood_vk_present(renderer, (uint32_t)c.w, (uint32_t)c.h, &paint);
        if (shown >= 0 && !broken) {
            if (shown) {
                reached = true;
                // A driver can die drawing what was handed over: the note goes once the chip is done with it.
                if (options.note) options.note->showed(std::exchange(drew_moving, false), [this] { return vk.DeviceWaitIdle(vk.device) == VK_SUCCESS; });
            }
            retire();
            return shown ? Shown::Yes : Shown::No;
        }
        return again() ? Shown::Again : Shown::Gone;
    }

#ifndef __ANDROID__
    bool read(const Composed &c, std::vector<uint8_t> &into) override {
        const uint32_t rotation = (uint32_t)options.turned & 3;
        const int w = rotation & 1 ? c.h : c.w, h = rotation & 1 ? c.w : c.h;
        composed = &c;
        if (!pool && !commands()) return false;
        if (vk.WaitForFences(vk.device, 1, &fence, VK_TRUE, UINT64_MAX) != VK_SUCCESS) return false;
        if (target.w != w || target.h != h) {
            if (framebuffer) vk.DestroyFramebuffer(vk.device, framebuffer, nullptr);
            framebuffer = VK_NULL_HANDLE;
            if (!target.make(vk, w, h, BLOOD_VK_FORMAT, VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | VK_IMAGE_USAGE_TRANSFER_SRC_BIT)) return false;
            const VkFramebufferCreateInfo info{ VK_STRUCTURE_TYPE_FRAMEBUFFER_CREATE_INFO, nullptr, 0, offscreen, 1, &target.view, (uint32_t)w, (uint32_t)h, 1 };
            if (vk.CreateFramebuffer(vk.device, &info, nullptr, &framebuffer) != VK_SUCCESS) return false;
        }
        const size_t size = (size_t)w * h * 4;
        if (!back.fit(vk, size) || !prepare(OFFSCREEN)) return false;
        const VkCommandBufferBeginInfo begin{ VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO, nullptr, VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT, nullptr };
        vk.ResetCommandPool(vk.device, pool, 0);
        if (vk.BeginCommandBuffer(command, &begin) != VK_SUCCESS) return false;
        record(command, OFFSCREEN, offscreen, framebuffer, { (uint32_t)w, (uint32_t)h }, rotation);
        const VkBufferImageCopy all{ 0, 0, 0, { VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1 }, {}, { (uint32_t)w, (uint32_t)h, 1 } };
        vk.CmdCopyImageToBuffer(command, target.image, VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL, back.buffer, 1, &all);
        const VkMemoryBarrier seen{ VK_STRUCTURE_TYPE_MEMORY_BARRIER, nullptr, VK_ACCESS_TRANSFER_WRITE_BIT, VK_ACCESS_HOST_READ_BIT };
        vk.CmdPipelineBarrier(command, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_PIPELINE_STAGE_HOST_BIT, 0, 1, &seen, 0, nullptr, 0, nullptr);
        if (vk.EndCommandBuffer(command) != VK_SUCCESS) return false;
        const VkSubmitInfo submit{ VK_STRUCTURE_TYPE_SUBMIT_INFO, nullptr, 0, nullptr, nullptr, 1, &command, 0, nullptr };
        vk.ResetFences(vk.device, 1, &fence);
        if (vk.QueueSubmit(handles.queue, 1, &submit, fence) != VK_SUCCESS || vk.WaitForFences(vk.device, 1, &fence, VK_TRUE, UINT64_MAX) != VK_SUCCESS) return false;
        // Turned back upright.
        into.resize(size);
        for (int y = 0; y < c.h; y++) for (int x = 0; x < c.w; x++) {
            const int from_x = rotation == 0 ? x : rotation == 1 ? c.h - 1 - y : rotation == 2 ? c.w - 1 - x : y;
            const int from_y = rotation == 0 ? y : rotation == 1 ? x : rotation == 2 ? c.h - 1 - y : c.w - 1 - x;
            memcpy(into.data() + ((size_t)y * c.w + x) * 4, back.at + ((size_t)from_y * w + from_x) * 4, 4);
        }
        retire();
        return !broken;
    }
#endif

private:
    // MARK: Once for a device

    bool layouts() {
        const VkSamplerCreateInfo sharp{ VK_STRUCTURE_TYPE_SAMPLER_CREATE_INFO, nullptr, 0, VK_FILTER_NEAREST, VK_FILTER_NEAREST, VK_SAMPLER_MIPMAP_MODE_NEAREST,
                                         VK_SAMPLER_ADDRESS_MODE_CLAMP_TO_EDGE, VK_SAMPLER_ADDRESS_MODE_CLAMP_TO_EDGE, VK_SAMPLER_ADDRESS_MODE_CLAMP_TO_EDGE };
        VkSamplerCreateInfo smooth = sharp;
        smooth.magFilter = smooth.minFilter = VK_FILTER_LINEAR;
        if (vk.CreateSampler(vk.device, &sharp, nullptr, &nearest) != VK_SUCCESS || vk.CreateSampler(vk.device, &smooth, nullptr, &linear) != VK_SUCCESS) return false;
        constexpr VkShaderStageFlags BOTH = VK_SHADER_STAGE_VERTEX_BIT | VK_SHADER_STAGE_FRAGMENT_BIT;
        const VkDescriptorSetLayoutBinding bindings[2] = { { 0, VK_DESCRIPTOR_TYPE_COMBINED_IMAGE_SAMPLER, 1, BOTH, nullptr }, { 1, VK_DESCRIPTOR_TYPE_COMBINED_IMAGE_SAMPLER, 1, BOTH, nullptr } };
        VkDescriptorSetLayoutCreateInfo info{ VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO, nullptr, 0, 1, bindings };
        if (vk.CreateDescriptorSetLayout(vk.device, &info, nullptr, &clips_layout) != VK_SUCCESS) return false;
        info.bindingCount = 2;
        if (vk.CreateDescriptorSetLayout(vk.device, &info, nullptr, &texture_layout) != VK_SUCCESS) return false;
        const VkDescriptorSetLayout sets[2] = { clips_layout, texture_layout };
        const VkPushConstantRange push{ BOTH, 0, sizeof(Push) };
        const VkPipelineLayoutCreateInfo all{ VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO, nullptr, 0, 2, sets, 1, &push };
        return vk.CreatePipelineLayout(vk.device, &all, nullptr, &layout) == VK_SUCCESS;
    }

    /// The cache on disk, when it was made by this driver for these shaders and is whole.
    struct Header { char magic[8]; char shaders[65]; uint32_t vendor, device, driver; uint8_t uuid[16]; uint64_t size, sum; };
    static uint64_t sum_of(const std::vector<uint8_t> &data) {  // FNV-1a
        uint64_t h = 0xcbf29ce484222325;
        for (uint8_t b : data) h = (h ^ b) * 0x100000001b3;
        return h;
    }
    Header header(const std::vector<uint8_t> &data) const {
        Header h{};
        memcpy(h.magic, "VEINPSO1", 8);
        snprintf(h.shaders, sizeof h.shaders, "%s", SHADERS_DIGEST);
        h.vendor = chip.vendor; h.device = chip.device; h.driver = chip.driver;
        memcpy(h.uuid, uuid, sizeof uuid);
        h.size = data.size(); h.sum = sum_of(data);
        return h;
    }
    std::string cache_file() const { return options.cache.empty() ? "" : options.cache + "/vulkan-pipelines"; }
    std::vector<uint8_t> cached() const {
        std::vector<uint8_t> data;
        FILE *f = cache_file().empty() ? nullptr : fopen(cache_file().c_str(), "rb");
        if (!f) return data;
        Header h;
        if (fread(&h, sizeof h, 1, f) == 1 && h.size < 64u << 20) {
            data.resize(h.size);
            if (fread(data.data(), 1, data.size(), f) != data.size()) data.clear();
            const Header want = header(data);
            if (memcmp(&h, &want, sizeof h)) data.clear();
        }
        fclose(f);
        return data;
    }
    void keep(VkPipelineCache from) const {
        size_t size = 0;
        if (cache_file().empty() || vk.GetPipelineCacheData(vk.device, from, &size, nullptr) != VK_SUCCESS || !size) return;
        std::vector<uint8_t> data(size);
        if (vk.GetPipelineCacheData(vk.device, from, &size, data.data()) != VK_SUCCESS) return;
        data.resize(size);
        // Whole or not at all: an app can be stopped at any time.
        const std::string fresh = cache_file() + ".new";
        FILE *f = fopen(fresh.c_str(), "wb");
        if (!f) return;
        const Header h = header(data);
        const bool all = fwrite(&h, sizeof h, 1, f) == 1 && fwrite(data.data(), 1, data.size(), f) == data.size();
        if (fclose(f) == 0 && all) rename(fresh.c_str(), cache_file().c_str());
        else remove(fresh.c_str());
    }

    bool pipelines() {
        const std::vector<uint8_t> had = cached();
        const VkPipelineCacheCreateInfo from{ VK_STRUCTURE_TYPE_PIPELINE_CACHE_CREATE_INFO, nullptr, 0, had.size(), had.data() };
        VkPipelineCache cache = VK_NULL_HANDLE;
        if (vk.CreatePipelineCache(vk.device, &from, nullptr, &cache) != VK_SUCCESS) return false;
        bool all = true;
        for (size_t i = 0; i < std::size(PIPELINES) && all; i++) all = pipeline(PIPELINES[i], cache, made[i]);
        // Written once for a driver and its shaders: every pipeline there will be is made here, so the first is whole.
        // A driver that hands back more each time, as the Android emulator's does, would have the file grow at every start.
        if (all && had.empty()) keep(cache);
        vk.DestroyPipelineCache(vk.device, cache, nullptr);
        return all;
    }
    bool pipeline(const Recipe &recipe, VkPipelineCache cache, VkPipeline &out) {
        const auto [shader, kind, hole] = recipe;
        const SpirvSource *source = nullptr;
        for (const auto &s : SPIRV) if (!strcmp(s.name, shader)) source = &s;
        VkShaderModule modules[2] = {};
        const VkShaderModuleCreateInfo vertex{ VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO, nullptr, 0, source->vertexBytes, source->vertex };
        const VkShaderModuleCreateInfo fragment{ VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO, nullptr, 0, source->fragmentBytes, source->fragment };
        bool ok = vk.CreateShaderModule(vk.device, &vertex, nullptr, &modules[0]) == VK_SUCCESS && vk.CreateShaderModule(vk.device, &fragment, nullptr, &modules[1]) == VK_SUCCESS;
        const VkPipelineShaderStageCreateInfo stages[2] = {
            { VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO, nullptr, 0, VK_SHADER_STAGE_VERTEX_BIT, modules[0], "main", nullptr },
            { VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO, nullptr, 0, VK_SHADER_STAGE_FRAGMENT_BIT, modules[1], "main", nullptr } };
        static constexpr VkFormat FORMATS[3][4] = {
            { VK_FORMAT_R32_SFLOAT, VK_FORMAT_R32G32_SFLOAT, VK_FORMAT_R32G32B32_SFLOAT, VK_FORMAT_R32G32B32A32_SFLOAT },
            { VK_FORMAT_R16_SFLOAT, VK_FORMAT_R16G16_SFLOAT, VK_FORMAT_R16G16B16_SFLOAT, VK_FORMAT_R16G16B16A16_SFLOAT },
            { VK_FORMAT_R32_UINT, VK_FORMAT_R32G32_UINT, VK_FORMAT_R32G32B32_UINT, VK_FORMAT_R32G32B32A32_UINT } };
        VkVertexInputAttributeDescription attributes[9];
        uint32_t n = 0;
        for (; n < 9 && LAYOUT[kind][n].count; n++) attributes[n] = { n, 0, FORMATS[LAYOUT[kind][n].type][LAYOUT[kind][n].count - 1], LAYOUT[kind][n].offset };
        const VkVertexInputBindingDescription instances{ 0, STRIDE[kind], VK_VERTEX_INPUT_RATE_INSTANCE };
        const VkPipelineVertexInputStateCreateInfo input{ VK_STRUCTURE_TYPE_PIPELINE_VERTEX_INPUT_STATE_CREATE_INFO, nullptr, 0, 1, &instances, n, attributes };
        const VkPipelineInputAssemblyStateCreateInfo triangles{ VK_STRUCTURE_TYPE_PIPELINE_INPUT_ASSEMBLY_STATE_CREATE_INFO, nullptr, 0, VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST, VK_FALSE };
        const VkPipelineViewportStateCreateInfo view{ VK_STRUCTURE_TYPE_PIPELINE_VIEWPORT_STATE_CREATE_INFO, nullptr, 0, 1, nullptr, 1, nullptr };
        VkPipelineRasterizationStateCreateInfo raster{ VK_STRUCTURE_TYPE_PIPELINE_RASTERIZATION_STATE_CREATE_INFO };
        raster.lineWidth = 1;
        const VkPipelineMultisampleStateCreateInfo samples{ VK_STRUCTURE_TYPE_PIPELINE_MULTISAMPLE_STATE_CREATE_INFO, nullptr, 0, VK_SAMPLE_COUNT_1_BIT };
        // Colors come multiplied with their alpha. A hole takes the alpha under it away.
        const VkPipelineColorBlendAttachmentState over{ VK_TRUE, VK_BLEND_FACTOR_ONE, VK_BLEND_FACTOR_ONE_MINUS_SRC_ALPHA, VK_BLEND_OP_ADD,
                                                        hole ? VK_BLEND_FACTOR_ZERO : VK_BLEND_FACTOR_ONE, VK_BLEND_FACTOR_ONE_MINUS_SRC_ALPHA, VK_BLEND_OP_ADD, 0xF };
        const VkPipelineColorBlendStateCreateInfo blend{ VK_STRUCTURE_TYPE_PIPELINE_COLOR_BLEND_STATE_CREATE_INFO, nullptr, 0, VK_FALSE, VK_LOGIC_OP_COPY, 1, &over, {} };
        const VkDynamicState varies[2] = { VK_DYNAMIC_STATE_VIEWPORT, VK_DYNAMIC_STATE_SCISSOR };
        const VkPipelineDynamicStateCreateInfo dynamic{ VK_STRUCTURE_TYPE_PIPELINE_DYNAMIC_STATE_CREATE_INFO, nullptr, 0, 2, varies };
        const VkGraphicsPipelineCreateInfo info{ VK_STRUCTURE_TYPE_GRAPHICS_PIPELINE_CREATE_INFO, nullptr, 0, 2, stages, &input, &triangles, nullptr, &view, &raster, &samples, nullptr,
                                                 &blend, &dynamic, layout, offscreen, 0, VK_NULL_HANDLE, -1 };
        ok = ok && vk.CreateGraphicsPipelines(vk.device, cache, 1, &info, nullptr, &out) == VK_SUCCESS;
        for (VkShaderModule m : modules) if (m) vk.DestroyShaderModule(vk.device, m, nullptr);
        return ok;
    }

    /// What `read` draws with, and the sets that are there from the start.
    bool own() {
        VkDescriptorPool from;
        for (Slot &s : slots) if (!(s.clips_set = set(clips_layout, from))) return false;
        return (sheet_set = set(texture_layout, from));
    }
#ifndef __ANDROID__
    /// What `read` hands the chip its work in.
    bool commands() {
        const VkCommandPoolCreateInfo of{ VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO, nullptr, VK_COMMAND_POOL_CREATE_TRANSIENT_BIT, handles.queue_family };
        const VkFenceCreateInfo done{ VK_STRUCTURE_TYPE_FENCE_CREATE_INFO, nullptr, VK_FENCE_CREATE_SIGNALED_BIT };
        if (vk.CreateCommandPool(vk.device, &of, nullptr, &pool) != VK_SUCCESS || vk.CreateFence(vk.device, &done, nullptr, &fence) != VK_SUCCESS) return false;
        const VkCommandBufferAllocateInfo one{ VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO, nullptr, pool, VK_COMMAND_BUFFER_LEVEL_PRIMARY, 1 };
        return vk.AllocateCommandBuffers(vk.device, &one, &command) == VK_SUCCESS;
    }
#endif
    VkDescriptorSet set(VkDescriptorSetLayout of, VkDescriptorPool &from) {
        VkDescriptorSet out = VK_NULL_HANDLE;
        auto in = [&](VkDescriptorPool p) {
            const VkDescriptorSetAllocateInfo info{ VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO, nullptr, p, 1, &of };
            from = p;
            return vk.AllocateDescriptorSets(vk.device, &info, &out) == VK_SUCCESS;
        };
        // The newest first. An older one has room again where pictures have gone.
        for (size_t i = sets_pools.size(); i--;) if (in(sets_pools[i])) return out;
        const VkDescriptorPoolSize size{ VK_DESCRIPTOR_TYPE_COMBINED_IMAGE_SAMPLER, 256 };
        const VkDescriptorPoolCreateInfo more{ VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO, nullptr, VK_DESCRIPTOR_POOL_CREATE_FREE_DESCRIPTOR_SET_BIT, 128, 1, &size };
        VkDescriptorPool made;
        if (vk.CreateDescriptorPool(vk.device, &more, nullptr, &made) != VK_SUCCESS) return VK_NULL_HANDLE;
        sets_pools.push_back(made);
        return in(made) ? out : VK_NULL_HANDLE;
    }
    void write(VkDescriptorSet into, uint32_t binding, VkImageView view, VkSampler sampler) {
        const VkDescriptorImageInfo image{ sampler, view, VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL };
        const VkWriteDescriptorSet w{ VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET, nullptr, into, binding, 0, 1, VK_DESCRIPTOR_TYPE_COMBINED_IMAGE_SAMPLER, &image, nullptr, nullptr };
        vk.UpdateDescriptorSets(vk.device, 1, &w, 0, nullptr);
    }

    // MARK: A frame

    static size_t clip_rows(const Composed &c) { return std::max<size_t>(1, (c.clipCount + 255) / 256); }
    static constexpr size_t CLIP_ROW = 512 * 16;  // bytes: 512 texels of four floats

    /// Writes what the frame reads into the slot's own memory, which the chip is done with.
    bool prepare(uint32_t slot) {
        const Composed &c = *composed;
        Slot &s = slots[slot];
        size_t size = 0;
        for (int k = 0; k < KINDS; k++) { s.at[k] = size; size += ((size_t)c.of[k].count * STRIDE[k] + 15) & ~(size_t)15; }
        if (!s.vertices.fit(vk, std::max<size_t>(size, 16))) return false;
        for (int k = 0; k < KINDS; k++) if (c.of[k].count) memcpy(s.vertices.at + s.at[k], c.of[k].data, (size_t)c.of[k].count * STRIDE[k]);

        const size_t rows = clip_rows(c);
        if ((size_t)s.clips.h < rows) {
            if (!s.clips.make(vk, 512, (int)std::max<size_t>(4, rows * 2), VK_FORMAT_R32G32B32A32_SFLOAT, TEXTURE)) return false;
            write(s.clips_set, 0, s.clips.view, nearest);
        }
        size_t staged = rows * CLIP_ROW;
        each_texture([&](Texture &t) { staged += four(t.pending.bytes.size()); });
        if (!s.staging.fit(vk, staged)) return false;
        memset(s.staging.at, 0, rows * CLIP_ROW);
        if (c.clipCount) memcpy(s.staging.at, c.clips, (size_t)c.clipCount * 32);
        size_t at = rows * CLIP_ROW;
        each_texture([&](Texture &t) {
            if (!t.pending.bytes.empty()) memcpy(s.staging.at + at, t.pending.bytes.data(), t.pending.bytes.size());
            at += four(t.pending.bytes.size());
        });
        return true;
    }
    template <class Do> void each_texture(Do run) {
        for (Texture &t : sheets) if (t.image.image) run(t);
        for (auto &[slot, t] : pictures) run(t);
    }

    /// Copies from the staging buffer, between what read the image before and what reads it next.
    void fill(VkCommandBuffer cmd, Image &image, VkBuffer from, const VkBufferImageCopy *parts, uint32_t n) {
        change(vk, cmd, image.image, image.filled ? VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL : VK_IMAGE_LAYOUT_UNDEFINED, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL,
               READERS, 0, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_ACCESS_TRANSFER_WRITE_BIT);
        if (n) vk.CmdCopyBufferToImage(cmd, from, image.image, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, n, parts);
        change(vk, cmd, image.image, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL,
               VK_PIPELINE_STAGE_TRANSFER_BIT, VK_ACCESS_TRANSFER_WRITE_BIT, READERS, VK_ACCESS_SHADER_READ_BIT);
        image.filled = true;
    }

    void record(VkCommandBuffer cmd, uint32_t slot, VkRenderPass pass, VkFramebuffer into, VkExtent2D extent, uint32_t rotation) {
        const Composed &c = *composed;
        Slot &s = slots[slot];
        drew_moving = false;
        const size_t rows = clip_rows(c);
        const VkBufferImageCopy clips{ 0, 0, 0, { VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1 }, {}, { 512, (uint32_t)rows, 1 } };
        fill(cmd, s.clips, s.staging.buffer, &clips, 1);
        size_t at = rows * CLIP_ROW;
        each_texture([&](Texture &t) {
            std::vector<VkBufferImageCopy> parts = t.pending.parts;
            for (auto &p : parts) p.bufferOffset += at;
            at += four(t.pending.bytes.size());
            if (!parts.empty() || !t.image.filled) fill(cmd, t.image, s.staging.buffer, parts.data(), (uint32_t)parts.size());
            t.pending.clear();
        });

        borrow(cmd, true);
        const VkClearValue clear{};
        const VkRenderPassBeginInfo begin{ VK_STRUCTURE_TYPE_RENDER_PASS_BEGIN_INFO, nullptr, pass, into, { {}, extent }, 1, &clear };
        vk.CmdBeginRenderPass(cmd, &begin, VK_SUBPASS_CONTENTS_INLINE);
        const VkViewport whole{ 0, 0, (float)extent.width, (float)extent.height, 0, 1 };
        vk.CmdSetViewport(cmd, 0, 1, &whole);
        const Push push{ { c.width, c.height }, c.scale, (float)c.h, { (float)c.w, (float)c.h }, (int32_t)rotation };
        vk.CmdPushConstants(cmd, layout, VK_SHADER_STAGE_VERTEX_BIT | VK_SHADER_STAGE_FRAGMENT_BIT, 0, sizeof push, &push);
        vk.CmdBindDescriptorSets(cmd, VK_PIPELINE_BIND_POINT_GRAPHICS, layout, 0, 1, &s.clips_set, 0, nullptr);
        VkPipeline bound = VK_NULL_HANDLE;
        for (const Draw &d : c.draws) {
            VkDescriptorSet textures = sheet_set;
            if (d.kind == IMAGES && !(textures = of_picture(d.picture))) continue;
            const VkPipeline want = made[which(d)];
            if (want != bound) {
                vk.CmdBindPipeline(cmd, VK_PIPELINE_BIND_POINT_GRAPHICS, bound = want);
                const VkDeviceSize offset = s.at[d.kind];
                vk.CmdBindVertexBuffers(cmd, 0, 1, &s.vertices.buffer, &offset);
            }
            if (d.kind == IMAGES || d.kind == GLYPHS) vk.CmdBindDescriptorSets(cmd, VK_PIPELINE_BIND_POINT_GRAPHICS, layout, 1, 1, &textures, 0, nullptr);
            const VkRect2D part = turned(d.only, extent, rotation);
            vk.CmdSetScissor(cmd, 0, 1, &part);
            vk.CmdDraw(cmd, 6, d.count, 0, d.first);
        }
        vk.CmdEndRenderPass(cmd);
        borrow(cmd, false);
    }
    VkDescriptorSet of_picture(uint32_t slot) {
#ifdef __ANDROID__
        if (auto moved = showing.find(slot); moved != showing.end()) { drew_moving = true; return shared.at(moved->second).texture.set; }
#endif
        auto p = pictures.find(slot);
        return p == pictures.end() || !p->second.image.filled ? VK_NULL_HANDLE : p->second.set;
    }
    /// The moving pictures' buffers are OpenGL's between frames: taken over for the drawing and given back after it.
    void borrow(VkCommandBuffer cmd, bool take) {
#ifdef __ANDROID__
        constexpr auto OURS = VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL, THEIRS = VK_IMAGE_LAYOUT_GENERAL;
        for (auto &[slot, buffer] : showing) {
            const VkImage image = shared.at(buffer).texture.image.image;
            if (take) change(vk, cmd, image, THEIRS, OURS, VK_PIPELINE_STAGE_FRAGMENT_SHADER_BIT, 0, VK_PIPELINE_STAGE_FRAGMENT_SHADER_BIT, VK_ACCESS_SHADER_READ_BIT, VK_QUEUE_FAMILY_FOREIGN_EXT, handles.queue_family);
            else change(vk, cmd, image, OURS, THEIRS, VK_PIPELINE_STAGE_FRAGMENT_SHADER_BIT, 0, VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT, 0, handles.queue_family, VK_QUEUE_FAMILY_FOREIGN_EXT);
        }
#else
        (void)cmd; (void)take;
#endif
    }
    /// The slot holds no moving picture any more.
    void still(uint32_t slot) {
#ifdef __ANDROID__
        showing.erase(slot);
        forget_shared([&](const Shared &s) { return s.slot == slot; });
        if (moving) moving->forget(slot);
#else
        (void)slot;
#endif
    }
#ifdef __ANDROID__
    template <class Which> void forget_shared(Which gone) {
        std::erase_if(shared, [&](auto &one) {
            if (!gone(one.second)) return false;
            std::erase_if(showing, [&](auto &s) { return s.second == one.first; });
            retired.push_back({ frames, std::move(one.second.texture) });
            return true;
        });
    }
#endif
    /// Pixels of the upright picture, where they are in one that lies turned.
    static VkRect2D turned(const Box &b, VkExtent2D e, uint32_t rotation) {
        const int w = (int)(rotation & 1 ? e.height : e.width), h = (int)(rotation & 1 ? e.width : e.height);
        const int x0 = std::clamp(b.x0, 0, w), x1 = std::clamp(b.x1, x0, w), y0 = std::clamp(b.y0, 0, h), y1 = std::clamp(b.y1, y0, h);
        const auto wide = (uint32_t)(x1 - x0), high = (uint32_t)(y1 - y0);
        switch (rotation) {
            case 1: return { { h - y1, x0 }, { high, wide } };
            case 2: return { { w - x1, h - y1 }, { wide, high } };
            case 3: return { { y0, w - x1 }, { high, wide } };
            default: return { { x0, y0 }, { wide, high } };
        }
    }

    // MARK: Going

    void drop(Texture &t) {
        if (t.set) vk.FreeDescriptorSets(vk.device, t.from, 1, &t.set);
        t.image.drop(vk);
        t.set = VK_NULL_HANDLE;
    }
    /// What no frame in flight can still be reading.
    void retire() {
        frames++;
        std::erase_if(retired, [&](auto &old) { if (frames < old.first + BLOOD_VK_FRAMES + 1) return false; drop(old.second); return true; });
    }
    /// The device was lost: one more with all that was on the old one gone. Not a second time.
    bool again() {
        if (restarted || broken) return false;
        restarted = true;
        end();
        // As new as the first.
        reached = false;
        if (options.note && !options.note->starting()) return false;
        std::string why;
        if (!start(why)) { say(true, "Vulkan cannot start again: %s", why.c_str()); return false; }
        return !at || blood_vk_attach(renderer, at);
    }
    void end() {
        if (!renderer) return;
        if (vk.device) {
            vk.DeviceWaitIdle(vk.device);
            for (auto &[slot, t] : pictures) drop(t);
#ifdef __ANDROID__
            for (auto &[buffer, s] : shared) drop(s.texture);
#endif
            for (auto &old : retired) drop(old.second);
            for (Texture &t : sheets) { t.image.drop(vk); t.pending.clear(); }
            for (Slot &s : slots) { s.vertices.drop(vk); s.staging.drop(vk); s.clips.drop(vk); }
#ifndef __ANDROID__
            back.drop(vk);
            target.drop(vk);
            if (framebuffer) vk.DestroyFramebuffer(vk.device, framebuffer, nullptr);
            if (fence) vk.DestroyFence(vk.device, fence, nullptr);
            if (pool) vk.DestroyCommandPool(vk.device, pool, nullptr);
            framebuffer = VK_NULL_HANDLE; fence = VK_NULL_HANDLE; pool = VK_NULL_HANDLE;
#endif
            for (VkPipeline p : made) if (p) vk.DestroyPipeline(vk.device, p, nullptr);
            if (layout) vk.DestroyPipelineLayout(vk.device, layout, nullptr);
            for (VkDescriptorPool p : sets_pools) vk.DestroyDescriptorPool(vk.device, p, nullptr);
            if (clips_layout) vk.DestroyDescriptorSetLayout(vk.device, clips_layout, nullptr);
            if (texture_layout) vk.DestroyDescriptorSetLayout(vk.device, texture_layout, nullptr);
            if (nearest) vk.DestroySampler(vk.device, nearest, nullptr);
            if (linear) vk.DestroySampler(vk.device, linear, nullptr);
            if (offscreen) vk.DestroyRenderPass(vk.device, offscreen, nullptr);
        }
        pictures.clear(); retired.clear(); sets_pools.clear();
#ifdef __ANDROID__
        shared.clear(); showing.clear();
#endif
        layout = VK_NULL_HANDLE;
        clips_layout = texture_layout = VK_NULL_HANDLE; nearest = linear = VK_NULL_HANDLE; offscreen = VK_NULL_HANDLE; sheet_set = VK_NULL_HANDLE;
        for (VkPipeline &p : made) p = VK_NULL_HANDLE;
        vk = {};
        blood_vk_destroy(renderer);
        renderer = nullptr;
    }
    void release() {
#ifdef __ANDROID__
        if (at) ANativeWindow_release(at);
#endif
        at = nullptr;
    }

    VulkanOptions options;
    BloodAndroidRenderer *renderer = nullptr;
    BloodVkHandles handles{};
    Fns vk;
    uint8_t uuid[16] = {};
    int longest = 0;
    ANativeWindow *at = nullptr;
    bool filled = false, restarted = false, broken = false;
    bool reached = false;      // A frame of this device has reached the screen.
    bool drew_moving = false;  // The frame being made has a camera or a video in it.
    const Composed *composed = nullptr;

    VkRenderPass offscreen = VK_NULL_HANDLE;
    VkSampler nearest = VK_NULL_HANDLE, linear = VK_NULL_HANDLE;
    VkDescriptorSetLayout clips_layout = VK_NULL_HANDLE, texture_layout = VK_NULL_HANDLE;
    VkPipelineLayout layout = VK_NULL_HANDLE;
    VkPipeline made[std::size(PIPELINES)] = {};  // one for each recipe, in their order
    std::vector<VkDescriptorPool> sets_pools;
    Slot slots[BLOOD_VK_FRAMES + 1];
    Texture sheets[2];
    VkDescriptorSet sheet_set = VK_NULL_HANDLE;
    std::unordered_map<uint32_t, Texture> pictures;
#ifdef __ANDROID__
    struct Shared { uint32_t slot; Texture texture; };
    std::unique_ptr<Moving> moving;
    std::unordered_map<AHardwareBuffer *, Shared> shared;      // the buffers moving pictures take turns in
    std::unordered_map<uint32_t, AHardwareBuffer *> showing;  // and the one each slot shows now
#endif
    std::vector<std::pair<uint64_t, Texture>> retired;
    uint64_t frames = 0;

#ifndef __ANDROID__
    VkCommandPool pool = VK_NULL_HANDLE;
    VkCommandBuffer command = VK_NULL_HANDLE;
    VkFence fence = VK_NULL_HANDLE;
    Image target;
    VkFramebuffer framebuffer = VK_NULL_HANDLE;
    Buffer back;
#endif
};
}

std::unique_ptr<Gpu> vulkan(const VulkanOptions &options, std::string &why) {
    auto made = std::make_unique<Vulkan>(options);
    if (!made->start(why)) return nullptr;
    why.clear();
    return made;
}

Chip chip_of(const Gpu &gpu) { return static_cast<const Vulkan &>(gpu).chip; }
