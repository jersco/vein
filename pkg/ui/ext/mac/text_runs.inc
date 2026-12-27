// Our text runs: faces and tracking in a word, settled paragraphs, a shortened last line, and fonts an app brings. Included by mac/metal_mac.m.
// Fills a face slot with a CTFontDescriptor, for fonts that have no public name.
void ui_metal_set_font(UiMetal *m, uint32_t face, void *descriptor) {
    if (!m || face < FACE_USER || face >= FACE_SLOTS || !descriptor) return;
    replace_face(m, (uint8_t)face, (CTFontDescriptorRef)CFRetain(descriptor));
}

// A face word is the face in its low byte and, above it, the letter spacing in tenths of a point,
// signed. A TextRun keeps the spacing in the top byte of its length.
static inline uint8_t word_face(uint32_t word) { return (uint8_t)(word & 0xFFu); }
static inline CGFloat word_tracking(uint32_t word) { return (CGFloat)(int8_t)((word >> 8) & 0xFFu) / 10.0; }
static inline uint32_t run_bytes(const TextRun *run) { return run->byte_len & 0xFFFFFFu; }
static inline uint16_t run_word(const TextRun *run) { return (uint16_t)(run->face | ((run->byte_len >> 24) << 8)); }

// Retained attributes of a line in `font`, spaced as `word` says, with `paragraph` if there is one.
// Tracking, unlike kerning, keeps the font's own kern pairs.
static CFDictionaryRef copy_text_attrs(CTFontRef font, uint32_t word, CTParagraphStyleRef paragraph) {
    const void *keys[3] = { kCTFontAttributeName };
    const void *vals[3] = { font };
    CFIndex n = 1;
    CGFloat spacing = word_tracking(word);
    CFNumberRef tracking = spacing != 0.0 ? CFNumberCreate(NULL, kCFNumberCGFloatType, &spacing) : NULL;
    if (tracking) { keys[n] = kCTTrackingAttributeName; vals[n] = tracking; n++; }
    if (paragraph) { keys[n] = kCTParagraphStyleAttributeName; vals[n] = paragraph; n++; }
    CFDictionaryRef attrs = CFDictionaryCreate(NULL, keys, vals, n, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    if (tracking) CFRelease(tracking);
    return attrs;
}

static CTFrameRef copy_text_frame(CFStringRef str, CFDictionaryRef attrs, CGFloat w, CGFloat h) {
    CFAttributedStringRef astr = CFAttributedStringCreate(NULL, str, attrs);
    CTFramesetterRef fs = astr ? CTFramesetterCreateWithAttributedString(astr) : NULL;
    CGPathRef path = fs ? CGPathCreateWithRect(CGRectMake(0, 0, w, h), NULL) : NULL;
    CTFrameRef frame = path ? CTFramesetterCreateFrame(fs, CFRangeMake(0, 0), path, NULL) : NULL;
    if (path) CGPathRelease(path);
    if (fs) CFRelease(fs);
    if (astr) CFRelease(astr);
    return frame;
}

// `str` with a line end where a word comes down to a last word that would be alone, or NULL: `ui.engine.moves_down` in
// pkg/ui/ext/text/settle.blood.
static CFStringRef copy_settled(CFStringRef str, CTFrameRef frame, double room) {
    CFArrayRef lines = CTFrameGetLines(frame);
    CFIndex n = lines ? CFArrayGetCount(lines) : 0, size = CFStringGetLength(str), from = 0;
    CFMutableStringRef out = NULL;
    for (CFIndex i = 0; i < n; i++) {
        CTLineRef ln = (CTLineRef)CFArrayGetValueAtIndex(lines, i);
        CFRange r = CTLineGetStringRange(ln);
        CFIndex end = r.location + r.length;
        bool stops = end >= size || (r.length > 0 && CFStringGetCharacterAtIndex(str, end - 1) == '\n');
        if (!stops) continue;
        CFIndex count = i + 1 - from;
        from = i + 1;
        if (count != 2) continue;
        if (r.length > 0 && CFStringGetCharacterAtIndex(str, end - 1) == '\n') end--;
        CFIndex letters = 0;
        bool one = end > r.location;
        for (CFIndex k = r.location; one && k < end; k++) {
            UniChar c = CFStringGetCharacterAtIndex(str, k);
            if (c == ' ') one = false;
            if (!CFStringIsSurrogateLowCharacter(c)) letters++;
        }
        if (!one) continue;
        CTLineRef over = (CTLineRef)CFArrayGetValueAtIndex(lines, i - 1);
        CFRange o = CTLineGetStringRange(over);
        CFIndex stop = o.location + o.length;
        while (stop > o.location && CFStringGetCharacterAtIndex(str, stop - 1) == ' ') stop--;
        CFIndex gap = stop - 1;
        while (gap > o.location && CFStringGetCharacterAtIndex(str, gap) != ' ') gap--;
        if (gap <= o.location) continue;
        double first = CTLineGetOffsetForStringIndex(over, gap, NULL), word = CTLineGetOffsetForStringIndex(over, gap + 1, NULL);
        double space = word - first, last = CTLineGetTypographicBounds(ln, NULL, NULL, NULL) - CTLineGetTrailingWhitespaceWidth(ln);
        double both = CTLineGetOffsetForStringIndex(over, stop, NULL) - word + space + last;
        if (letters > 10 || both > room || first + space < last || first + space < both * 0.6) continue;
        if (!out) out = CFStringCreateMutableCopy(NULL, 0, str);
        if (out) CFStringReplace(out, CFRangeMake(gap, 1), CFSTR("\u2028"));
    }
    return out;
}

// `words`, of which more follows, cut to `room` points with "…", at a word (`UI_RUN_CUT`): an owned line, or NULL.
// Where that would leave under half the line, as before a long word, it is cut as a single line is.
static CTLineRef copy_more(CFStringRef words, CTFontRef font, uint16_t word, double room) {
    CFDictionaryRef attrs = copy_text_attrs(font, word, NULL);
    CTLineRef out = NULL;
    CFIndex n = CFStringGetLength(words);
    while (attrs) {
        while (n > 0) {
            UniChar c = CFStringGetCharacterAtIndex(words, n - 1);
            if (c != ' ' && c != '\n' && c != 0x2028) break;
            n--;
        }
        CFStringRef head = CFStringCreateWithSubstring(NULL, words, CFRangeMake(0, n));
        CFMutableStringRef shown = head ? CFStringCreateMutableCopy(NULL, 0, head) : NULL;
        if (head) CFRelease(head);
        if (!shown) break;
        CFStringAppend(shown, CFSTR("\u2026"));
        CFAttributedStringRef as = CFAttributedStringCreate(NULL, shown, attrs);
        CFRelease(shown);
        CTLineRef line = as ? CTLineCreateWithAttributedString(as) : NULL;
        if (as) CFRelease(as);
        if (!line) break;
        if (CTLineGetTypographicBounds(line, NULL, NULL, NULL) <= room) { out = line; break; }
        CFIndex gap = n - 1;
        while (gap > 0 && CFStringGetCharacterAtIndex(words, gap) != ' ') gap--;
        if (gap > 0 && CTLineGetOffsetForStringIndex(line, gap, NULL) >= room * 0.5) { n = gap; CFRelease(line); continue; }
        CFAttributedStringRef eas = CFAttributedStringCreate(NULL, CFSTR("\u2026"), attrs);
        CTLineRef token = eas ? CTLineCreateWithAttributedString(eas) : NULL;
        out = token ? CTLineCreateTruncatedLine(line, room, kCTLineTruncationEnd, token) : NULL;
        if (token) CFRelease(token);
        if (eas) CFRelease(eas);
        CFRelease(line);
        break;
    }
    if (attrs) CFRelease(attrs);
    return out;
}
