/* A host's text system that only counts: every call Blood makes to measure text or to show a frame. These win over the
   weak stand-ins of pkg/ui/host/stand_ins.c. A width is 0.55 of the size a letter, 1.0 a CJK one. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
/* With HUNT_DUP set, each window between two resets of 1000 calls or more says how many of its calls were for a
   string, size and face it had not asked for yet. */
#define SEEN (1u << 20)
static uint64_t seen_hash[SEEN], seen_window[SEEN], window_no = 1, n_distinct;
static void saw(const uint8_t *p, uint64_t n, float pt, uint64_t face) {
    uint64_t h = 1469598103934665603ull ^ (uint64_t)(pt * 64) ^ face << 32;
    for (uint64_t i = 0; i < n; i++) h = (h ^ p[i]) * 1099511628211ull;
    for (uint32_t k = h % SEEN;; k = (k + 1) % SEEN) {
        if (seen_window[k] != window_no) { if (n_distinct >= SEEN / 2) return; seen_window[k] = window_no; seen_hash[k] = h; n_distinct++; return; }
        if (seen_hash[k] == h) return;
    }
}
/* Everything a screen reader was told since the start, so that two builds can be compared. */
static uint64_t told = 1469598103934665603ull;
static void tell(const void *p, uint64_t n) { const uint8_t *b = p; for (uint64_t i = 0; i < n; i++) told = (told ^ b[i]) * 1099511628211ull; }
static uint64_t n_measure, b_measure, n_metrics, b_frame_text, b_a11y_text, n_present;
uint64_t hunt_get(uint64_t k) {
    switch (k) { case 0: return n_measure; case 1: return b_measure; case 2: return n_metrics; case 3: return b_frame_text; case 4: return b_a11y_text; case 5: return n_present; case 6: return told; }
    return 0;
}
uint64_t hunt_reset(void) {
    if (n_measure >= 1000 && getenv("HUNT_DUP")) fprintf(stderr, "window: calls %llu distinct %llu\n", (unsigned long long)n_measure, (unsigned long long)n_distinct);
    window_no++; n_distinct = 0; n_measure = b_measure = n_metrics = b_frame_text = b_a11y_text = n_present = 0; return 0; }
float blood_ui_measure_text(uint64_t h, const uint8_t *p, uint64_t n, float pt, uint64_t face, const uint8_t *f, uint64_t fl) {
    float w = 0; n_measure++; b_measure += n;
    saw(p, n, pt, face);
    for (uint64_t i = 0; i < n; i++) if ((p[i] & 0xC0) != 0x80) w += p[i] >= 0xE0 ? pt : pt * 0.55f;
    return w;
}
uint64_t blood_ui_font_metrics(uint64_t h, float pt, uint64_t face, float *out, uint64_t cap) {
    n_metrics++; if (cap < 4) return 0; out[0] = pt * 0.95f; out[1] = pt * 0.25f; out[2] = 0; out[3] = pt * 0.7f; return 4;
}
uint64_t blood_ui_present_frame(uint64_t h, const void *q, uint64_t nq, const void *t, uint64_t nt, const void *ic, uint64_t ni,
    const void *runs, uint64_t nr, const uint8_t *text, uint64_t ntext, const void *s, uint64_t ns, const void *im, uint64_t nm,
    const void *cl, uint64_t nc, uint64_t flags, uint64_t sidebar) { n_present++; b_frame_text += ntext; tell(&nq, 8); tell(text, ntext); return 1; }
uint64_t blood_ui_a11y_update(uint64_t h, const void *nodes, uint64_t nn, const void *gone, uint64_t ng, const uint8_t *text, uint64_t ntext,
    uint64_t focus, uint64_t changed) { b_a11y_text += ntext; tell(&nn, 8); tell(nodes, nn * 64); tell(text, ntext); return 1; }
