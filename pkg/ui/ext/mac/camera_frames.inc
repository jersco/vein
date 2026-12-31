// A camera's frames as a picture. Included by mac/metal_mac.m.
// The same over a pixel buffer, which stays the texture's until the last frame that shows it is done.
static id<MTLTexture> pixel_buffer_texture(UiMetal *m, CVPixelBufferRef pb) {
    IOSurfaceRef surf = CVPixelBufferGetIOSurface(pb);
    id<MTLTexture> tex = surface_texture(m, surf);
    if (!tex) return nil;
    UiExternalOwner *owner = [[UiExternalOwner alloc] init];
    if (!owner) return nil;
    owner->pixel_buffer = CVPixelBufferRetain(pb);
    owner->surface = (IOSurfaceRef)CFRetain(surf);
    IOSurfaceIncrementUseCount(surf);
    objc_setAssociatedObject(tex, &kExternalOwnerKey, owner, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return tex;
}

bool ui_metal_set_frame(UiMetal *m, uint32_t image, CVPixelBufferRef frame) {
    if (!m || !m->device || image == 0 || image > MAX_IMAGES || !frame) return false;
    id<MTLTexture> tex = pixel_buffer_texture(m, frame);
    if (!tex) return false;
    ui_metal_release_image(m, image);
    m->images[image - 1u] = tex;
    m->image_writes[image - 1u]++;
    return true;
}

#include "seen_apart.inc"
