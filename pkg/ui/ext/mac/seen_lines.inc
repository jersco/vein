// A wrapped paragraph's lines, of which only those on screen are set: a long text has more than the atlas holds, and
// each would be walked glyph by glyph in every frame. Part of metal_mac.m.

// What of the screen a paragraph's own coordinates reach: `from` to `to` of the screen shows, and a line there is drawn
// `zoom` times as large, moved by `sy` and pressed flat about `mid`.
typedef struct { float from, to, zoom, sy, flat, mid; } Shows;

// For something turned: the screen turned back, and the thing's own clip `own`, or NULL.
static void turned_shows(Shows *shows, const UiMetal *m, const ClipRect *turn, const float *own) {
    float c = turn->rect[0], s = turn->rect[1], tx = turn->rect[2], ty = turn->rect[3];
    float a = -c * ty, b = c * ((float)m->height_pt - ty), e = -s * tx, f = s * ((float)m->width_pt - tx);
    shows->from = fminf(a, b) - fmaxf(e, f);
    shows->to = fmaxf(a, b) - fminf(e, f);
    if (own) {
        shows->from = fmaxf(shows->from, own[1]);
        shows->to = fminf(shows->to, own[1] + own[3]);
    }
}

// The lines that can be seen, `[first, end)`, of `count` whose tops are `pitch` apart from `y`. Two lines more above
// and one below are taken too, for what reaches over its own line, such as accents and tall letters.
static void seen_lines(CFIndex count, float y, float pitch, const Shows *v, CFIndex *first, CFIndex *end) {
    float from = ((v->mid + (v->from - v->mid) / v->flat - v->sy) / v->zoom - y) / pitch;
    float to = ((v->mid + (v->to - v->mid) / v->flat - v->sy) / v->zoom - y) / pitch;
    *first = (CFIndex)fminf(fmaxf(floorf(from) - 2.0f, 0.0f), (float)count);
    *end = (CFIndex)fminf(fmaxf(ceilf(to) + 1.0f, 0.0f), (float)count);
}

// The baseline of line `i` of `frame`.
static float line_baseline(CTFrameRef frame, const TextRun *tr, CFIndex i) {
    CGPoint origin;
    CTFrameGetLineOrigins(frame, CFRangeMake(i, 1), &origin);
    return tr->rect[1] + tr->rect[3] - (float)origin.y + (float)(tr->lines & 0x3FFFu) / 64.0f * (float)i;
}

// Sets the lines of `frame` that can be seen. False when the glyphs found no room; `all` is cleared when a line was
// left out.
static bool emit_paragraph(
    UiMetal *m, CTFrameRef frame, const TextRun *tr, const uint8_t *run_text, uint32_t run_len, CTFontRef font,
    float ascent, const Shows *shows, const float shift_px[2], float loose, const _Float16 col[4], uint32_t clip_ix,
    InstanceBuffer *out_glyphs, uint32_t *out_glyph_count, bool *all
) {
    CFArrayRef lines = CTFrameGetLines(frame);
    CFIndex nlines = lines ? CFArrayGetCount(lines) : 0, first = 0, end = nlines;
    // Every line has the same height, so where the first and the last are says where all are.
    if (nlines > 1) {
        float top = line_baseline(frame, tr, 0), pitch = (line_baseline(frame, tr, nlines - 1) - top) / (float)(nlines - 1);
        if (pitch > 0.0f) seen_lines(nlines, top - ascent, pitch, shows, &first, &end);
    }
    *all = first == 0 && end == nlines;
    float leading = (float)(tr->lines & 0x3FFFu) / 64.0f;
    // Origins come in 64-line chunks of stack scratch.
    CGPoint origins[64];
    uint8_t al = tr->align & 0x03u;
    // A limited text with more than the frame holds: its last line says so.
    CTLineRef more = NULL;
    if ((tr->lines & UI_RUN_CUT) && nlines > 0 && end == nlines) {
        CFRange seen = CTFrameGetVisibleStringRange(frame);
        CFStringRef whole = CFStringCreateWithBytes(NULL, run_text, run_len, kCFStringEncodingUTF8, false);
        if (whole && seen.location + seen.length < CFStringGetLength(whole)) {
            CFRange r = CTLineGetStringRange((CTLineRef)CFArrayGetValueAtIndex(lines, nlines - 1));
            CFStringRef last = CFStringCreateWithSubstring(NULL, whole, r);
            if (last) { more = copy_more(last, font, run_word(tr), tr->rect[2]); CFRelease(last); }
        }
        if (whole) CFRelease(whole);
    }
    bool ok = true;
    for (CFIndex at = first; ok && at < end; at += 64) {
        CFIndex chunk = end - at < 64 ? end - at : 64;
        CTFrameGetLineOrigins(frame, CFRangeMake(at, chunk), origins);
        for (CFIndex li = 0; li < chunk; li++) {
            CTLineRef ln = more && at + li == nlines - 1 ? more : (CTLineRef)CFArrayGetValueAtIndex(lines, at + li);
            float bx = tr->rect[0] + (float)origins[li].x;
            if (al == 1u || al == 2u) {
                bx += (float)CTLineGetPenOffsetForFlush(ln, al == 1u ? 0.5 : 1.0, (double)tr->rect[2]);
            }
            float by = tr->rect[1] + tr->rect[3] - (float)origins[li].y + leading * (float)(at + li);
            ok = emit_ct_line_glyphs(m, ln, tr->size_milli, tr->face, bx, by, shift_px, loose, col, clip_ix, out_glyphs, out_glyph_count);
            if (!ok) break;
        }
    }
    if (more) CFRelease(more);
    return ok;
}
