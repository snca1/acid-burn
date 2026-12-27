// lib/waves.glsl: the shape of the water's surface, as slopes. Realistic waves (many trains of them, each as fast as
// water that long really runs, with sharp crests), and what Acid Burn does to them: they breathe. The water stretches,
// gathers, leans and heaves in slow lumps, like the patterns on the land. Here and there, now and then, it winds up into
// a fractal of the Style's, whirls within whirls, and smooths out again.
// Everything is worked out exactly, not measured between two places near each other in a noise texture: that showed
// steps. What is too small for a pixel fades out, and what fades is counted (lost), to blur the mirror instead.
#ifndef WAVES
#define WAVES
mat2 spun(float a) { float s = sin(a), c = cos(a); return mat2(c, s, -s, c); }

// The slow breath, in and out, as it rolls over the water
float lungAt(vec2 place) { float t = flow * 0.9 + dot(place, vec2(0.05, 0.037)); return sin(t + 0.5 * sin(t)); }
// how far the water breathes. Never so far that it folds over itself
#define breathNow (1.0 - exp(-1.1 * intensity * waterBreath))
// q, J, slope: as for whirl, below. b: how far, 0..1
void breathe(inout vec2 q, vec2 eye, inout mat2 J, inout vec2 slope, float b) {
    float w = 0.42, t = flow, lung = lungAt(q + eye);
    for (int i = 0; i < 3; ++i) {
        mat2 R = spun(0.6 + float(i) * 1.1);
        vec2 p = R * (q + eye), from = p;
        J = R * J;
        // it leans one way and the other
        float a = 0.48 * b / w, x = p.y * w * 0.8 + t * 0.47 + float(i);
        p.x += a * sin(x); J = mat2(1.0, 0.0, a * w * 0.8 * cos(x), 1.0) * J;
        x = p.x * w * 0.7 - t * 0.41 + float(i) * 2.0;
        p.y += a * sin(x); J = mat2(1.0, a * w * 0.7 * cos(x), 0.0, 1.0) * J;
        // and swells and shrinks in lumps, each rising as it fills
        float s = 0.80 * b / w * (i == 1 ? -lung : lung);
        vec2 y = p * w + vec2(0.23, -0.19) * t, c = cos(y);
        slope += transpose(J) * c * (0.13 * b * (i == 1 ? -lung : lung));
        p += s * sin(y);
        J = mat2(1.0 + s * w * c.x, 0.0, 0.0, 1.0 + s * w * c.y) * J;
        q += transpose(R) * (p - from);
        J = transpose(R) * J;
        w *= 1.9;
    }
}
// where the fractals are at the moment, 0..1: patches some tens of metres wide that come up, wander and go
float fractalsAt(vec2 place) {
    float t = flow;
    vec2 p = place * 0.12 + vec2(sin(place.y * 0.041 - t * 0.067), sin(place.x * 0.037 + t * 0.059)) * 1.4;
    return smoothstep(0.12, 0.70, sin(p.x + t * 0.11) * sin(p.y - t * 0.083) + 0.35 * sin(t * 0.21 + p.x * 0.6 - p.y * 0.5));
}

// Whirls. q: a place, from the camera (x and z, metres): comes out where the water there was before it was wound up.
// eye: the camera's own place. J: how q changes with the place it began as. slope: of the figures in the whirls, as seen
// from the beginning. foot: a pixel's size there, metres. k: how strong
float whirlMark = 0.0;  // where the figures of the whirls have their ridges, 1, and their furrows, -1
void whirl(inout vec2 q, vec2 eye, inout mat2 J, inout vec2 slope, float foot, float k, int levels) {
    const bool square = patternStyle == patternStyle_geometric, rings = patternStyle == patternStyle_eyes, deep = patternStyle == patternStyle_fractal;
    float size = 9.0;
    whirlMark = 0.0;
    for (int i = 0; i < levels; ++i, size *= deep ? 0.56 : 0.60) {
        float amount = clamp(k * 1.7 - 0.22 * float(i), 0.0, 1.0), strong = amount * (0.55 + 0.45 * min(k, 2.0));
        // (a whirl smaller than a few pixels is no more than noise)
        float shown = 1.0 - smoothstep(0.04, 0.16, foot / size);
        if (amount * shown <= 0.0) break;
        mat2 R = spun(0.5 + float(i) * 1.13);
        vec2 a = R * q / size, o = R * eye / size + float(i) * 7.31, whole = floor(o);
        o -= whole;
        vec2 cell = floor(a + o);
        vec3 any_ = hash3Of(vec3(mod(cell + whole, 1024.0), float(i) + 3.0));
        vec2 d = a + o - cell - 0.5 - 0.09 * sin(flow * (0.15 + 0.1 * any_.xy) + any_.yz * 6.2832);
        const float wide = 0.41;
        d /= wide;
        float rr = dot(d, d);
        if (rr >= 1.0) continue;
        float e = 1.0 - rr, way = any_.x < 0.5 ? -1.0 : 1.0, r = sqrt(rr + 1e-5);
        // wound up: most in the middle, not at all at the rim
        float most = way * strong * (deep ? 2.8 : rings ? 0.7 : square ? 1.3 : 1.8) * (0.72 + 0.28 * sin(flow * 0.23 + any_.y * 6.2832));
        mat2 T = spun(most * e * e);
        vec2 to = T * d, turn = -4.0 * most * e * d;
        mat2 L = T + outerProduct(vec2(-to.y, to.x), turn);
        // the figure: ridges that run round and inward. phase: along them, up: which way it grows
        float phase, run = flow * (0.9 + 0.5 * any_.z);
        vec2 up;
        if (square) {
            vec2 s = abs(to), m = s.x > s.y ? vec2(sign(to.x), 0.0) : vec2(0.0, sign(to.y));  // squares, wound into a spiral
            phase = max(s.x, s.y) * 11.0 - run;
            up = transpose(L) * m * 11.0;
        } else {
            float arms = rings ? 0.0 : deep ? 2.0 : 5.0, coil = rings ? 0.0 : deep ? 5.0 : 2.2;  // starfish: five arms; fractal: a deep spiral
            vec2 g = rings || deep ? d : to;  // (the starfish's arms are wound up with the water)
            float round_ = atan(g.y, g.x + 1e-6);
            phase = -arms * round_ * way + coil * log(r) + (rings ? 12.0 * r : 0.0) - run;
            up = vec2(-g.y, g.x) * -arms * way / (r * r) + g / r * (coil / r + (rings ? 12.0 : 0.0));
            if (!rings && !deep) up = transpose(L) * up;
        }
        float fast = length(up) / (wide * size), seen = 1.0 - smoothstep(0.4, 1.5, fast * foot * sqrt((dot(J[0], J[0]) + dot(J[1], J[1])) * 0.5));
        float high = min(5.0 * r * r * e, 1.0) * smoothstep(0.0, 0.35, e) * mix(1.0, 0.55, float(i) / float(levels));
        whirlMark = mix(whirlMark, cos(phase), high * seen * shown * amount * 0.8);
        // (a slope as steep for a small whirl as for a big one, so they all look alike)
        vec2 lean = sin(phase) * high * up / max(length(up), 1e-4) * seen * shown * strong * 0.26;
        slope += transpose(J) * (transpose(R) * lean);
        q += transpose(R) * ((to - d) * wide * size) * shown;
        J = transpose(R) * (mat2(1.0) + (L - mat2(1.0)) * shown) * R * J;
    }
}
int whirlLevels() { return patternStyle == patternStyle_fractal ? 7 : patternStyle == patternStyle_eyes ? 5 : 4; }
// how strongly it is wound up there: a faint turn everywhere, more where the fractals are
float twistAt(vec2 place) { return intensity * waterTwist * (0.09 + 0.40 * fractalsAt(place)); }

// the waves' slope. p: a place, from the camera. long_, wide_: how far a pixel reaches along the look and across it,
// along: that direction. lost: the steepness that was too small to draw (mean square)
vec2 waveSlope(vec2 p, vec2 eye, vec2 along, float long_, float wide_, out float lost) {
    vec2 slope = vec2(0.0), q = p, figures = vec2(0.0);
    mat2 J = mat2(1.0);
    float k = 0.0, b = breathNow, lung = 0.0;
    if (intensity > 0.0) {
        k = twistAt(p + eye);
        lung = lungAt(p + eye);
        breathe(q, eye, J, figures, b);
        whirl(q, eye, J, figures, sqrt(long_ * wide_), k, whirlLevels());
    }
    vec2 run = J * along * long_, across = J * vec2(-along.y, along.x) * wide_;
    float f = 0.75, steep = 0.066;
    lost = 0.0;
    // squalls: rougher here, smoother there
    float gust = 0.6 + 0.75 * smoothNoise((q + eye) * 0.035 + time * 0.03) + 0.35 * rainAmount;
    for (int i = 0; i < 16; ++i) {
        float a = 0.7 + float(i) * 2.39996 + 0.5 * sin(float(i) * 1.7);  // (from every side: they cross, and nothing lines up)
        float with_ = 0.72 + 0.28 * cos(a - 0.7);                         // (those that run with the wind are higher)
        vec2 d = vec2(cos(a), sin(a));
        // (no crest is straight, and none goes on for ever: each train is bent, and comes in groups here and there.
        // Straight ones cross into a grid)
        vec2 e = vec2(-d.y, d.x), place = q + eye;
        float bend = dot(e, place) * f * 0.37 + float(i) * 2.3 + time * 0.11, bend2 = dot(place, d * 0.21 + e * 0.16) * f + float(i) * 4.1;
        float group = 0.25 + 1.5 * smoothNoise(place * f * 0.17 + float(i) * vec2(17.3, 9.1) - d * time * 0.12);
        float x = dot(d, q) * f + mod(dot(d, eye) * f, 6.2831853) + 1.25 * sin(bend) + 0.9 * sin(bend2) - time * sqrt(9.81 * f) * 0.62 + float(i) * 1.7;
        vec2 up = d * (1.0 + 0.19 * cos(bend2)) + e * (0.46 * cos(bend) + 0.14 * cos(bend2));
        float reach = length(vec2(dot(d, run), dot(d, across))) * f, seen = exp(-0.40 * reach * reach) * (1.0 - 0.8 * min(k, 1.0) * smoothstep(3.0, 8.0, float(i)));
        float push = exp(sin(x) - 1.0) * cos(x);
        slope += up * push * steep * with_ * group * seen;
        lost += steep * steep * 0.09 * (1.0 - seen * seen);
        q -= d * push * 0.27 / f * seen;  // (each is carried by the longer ones: that makes the crests sharp)
        f *= 1.17 + 0.20 * fract(float(i) * 0.618);
        steep *= i < 6 ? 0.98 : 0.89;
    }
    float strength = waterWaves * gust * 1.9 * (1.0 + 0.35 * b * lung);
    lost *= strength * strength;
    // (wound up, they are packed closer, but not that much steeper, or nothing but noise would be left)
    slope = transpose(J) * slope * strength * pow(max(dot(J[0], J[0]) + dot(J[1], J[1]), 2.0) * 0.5, -0.40) + figures * min(waterWaves, 1.5);
    return slope / (1.0 + 0.55 * length(slope));  // (wound up tight, it would stand on end)
}

// pos: from the camera, up: 1 seen from above, -1 from below. rough: what the mirror is blurred by, 0..1
vec3 waterNormal(vec3 pos, float up, out float rough) {
    float dist = length(pos), pixel = dist * 2.0 / (gbufferProjection[1][1] * viewHeight);
    vec2 along = pos.xz / max(length(pos.xz), 1e-3);
    float lost;
    vec2 slope = waveSlope(pos.xz, cameraPosition.xz, along, pixel / max(abs(pos.y) / dist, 0.02), pixel, lost);
    rough = clamp(sqrt(lost) * 1.4, 0.0, 1.0);
    return normalize(vec3(-slope.x, 1.0, -slope.y)) * up;
}
// water that falls: ripples drawn out long, running down its side. n: the side
vec3 fallNormal(vec3 pos, vec3 n) {
    vec3 side = normalize(vec3(-n.z, 0.0, n.x)), place = pos + cameraPosition;
    float u = dot(place, side), v = place.y, pixel = length(pos) * 2.0 / (gbufferProjection[1][1] * viewHeight);
    float slope = 0.0, f = 5.0;
    for (int i = 0; i < 5; ++i) {
        float x = u * f + sin(v * (0.9 + 0.35 * float(i)) + time * (4.0 + float(i)) + float(i) * 2.1) * 1.6 + float(i) * 4.0;
        slope += cos(x) * exp(sin(x) - 1.0) * 0.16 * exp(-0.22 * f * f * pixel * pixel);
        f *= 1.63;
    }
    return normalize(n + side * slope * waterWaves);
}

// light bunched by the waves on what lies under them: thin bright threads that join into a net. p: x and z in the
// world, depth: metres under the surface (deeper: softer). About 0..3, a third on average
float causticsAt(vec2 p, float depth) {
    float t = time * 0.55;
    vec2 q = p * 1.15 + 0.55 * vec2(sin(p.y * 0.37 + t * 0.31), cos(p.x * 0.31 - t * 0.27)), i = q;
    float c = 0.0;
    for (int n = 1; n < 5; ++n) {
        float s = t * (1.0 - 3.5 / float(n + 1));
        i = q + vec2(cos(s - i.x) + sin(s + i.y), sin(s - i.y) + cos(s + i.x));
        vec2 w = vec2(sin(i.x + s), cos(i.y + s));
        c += abs(w.x * w.y) / (length(w) + 0.02);
    }
    c = 1.0 - clamp(c * 0.30, 0.0, 1.0);
    return pow(c, mix(7.0, 3.0, clamp(depth / 6.0, 0.0, 1.0))) * mix(4.8, 2.4, clamp(depth / 6.0, 0.0, 1.0));
}
// the same breath and whirls, for the light under water and the oil
vec2 whirledAt(vec2 p, float foot, int levels) {
    if (intensity > 0.0) { vec2 q = p - cameraPosition.xz, s = vec2(0.0); mat2 J = mat2(1.0); float k = twistAt(p); breathe(q, cameraPosition.xz, J, s, breathNow); whirl(q, cameraPosition.xz, J, s, foot, k, levels); p = q + cameraPosition.xz; }
    return p;
}
vec2 whirled(vec2 p) { return whirledAt(p, 0.02, 3); }
#endif
