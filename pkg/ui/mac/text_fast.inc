// Where a single line starts, and short runs set without a CTLine: one character, or plain monospace. Part of
// metal_mac.m.

static inline bool decode_single_utf8(const uint8_t *s, uint32_t len, uint32_t *out_cp) {
    if (len == 1u) {
        if (s[0] >= 0x80u) return false;
        *out_cp = s[0];
        return true;
    }
    if (len == 2u) {
        if (s[0] < 0xC2u || s[0] > 0xDFu || (s[1] & 0xC0u) != 0x80u) return false;
        *out_cp = ((uint32_t)(s[0] & 0x1Fu) << 6) | (uint32_t)(s[1] & 0x3Fu);
        return true;
    }
    if (len == 3u) {
        if (s[0] < 0xE0u || s[0] > 0xEFu || (s[1] & 0xC0u) != 0x80u || (s[2] & 0xC0u) != 0x80u) return false;
        if ((s[0] == 0xE0u && s[1] < 0xA0u) || (s[0] == 0xEDu && s[1] >= 0xA0u)) return false;
        *out_cp = ((uint32_t)(s[0] & 0x0Fu) << 12) | ((uint32_t)(s[1] & 0x3Fu) << 6) | (uint32_t)(s[2] & 0x3Fu);
        return true;
    }
    if (len == 4u) {
        if (s[0] < 0xF0u || s[0] > 0xF4u || (s[1] & 0xC0u) != 0x80u ||
            (s[2] & 0xC0u) != 0x80u || (s[3] & 0xC0u) != 0x80u) return false;
        if ((s[0] == 0xF0u && s[1] < 0x90u) || (s[0] == 0xF4u && s[1] >= 0x90u)) return false;
        *out_cp = ((uint32_t)(s[0] & 0x07u) << 18) | ((uint32_t)(s[1] & 0x3Fu) << 12) |
                  ((uint32_t)(s[2] & 0x3Fu) << 6) | (uint32_t)(s[3] & 0x3Fu);
        return true;
    }
    return false;
}

// Conservative allowlist of non-combining LTR single-glyph Unicode scalars. Excludes controls,
// combining marks, joiners, variation selectors, BiDi/RTL, Indic/complex scripts, and SMP emoji
// (color emoji in 0x2100..0x2BFF are also filtered by kCTFontColorGlyphsTrait during resolution).
static inline bool is_simple_single_cp(uint32_t cp) {
    if (cp >= 0x0020u && cp <= 0x007Eu) return true;
    if (cp >= 0x00A0u && cp <= 0x02FFu) {
        return cp != 0x00ADu && cp != 0x0132u && cp != 0x0133u && cp != 0x013Fu && cp != 0x0140u &&
               !(cp >= 0x01C4u && cp <= 0x01CCu) && !(cp >= 0x01F1u && cp <= 0x01F3u) &&
               cp != 0x02DEu;
    }
    if (cp >= 0x0370u && cp <= 0x052Fu) return !(cp >= 0x0483u && cp <= 0x0489u);
    if (cp >= 0x1E00u && cp <= 0x1FFFu) return true;
    if ((cp >= 0x2010u && cp <= 0x2027u) || (cp >= 0x2030u && cp <= 0x205Eu)) return true;
    if (cp >= 0x2070u && cp <= 0x20CFu) return true;
    if (cp >= 0x2100u && cp <= 0x2BFFu) return true;
    if ((cp >= 0x2E00u && cp <= 0x3029u) || (cp >= 0x3030u && cp <= 0x3098u) ||
        (cp >= 0x309Bu && cp <= 0x30FFu)) return true;
    if (cp >= 0x3100u && cp <= 0x31FFu) return cp != 0x3164u;
    if (cp >= 0x3400u && cp <= 0x4DBFu) return true;
    if (cp >= 0x4E00u && cp <= 0x9FFFu) return true;
    if (cp >= 0xAC00u && cp <= 0xD7A3u) return true;
    if (cp >= 0xE000u && cp <= 0xF8FFu) return true;
    if (cp >= 0xF900u && cp <= 0xFAFFu) return true;
    if ((cp >= 0xFF01u && cp <= 0xFF9Du) || (cp >= 0xFFA1u && cp <= 0xFFEEu)) return true;
    if ((cp >= 0x1D400u && cp <= 0x1D7FFu) || (cp >= 0x20000u && cp <= 0x2FA1Fu)) return true;
    return false;
}

static bool cp_glyph_lookup(
    UiMetal *m,
    CTFontRef base_font,
    uint32_t base_font_id,
    bool base_has_color,
    bool shape_via_ctline,
    uint32_t cp,
    CpGlyphEntry *out_entry,
    CTFontRef *out_rf
) {
    if (!m || !base_font || base_font_id == 0u) return false;
    if (!m->cp_glyphs) {
        m->cp_glyphs = (CpGlyphEntry *)calloc((size_t)CP_GLYPH_SETS * CP_GLYPH_WAYS, sizeof(CpGlyphEntry));
        if (!m->cp_glyphs) return false;
    }
    uint64_t h = ((uint64_t)base_font_id << 32) | (uint64_t)cp;
    h = (h ^ (h >> 30)) * 0xbf58476d1ce4e5b9uLL;
    h = (h ^ (h >> 27)) * 0x94d049bb133111ebuLL;
    h ^= h >> 31;
    CpGlyphEntry *set = &m->cp_glyphs[(size_t)(h & (CP_GLYPH_SETS - 1u)) * CP_GLYPH_WAYS];
    for (uint32_t i = 0; i < CP_GLYPH_WAYS; i++) {
        CpGlyphEntry item = set[i];
        if (item.status == CP_GLYPH_EMPTY) break;
        if (item.base_font_id == base_font_id && item.codepoint == cp) {
            if (item.status == CP_GLYPH_DEFER) {
                if (i > 0u) {
                    memmove(&set[1], &set[0], (size_t)i * sizeof(CpGlyphEntry));
                    set[0] = item;
                }
                return false;
            }
            CTFontRef rf = (item.res_font_id == base_font_id) ? base_font : font_for_id(m, item.res_font_id);
            if (rf) {
                if (i > 0u) {
                    memmove(&set[1], &set[0], (size_t)i * sizeof(CpGlyphEntry));
                    set[0] = item;
                }
                *out_entry = item;
                *out_rf = rf;
                return true;
            }
            // Resolved fallback font was evicted from font_ids[]; remove stale entry and re-resolve.
            if (i + 1u < CP_GLYPH_WAYS) {
                memmove(&set[i], &set[i + 1u], (size_t)(CP_GLYPH_WAYS - 1u - i) * sizeof(CpGlyphEntry));
            }
            set[CP_GLYPH_WAYS - 1u] = (CpGlyphEntry){ 0 };
            break;
        }
    }

    UniChar u16[2] = { 0, 0 };
    CFIndex u16_n = 1;
    if (cp <= 0xFFFFu) {
        u16[0] = (UniChar)cp;
    } else {
        uint32_t v = cp - 0x10000u;
        u16[0] = (UniChar)(0xD800u | (v >> 10));
        u16[1] = (UniChar)(0xDC00u | (v & 0x3FFu));
        u16_n = 2;
    }
    CGGlyph g[2] = { 0, 0 };
    CTFontRef rf = NULL;
    CTFontRef owned_fb = NULL;
    bool rf_is_color = false;
    bool same_base = false;
    CTLineRef owned_line = NULL;
    bool has_shaped_adv = false;
    double shaped_adv = 0.0;
    bool cache_entry = true;
    if (shape_via_ctline) {
        // User-registered faces (FACE_USER+) can carry default-on morx/GSUB/GPOS rules (for example
        // old-style/proportional substitutions). Resolve each cache miss once through CTLine so we
        // keep the exact shaped glyph and advance (or cache CP_GLYPH_DEFER for multi-glyph,
        // non-zero-offset, RTL, or transformed runs) without bypassing cp_glyphs on steady frames.
        CFStringRef s = CFStringCreateWithCharactersNoCopy(NULL, u16, u16_n, kCFAllocatorNull);
        CFDictionaryRef attrs = s ? font_attrs_for_ctfont(m, base_font) : NULL;
        CFAttributedStringRef astr = (s && attrs) ? CFAttributedStringCreate(NULL, s, attrs) : NULL;
        owned_line = astr ? CTLineCreateWithAttributedString(astr) : NULL;
        if (astr) CFRelease(astr);
        if (s) CFRelease(s);
        if (!owned_line) {
            cache_entry = false;
        } else {
            if (__builtin_expect(m->trace.enabled, 0)) m->trace.cur.line_builds++;
#ifdef UI_METAL_TEST
            m->cp_ctline_builds++;
#endif
            CFArrayRef runs = CTLineGetGlyphRuns(owned_line);
            if (runs && CFArrayGetCount(runs) == 1) {
                CTRunRef ctr = (CTRunRef)CFArrayGetValueAtIndex(runs, 0);
                CTRunStatus st = CTRunGetStatus(ctr);
                if (CTRunGetGlyphCount(ctr) == 1 &&
                    (st & (kCTRunStatusRightToLeft | kCTRunStatusHasNonIdentityMatrix)) == 0) {
                    CGPoint pos = CGPointZero;
                    CTRunGetGlyphs(ctr, CFRangeMake(0, 1), &g[0]);
                    CTRunGetPositions(ctr, CFRangeMake(0, 1), &pos);
                    CFDictionaryRef rattrs = CTRunGetAttributes(ctr);
                    CTFontRef run_font = rattrs
                        ? (CTFontRef)CFDictionaryGetValue(rattrs, kCTFontAttributeName)
                        : NULL;
                    if (run_font && g[0] != 0 && pos.x == 0.0 && pos.y == 0.0) {
                        rf = run_font;
                        same_base = (rf == base_font || CFEqual(rf, base_font));
                        rf_is_color = same_base
                            ? base_has_color
                            : ((CTFontGetSymbolicTraits(rf) & kCTFontColorGlyphsTrait) != 0u);
                        shaped_adv = CTLineGetTypographicBounds(owned_line, NULL, NULL, NULL);
                        has_shaped_adv = true;
                    }
                }
            }
        }
    } else if (CTFontGetGlyphsForCharacters(base_font, u16, g, u16_n) && g[0] != 0 && (u16_n == 1 || g[1] == 0)) {
        rf = base_font;
        same_base = true;
        rf_is_color = base_has_color;
    } else {
        CFStringRef s = CFStringCreateWithCharactersNoCopy(NULL, u16, u16_n, kCFAllocatorNull);
        owned_fb = s ? CTFontCreateForString(base_font, s, CFRangeMake(0, u16_n)) : NULL;
        if (s) CFRelease(s);
        g[0] = 0; g[1] = 0;
        if (owned_fb && CTFontGetGlyphsForCharacters(owned_fb, u16, g, u16_n) && g[0] != 0 && (u16_n == 1 || g[1] == 0)) {
            rf = owned_fb;
            same_base = (rf == base_font || CFEqual(rf, base_font));
            rf_is_color = (CTFontGetSymbolicTraits(owned_fb) & kCTFontColorGlyphsTrait) != 0u;
        }
    }

    CpGlyphEntry fresh = {
        .base_font_id = base_font_id,
        .codepoint = cp,
        .status = CP_GLYPH_DEFER,
    };
    CTFontRef live_rf = NULL;
    if (rf && !rf_is_color) {
        double adv = has_shaped_adv ? shaped_adv : CTFontGetAdvancesForGlyphs(rf, kCTFontOrientationHorizontal, &g[0], NULL, 1);
        if (isfinite(adv) && adv >= 0.0) {
            uint32_t res_id = same_base ? base_font_id : font_id_for_ctfont(m, rf);
            if (res_id != 0u) {
                live_rf = same_base ? base_font : font_for_id(m, res_id);
                if (live_rf) {
                    fresh.res_font_id = res_id;
                    fresh.glyph = g[0];
                    fresh.status = CP_GLYPH_OK;
                    fresh.single_bin = (CTFontGetSize(live_rf) * m->scale > GLYPH_SINGLE_BIN_PX) ? 1u : 0u;
                    fresh.advance = (float)adv;
                } else {
                    cache_entry = false;
                }
            } else {
                cache_entry = false;
            }
        }
    }
    if (owned_fb) CFRelease(owned_fb);
    if (owned_line) CFRelease(owned_line);
    if (cache_entry) {
        memmove(&set[1], &set[0], (size_t)(CP_GLYPH_WAYS - 1u) * sizeof(CpGlyphEntry));
        set[0] = fresh;
    }
    if (fresh.status != CP_GLYPH_OK || !live_rf) return false;
    *out_entry = fresh;
    *out_rf = live_rf;
    return true;
}

static inline void single_line_origin(
    const TextRun *tr, bool trim_cap, uint8_t al, double tw,
    float asc, float desc, float cap, float *out_ox, float *out_by
) {
    float ox = tr->rect[0];
    if (al == 1u && tw < (double)tr->rect[2]) ox += (float)(((double)tr->rect[2] - tw) * 0.5);
    else if (al == 2u && tw < (double)tr->rect[2]) ox += (float)((double)tr->rect[2] - tw);
    float by = (trim_cap && cap > 0.0f)
        ? (tr->rect[1] + (tr->rect[3] + cap) * 0.5f)
        : (tr->rect[1] + (tr->rect[3] + asc - desc) * 0.5f);
    *out_ox = ox;
    *out_by = by;
}

// Returns true when handled (check *out_ok for glyph-buffer OOM), false to fall back to CTLine.
static bool try_emit_fast_single_line(
    UiMetal *m,
    const TextRun *tr,
    const uint8_t *run_text,
    uint32_t run_len,
    bool trim_cap,
    bool self_clipped_scroll,
    CTFontRef font,
    uint32_t font_id,
    bool system_mono,
    bool is_mono_traits,
    bool has_color,
    float asc,
    float desc,
    float cap,
    const float shift_px[2],
    float loose,
    const _Float16 col[4],
    InstanceBuffer *out_glyphs,
    uint32_t *out_glyph_count,
    bool *out_ok
) {
#ifdef UI_METAL_TEST
    if (m->disable_cp_fast_path) return false;
#endif
    if (tr->face == FACE_TABULAR_MONO) return false; // Preserve tnum/case feature substitutions via CTLine.
    uint8_t al = tr->align & 0x03u;
    if (trim_cap && al == 1u) return false; // Optical glyph-path centering stays on CTLine.
    if (font_id == 0u) return false;
    float sc = m->scale;
    float inv_atlas = 1.0f / (float)ATLAS_SIZE;

    uint32_t cp = 0u;
    if (run_len <= 4u && decode_single_utf8(run_text, run_len, &cp)) {
        if (!is_simple_single_cp(cp)) return false;
        CpGlyphEntry entry;
        CTFontRef rf = NULL;
        if (!cp_glyph_lookup(m, font, font_id, has_color, tr->face >= FACE_USER, cp, &entry, &rf)) return false;
        double tw = (double)entry.advance;
        if (!self_clipped_scroll && tw > (double)tr->rect[2] + 1.0 && tr->rect[2] > 20.0f) return false;
        float ox = 0.0f, by = 0.0f;
        single_line_origin(tr, trim_cap, al, tw, asc, desc, cap, &ox, &by);
        *out_ok = emit_glyph_inst(m, rf, entry.res_font_id, entry.single_bin != 0u, entry.glyph,
                                  ox * sc, by * sc, shift_px, loose, col, 0u, inv_atlas,
                                  out_glyphs, out_glyph_count);
        return true;
    }

    if (system_mono && is_mono_traits && !has_color && run_len >= 2u && run_len <= ASCII_FAST_MAX) {
        for (uint32_t i = 0; i < run_len; i++) {
            if (run_text[i] < 0x20u || run_text[i] > 0x7Eu) return false;
        }
        CGGlyph gs[ASCII_FAST_MAX];
        float xs[ASCII_FAST_MAX];
        double pen = 0.0;
        bool single_bin = false;
        for (uint32_t i = 0; i < run_len; i++) {
            CpGlyphEntry entry;
            CTFontRef rf = NULL;
            if (!cp_glyph_lookup(m, font, font_id, false, false, run_text[i], &entry, &rf) ||
                entry.res_font_id != font_id) {
                return false;
            }
            gs[i] = entry.glyph;
            xs[i] = (float)pen;
            pen += (double)entry.advance;
            single_bin = entry.single_bin != 0u;
        }
        if (!self_clipped_scroll && pen > (double)tr->rect[2] + 1.0 && tr->rect[2] > 20.0f) return false;
        float ox = 0.0f, by = 0.0f;
        single_line_origin(tr, trim_cap, al, pen, asc, desc, cap, &ox, &by);
        float gy_px = by * sc;
        for (uint32_t i = 0; i < run_len; i++) {
            if (!emit_glyph_inst(m, font, font_id, single_bin, gs[i], (ox + xs[i]) * sc, gy_px,
                                 shift_px, loose, col, 0u, inv_atlas, out_glyphs, out_glyph_count)) {
                *out_ok = false;
                return true;
            }
        }
        *out_ok = true;
        return true;
    }
    return false;
}
