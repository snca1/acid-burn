// lib/hyper.glsl (from MXB Acid): the pack's patterns. All of them are tilings of the hyperbolic plane, the
// geometry of Escher's "Circle Limit" prints: p-sided tiles, q round each corner, where there is
// room for more tiles than a flat plane has, so they shrink without end toward a circle.
//
// The hyperbolic plane is drawn inside a circle of radius 1 (the Poincare disk). To colour a point,
// mirror it back into the middle tile (hyperFold): every tile is a mirror image of that one, so
// whatever is drawn there shows in all of them. "grow" follows how much the mirrors magnified the
// point, which says how small its tile is on the screen: tiles smaller than a few pixels fade into
// their average instead of shimmering.
//
// q need not be a whole number: the mirrors then no longer close up, and the tiling buds and
// folds into itself while it moves from one q to the next, without a break anywhere.

#if patternStyle == patternStyle_fractal && !defined DRAWS_FRACTAL
uniform sampler2D fractalSheetTexture, fractalClockTexture;
#endif
const float kPi = 3.14159265;
const float kTurn = 6.28318531;

// the rainbow, 0..1 round. Averages to grey: multiplying by 2 x rainbow keeps the brightness.
// (each place pulls it toward two colours of its own)
vec3 rainbow(float h) {
    vec3 c = 0.5 + 0.5 * cos(kTurn * (h - vec3(0.0, 0.3333, 0.6667)));
    return mix(c, mix(vibeInk, vibeInk2, 0.5 - 0.5 * cos(kTurn * h)), vibeDye);
}

struct Pattern {
    float hue;   // where in the rainbow
    float line;  // 0..1: on one of the thin lines
    float wave;  // 0..1: rings opening out of each tile. The Eyes style: 1..2 white, 0..-1 black
    float fine;  // 1 where the tiles are big enough to see .. 0 where they are only an average
};

// The wave of a pattern without its whites and blacks, and those (0..1)
float waveOf(float wave) { return clamp(wave, 0.0, 1.0); }
float whiteOf(float wave) { return clamp(wave - 1.0, 0.0, 1.0); }
float blackOf(float wave) { return clamp(-wave, 0.0, 1.0); }

// The Eyes style's eyes look at you. gaze: which way you are from here, along the surface (0: right
// in front, 1: level with it); whoever asks for a pattern sets it. look is that direction as the
// maps below turn it, so that it still points at you in every tile.
const bool eyes_ = patternStyle == patternStyle_eyes, fractal_ = patternStyle == patternStyle_fractal;
vec2 gaze = vec2(0.0), look = vec2(0.0);
vec2 turnBy(vec2 v, vec2 r) { return vec2(v.x * r.x - v.y * r.y, v.x * r.y + v.y * r.x); }

vec2 sectorFold(vec2 z, float sector) {
    float a = atan(z.y, z.x + 1e-7);
    a = abs(mod(a + sector * 0.5, sector) - sector * 0.5);
    return length(z) * vec2(cos(a), sin(a));
}

// how far apart the mirrors stand: over 1 for every {p, q} that is hyperbolic (1/p + 1/q < 1/2)
float mirrorOf(float p, float q) { return cos(kPi / q) / sin(kPi / p); }

vec2 hyperFold(vec2 z, float p, float q, int turns, inout float grow) {
    float k = max(mirrorOf(p, q), 1.02), r = 1.0 / sqrt(k * k - 1.0), c = k * r, sector = kTurn / p;
    float m = dot(z, z);
    if (m > 1.0) { z /= m; grow /= m; }  // outside the circle: its mirror image inside
    z = sectorFold(z, sector);
    for (int i = 0; i < turns; ++i) {
        vec2 d = z - vec2(c, 0.0);
        float dd = dot(d, d);
        if (dd >= r * r) break;          // in the middle tile
        float s = r * r / max(dd, 1e-9);
        z = sectorFold(vec2(c, 0.0) + d * s, sector);
        grow *= s;
    }
    return z;
}

// moves the whole hyperbolic plane so that the point a comes to the middle
vec2 hyperMove(vec2 z, vec2 a, inout float grow) {
    vec2 n = z + a, d = vec2(1.0 + a.x * z.x + a.y * z.y, a.x * z.y - a.y * z.x);
    float dd = max(dot(d, d), 1e-6);
    grow *= (1.0 - dot(a, a)) / dd;
    if (eyes_) look = turnBy(look, vec2(d.x * d.x - d.y * d.y, -2.0 * d.x * d.y) / dd);
    return vec2(n.x * d.x + n.y * d.y, n.y * d.x - n.x * d.y) / dd;
}

// --- the styles: what is drawn in the middle tile -------------------------------------------------
// (z: the folded point, t: the clock, pixel: a pixel's size at z.) Each is one function; the
// mirrors repeat it over the ground, the sky and the eyelids, so a style has no seams as long as
// it only uses z. hyperPaint, below them, picks the one of the Style setting.

// Starfish: rings pulled into petals and arms, with small rosettes, veins and beads
Pattern paintStarfish(vec2 z, float p, float q, float t, float pixel) {
    float k = max(mirrorOf(p, q), 1.02), r = 1.0 / sqrt(k * k - 1.0), c = k * r;
    float edge = length(z - vec2(c, 0.0)) - r;                          // to the tile's side
    float far = 2.0 * atanh(min(length(z), 0.999)) / acosh(k);          // from its middle, 1 at a side's
    float petal = atan(z.y, z.x + 1e-7) / (kPi / p);                    // 0 at a side's middle .. 1 at a corner
    // rings that open outward, pulled into petals that swell, sink and turn inside out
    float bend = cos(petal * kPi) * (0.32 * sin(t * 0.37) + 0.18 * sin(t * 0.83 + far * 3.0));
    float f = far * (1.0 + bend * 0.6) + bend * 0.4;
    float ring = f * 1.5 - t * 0.22;
    Pattern o;
    o.fine = 1.0 - smoothstep(0.05, 0.28, pixel);
    o.hue = f * 0.35 - t * 0.05;
    o.wave = 0.5 + 0.5 * cos(kTurn * ring);
    // the lines: the tiles' sides, and one contour of the rings
    float w = pixel * 1.4;
    float side = 1.0 - smoothstep(0.008, 0.02 + w, edge);
    float contour = 1.0 - smoothstep(0.03, 0.09 + w * 5.0, abs(fract(ring + 0.25) - 0.5));
    o.line = max(side, contour * 0.7);
    o.wave = mix(0.5, o.wave, o.fine);
    o.line = mix(0.12, o.line, o.fine);
    // the little patterns, inside every tile: (they are drawn on the folded point, so like all the
    // rest they have no seams, and shrink with their tile)
    float inner = c - r;
    if (littlePatterns > 0.0 && pixel < inner * 0.10) {
        // a whole small tiling of its own: a rosette in the middle, its mirror image around it
        float small = 1.0 / (inner * (0.60 + 0.07 * sin(t * 0.29)));
        float q2 = 3.6 + 0.6 * sin(t * 0.13 + 1.0);
        vec2 y = hyperFold(z * small, 8.0, q2, 5, small);
        float k2 = mirrorOf(8.0, q2), r2 = 1.0 / sqrt(k2 * k2 - 1.0);
        float px = pixel * small, seen = 1.0 - smoothstep(0.04, 0.22, px);
        float far2 = 2.0 * atanh(min(length(y), 0.999)) / acosh(k2);
        float side2 = 1.0 - smoothstep(0.012, 0.035 + px * 1.4, length(y - vec2(k2 * r2, 0.0)) - r2);
        float ring2 = far2 * 2.0 + 0.35 * cos(atan(y.y, y.x + 1e-7) * 8.0) + t * 0.17;
        float vein = 1.0 - smoothstep(0.04, 0.12 + px * 5.0, abs(fract(ring2) - 0.5));
        // beads strung along the tile's sides, creeping in and out
        float along = atan(z.y, c - z.x) * r / (inner * 0.17);
        vec2 bead = vec2(abs(fract(along) - 0.5) * 0.17, edge / inner - 0.13 - 0.02 * sin(t * 0.6));
        float pb = pixel / inner, dots = 1.0 - smoothstep(0.026, 0.040 + pb * 1.4, length(bead));
        dots *= 1.0 - smoothstep(0.015, 0.06, pb);
        float little = max(max(side2 * 0.75, vein * 0.55) * seen, dots) * min(littlePatterns, 1.5);
        o.hue += (0.10 * far2 + 0.15 * dots) * seen * min(littlePatterns, 1.5);
        o.wave = clamp(o.wave + (0.5 + 0.5 * cos(kTurn * ring2) - 0.5) * 0.45 * seen * littlePatterns, 0.0, 1.0);
        o.line = clamp(max(o.line, little), 0.0, 1.0);
    }
    return o;
}

// Geometric: every tile's middle is a point that patterns stream out of, growing as they come.
// Seen by the logarithm of the distance from the point, a steady flow outward
// is only a shift, and the lattice that shifts looks the same at every size: there is always
// more of it coming out. Eyes and nested diamonds take turns in it.
Pattern paintGeometric(vec2 z, float p, float q, float t, float pixel) {
    float k = max(mirrorOf(p, q), 1.02), r = 1.0 / sqrt(k * k - 1.0), inner = k * r - r;
    float far = max(length(z), 1e-5), l = log(far / inner) * p / kPi;  // 0 at the side, below 0 inside
    float a = atan(z.y, z.x + 1e-7) * p / kPi;                         // 0 .. 1 across the wedge
    float px = pixel * p / kPi / far;                                  // a pixel, in cells of the lattice
    // petals swing open and shut as they travel
    float swing = sin(a * kPi);
    a += swing * 0.16 * sin(t * 0.31 + l * 1.1);
    float out_ = l - t * 0.42 + 0.22 * cos(a * kPi) * sin(t * 0.23);
    vec2 g = vec2(out_ + a, out_ - a), id = floor(g), f = g - id - 0.5;
    float edge = 0.5 - max(abs(f.x), abs(f.y));  // to the diamond's side
    vec2 m = vec2(f.x - f.y, f.x + f.y);         // in the diamond: across, and outward
    float kind = mod(id.x + id.y, 2.0), w = px * 1.5;
    Pattern o;
    o.fine = 1.0 - smoothstep(0.07, 0.30, px);
    // an eye: a lid, an iris, a pupil that widens with the breath
    float lid = abs(m.y) - 0.40 * (1.0 - m.x * m.x * 1.9), ball = length(m);
    float pupil = 0.085 + 0.030 * sin(t * 0.7);
    float eye = 1.0 - smoothstep(0.020, 0.055 + w, abs(lid));
    eye = max(eye, 1.0 - smoothstep(0.015, 0.045 + w, abs(ball - 0.25)));
    eye = max(eye, 1.0 - smoothstep(pupil, pupil + 0.03 + w, ball));
    // diamonds, one inside the other, opening
    float nest = abs(fract(edge * 5.0 + t * 0.30) - 0.5);
    float gems = (1.0 - smoothstep(0.05, 0.17 + w * 5.0, nest)) * smoothstep(0.0, 0.06, edge);
    float side = 1.0 - smoothstep(0.012, 0.040 + w, edge);
    o.line = max(side, mix(gems * 0.75, eye, kind));
    // waves of light rolling out, and each cell rounded like a scale
    float roll = 0.5 + 0.5 * cos(kTurn * (out_ * 0.5 + 0.1));
    o.wave = clamp(roll * 0.55 + smoothstep(0.0, 0.35, edge) * 0.45, 0.0, 1.0);
    o.hue = out_ * 0.16 + kind * 0.22 + edge * 0.25;
    o.wave = mix(0.5, o.wave, o.fine);
    o.line = mix(0.14, o.line, o.fine);
    float seen = 1.0 - smoothstep(0.012, 0.050, px);
    if (littlePatterns > 0.0 && seen > 0.0) {
        // the same again, three times as small and twice as fast, seen through the first
        vec2 s = vec2(out_ * 3.0 - t * 0.42 + a * 3.0, out_ * 3.0 - t * 0.42 - a * 3.0), v = fract(s) - 0.5;
        float rim = 0.5 - max(abs(v.x), abs(v.y)), dotAt = length(v), w3 = px * 4.5;
        float little = max((1.0 - smoothstep(0.03, 0.09 + w3, rim)) * 0.45, 1.0 - smoothstep(0.10, 0.16 + w3, dotAt));
        little *= smoothstep(0.02, 0.10, edge) * (kind > 0.5 ? smoothstep(0.02, 0.08, lid) : 0.6);
        float much = seen * min(littlePatterns, 1.5);
        o.line = clamp(max(o.line, little * 0.7 * much), 0.0, 1.0);
        o.hue += little * 0.12 * much;
    }
    // the point itself shines
    float core = exp(-far * far / (inner * inner * 0.0025)) * (1.0 - smoothstep(0.02, 0.08, pixel / inner));
    o.line = max(o.line, core);
    return o;
}

// For two patterns that have nothing to do with each other. Their hues can lie many rainbows apart (more
// the longer you play), and halfway between the two numbers would run through all of those: this goes
// the short way round the colour wheel.
Pattern fadePattern(Pattern a, Pattern b, float k) {
    vec2 x = vec2(a.hue, b.hue) * kTurn, v = vec2(cos(x.x), sin(x.x)) * (1.0 - k) + vec2(cos(x.y), sin(x.y)) * k;
    float hue = dot(v, v) > 1e-8 ? atan(v.y, v.x) / kTurn : a.hue;
    return Pattern(hue, mix(a.line, b.line, k), mix(a.wave, b.wave, k), mix(a.fine, b.fine, k));
}
Pattern mixPattern(Pattern a, Pattern b, float k) {
    return Pattern(mix(a.hue, b.hue, k), mix(a.line, b.line, k), mix(a.wave, b.wave, k), mix(a.fine, b.fine, k));
}

// Fractal: an endless zoom into the Mandelbrot set. In its seahorse valley lies a tiny copy of the
// whole set, turned and shrunk by S: sink into that until it fills the view, and the view is the one
// it began with. So the zoom goes round for ever; only the threads around the copy have to be faded
// away on the way past.
//
// The points of the view are followed as differences from the copy's own middle, whose way round is
// the table: added up, numbers this close together would lose the digits that tell them apart.
const int period = 23;
const vec2 orbit[period] = vec2[period](
    vec2(0, 0), vec2(-0.77675102, 0.135764376), vec2(-0.191840839, -0.0751458591), vec2(-0.745595012, 0.164596465),
    vec2(-0.247931094, -0.109680231), vec2(-0.727310946, 0.190150655), vec2(-0.28392708, -0.14083293), vec2(-0.715970347, 0.215736941),
    vec2(-0.310679909, -0.173158129), vec2(-0.710212751, 0.24335788), vec2(-0.331571925, -0.209907363), vec2(-0.710872179, 0.274963153),
    vec2(-0.3470165, -0.255162935), vec2(-0.721438692, 0.312855874), vec2(-0.354156031, -0.315648288), vec2(-0.750958367, 0.359341866),
    vec2(-0.341939127, -0.403937186), vec2(-0.822993904, 0.412008234), vec2(-0.269182839, -0.542396153), vec2(-0.998485206, 0.427771849),
    vec2(0.0372329316, -0.71848335), vec2(-1.29158305, 0.0822618933), vec2(0.884668742, -0.0767317583));
const vec2 copyAt = vec2(-0.77675102, 0.135764376), copyHome = vec2(-3.54427047e-05, 4.6741405e-06);  // the copy's middle; from there, the point all copies share
const vec2 copyLog = vec2(-10.001428, 0.0419129737), copyInv = vec2(22038.5694, -924.243248);  // S: log of its size, its turn; 1 / S

vec2 cmul(vec2 a, vec2 b) { return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x); }
vec2 rootOf(vec2 a) {
    float m = length(a);
    vec2 s = sqrt(max(vec2(m + a.x, m - a.x) * 0.5, 0.0));
    return vec2(s.x, a.y < 0.0 ? -s.y : s.y);
}
// the set's two big parts, the heart and the disk beside it: 0 in their middles, 1 at their edges
// (wide: how much of c there is to a step of it)
vec2 heartOf(vec2 c, out float wide) {
    vec2 h = vec2(1.0, 0.0) - rootOf(vec2(1.0 - 4.0 * c.x, -4.0 * c.y)), b = 4.0 * (c + vec2(1.0, 0.0));
    wide = dot(b, b) < 1.0 ? 0.25 : 0.5 * length(vec2(1.0, 0.0) - h);
    return dot(b, b) < 1.0 ? b : h;
}
// The inside of a part of the set, filled. in_: where in it (its middle 0, its edge a circle of 1),
// edge: how far from its edge, in the view. The bands of the outside again, mirrored: they follow
// the bulb's own shape and run inward to its middle, scalloped like a flower. (at the very edge
// they would crowd without end: there, their average)
Pattern bulbAt(vec2 in_, float edge, float t) {
    float r = clamp(length(in_), 1e-5, 0.99999), depth = log(-log(r)), a = atan(in_.y, in_.x);
    float ring = 0.75 * depth - t * 0.03 + 0.10 * r * sin(a * 8.0 + depth * 2.0) * smoothstep(0.0, 0.5, 1.0 - r);
    float band = 0.5 + 0.5 * cos(kTurn * ring), rim = smoothstep(0.012, 0.045, edge);
    Pattern o;
    o.fine = 1.0;
    o.hue = 0.5 + ring * 0.5;
    o.wave = 0.35 + 0.65 * band;
    o.line = 0.35 + 0.50 * band;
    if (littlePatterns > 0.0) {
        float thin = abs(fract(ring * 3.0) - 0.5);
        o.wave = mix(o.wave, 1.35, (1.0 - smoothstep(0.03, 0.10, thin)) * 0.5 * min(littlePatterns, 1.5) * smoothstep(0.05, 0.15, edge));
    }
    o.wave = mix(0.675, o.wave, rim);
    o.line = mix(0.60, o.line, rim);
    return o;
}
// a step aside on the way in, so that the valley is in view and not only the heart: about a third
// of the view is inside all the way
vec2 asideAt(float deep) { return vec2(-0.40, 1.20) * smoothstep(0.0, 0.14, deep) * (1.0 - smoothstep(0.28, 0.52, deep)); }
// how far into the zoom at a time: twice as near in 23 seconds; slower while the whole set is in view
float deepAt(float t) {
    float deep = fract(t * 0.0030);
    return deep - 0.10 * sin(deep * kTurn);
}
// v: the place in the view, deep: how far into the zoom (1: once round), pixel: a pixel's size at v
Pattern mandelAt(vec2 v, float deep, float t, float pixel) {
    float size = exp(copyLog.x * deep), a = copyLog.y * deep;
    v += asideAt(deep);
    vec2 dc = copyHome + cmul(v, vec2(cos(a), sin(a))) * size;
    Pattern o;
    float wide, wide2;
    vec2 in_ = heartOf(copyAt + dc, wide), inner = heartOf(cmul(dc, copyInv), wide2);
    if (dot(inner, inner) < 1.0) { in_ = inner; wide = wide2 * exp(copyLog.x); }
    float r = length(in_);
    if (r < 1.0) {
        return bulbAt(in_, (1.0 - r) * wide / size, t);
    }
    vec2 d = vec2(0.0), y = vec2(0.0), slope = vec2(0.0);
    float m = 0.0, n = 0.0, least = 1e9;
    int round_ = 1, most = 60 + int(150.0 * clamp(deep, 0.0, 1.0)), j = 0;
    float enough = 24.0 / (pixel * size);  // (nearer to a thread than a small part of a pixel: no need to go on)
    enough *= enough;
    bool thread = false;
    for (int i = 0; i < most; ++i) {
        slope = 2.0 * cmul(y, slope) + vec2(1.0, 0.0);
        d = cmul(2.0 * orbit[j] + d, d) + dc;
        if (++j == period) j = 0;
        y = orbit[j] + d;
        m = dot(y, y);
        n += 1.0;
        if (m < least * 0.8) { least = m; round_ = i + 1; }  // (nearest to 0: a whole way round)
        if (m > 400.0) break;
        if (dot(slope, slope) > enough) { thread = true; break; }
    }
    if (thread) return Pattern(3.0 * log(n + 4.0) / log(float(period)) - 0.6, 0.75, 0.80, 0.0);
    if (m <= 400.0) {
        // the smaller parts: where in one a place is, is what one way round multiplies a step by
        vec2 in_ = vec2(1.0, 0.0);
        for (int i = 0; i < round_; ++i) {
            in_ = 2.0 * cmul(in_, y);
            if (dot(in_, in_) > 1e24 || dot(y, y) > 400.0) { in_ = vec2(1.0, 0.0); break; }  // (not in one after all)
            d = cmul(2.0 * orbit[j] + d, d) + dc;
            if (++j == period) j = 0;
            y = orbit[j] + d;
        }
        float r = length(in_), l = 0.12 * log(max(least, 1e-12)) + t * 0.01;
        // (between them, too near the set to tell in or out: quiet bands, not black)
        Pattern between = Pattern(0.2 + l * 2.0, 0.35, 0.30 + 0.35 * (0.5 + 0.5 * cos(kTurn * l * 5.0)), 1.0);
        if (r >= 1.0) return between;
        return mixPattern(between, bulbAt(in_, (1.0 - r) * 0.25, t), smoothstep(0.0, 0.04, 1.0 - r));
    }
    // steps to get out, without steps. A copy takes "period" times as many: by their logarithm the
    // colours come round to the same ones with every copy
    float away = max(n + 1.0 - log2(max(log(m) * 0.5, 1e-3)), 0.4), l = log(away) / log(float(period));
    float edge = sqrt(m) * log(m) * 0.5 / max(length(slope), 1e-9) / size;  // to the set, about
    o.fine = smoothstep(0.5, 2.5, edge / pixel);
    // outside: bands of colour round it, closer and closer, and a bright line where it begins
    float shore = 1.0 - smoothstep(0.004, 0.020, edge), ring = l * 6.0 + t * 0.02;
    float band = 0.5 + 0.5 * cos(kTurn * ring);
    o.hue = l * 3.0;
    o.wave = mix(0.10 + 0.90 * band, 1.75, shore);
    o.line = max(shore * 0.6, 0.25 + 0.55 * band);
    if (littlePatterns > 0.0) {
        float thin = abs(fract(ring * 4.0) - 0.5), w = pixel / max(edge, 1e-4);  // (thin lines between them)
        float lines = (1.0 - smoothstep(0.03, 0.10 + w * 4.0, thin)) * (1.0 - smoothstep(0.04, 0.16, w)) * (1.0 - shore);
        o.wave = mix(o.wave, -0.25, lines * 0.6 * min(littlePatterns, 1.5));
    }
    o.wave = mix(0.80, o.wave, o.fine);
    o.line = mix(0.75, o.line, o.fine);
    return o;
}
// Working all that out for every pixel of every surface would cost far too much. So it is drawn
// into the image fractalSheet, a strip each frame (program/fractal.glsl), and read from there.
//   sheets   three views of the zoom at different times: 0 and 1 for surfaces, 2 for the sky
//   sizes    each sheet at 2048, 1024 .. 64 pixels, for near and far
//   sides    two of everything: one is read while the other is drawn
// A sheet is up to a second old. The set itself stands still, only the view moves in it: so each
// place is looked up where it was in the view back then, and the zoom stays smooth.
const float kSheetReach = 2.7;  // how much of the view a sheet holds: -2.7 .. 2.7
const float kSheetSteps = 32.0; // frames to draw one side
// where a size of a sheet lies in the image, pixels (xy), and its width (z)
ivec3 sheetPlace(int sheet, int level) {
    int wide = 2048 >> level;
    return ivec3(level == 0 ? 0 : 2048, sheet * 2048 + (level == 0 ? 0 : 2048 - 2 * wide), wide);
}
float sheetTime(int sheet) { return sheet == 0 ? 0.0 : sheet == 1 ? 9.0 : 165.0; }
#if patternStyle != patternStyle_fractal
Pattern paintFractal(vec2 z, float q, int sheet, float pixel) { return Pattern(0.0, 0.0, 0.5, 0.0); }
#elif !defined DRAWS_FRACTAL
vec4 sheetLevel(vec2 v, int sheet, int level, float side) {
    ivec3 p = sheetPlace(sheet, level);
    vec2 at = clamp((v / kSheetReach * 0.5 + 0.5) * float(p.z), vec2(0.5), vec2(float(p.z) - 0.5)) + vec2(p.xy) + vec2(side * 3072.0, 0.0) - 0.5;
    ivec2 i = ivec2(floor(at));
    vec2 f = fract(at);
    return mix(mix(texelFetch(fractalSheetTexture, i, 0), texelFetch(fractalSheetTexture, i + ivec2(1, 0), 0), f.x),
               mix(texelFetch(fractalSheetTexture, i + ivec2(0, 1), 0), texelFetch(fractalSheetTexture, i + ivec2(1, 1), 0), f.x), f.y);
}
// one tile of it. The view swims: it swirls round its middle, bulges and ripples, all slowly.
Pattern paintFractal(vec2 z, float q, int sheet, float pixel) {
    float t = flow + sheetTime(sheet), k = mirrorOf(4.0, q), r = 1.0 / sqrt(k * k - 1.0), inner = k * r - r, px = pixel / inner;
    Pattern calm = Pattern(t * 0.008 + 0.3, 0.30, 0.45, 0.0);
    float seen = 1.0 - smoothstep(0.06, 0.22, px);
    if (seen <= 0.0) return calm;
    vec2 v = z / inner;
    v += 0.050 * sin(v.yx * 2.6 + vec2(t * 0.11, 1.3 - t * 0.09)) + 0.016 * sin(v.yx * 5.7 - vec2(t * 0.13, 2.0 + t * 0.12));
    float far = length(v), a = 0.20 * sin(t * 0.07 - far * 1.3) + 0.22 * sin(t * 0.045);
    v = cmul(v, vec2(cos(a), sin(a))) * (1.45 + 0.09 * sin(t * 0.083 + far * 2.0));
    px *= 1.9;
    // where that was when the sheet was drawn
    vec4 clock = texelFetch(fractalClockTexture, ivec2(0), 0);  // (side, step, when that side was drawn, when the other is)
    float deep = deepAt(t), then = deepAt(clock.z + sheetTime(sheet)), by = deep - then;
    by -= floor(by + 0.5);  // (round the loop)
    float turn = copyLog.y * by;
    v = cmul(v + asideAt(deep), vec2(cos(turn), sin(turn))) * exp(copyLog.x * by) - asideAt(then);
    float level = clamp(log2(px * 2048.0 / (2.0 * kSheetReach)), 0.0, 5.0);
    int i = int(level);
    vec4 c = sheetLevel(v, sheet, i, clock.x);
    if (i < 5 && fract(level) > 0.01) c = mix(c, sheetLevel(v, sheet, i + 1, clock.x), fract(level));
    return mixPattern(calm, Pattern(c.x + t * 0.008, c.y, c.z, c.w), seen);
}
#endif
// Square tiles, mirrored across their sides only and not cut into wedges, so that each shows a
// whole picture. (q even: only then do the mirrored pictures agree round the corners)
vec2 squareFold(vec2 z, float q, int turns, inout float grow) {
    float k = mirrorOf(4.0, q), r = 1.0 / sqrt(k * k - 1.0), c = k * r, m = dot(z, z);
    if (m > 1.0) { z /= m; grow /= m; }
    for (int i = 0; i < turns; ++i) {
        vec2 to = abs(z.x) > abs(z.y) ? vec2(z.x < 0.0 ? -c : c, 0.0) : vec2(0.0, z.y < 0.0 ? -c : c), d = z - to;
        float dd = dot(d, d);
        if (dd >= r * r) break;
        z = to + d * (r * r / dd);
        grow *= r * r / dd;
    }
    return z;
}


Pattern hyperPaint(vec2 z, float p, float q, float t, float pixel) {
    // (some places turn the one style into the other)
    float k = smoothstep(0.2, 0.8, vibeGeo);
    if (patternStyle == patternStyle_geometric) k = 1.0 - k;
    if (k <= 0.0) return paintStarfish(z, p, q, t, pixel);
    Pattern g = paintGeometric(z, p, q, t, pixel);
    return k >= 1.0 ? g : fadePattern(paintStarfish(z, p, q, t, pixel), g, k);
}

// Eyes: a checkerboard of the hyperbolic plane. Four-sided tiles, each cut across its middle into
// four rhomboids: an even number of those meets at every corner, so that they can take turns: in
// every other one an eye, lid to lid from corner to
// corner, with its energy running off it in lines; in those between, shapes that turn, open and
// ripple, another in each. All sizes there are come from the geometry: every tile is as big as the
// next one, only seen farther off.
//
// An eye has a left and a right, so mirroring everything into one half of a tile, as the other
// styles do, would cut it up. eyesOn keeps the whole road back to the middle tile instead, as one
// Moebius map w = (a s + b) / (conj(b) s + conj(a)), s = z or its mirror image: from it follow
// which tile this is (where its middle lies), and which way is up in it.
vec2 mul(vec2 a, vec2 b) { return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x); }
vec2 conj_(vec2 a) { return vec2(a.x, -a.y); }
vec2 unit(vec2 a) { return a / max(length(a), 1e-9); }

// the shapes. v: 1 at the corners, which way up as the eyes. own: 0..1, another in each tile
void shapeInto(inout Pattern o, vec2 v, float own, float t, float px) {
    float far = max(length(v), 1e-4), th = atan(v.y, v.x + 1e-7), l = log(far), f, w;
    float pick = floor(own * 4.0), turn = (fract(own * 7.0) < 0.5 ? 1.0 : -1.0);
    if (pick < 0.5) {
        // a whirl: arms winding inward without end, beads riding between them
        float arm = th * turn * 4.0 + l * 5.5 + t * 0.9;
        f = 0.5 + 0.5 * cos(arm);
        w = px * 7.0 / far;
        o.hue += l * 0.45 - t * 0.05;
        vec2 cell = vec2(arm / kTurn, l * 2.6 - th * turn / kTurn * 3.0 + t * 0.12);
        vec2 b = abs(fract(cell) - 0.5);
        o.line = (1.0 - smoothstep(0.15, 0.24 + w * 0.3, length(b))) * (1.0 - smoothstep(0.3, 0.8, w));
    } else if (pick < 1.5) {
        // a flower of flowers: rings of petals, each ring opening out of the one inside it
        float petal = abs(cos(th * 4.0)), ring = l * 1.9 - t * 0.17 + petal * 0.55;
        ring += 0.12 * sin(t * 0.5) * cos(th * 8.0);
        float at = fract(ring), n = floor(ring);
        f = smoothstep(0.0, 0.12, at) * (1.0 - at);
        w = px * 5.0 / far;
        o.hue += n * 0.17 + at * 0.2;
        o.line = 1.0 - smoothstep(0.05, 0.12 + w, min(at, 1.0 - at));
        o.line = max(o.line, (1.0 - smoothstep(0.03, 0.10 + w, abs(at - 0.55))) * 0.6 * step(0.45, petal));
    } else if (pick < 2.5) {
        // a tunnel of squares, each turned a little against the last
        float twist = l * 0.9 * sin(t * 0.21 + own * 9.0);
        vec2 r = mul(v, vec2(cos(twist), sin(twist)));
        float size = mix(max(abs(r.x), abs(r.y)), abs(r.x) + abs(r.y), 0.5 + 0.5 * sin(t * 0.16));
        float ring = log(max(size, 1e-4)) * 2.4 - t * 0.28, at = fract(ring);
        float side = mod(floor(ring) + floor((atan(r.y, r.x) / kTurn + 0.5) * 8.0), 2.0);
        f = side;
        w = px * 5.0 / far;
        o.hue += ring * 0.13 + side * 0.33;
        o.line = 1.0 - smoothstep(0.06, 0.13 + w, min(at, 1.0 - at));
    } else {
        // ripples from the four corners, crossing
        float sum = 0.0;
        for (int i = 0; i < 4; ++i) {
            vec2 from = i < 2 ? vec2(i * 2 - 1, 0) : vec2(0, i * 2 - 5);
            sum += cos(length(v - from * vec2(0.95, 0.75)) * 15.0 - t * 1.1);
        }
        sum += 1.5 * cos(far * 13.0 - t * 1.4);
        f = smoothstep(-1.2, 1.2, sum);
        w = px * 14.0;
        o.hue += sum * 0.09 + far * 0.35;
        o.line = 1.0 - smoothstep(0.10, 0.40 + w * 1.5, abs(sum));
    }
    // light and dark, past what a dye can do
    o.wave = mix(0.5, mix(-0.55, 1.12, f), 1.0 - smoothstep(0.35, 1.2, w));
}

// v: 1 at the corners. g: where you are. own: 0..1, its own colours and time to blink
void eyeInto(inout Pattern o, vec2 v, vec2 g, float own, float t, float px) {
    vec2 e = v / 0.90;
    float beat = abs(fract(t * 0.07 + own * 5.0) - 0.5), wide = 0.44 + 0.03 * sin(t * 0.8 + own * 40.0);
    float open = wide * smoothstep(0.004, 0.022, beat), w = px * 1.3;
    float ends = 1.0 - e.x * e.x;
    float lid = (abs(e.y) - open * ends) / (1.0 + open * abs(e.x));  // below 0 between the lids

    // around it: its outline again and again, running outward, cut by rays that lick like flames
    float outer = (abs(e.y) - wide * ends) / (1.0 + wide * abs(e.x));
    float ray = atan(e.y * 1.6, e.x) * 28.0 / kTurn + 0.35 * sin(outer * 11.0 - t * 1.1) * sign(e.y) * sign(e.x);
    float flame = 1.0 - abs(fract(ray) - 0.5) * 2.0;  // 1 in the middle of a tongue
    float echo = fract(outer * 6.0 - t * 0.22 - flame * 0.55);
    float seen = 1.0 - smoothstep(0.04, 0.12, px);
    o.hue += outer * 0.55 + flame * 0.06;
    o.wave = mix(0.5, 0.15 + 0.85 * echo * (0.5 + 0.5 * flame), seen);
    o.line = mix(0.3, max(1.0 - smoothstep(0.06, 0.20 + w * 6.0, min(echo, 1.0 - echo)), 0.35 * flame), seen);
    // the lids: a fold of skin over a dark rim
    float fold = 1.0 - smoothstep(0.012, 0.035 + w, abs(outer - 0.075));
    o.line = max(o.line, fold);
    float rim = 1.0 - smoothstep(0.030, 0.045 + w, abs(lid));
    o.wave = mix(o.wave, -0.85, rim);
    o.line *= 1.0 - rim;

    float in_ = (1.0 - smoothstep(-w, w, lid + 0.02)) * smoothstep(0.03, 0.12, open);
    if (in_ <= 0.0) return;
    const float iris = 0.40;
    vec2 f = e - g * vec2(0.42, 0.17);
    float far = length(f) / iris, a = atan(f.y, f.x + 1e-7), wi = w / iris;
    float pupil = 0.34 + 0.09 * sin(t * 0.6 + own * 30.0);
    float ball = 1.0 - smoothstep(1.0 - wi, 1.0 + wi, far);
    // the iris: a sun of its own, tongues of colour out of the pupil and rings travelling through them
    float tongue = 0.5 + 0.5 * cos(a * 16.0 + sin(far * 8.0 - t * 0.9) * 1.1);
    float rings = 0.5 + 0.5 * cos((far * 3.2 - t * 0.35) * kTurn + tongue * 1.5);
    float wave = 0.35 + 0.65 * mix(tongue, rings, 0.45);
    wave = mix(wave, -0.45, smoothstep(0.80, 0.97, far));                   // its dark edge
    wave = mix(1.90 - 0.75 * smoothstep(-0.26, 0.0, lid), wave, ball);      // the white, shaded under the lid
    // veins, from the corners of the eye toward the iris
    float vein = abs(fract(e.y * 9.0 + 0.6 * sin(e.x * 14.0 + own * 50.0) + e.x * 1.3) - 0.5);
    float veins = (1.0 - smoothstep(0.02, 0.07 + w * 9.0, vein)) * smoothstep(0.35, 0.85, abs(e.x)) * (1.0 - ball);
    wave = mix(wave, 1.0, veins * 0.7);
    wave = mix(wave, -1.0, 1.0 - smoothstep(pupil - wi, pupil + wi, far));
    wave = mix(wave, 2.0, 1.0 - smoothstep(0.085, 0.105 + w, length(f - g * 0.05 + vec2(0.05, -0.06))));
    float line = ball * smoothstep(pupil, pupil + 0.10, far) * (1.0 - smoothstep(0.78, 0.95, far)) * (0.25 + 0.75 * tongue);
    o.hue = mix(o.hue, mix(own * 3.0 + far * 0.55 - t * 0.08, 0.98, veins), in_);
    o.wave = mix(o.wave, wave, in_);
    o.line = mix(o.line, line, in_);
}

// z: in the disk. q: tiles round a corner (even). pixel: a pixel's size at z. ribbon: the disk was
// bent into one (hyperBands), id: which piece of it, step: how long a piece is
Pattern eyesOn(vec2 z, float q, int turns, float t, float pixel, bool ribbon, vec2 id, float step_) {
    float k = mirrorOf(4.0, q), r = 1.0 / sqrt(k * k - 1.0), c = k * r, odd = id.x * q * 0.5;
    bool flip = false;
    // (turned by half a corner: rows of tiles touch corner to corner along x, eyes lie level)
    vec2 a = vec2(0.92387953, 0.38268343), b = vec2(0.0), s = z, d;
    z = mul(z, vec2(0.70710678, 0.70710678));
    float m = dot(z, z);
    if (m > 1.0) { z /= m; pixel /= m; }
    for (int i = 0; i <= turns; ++i) {
        float n = -floor(atan(z.y, z.x + 1e-9) / (kPi * 0.5) + 0.5);
        odd += n;  // (a quarter turn: the next rhomboid's colour)
        n *= kPi * 0.25;
        vec2 h = vec2(cos(n), sin(n));  // half the turn
        z = mul(z, mul(h, h));
        a = mul(a, h);
        b = mul(b, h);
        d = z - vec2(c, 0.0);
        float dd = dot(d, d);
        if (dd >= r * r || i == turns) break;
        z = vec2(c, 0.0) + d * (r * r / dd);
        pixel *= r * r / dd;
        vec2 A = vec2(0.0, c / r), B = vec2(0.0, -1.0 / r), was = a;
        a = mul(A, conj_(a)) + mul(B, b);
        b = mul(A, conj_(b)) + mul(B, was);
        flip = !flip;
        odd += 1.0;
    }
    // which of the tile's four rhomboids, and its middle: halfway from the tile's to its corner
    float cr = 1.0 / tan(kPi / q), whole = acosh(cr), corner = tanh(whole * 0.25);
    float part = floor(atan(z.y, z.x + 1e-9) / (kPi * 0.5));
    odd += part;
    vec2 out_ = vec2(cos((part + 0.5) * kPi * 0.5), sin((part + 0.5) * kPi * 0.5)), m0 = out_ * corner;
    // where that middle lies in the whole picture, and the way along the row there, brought into it
    vec2 mid = mul(mul(conj_(a), m0) - b, conj_(a - mul(conj_(b), m0)));
    mid /= dot(a - mul(conj_(b), m0), a - mul(conj_(b), m0));
    vec2 there = conj_(mul(conj_(b), mid) + conj_(a));
    if (flip) mid = conj_(mid);
    // (a little off level: an eye standing exactly upright would not know its left from its right)
    vec2 row = mul(ribbon ? vec2(1.0, 0.0) - mul(mid, mid) : vec2(1.0, 0.0), vec2(0.970, 0.243));
    row = mul(flip ? conj_(row) : row, mul(there, there));
    vec2 x = dot(row, out_) < 0.0 ? -out_ : out_, y = vec2(-x.y, x.x) * (flip ? -1.0 : 1.0);
    // a number of its own, the same all over the tile: from where its middle is
    vec2 at = mid * 3.0;
    if (ribbon) {
        vec2 u = mul(vec2(1.0, 0.0) + mid, conj_(vec2(1.0, 0.0) - mid)) / dot(vec2(1.0, 0.0) - mid, vec2(1.0, 0.0) - mid);
        at = vec2(0.5 * log(length(u)) + id.x * step_ * 2.0, 0.5 * atan(u.y, u.x) + id.y * 7.0);
    }
    float own = 0.5 + 0.4999 * sin(dot(at, vec2(5.3, 8.9)) + 2.3 * sin(at.x * 2.1 + 1.0) + 1.7);
    // which way you are, turned as the point was
    vec2 g = flip ? conj_(look) : look, sq = flip ? conj_(s) : s;
    vec2 den = conj_(mul(conj_(b), sq) + conj_(a));
    g = mul(g, mul(den, den)) / max(dot(den, den), 1e-9);

    // the rhomboid moved to the middle: v is 1 at the two corners the eye reaches
    vec2 bottom = vec2(1.0, 0.0) - mul(conj_(m0), z);
    vec2 v = mul(z - m0, conj_(bottom)) / dot(bottom, bottom);
    float scale = (1.0 - corner * corner) / dot(bottom, bottom) / corner;
    vec2 turn = conj_(bottom) / length(bottom);
    g = mul(g, mul(turn, turn));
    v = vec2(dot(v, x), dot(v, y)) / corner;
    g = vec2(dot(g, x), dot(g, y));
    float px = pixel * scale, edge = min(length(d) - r, min(abs(z.x), abs(z.y))) * scale;
    bool eye = mod(odd, 2.0) < 0.5;
    Pattern o;
    o.fine = 1.0 - smoothstep(0.10, 0.45, px);
    // eyes in the warm colours, the shapes across the wheel from them, both wandering
    float drift = t * 0.012 + 0.10 * sin(dot(at, vec2(0.7, 0.4)) + t * 0.1);
    o.hue = eye ? 0.05 + drift : 0.52 + drift + own * 0.15;
    o.wave = 0.5;
    o.line = 0.0;
    if (o.fine > 0.0) {
        if (eye) eyeInto(o, v, g, own, t, px);
        else shapeInto(o, v, own, t, px);
        // the net that holds them: a bright cord in a dark groove, a light where the cords meet
        float w = px * 1.3, groove = 1.0 - smoothstep(0.035, 0.055 + w, edge), cord = 1.0 - smoothstep(0.010, 0.024 + w, edge);
        o.wave = mix(mix(o.wave, -0.7, groove), 0.9, cord);
        o.line = max(o.line * (1.0 - groove), cord);
        float knot = length(vec2(abs(v.x) - 1.0, v.y));
        float light_ = 1.0 - smoothstep(0.035, 0.055 + w, knot);
        o.wave = mix(o.wave, 1.7, light_);
        o.hue = mix(o.hue, 0.12 + drift, max(cord, light_));
    }
    o.wave = mix(0.45, o.wave, o.fine);
    o.line = mix(0.30, o.line, o.fine);
    return o;
}
// the ribbon of hyperBands, for the eyes: pieces laid one after the other, not mirrored
Pattern eyesBand(vec2 at, float size, float metre, float t) {
    const float q = 6.0;
    float cr = 1.0 / tan(kPi / q), step_ = acosh(cr) * 0.5;
    vec2 u = at / size, id;
    u.x += t * 0.04;
    id.x = floor((u.x + step_) / (step_ * 2.0));
    u.x -= id.x * step_ * 2.0;
    // (each ribbon ends a little short of its edge, where the tiles would be too small to see)
    const float wide = kPi * 0.5 * 0.94;
    id.y = floor(u.y / wide + 0.5);
    u.y -= id.y * wide;
    look = gaze;
    if (mod(id.y, 2.0) > 0.5) { u.y = -u.y; look.y = -look.y; }
    float den = cosh(2.0 * u.x) + cos(2.0 * u.y);
    vec2 z = vec2(sinh(2.0 * u.x), sin(2.0 * u.y)) / den;
    vec2 h = vec2(cosh(u.x) * cos(u.y), -sinh(u.x) * sin(u.y));
    look = mul(look, mul(h, h)) / max(dot(h, h), 1e-9);  // (how tanh turns directions)
    return eyesOn(z, q, 9, t, 2.0 / den / size * metre, true, id, step_);
}

// the ribbon of hyperBands, for Fractal: folded at the tiles' sides, not through their middles
#ifndef DRAWS_FRACTAL
Pattern fractalBand(vec2 at, float size, float metre, float t, int sheet) {
    const float q = 8.0, tall = 0.68;
    float step_ = acosh(mirrorOf(4.0, q)) * 0.5;
    vec2 u = at / size;
    u.x = abs(mod(u.x + t * 0.012 + step_, step_ * 4.0) - step_ * 2.0) - step_;
    u.y = abs(mod(u.y + tall, tall * 4.0) - tall * 2.0) - tall;
    float den = cosh(2.0 * u.x) + cos(2.0 * u.y), grow = 2.0 / den / size;
    vec2 z = squareFold(vec2(sinh(2.0 * u.x), sin(2.0 * u.y)) / den, q, 9, grow);
    return paintFractal(z, q, sheet, grow * metre);
}
#endif

// --- on a flat surface -------------------------------------------------------------------------
// A plane has no edge, the disk has one. Two ways to cover the first with the second, both without
// seams:
//   circles  the plane cut into hexagons, a disk in each: neighbours are mirror images
//   bands    tanh() bends the disk into an endless ribbon, tiled along its length: ribbon beside
//            ribbon, each the mirror image of the next. The tiling flows along them.
// x, y: metres on the surface. metre: the size of a pixel there, in metres
Pattern hyperCircles(vec2 at, float size, float metre, float t) {
    const vec2 cell = vec2(2.0, 3.4641016);
    vec2 u = at / size;
    vec2 a = mod(u, cell) - cell * 0.5, b = mod(u - cell * 0.5, cell) - cell * 0.5;
    vec2 z = dot(a, a) < dot(b, b) ? a : b;
    float grow = 1.0 / size, q = 5.2 + 1.4 * sin(t * 0.09);
    // (the disk's outermost part, where the tiles are too small to see, left out: a tiling with six
    // sides mirrors itself across the hexagon's sides at any size, so there is still no seam)
    if (patternStyle != patternStyle_starfish) { z *= 0.80; grow *= 0.80; }
    z = hyperFold(z, 6.0, q, 7, grow);
    return hyperPaint(z, 6.0, q, t, grow * metre);
}
Pattern hyperBands(vec2 at, float size, float metre, float t) {
    const float p = 6.0, q = 4.0;  // (whole numbers here: the ribbon has to fit the tiles)
    float step = acosh(mirrorOf(p, q)) * 0.5;
    vec2 u = at / size;
    u.x = abs(mod(u.x + t * 0.06, step * 2.0) - step);
    float half_ = patternStyle == patternStyle_starfish ? kPi * 0.5 : kPi * 0.38;  // (as in hyperCircles)
    u.y = abs(mod(u.y, half_ * 2.0) - half_) - half_ * 0.5;
    float ch = cosh(2.0 * u.x), sh = sinh(2.0 * u.x), den = ch + cos(2.0 * u.y);
    vec2 z = vec2(sh, sin(2.0 * u.y)) / den;
    float grow = 2.0 / den / size;
    z = hyperFold(z, p, q, 7, grow);
    return hyperPaint(z, p, q, t, grow * metre);
}

// The pattern on a surface: bigger the farther away, so that it never turns to dust. Each step
// up in size blends into the next as you come nearer, circles and bands in turn.
#ifndef DRAWS_FRACTAL
Pattern hyperGround(vec2 at, float dist, float metre, float t) {
    float level = max(log2(max(dist, 0.1) / 9.0) * 0.8, 0.0);
    float i = floor(level), f = smoothstep(0.55, 1.0, level - i);
    Pattern o;
    for (int n = 0; n < 2; ++n) {
        if (n == 1 && f <= 0.0) break;
        float l = i + float(n), size = 4.0 * patternSize * exp2(l * 1.25);
        Pattern x = fractal_ ? fractalBand(at + l * 3.7, size * 1.7, metre, t + l * 9.0, int(mod(l, 2.0))) : eyes_ ? eyesBand(at + l * 3.7, size * 0.95, metre, t + l * 9.0) : mod(l, 2.0) < 0.5 ? hyperCircles(at, size, metre, t + l * 9.0)
                                      : hyperBands(at.yx + size, size * 0.6, metre, t + l * 9.0);
        o = n == 0 ? x : fadePattern(o, x, f);
    }
    return o;
}

// --- on the sky --------------------------------------------------------------------------------
// The sky is a dome, and seen from below (a stereographic projection) it is a disk: so the whole
// sky is one hyperbolic plane, its endless edge just past the horizon. Below that it comes back: the dome
// goes on as a bowl under you, all the way round (folded over softly, so there is no crease). It drifts, turns, and
// changes from one tiling to the next. pixel: a pixel's size as an angle
Pattern hyperSky(vec3 dir, float pixel, float t) {
    float up = sqrt(dir.y * dir.y + 0.0025);
    vec2 s = dir.xz / (1.0 + up);
    vec2 z = s * 0.90;
    float grow0 = 0.90 * 0.5 * (1.0 + dot(s, s));
    // (below, it winds round the further down it goes, or it would be a mirror image of the sky above)
    float turn = t * 0.021 + 0.55 * (up - dir.y);
    z = mat2(cos(turn), sin(turn), -sin(turn), cos(turn)) * z;
    // (the sky's eyes look straight at you, now and then a little past)
    look = vec2(sin(t * 0.37), cos(t * 0.29)) * 0.22;
    z = hyperMove(z, vec2(cos(t * 0.031), sin(t * 0.043)) * 0.42, grow0);
    vec2 turned = look;
    // the tilings, one after another, half a minute each
    const vec2 kind[5] = vec2[5](vec2(7.0, 3.0), vec2(5.0, 4.0), vec2(8.0, 3.0), vec2(4.0, 5.0), vec2(6.0, 4.0));
    float phase = t / 32.0, i = floor(phase), f = smoothstep(0.75, 1.0, phase - i);
    Pattern o;
    for (int n = 0; n < 2; ++n) {
        if (n == 1 && f <= 0.0) break;
        vec2 pq = kind[int(mod(i + float(n), 5.0))];
        float grow = grow0, q = pq.y + 0.5 - 0.5 * cos(t * kTurn / 64.0);
        Pattern x;
        if (fractal_) {  // (half a zoom away from what the ground shows)
            vec2 w = squareFold(z, mod(i + float(n), 2.0) < 0.5 ? 6.0 : 8.0, 14, grow);
            x = paintFractal(w, mod(i + float(n), 2.0) < 0.5 ? 6.0 : 8.0, 2, grow * pixel);
        } else if (eyes_) {  // (six tiles round a corner, then eight, and back)
            look = turned;
            x = eyesOn(z, mod(i + float(n), 2.0) < 0.5 ? 6.0 : 8.0, 14, t, grow * pixel, false, vec2(0.0), 0.0);
        } else {
            vec2 w = hyperFold(z, pq.x, q, 12, grow);
            x = hyperPaint(w, pq.x, q, t, grow * pixel);
        }
        o = n == 0 ? x : fadePattern(o, x, f);
    }
    o.hue += length(s) * 0.4;
    return o;
}
#endif
