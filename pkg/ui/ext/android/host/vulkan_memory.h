// Vulkan's buffers and images, with their memory, and the functions they are made with.
#pragma once
#include "../../../android/host/vulkan_android.h"
#include <cstring>

#define VK_DRAW_FNS(X) \
    X(AllocateMemory) X(FreeMemory) X(MapMemory) X(CreateBuffer) X(DestroyBuffer) X(GetBufferMemoryRequirements) X(BindBufferMemory) \
    X(CreateImage) X(DestroyImage) X(GetImageMemoryRequirements) X(BindImageMemory) X(CreateImageView) X(DestroyImageView) \
    X(CreateSampler) X(DestroySampler) X(CreateDescriptorSetLayout) X(DestroyDescriptorSetLayout) X(CreateDescriptorPool) X(DestroyDescriptorPool) \
    X(AllocateDescriptorSets) X(FreeDescriptorSets) X(UpdateDescriptorSets) X(CreatePipelineLayout) X(DestroyPipelineLayout) \
    X(CreateShaderModule) X(DestroyShaderModule) X(CreatePipelineCache) X(DestroyPipelineCache) X(GetPipelineCacheData) \
    X(CreateGraphicsPipelines) X(DestroyPipeline) X(CreateFramebuffer) X(DestroyFramebuffer) X(DestroyRenderPass) \
    X(CreateCommandPool) X(DestroyCommandPool) X(ResetCommandPool) X(AllocateCommandBuffers) X(BeginCommandBuffer) X(EndCommandBuffer) \
    X(CreateFence) X(DestroyFence) X(WaitForFences) X(ResetFences) X(QueueSubmit) X(DeviceWaitIdle) \
    X(CmdPipelineBarrier) X(CmdCopyBufferToImage) X(CmdCopyImageToBuffer) X(CmdBeginRenderPass) X(CmdEndRenderPass) X(CmdSetViewport) \
    X(CmdSetScissor) X(CmdBindPipeline) X(CmdBindDescriptorSets) X(CmdPushConstants) X(CmdBindVertexBuffers) X(CmdDraw)

/// The device's functions, loaded from the device.
struct Fns {
#define VK_FIELD(s) PFN_vk##s s = nullptr;
    VK_DRAW_FNS(VK_FIELD)
#undef VK_FIELD
    VkDevice device = VK_NULL_HANDLE;
    VkPhysicalDeviceMemoryProperties memory{};
#ifdef __ANDROID__
    PFN_vkGetAndroidHardwareBufferPropertiesANDROID GetAndroidHardwareBufferPropertiesANDROID = nullptr;  // Only with a window.
#endif
    bool load(const BloodVkHandles &h) {
        device = h.device;
        bool all = true;
#define VK_LOAD(s) all = (s = (PFN_vk##s)h.device_proc(h.device, "vk" #s)) && all;
        VK_DRAW_FNS(VK_LOAD)
#undef VK_LOAD
#ifdef __ANDROID__
        GetAndroidHardwareBufferPropertiesANDROID = (PFN_vkGetAndroidHardwareBufferPropertiesANDROID)h.device_proc(h.device, "vkGetAndroidHardwareBufferPropertiesANDROID");
#endif
        auto props = (PFN_vkGetPhysicalDeviceMemoryProperties)h.instance_proc(h.instance, "vkGetPhysicalDeviceMemoryProperties");
        if (props) props(h.physical, &memory);
        return all && props;
    }
    /// Memory for what needs `need`, with every property in `wanted`. Null on failure.
    VkDeviceMemory allocate(const VkMemoryRequirements &need, VkMemoryPropertyFlags wanted, const void *next = nullptr) const {
        for (uint32_t i = 0; i < memory.memoryTypeCount; i++) {
            if (!(need.memoryTypeBits >> i & 1) || (memory.memoryTypes[i].propertyFlags & wanted) != wanted) continue;
            const VkMemoryAllocateInfo info{ VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO, next, need.size, i };
            VkDeviceMemory out = VK_NULL_HANDLE;
            return AllocateMemory(device, &info, nullptr, &out) == VK_SUCCESS ? out : VK_NULL_HANDLE;
        }
        return VK_NULL_HANDLE;
    }
};

/// Memory the processor writes and the chip reads, or the other way round, mapped for as long as it lives.
struct Buffer {
    VkBuffer buffer = VK_NULL_HANDLE;
    VkDeviceMemory memory = VK_NULL_HANDLE;
    uint8_t *at = nullptr;
    size_t size = 0;
    /// At least this large. What was in it is gone when it grows.
    bool fit(const Fns &vk, size_t wanted) {
        if (wanted <= size) return true;
        drop(vk);
        const size_t made = wanted < 1 << 16 ? 1 << 16 : wanted * 2;
        const VkBufferCreateInfo info{ VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO, nullptr, 0, made, VK_BUFFER_USAGE_VERTEX_BUFFER_BIT | VK_BUFFER_USAGE_TRANSFER_SRC_BIT | VK_BUFFER_USAGE_TRANSFER_DST_BIT, VK_SHARING_MODE_EXCLUSIVE, 0, nullptr };
        VkMemoryRequirements need;
        void *mapped = nullptr;
        if (vk.CreateBuffer(vk.device, &info, nullptr, &buffer) != VK_SUCCESS) return false;
        vk.GetBufferMemoryRequirements(vk.device, buffer, &need);
        memory = vk.allocate(need, VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | VK_MEMORY_PROPERTY_HOST_COHERENT_BIT);
        if (!memory || vk.BindBufferMemory(vk.device, buffer, memory, 0) != VK_SUCCESS || vk.MapMemory(vk.device, memory, 0, VK_WHOLE_SIZE, 0, &mapped) != VK_SUCCESS) { drop(vk); return false; }
        at = (uint8_t *)mapped;
        size = made;
        return true;
    }
    void drop(const Fns &vk) {
        if (buffer) vk.DestroyBuffer(vk.device, buffer, nullptr);
        if (memory) vk.FreeMemory(vk.device, memory, nullptr);  // Unmaps.
        *this = {};
    }
};

struct Image {
    VkImage image = VK_NULL_HANDLE;
    VkDeviceMemory memory = VK_NULL_HANDLE;
    VkImageView view = VK_NULL_HANDLE;
    int w = 0, h = 0;
    bool filled = false;  // Has been a texture before: its layout is for reading.
    bool make(const Fns &vk, int width, int height, VkFormat format, VkImageUsageFlags usage) {
        drop(vk);
        const VkImageCreateInfo info{ VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO, nullptr, 0, VK_IMAGE_TYPE_2D, format, { (uint32_t)width, (uint32_t)height, 1 }, 1, 1, VK_SAMPLE_COUNT_1_BIT,
                                      VK_IMAGE_TILING_OPTIMAL, usage, VK_SHARING_MODE_EXCLUSIVE, 0, nullptr, VK_IMAGE_LAYOUT_UNDEFINED };
        if (vk.CreateImage(vk.device, &info, nullptr, &image) != VK_SUCCESS) return false;
        VkMemoryRequirements need;
        vk.GetImageMemoryRequirements(vk.device, image, &need);
        memory = vk.allocate(need, VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT);
        if (!memory) memory = vk.allocate(need, 0);
        if (!memory || vk.BindImageMemory(vk.device, image, memory, 0) != VK_SUCCESS) { drop(vk); return false; }
        const VkImageViewCreateInfo seen{ VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO, nullptr, 0, image, VK_IMAGE_VIEW_TYPE_2D, format, {}, { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 } };
        if (vk.CreateImageView(vk.device, &seen, nullptr, &view) != VK_SUCCESS) { drop(vk); return false; }
        w = width; h = height;
        return true;
    }
#ifdef __ANDROID__
    /// The pixels of a hardware buffer of 8 bits to each of RGBA, shared and not copied. It keeps the buffer alive.
    bool import(const Fns &vk, AHardwareBuffer *buffer, int width, int height) {
        drop(vk);
        VkAndroidHardwareBufferPropertiesANDROID of{ VK_STRUCTURE_TYPE_ANDROID_HARDWARE_BUFFER_PROPERTIES_ANDROID, nullptr, 0, 0 };
        if (!vk.GetAndroidHardwareBufferPropertiesANDROID || vk.GetAndroidHardwareBufferPropertiesANDROID(vk.device, buffer, &of) != VK_SUCCESS) return false;
        // Some drivers, as the emulator's, say yes and mean no: there is nothing to share then.
        if (!of.allocationSize || !of.memoryTypeBits) return false;
        const VkExternalMemoryImageCreateInfo from{ VK_STRUCTURE_TYPE_EXTERNAL_MEMORY_IMAGE_CREATE_INFO, nullptr, VK_EXTERNAL_MEMORY_HANDLE_TYPE_ANDROID_HARDWARE_BUFFER_BIT_ANDROID };
        const VkImageCreateInfo info{ VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO, &from, 0, VK_IMAGE_TYPE_2D, VK_FORMAT_R8G8B8A8_UNORM, { (uint32_t)width, (uint32_t)height, 1 }, 1, 1, VK_SAMPLE_COUNT_1_BIT,
                                      VK_IMAGE_TILING_OPTIMAL, VK_IMAGE_USAGE_SAMPLED_BIT, VK_SHARING_MODE_EXCLUSIVE, 0, nullptr, VK_IMAGE_LAYOUT_UNDEFINED };
        if (vk.CreateImage(vk.device, &info, nullptr, &image) != VK_SUCCESS) return false;
        const VkImportAndroidHardwareBufferInfoANDROID shared{ VK_STRUCTURE_TYPE_IMPORT_ANDROID_HARDWARE_BUFFER_INFO_ANDROID, nullptr, buffer };
        const VkMemoryDedicatedAllocateInfo only{ VK_STRUCTURE_TYPE_MEMORY_DEDICATED_ALLOCATE_INFO, &shared, image, VK_NULL_HANDLE };
        memory = vk.allocate({ of.allocationSize, 0, of.memoryTypeBits }, 0, &only);
        if (!memory || vk.BindImageMemory(vk.device, image, memory, 0) != VK_SUCCESS) { drop(vk); return false; }
        const VkImageViewCreateInfo seen{ VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO, nullptr, 0, image, VK_IMAGE_VIEW_TYPE_2D, VK_FORMAT_R8G8B8A8_UNORM, {}, { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 } };
        if (vk.CreateImageView(vk.device, &seen, nullptr, &view) != VK_SUCCESS) { drop(vk); return false; }
        w = width; h = height; filled = true;
        return true;
    }
#endif
    void drop(const Fns &vk) {
        if (view) vk.DestroyImageView(vk.device, view, nullptr);
        if (image) vk.DestroyImage(vk.device, image, nullptr);
        if (memory) vk.FreeMemory(vk.device, memory, nullptr);
        *this = {};
    }
};

/// Moves an image from one layout to another, after what `before` did to it and before what `after` does.
inline void change(const Fns &vk, VkCommandBuffer cmd, VkImage image, VkImageLayout from, VkImageLayout to,
                   VkPipelineStageFlags before, VkAccessFlags wrote, VkPipelineStageFlags after, VkAccessFlags reads,
                   uint32_t owner = VK_QUEUE_FAMILY_IGNORED, uint32_t next = VK_QUEUE_FAMILY_IGNORED) {
    const VkImageMemoryBarrier b{ VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER, nullptr, wrote, reads, from, to, owner, next,
                                  image, { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 } };
    vk.CmdPipelineBarrier(cmd, before, after, 0, 0, nullptr, 0, nullptr, 1, &b);
}
