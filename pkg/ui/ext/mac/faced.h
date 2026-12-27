// IconSpec.faced (ext/faced.blood): an arrow of a view that reads right to left is drawn mirrored. IconRun.byte_len
// says so in bit 15, above any length. From there it goes on in bit 4 of the weight, which the atlas keys on, so that
// the mirrored one is a drawing of its own.

#define UI_ICON_MIRRORED 0x10u

/// The length of the name in `byte_len`, noting in `weight` that it is mirrored.
static inline uint32_t ui_icon_len(uint32_t byte_len, uint8_t *weight) {
    if (byte_len & 0x8000u) *weight |= UI_ICON_MIRRORED;
    return byte_len & 0x7FFFu;
}

/// The BGRA pixels of an icon just drawn, mirrored if `weight` asks it.
static inline uint8_t *ui_icon_faced(uint8_t *bgra, uint32_t w, uint32_t h, uint8_t weight) {
    for (uint32_t y = 0; (weight & UI_ICON_MIRRORED) && y < h; y++) {
        uint32_t *row = (uint32_t *)bgra + (size_t)y * w;
        for (uint32_t a = 0, b = w - 1u; a < b; a++, b--) { uint32_t t = row[a]; row[a] = row[b]; row[b] = t; }
    }
    return bgra;
}

#if TARGET_OS_IOS
/// UIKit turns a symbol by itself in some languages. Which way it points is the engine's to say.
static inline UIImageSymbolConfiguration *ui_icon_ltr(UIImageSymbolConfiguration *cfg) {
    UITraitCollection *way = [UITraitCollection traitCollectionWithLayoutDirection:UITraitEnvironmentLayoutDirectionLeftToRight];
    return (UIImageSymbolConfiguration *)[cfg configurationByApplyingConfiguration:[UIImageConfiguration configurationWithTraitCollection:way]];
}
#endif
