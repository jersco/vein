// Icons from named sets ("lucide:heart") on iPhone and Mac: vein puts their drawings in symbols.json in the app, and
// they are filled and stroked here. SF Symbols are the system's own and do not come through this file.

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import "faced.h"

typedef struct { const char *at, *end; } SvgText;

static void svg_gap(SvgText *t) { while (t->at < t->end && (*t->at == ' ' || *t->at == ',' || *t->at == '\n' || *t->at == '\t' || *t->at == '\r')) t->at++; }
static bool svg_digit(char c) { return c >= '0' && c <= '9'; }
static bool svg_more(SvgText *t) { svg_gap(t); return t->at < t->end && (svg_digit(*t->at) || *t->at == '-' || *t->at == '+' || *t->at == '.'); }
static CGFloat svg_number(SvgText *t) {
    svg_gap(t);
    char word[32];
    size_t n = 0;
    bool dot = false;
    if (t->at < t->end && (*t->at == '-' || *t->at == '+')) word[n++] = *t->at++;
    while (t->at < t->end && n < sizeof word - 3) {
        char c = *t->at;
        if (c == '.' && !dot) dot = true;
        else if ((c == 'e' || c == 'E') && t->at + 1 < t->end) { word[n++] = *t->at++; c = *t->at; }
        else if (!svg_digit(c)) break;
        word[n++] = c;
        t->at++;
    }
    word[n] = 0;
    return (CGFloat)strtod(word, NULL);
}
// An arc's flag can stand right before the next number.
static bool svg_flag(SvgText *t) { svg_gap(t); return t->at < t->end && *t->at++ == '1'; }

// An SVG arc, by the steps of the standard's appendix B.2.4: find the center, then add a unit circle's arc, stretched.
static void svg_arc(CGMutablePathRef path, CGFloat x0, CGFloat y0, CGFloat rx, CGFloat ry, CGFloat turn, bool large, bool sweep, CGFloat x1, CGFloat y1) {
    if (rx == 0 || ry == 0) { CGPathAddLineToPoint(path, NULL, x1, y1); return; }
    if (x0 == x1 && y0 == y1) return;
    CGFloat phi = turn * M_PI / 180, c = cos(phi), s = sin(phi);
    CGFloat dx = (x0 - x1) / 2, dy = (y0 - y1) / 2, px = c * dx + s * dy, py = c * dy - s * dx;
    CGFloat over = px * px / (rx * rx) + py * py / (ry * ry);
    if (over > 1) { rx *= sqrt(over); ry *= sqrt(over); }
    CGFloat a = rx * rx * py * py + ry * ry * px * px;
    CGFloat k = (large == sweep ? -1 : 1) * sqrt(fmax(0, (rx * rx * ry * ry - a) / a));
    CGFloat mx = k * rx * py / ry, my = -k * ry * px / rx;
    CGFloat cx = c * mx - s * my + (x0 + x1) / 2, cy = s * mx + c * my + (y0 + y1) / 2;
    CGFloat from = atan2((py - my) / ry, (px - mx) / rx);
    CGFloat by = atan2((-py - my) / ry, (-px - mx) / rx) - from;
    if (sweep && by < 0) by += 2 * M_PI; else if (!sweep && by > 0) by -= 2 * M_PI;
    CGAffineTransform place = CGAffineTransformScale(CGAffineTransformRotate(CGAffineTransformMakeTranslation(cx, cy), phi), rx, ry);
    CGPathAddRelativeArc(path, &place, 0, 0, 1, from, by);
}

// Reads the `d` of an SVG path.
static CGPathRef svg_path(NSString *d) {
    CGMutablePathRef path = CGPathCreateMutable();
    const char *bytes = d.UTF8String;
    SvgText t = { bytes, bytes + strlen(bytes) };
    CGFloat x = 0, y = 0, startX = 0, startY = 0, holdX = 0, holdY = 0;
    char last = ' ';
    for (;;) {
        svg_gap(&t);
        if (t.at >= t.end) return path;
        char command = *t.at++;
        if (command == 'Z' || command == 'z') { CGPathCloseSubpath(path); x = startX; y = startY; last = 'Z'; continue; }
        if (!((command | 32) >= 'a' && (command | 32) <= 'z')) return path;
        while (svg_more(&t)) {
            bool far = command >= 'a';
            char c = command & ~32;
            CGFloat ox = far ? x : 0, oy = far ? y : 0;
            if (c == 'M') { x = ox + svg_number(&t); y = oy + svg_number(&t); CGPathMoveToPoint(path, NULL, x, y); startX = x; startY = y; command = far ? 'l' : 'L'; }
            else if (c == 'L') { x = ox + svg_number(&t); y = oy + svg_number(&t); CGPathAddLineToPoint(path, NULL, x, y); }
            else if (c == 'H') { x = ox + svg_number(&t); CGPathAddLineToPoint(path, NULL, x, y); }
            else if (c == 'V') { y = oy + svg_number(&t); CGPathAddLineToPoint(path, NULL, x, y); }
            else if (c == 'C' || c == 'S') {
                CGFloat ax, ay;
                if (c == 'C') { ax = ox + svg_number(&t); ay = oy + svg_number(&t); }
                else { ax = last == 'C' ? 2 * x - holdX : x; ay = last == 'C' ? 2 * y - holdY : y; }
                holdX = ox + svg_number(&t); holdY = oy + svg_number(&t); x = ox + svg_number(&t); y = oy + svg_number(&t);
                CGPathAddCurveToPoint(path, NULL, ax, ay, holdX, holdY, x, y);
            } else if (c == 'Q' || c == 'T') {
                if (c == 'Q') { holdX = ox + svg_number(&t); holdY = oy + svg_number(&t); }
                else { holdX = last == 'Q' ? 2 * x - holdX : x; holdY = last == 'Q' ? 2 * y - holdY : y; }
                x = ox + svg_number(&t); y = oy + svg_number(&t);
                CGPathAddQuadCurveToPoint(path, NULL, holdX, holdY, x, y);
            } else if (c == 'A') {
                CGFloat rx = fabs(svg_number(&t)), ry = fabs(svg_number(&t)), turn = svg_number(&t);
                bool large = svg_flag(&t), sweep = svg_flag(&t);
                CGFloat toX = ox + svg_number(&t), toY = oy + svg_number(&t);
                svg_arc(path, x, y, rx, ry, turn, large, sweep, toX, toY);
                x = toX; y = toY;
            } else return path;
            char now = command & ~32;
            last = now == 'C' || now == 'S' ? 'C' : now == 'Q' || now == 'T' ? 'Q' : ' ';
        }
    }
}

// An icon with nothing to draw it, said once: a build says the names it can read in the code, this the ones put together
// while running.
static void ui_icon_missing(NSString *name) {
    static NSMutableSet *said;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ said = [NSMutableSet set]; });
    @synchronized (said) {
        if ([said containsObject:name]) return;
        [said addObject:name];
    }
    NSRange colon = [name rangeOfString:@":"];
    NSString *cure = colon.location != NSNotFound
        ? [NSString stringWithFormat:@"Get it with: vein icons add %@ %@", [name substringToIndex:colon.location], [name substringFromIndex:colon.location + 1]]
        : [NSString stringWithFormat:@"It is not an SF Symbol's name. For your own drawing, name it with a set, as in \"own:%@\".", name];
    NSLog(@"Blood: no drawing for the icon \"%@\". %@", name, cure);
}

// The drawing of "set:name" from symbols.json, nil without one.
static NSDictionary *named_icon(NSString *name) {
    static NSDictionary *drawn;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSData *data = [NSData dataWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"symbols" ofType:@"json"]];
        id all = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
        drawn = [all isKindOfClass:NSDictionary.class] ? all[@"icons"] : nil;
    });
    NSDictionary *icon = drawn[name] ?: ([name hasSuffix:@".fill"] ? drawn[[name substringToIndex:name.length - 5]] : nil);
    if (!icon) ui_icon_missing(name);
    return icon;
}

// Draws into a bitmap context of `w` by `h` pixels, black on clear, in a square of `side` pixels squeezed by `fit`.
static void draw_named_icon(CGContextRef ctx, NSDictionary *icon, CGFloat w, CGFloat h, CGFloat side, CGSize fit, bool heavy) {
    NSDictionary *cut = heavy && icon[@"bold"] ? icon[@"bold"] : icon;
    NSArray<NSNumber *> *view = cut[@"view"];
    if (view.count != 4) return;
    CGFloat vw = view[2].doubleValue, vh = view[3].doubleValue, k = side / fmax(vw, vh);
    if (!(k > 0) || !isfinite(k)) return;
    CGContextSaveGState(ctx);
    // Top-left first, as SVG counts.
    CGContextTranslateCTM(ctx, 0, h);
    CGContextScaleCTM(ctx, 1, -1);
    CGContextTranslateCTM(ctx, (w - vw * k * fit.width) / 2, (h - vh * k * fit.height) / 2);
    CGContextScaleCTM(ctx, k * fit.width, k * fit.height);
    CGContextTranslateCTM(ctx, -view[0].doubleValue, -view[1].doubleValue);
    CGContextSetRGBFillColor(ctx, 0, 0, 0, 1);
    CGContextSetRGBStrokeColor(ctx, 0, 0, 0, 1);
    if (cut[@"fill"]) {
        CGPathRef path = svg_path(cut[@"fill"]);
        CGContextAddPath(ctx, path);
        if ([cut[@"evenodd"] boolValue]) CGContextEOFillPath(ctx); else CGContextFillPath(ctx);
        CGPathRelease(path);
    }
    if (cut[@"line"]) {
        CGPathRef path = svg_path(cut[@"line"]);
        CGContextAddPath(ctx, path);
        // Without a heavier drawing, the strokes get heavier.
        CGContextSetLineWidth(ctx, [cut[@"width"] doubleValue] * (heavy && !icon[@"bold"] ? 1.35 : 1));
        CGContextSetLineCap(ctx, kCGLineCapRound);
        CGContextSetLineJoin(ctx, kCGLineJoinRound);
        CGContextStrokePath(ctx);
        CGPathRelease(path);
    }
    CGContextRestoreGState(ctx);
}
