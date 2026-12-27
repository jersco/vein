// A gradient that softens what lies behind it (`Gradient.soften`), for metal_mac.m. The shaders are soften.metal.inc.
//
// The encoder that draws the frame is ended at such a box, what is under the box is copied at half size and blurred
// there, and a new encoder goes on with the same picture: the blurred copy first. Nothing of the full size is kept,
// and a frame with no such box does none of this.

#include <simd/simd.h>

// The kind of the quad in the frame: `ui.engine.QUAD_SOFTEN`.
#define UI_QUAD_SOFTEN 6u

typedef struct {
    NSUInteger w, h;   // the size of the copied part of the target
    id<MTLTexture> half, across, small, across4, full, eighth, sixteenth, across16, wash;
} UiSoftenSet;

#define UI_SOFTEN_SETS 4

@interface UiSoftener : NSObject {
@public
    id<MTLLibrary> library;
    id<MTLRenderPipelineState> copy, gauss, composite;
    // The textures of the last few sizes of box: a top bar's and a tab bar's.
    UiSoftenSet sets[UI_SOFTEN_SETS];
    uint32_t next;
}
@end
@implementation UiSoftener
@end

static id<MTLRenderPipelineState> soften_pipeline(id<MTLLibrary> lib, NSString *vs, NSString *fs, bool over) {
    MTLRenderPipelineDescriptor *pd = [MTLRenderPipelineDescriptor new];
    pd.vertexFunction = [lib newFunctionWithName:vs];
    pd.fragmentFunction = [lib newFunctionWithName:fs];
    if (!pd.vertexFunction || !pd.fragmentFunction) return nil;
    MTLRenderPipelineColorAttachmentDescriptor *color = pd.colorAttachments[0];
    color.pixelFormat = MTLPixelFormatBGRA8Unorm;
    if (over) {
        color.blendingEnabled = YES;
        color.sourceRGBBlendFactor = MTLBlendFactorOne;
        color.sourceAlphaBlendFactor = MTLBlendFactorOne;
        color.destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
        color.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    }
    return [lib.device newRenderPipelineStateWithDescriptor:pd error:NULL];
}

// The softener for this library, made at the first box, and again after the shaders were reloaded.
static UiSoftener *softener_for(UiSoftener *had, id<MTLLibrary> lib) {
    if (had && had->library == lib) return had;
    UiSoftener *s = [UiSoftener new];
    s->library = lib;
    s->copy = soften_pipeline(lib, @"soften_corner", @"soften_copy", false);
    s->gauss = soften_pipeline(lib, @"soften_corner", @"soften_gauss", false);
    s->composite = soften_pipeline(lib, @"quad_vs", @"soften_fs", true);
    return s->copy && s->gauss && s->composite ? s : nil;
}

static id<MTLTexture> soften_texture(id<MTLDevice> device, NSUInteger w, NSUInteger h, NSUInteger part) {
    MTLTextureDescriptor *td = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm
        width:(w + part - 1) / part height:(h + part - 1) / part mipmapped:NO];
    td.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
    td.storageMode = MTLStorageModePrivate;
    return [device newTextureWithDescriptor:td];
}

static const UiSoftenSet *soften_set(UiSoftener *s, NSUInteger w, NSUInteger h) {
    for (uint32_t i = 0; i < UI_SOFTEN_SETS; i++) if (s->sets[i].w == w && s->sets[i].h == h) return &s->sets[i];
    UiSoftenSet *t = &s->sets[s->next++ % UI_SOFTEN_SETS];
    id<MTLDevice> d = s->library.device;
    // The frames still on their way keep what they use.
    *t = (UiSoftenSet){ w, h,
        soften_texture(d, w, h, 2), soften_texture(d, w, h, 2), soften_texture(d, w, h, 4),
        soften_texture(d, w, h, 4), soften_texture(d, w, h, 4), soften_texture(d, w, h, 8),
        soften_texture(d, w, h, 16), soften_texture(d, w, h, 16), soften_texture(d, w, h, 16) };
    return t->wash ? t : NULL;
}

// One pass over all of `to`: `values` are the fragment's four numbers.
static void soften_pass(id<MTLCommandBuffer> cb, id<MTLRenderPipelineState> pso, id<MTLTexture> from, id<MTLTexture> to, simd_float4 values) {
    MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
    rpd.colorAttachments[0].texture = to;
    rpd.colorAttachments[0].loadAction = MTLLoadActionDontCare;
    rpd.colorAttachments[0].storeAction = MTLStoreActionStore;
    id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
    [enc setRenderPipelineState:pso];
    [enc setFragmentTexture:from atIndex:0];
    [enc setFragmentBytes:&values length:sizeof(values) atIndex:0];
    [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
    [enc endEncoding];
}

static void soften_blur(UiSoftener *s, id<MTLCommandBuffer> cb, id<MTLTexture> from, id<MTLTexture> between, id<MTLTexture> to, float sigma) {
    soften_pass(cb, s->gauss, from, between, simd_make_float4(1.0f / (float)from.width, 0.0f, sigma, 0.0f));
    soften_pass(cb, s->gauss, between, to, simd_make_float4(0.0f, 1.0f / (float)between.height, sigma, 0.0f));
}

// Not where the person asks for less to show through, or the phone saves power.
static bool soften_wanted(void) {
#if TARGET_OS_IOS
    if (UIAccessibilityIsReduceTransparencyEnabled()) return false;
#else
    if (NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceTransparency) return false;
#endif
    return !NSProcessInfo.processInfo.lowPowerModeEnabled;
}

/** Lays quads[index] over what `target` holds now: ends `enc` and returns the encoder that goes on with the same
 *  picture, with no scissor and nothing bound. Nil, with `enc` as it was, where the quad is not to be blurred: it is
 *  then drawn as any gradient. */
static id<MTLRenderCommandEncoder> soften_lay(UiSoftener *s, id<MTLCommandBuffer> cb, id<MTLRenderCommandEncoder> enc, id<MTLTexture> target,
                                              const QuadInst *q, uint32_t index, id<MTLBuffer> quads, id<MTLBuffer> clips, const FrameUniforms *u) {
    // A little around it, so that its own edges have something to blur.
    const float around = 24.0f;
    float scale = (float)target.width / fmaxf(u->viewport_pt[0], 1.0f);
    float x0 = fmaxf(floorf((q->rect[0] - around) * scale), 0.0f), y0 = fmaxf(floorf((q->rect[1] - around) * scale), 0.0f);
    float x1 = fminf(ceilf((q->rect[0] + q->rect[2] + around) * scale), (float)target.width);
    float y1 = fminf(ceilf((q->rect[1] + q->rect[3] + around) * scale), (float)target.height);
    float w = x1 - x0, h = y1 - y0;
    if (w < 2.0f || h < 2.0f || (float)q->shadow[3] <= 0.004f || !((float)q->shadow[1] > 0.0f) || target.framebufferOnly || !soften_wanted()) return nil;
    const UiSoftenSet *t = soften_set(s, (NSUInteger)w, (NSUInteger)h);
    if (!t) return nil;
    float sigma = (float)q->shadow[1];
    [enc endEncoding];
    // Half size: the linear filter takes the mean of each four pixels.
    soften_pass(cb, s->copy, target, t->half, simd_make_float4(x0 / (float)target.width, y0 / (float)target.height, w / (float)target.width, h / (float)target.height));
    const simd_float4 whole = simd_make_float4(0.0f, 0.0f, 1.0f, 1.0f);
    // Half of the width asked for at half size, all of it at a quarter: what is asked for is in points.
    float px = sigma * scale;
    soften_blur(s, cb, t->half, t->across, t->half, px / 4.0f);
    soften_pass(cb, s->copy, t->half, t->small, whole);
    soften_blur(s, cb, t->small, t->across4, t->full, px * 0.215f);
    soften_pass(cb, s->copy, t->full, t->eighth, whole);
    soften_pass(cb, s->copy, t->eighth, t->sixteenth, whole);
    soften_blur(s, cb, t->sixteenth, t->across16, t->wash, sigma * 9.0f * scale / 16.0f);

    MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
    rpd.colorAttachments[0].texture = target;
    rpd.colorAttachments[0].loadAction = MTLLoadActionLoad;
    rpd.colorAttachments[0].storeAction = MTLStoreActionStore;
    id<MTLRenderCommandEncoder> on = [cb renderCommandEncoderWithDescriptor:rpd];
    float target_px[2] = { (float)target.width, (float)target.height };
    simd_float4 area = simd_make_float4(x0, y0, w, h);
    [on setRenderPipelineState:s->composite];
    [on setVertexBuffer:quads offset:0 atIndex:0];
    [on setVertexBytes:u length:sizeof(*u) atIndex:1];
    [on setVertexBuffer:clips offset:0 atIndex:2];
    [on setFragmentBuffer:quads offset:0 atIndex:0];
    [on setFragmentBytes:u length:sizeof(*u) atIndex:1];
    [on setFragmentBuffer:clips offset:0 atIndex:2];
    [on setFragmentBytes:&area length:sizeof(area) atIndex:3];
    [on setFragmentBytes:target_px length:sizeof(target_px) atIndex:4];
    [on setFragmentTexture:t->half atIndex:0];
    [on setFragmentTexture:t->full atIndex:1];
    [on setFragmentTexture:t->wash atIndex:2];
    [on drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:6 instanceCount:1 baseInstance:index];
    return on;
}
