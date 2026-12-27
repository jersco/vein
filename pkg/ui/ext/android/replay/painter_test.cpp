// What the Painter decides, with no graphics chip: what is painted in which order, what is clipped and left out, and what
// goes into the sheets. Run by scripts/test/android-painter-test.sh.
#include "frame.h"
#include "letters.h"
#include "trust.h"
#include <cstdarg>
#include <cstdio>

void say(bool, const char *format, ...) {
    va_list a;
    va_start(a, format);
    vfprintf(stderr, format, a);
    va_end(a);
}

namespace {
ANativeWindow *const WINDOW = reinterpret_cast<ANativeWindow *>(1);
int failed;
#define CHECK(what) do { if (!(what)) { failed++; fprintf(stderr, "%s:%d: not so: %s\n", __FILE__, __LINE__, #what); } } while (0)

/// Keeps what it is told.
struct Told final : Gpu {
    bool there = false, gone = false;
    int sheets = 0, uploads = 0, presented = 0, again = 0, side = 4096;
    std::vector<Draw> draws;
    Window window(ANativeWindow *) override { const bool fresh = !there; there = true; return fresh ? Window::Fresh : Window::Kept; }
    bool ready() const override { return there; }
    int most() const override { return side; }
    void sheet(Sheet, int) override { sheets++; }
    void upload(Sheet, int, int, const Drawn &) override { uploads++; }
    void picture(uint32_t, const uint8_t *, int, int) override {}
    uint32_t texture() override { return 1; }
    void untexture(uint32_t) override {}
    void take(uint32_t, uint32_t, const float *, int, int) override {}
    Shown present(const Composed &c) override { if (gone) return Shown::Gone; presented++; draws = c.draws; if (again) { again--; return Shown::Again; } return Shown::Yes; }
    bool read(const Composed &, std::vector<uint8_t> &) override { return false; }
};

struct Built {
    std::vector<uint8_t> quads, runs, images, clips, text;
    template <class T> static void put(std::vector<uint8_t> &to, size_t at, T v) { memcpy(to.data() + at, &v, sizeof v); }
    static uint16_t half(float v) {  // For the numbers these tests use.
        if (v == 0) return 0;
        int e;
        const float m = std::frexp(v, &e);
        return (uint16_t)((e + 14) << 10 | ((int)(m * 2048) - 1024));
    }
    void quad(float x, float y, float w, float h, uint32_t band, bool overlay = false, uint32_t kind = 0, float alpha = 1) {
        const size_t at = quads.size();
        quads.resize(at + 80);
        const float r[4] = { x, y, w, h };
        memcpy(quads.data() + at, r, 16);
        put(quads, at + 32, kind);
        put(quads, at + 36, (uint32_t)(band << 8 | (overlay ? 4 : 0)));
        put(quads, at + 62, half(alpha));
    }
    void image(uint32_t slot, uint32_t band) {
        const size_t at = images.size();
        images.resize(at + 64);
        put(images, at + 56, slot);
        put(images, at + 60, (uint32_t)(band << 8));
    }
    /// What stands for door number `at` (`mark` 64), or only has a door's picture loaded (128).
    void door(uint32_t mark, float at, uint32_t band) {
        image(mark == 64 ? 0 : 9, band);
        put(images, images.size() - 64 + 32, at);
        put(images, images.size() - 4, (uint32_t)(band << 8 | mark));
    }
    void run(std::string_view words, float x, float y, float w, float h, float size = 16, uint16_t fade = 0) {
        const size_t at = runs.size();
        runs.resize(at + 64);
        const float r[4] = { x, y, w, h };
        memcpy(runs.data() + at, r, 16);
        put(runs, at + 32, (uint32_t)text.size());
        put(runs, at + 36, (uint32_t)words.size());
        put(runs, at + 40, (uint16_t)(size * 16));
        put(runs, at + 44, (uint32_t)0xFF000000);
        put(runs, at + 60, fade);
        put(runs, at + 62, (uint16_t)0x8000);  // settled
        text.insert(text.end(), words.begin(), words.end());
    }
    Frame frame() const {
        return { quads.data(), quads.size() / 80, nullptr, 0, nullptr, 0, runs.data(), runs.size() / 64, text.data(), text.size(),
                 nullptr, 0, images.data(), images.size() / 64, clips.data(), clips.size() / 32 };
    }
};

struct Ready {
    Blocks letters;
    Told *gpu;
    Painter painter;
    Ready() : gpu(new Told), painter(letters, [this](bool) { return std::unique_ptr<Gpu>(gpu); }) {
        painter.window(WINDOW);
        painter.resize(800, 1600, 2);
    }
    const Composed &of(const Built &b) { const Frame f = b.frame(); return painter.compose(f); }
};

void bands_and_layers() {
    Ready r;
    Built b;
    b.quad(0, 0, 10, 10, 1, true);   // over everything
    b.quad(0, 0, 10, 10, 2);
    b.quad(0, 0, 10, 10, 1);
    b.image(7, 1);
    const auto &c = r.of(b);
    CHECK(c.draws.size() == 4);
    CHECK(c.draws[0].kind == QUADS && c.draws[1].kind == IMAGES && c.draws[1].picture == 7 && c.draws[2].kind == QUADS && c.draws[3].kind == QUADS);
    CHECK(f32(c.of[QUADS].data, 0) == 0 && u32(c.of[QUADS].data, 2 * 80 + 36) >> 8 == 1 && (u32(c.of[QUADS].data, 2 * 80 + 36) & 4));
}

void a_door_stands_among_the_pictures() {
    Ready r;
    Built b;
    b.image(7, 0);
    b.door(64, 2, 0);
    b.door(128, 0, 0);
    b.image(7, 0);
    const auto &c = r.of(b);
    CHECK(c.draws.size() == 3);
    CHECK(!c.draws[0].door && c.draws[0].count == 1 && c.draws[1].door && c.draws[1].picture == 2 && !c.draws[2].door && c.draws[2].first == 3);
}

void holes_split_their_band() {
    Ready r;
    Built b;
    b.quad(0, 0, 10, 10, 0);
    b.quad(1, 1, 10, 10, 0, false, 1);
    b.quad(2, 2, 10, 10, 0);
    const auto &c = r.of(b);
    CHECK(c.draws.size() == 3);
    CHECK(!c.draws[0].hole && c.draws[1].hole && c.draws[1].first == 1 && c.draws[1].count == 1 && !c.draws[2].hole);
}

/// QUAD_SOFTEN is drawn on its own, so that a backend can lay a blur first. Not while nothing is to be blurred.
void a_gradient_that_blurs_is_drawn_on_its_own() {
    Ready r;
    r.painter.split = false;
    Built b;
    b.quad(0, 0, 400, 800, 0);
    b.quad(0, 0, 400, 100, 0, false, 6);
    b.quad(0, 0, 10, 10, 0);
    b.put(b.quads, 80 + 74, Built::half(2.5f));  // how wide it blurs
    b.put(b.quads, 80 + 78, Built::half(1));     // how much of it there is
    const auto &c = r.of(b);
    CHECK(c.draws.size() == 3 && !c.draws[0].soft && c.draws[1].soft && c.draws[1].first == 1 && c.draws[1].count == 1 && !c.draws[2].soft);

    r.painter.blurs = [] { return false; };
    CHECK(r.of(b).draws.size() == 1);
    r.painter.blurs = [] { return true; };
    b.put(b.quads, 80 + 74, Built::half(0));  // the gradient alone
    CHECK(r.of(b).draws.size() == 1);
}

void an_opaque_sheet_hides_what_is_under_it() {
    Ready r;
    r.painter.split = false;  // These are large enough to be painted in five.
    Built b;
    b.quad(0, 0, 400, 800, 0);
    b.quad(0, 100, 400, 800, 3);  // from 100 points down, to past the foot
    const auto &c = r.of(b);
    CHECK(c.draws.size() == 2);
    CHECK(c.draws[0].only.y1 == 202 && c.draws[1].only.y1 == 1600);  // one point more than the sheet's top, in pixels

    Built clear;
    clear.quad(0, 0, 400, 800, 0);
    clear.quad(0, 100, 400, 800, 3, false, 0, 0.5f);
    CHECK(r.of(clear).draws[0].only.y1 == 1600);
}

/// Every pixel of the screen is in one of the boxes of these draws, and in one alone.
bool cover(const std::vector<Draw> &draws, int wide, int high) {
    int64_t all = 0;
    for (size_t i = 0; i < draws.size(); i++) {
        const Box &a = draws[i].only;
        if (a.x0 < 0 || a.y0 < 0 || a.x1 > wide || a.y1 > high || a.x1 <= a.x0 || a.y1 <= a.y0) return false;
        all += (int64_t)(a.x1 - a.x0) * (a.y1 - a.y0);
        for (size_t j = 0; j < i; j++) {
            const Box &b = draws[j].only;
            if (a.x0 < b.x1 && b.x0 < a.x1 && a.y0 < b.y1 && b.y0 < a.y1) return false;
        }
    }
    return all == (int64_t)wide * high;
}

void a_large_plain_inside_is_painted_apart() {
    Ready r;
    Built b;
    b.quad(0, 0, 10, 10, 0);
    b.quad(0, 0, 400, 800, 0);
    b.quad(0, 0, 10, 10, 0);
    const auto &c = r.of(b);
    CHECK(c.draws.size() == 7);
    if (c.draws.size() != 7) return;
    const std::vector<Draw> five(c.draws.begin() + 1, c.draws.begin() + 6);
    CHECK(cover(five, 800, 1600));
    for (const Draw &d : five) CHECK(d.first == 1 && d.count == 1 && !d.hole && d.plain == (&d == &five[4]));
    CHECK(five[4].only.x0 == 2 && five[4].only.y0 == 2 && five[4].only.x1 == 798 && five[4].only.y1 == 1598);  // a point in from each side
    CHECK(!c.draws[0].plain && c.draws[0].count == 1 && c.draws[6].first == 2);

    r.painter.split = false;
    CHECK(r.of(b).draws.size() == 1);
}

void only_a_fill_alone_is_painted_apart() {
    auto draws = [](auto change) {
        Ready r;
        Built b;
        b.quad(0, 0, 400, 800, 0);
        change(b);
        return r.of(b).draws.size();
    };
    CHECK(draws([](Built &) {}) == 5);
    CHECK(draws([](Built &b) { b.put(b.quads, 32, 5u); }) == 1);  // a gradient
    CHECK(draws([](Built &b) { b.put(b.quads, 62, Built::half(0)); }) == 1);  // no fill
    // A shadow shows through what is not opaque, and not through what is.
    auto shadow = [](Built &b) { b.put(b.quads, 72, Built::half(4)); b.put(b.quads, 78, Built::half(1)); };
    CHECK(draws([&](Built &b) { shadow(b); }) == 5);
    CHECK(draws([&](Built &b) { shadow(b); b.put(b.quads, 62, Built::half(0.5f)); }) == 1);
    // What a turned clip cuts is not a box.
    CHECK(draws([](Built &b) {
        const float clip[8] = { 0, 0, 400, 800, -1, 0, 0, 0 };
        b.clips.resize(32);
        memcpy(b.clips.data(), clip, 32);
        b.put(b.quads, 36, 32u);
    }) == 1);
}

void a_hidden_band_stays_cut_when_split() {
    Ready r;
    Built b;
    b.quad(0, 0, 400, 800, 0);
    b.quad(0, 700, 400, 800, 3);
    const auto &c = r.of(b);
    for (const Draw &d : c.draws) CHECK(d.first == 1 || d.only.y1 <= 1402);
}

void pictures_are_drawn_by_slot() {
    Ready r;
    Built b;
    b.image(3, 0);
    b.image(3, 0);
    b.image(5, 0);
    const auto &c = r.of(b);
    CHECK(c.draws.size() == 2 && c.draws[0].count == 2 && c.draws[0].picture == 3 && c.draws[1].first == 2 && c.draws[1].picture == 5);
}

void text_is_drawn_once_and_wrapped_with_no_word_alone() {
    Ready r;
    Built b;
    b.run("one two three", 0, 0, 300, 20);
    b.run("one two three", 0, 40, 300, 20);
    CHECK(r.of(b).of[GLYPHS].count == 2);
    CHECK(r.gpu->uploads == 1);

    Built two_lines;  // 10 characters to a line, at 8.32 points each: the last word would be alone.
    two_lines.run("aaaa bbbb ee", 0, 100, 90, 100);
    Ready other;
    const auto &c = other.of(two_lines);
    CHECK(c.of[GLYPHS].count == 2);
    // The first line gave its second word to the last one, which is now the wider of the two.
    CHECK(f32(c.of[GLYPHS].data, 64 + 8) > f32(c.of[GLYPHS].data, 8));
}

void a_line_wider_than_the_sheet_comes_in_parts() {
    Blocks letters;
    Told *gpu = new Told;
    gpu->side = 256;
    Painter painter(letters, [gpu](bool) { return std::unique_ptr<Gpu>(gpu); });
    painter.window(WINDOW);
    painter.resize(4000, 400, 1);
    Built b;
    b.run("abcdefghij abcdefghij abcdefghij abcdefghij", 0, 0, 3000, 20);
    const Frame f = b.frame();
    const auto &c = painter.compose(f);
    CHECK(c.of[GLYPHS].count > 1);
}

void a_full_sheet_grows() {
    Blocks letters;
    Told *gpu = new Told;
    Painter painter(letters, [gpu](bool) { return std::unique_ptr<Gpu>(gpu); });
    painter.window(WINDOW);
    painter.resize(800, 1600, 2);
    const int made = gpu->sheets;
    Built b;
    for (int i = 0; i < 100; i++) b.run("word " + std::to_string(i) + " of many", 0, (float)i * 8, 400, 20);
    const Frame f = b.frame();
    CHECK(painter.compose(f).of[GLYPHS].count == 100);
    CHECK(gpu->sheets == made);  // 4096 square holds them all
}

void one_that_cannot_paint_is_replaced() {
    Blocks letters;
    Told *first = new Told, *second = new Told;
    first->gone = true;
    int chosen = 0;
    Painter painter(letters, [&](bool failed) { chosen++; return std::unique_ptr<Gpu>(failed ? second : first); });
    painter.window(WINDOW);
    painter.resize(800, 1600, 2);
    Built b;
    b.run("hello", 0, 0, 100, 20);
    const Frame f = b.frame();
    CHECK(painter.present(f));  // The pictures have to be loaded again.
    CHECK(chosen == 2 && second->presented == 1 && second->sheets == 2 && second->uploads == 1);
    CHECK(!painter.present(f) && chosen == 2);
}

void a_lost_surface_is_filled_again() {
    Ready r;
    Built b;
    b.run("hello", 0, 0, 100, 20);
    const Frame f = b.frame();
    CHECK(!r.painter.present(f));
    const int sheets = r.gpu->sheets, uploads = r.gpu->uploads;
    r.gpu->again = 1;
    CHECK(r.painter.present(f));
    CHECK(r.gpu->presented == 3);
    CHECK(r.gpu->sheets == sheets + 2);
    CHECK(r.gpu->uploads == uploads + 1);
}

void a_driver_known_to_be_bad_is_not_used() {
    auto trusted = [](Chip chip, Phone phone = {}) { return !distrusted(chip, phone); };
    auto api = [](int minor) { return (uint32_t)(1 << 22 | minor << 12); };
    CHECK(trusted({ "Adreno (TM) 740", 0x5143, 0, 0, api(3) }));
    CHECK(trusted({ "Mali-G710", 0x13B5, 0, 0, api(3) }, { "gs201", "", "", 33 }));
    CHECK(!trusted({ "SwiftShader Device", 0x1AE0, 0, 0, api(3), true }));
    CHECK(!trusted({ "PowerVR Rogue GE8320", 0x1010, 0, 0, api(1) }));
    CHECK(trusted({ "PowerVR D-Series DXT-48-1536", 0x1010, 0x71061212, 6794074, api(3) }));
    CHECK(!trusted({ "PowerVR D-Series DXT-48-1536", 0x1010, 0x71061212, 6794073, api(3) }));
    CHECK(!trusted({ "Mali-G72", 0x13B5, 0, 0, api(1) }));
    CHECK(!trusted({ "Maleoon 910", 0x19E5, 0, 0, api(3) }));
    CHECK(!trusted({ "Samsung Xclipse 920", 0x144D, 0, 0, api(2) }));
    CHECK(trusted({ "Samsung Xclipse 940", 0x144D, 0, 0, api(3) }));
    CHECK(!trusted({ "Mali-G76", 0x13B5, 0, 0, api(1) }, { "exynos9820", "", "", 31 }));
    CHECK(!trusted({ "Mali-G57", 0x13B5, 0, 0, api(1) }, { "k6833", "", "mt6833", 30 }));
    CHECK(trusted({ "Mali-G57", 0x13B5, 0, 0, api(1) }, { "k6833", "", "mt6833", 31 }));
    CHECK(!trusted({ "Mali-G76", 0x13B5, 0, 0, api(1) }, { "kirin980", "android-huawei", "", 31 }));
}

void what_dims_the_page_dims_what_stands_behind_the_buttons() {
    Ready r;
    r.painter.resize(400, 800, 1);
    const auto fill = [](Built &b, float grey, float alpha) {
        for (int k = 0; k < 3; k++) Built::put(b.quads, b.quads.size() - 80 + 56 + (size_t)k * 2, Built::half(grey * alpha));
    };
    const auto whole = [&](const Built &b, int side = 0) { return r.painter.behind(b.quads.data(), b.quads.size() / 80, 0x808080, side, 48); };
    const auto at = [&](const Built &b, int side = 0) { return whole(b, side).ground; };
    const auto dimmed = [&] { Built b; b.quad(0, 0, 400, 800, 1, true, 0, 0.5f); return b; };
    Built page;
    page.quad(16, 700, 368, 100, 1);
    fill(page, 1, 1);
    CHECK(at(page) == 0x808080);  // a card of the page passes under the buttons
    CHECK(at(dimmed()) == 0x404040);
    CHECK(at(dimmed(), 2) == 0x404040);
    Built sheet;  // down to the foot, from side to side: its color all along
    sheet.quad(0, 300, 400, 500, 2, true);
    fill(sheet, 1, 1);
    sheet.quad(0, 0, 400, 800, 1, true, 0, 0.5f);  // said after it, painted before it
    CHECK(at(sheet) == 0xffffff && whole(sheet).card == -1);
    Built card;  // one that stands off the edges keeps the dim beside it, and its own shape
    card.quad(8, 300, 384, 492, 2, true);
    fill(card, 1, 1);
    for (int k = 0; k < 4; k++) Built::put(card.quads, card.quads.size() - 80 + 40 + (size_t)k * 2, Built::half(24));
    card.quad(0, 0, 400, 800, 1, true, 0, 0.5f);
    card.quad(8, 752, 384, 100, 3, true);  // a row scrolled past its foot leaves its corners
    fill(card, 0.5f, 1);
    const Behind back = whole(card);
    CHECK(back.ground == 0x404040 && back.card == 0x808080);
    CHECK(back.left == 8 && back.top == -452 && back.right == 392 && back.foot == 40 && back.radius == 24);
    card.quad(0, 0, 400, 800, 4, true, 0, 0.5f);  // an alert over it dims both
    CHECK(whole(card).ground == 0x202020 && whole(card).card == 0x404040);
    Built inside = dimmed();
    inside.quad(24, 300, 352, 500, 2, true);  // a section of rows in a sheet, not the sheet
    fill(inside, 1, 1);
    CHECK(at(inside) == 0x404040);
}

}

int main() {
    what_dims_the_page_dims_what_stands_behind_the_buttons();
    bands_and_layers();
    a_door_stands_among_the_pictures();
    holes_split_their_band();
    a_gradient_that_blurs_is_drawn_on_its_own();
    an_opaque_sheet_hides_what_is_under_it();
    a_large_plain_inside_is_painted_apart();
    only_a_fill_alone_is_painted_apart();
    a_hidden_band_stays_cut_when_split();
    pictures_are_drawn_by_slot();
    text_is_drawn_once_and_wrapped_with_no_word_alone();
    a_line_wider_than_the_sheet_comes_in_parts();
    a_full_sheet_grows();
    a_lost_surface_is_filled_again();
    one_that_cannot_paint_is_replaced();
    a_driver_known_to_be_bad_is_not_used();
    if (failed) fprintf(stderr, "%d checks failed\n", failed);
    else puts("The painter's shared part: every check holds.");
    return failed ? 1 : 0;
}
