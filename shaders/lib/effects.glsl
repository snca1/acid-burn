// lib/effects.glsl: potion effects as part of the trip (program/finish.glsl). Each has a tiling of its own, of the
// same kind as the eyelid patterns, that never lies on top of the picture: it bends the picture's own light and
// colours, comes to the surface here and there and sinks again, and moves the way the effect feels.
// Which ones and how strong: program/state.glsl, from the table in lib/effectlist.glsl.

// The hyperbolic plane as an endless band, |y| < pi/2, that can slide along itself: there the tiling repeats after
// twice the way from a tile's middle to its side, so it can flow for ever without a seam.
vec2 bandToDisk(vec2 w, inout float grow) {
    w.x = clamp(w.x, -9.0, 9.0);
    float d = max(cosh(w.x) + cos(w.y), 1e-4);
    grow /= d;
    return vec2(sinh(w.x), sin(w.y)) / d;
}

// slot: which of the two that are showing. mid: from the middle of the view, in heights of it
vec4 tranceAt(int slot, vec2 mid, out float line) {
    vec4 see = fxLayer[slot * 4 + 2], how = fxLayer[slot * 4 + 3];
    float phase = fxSlot[slot].z, p = see.y, q = see.z, size = see.w, grow = 1.0, way = see.x;
    // (the patterns themselves sway, so that nothing in them is ever straight)
    vec2 at = mid + 0.035 * vec2(sin(mid.y * 5.0 + flow * 0.43 + 1.4 * sin(mid.x * 3.0 - flow * 0.19)), sin(mid.x * 4.3 - flow * 0.37 + 1.4 * sin(mid.y * 3.4 + flow * 0.23)));
    float step_ = 2.0 * acosh(mirrorOf(p, q));
    vec2 z;
    if (way < 0.5) {
        z = hyperMove(at * size * 1.05, 0.22 * vec2(sin(flow * 0.13 + 2.0), cos(flow * 0.10)), grow);
        grow *= size * 1.05;
    } else {
        vec2 w;
        if (way > 2.5) {
            // closed round the view: a whole number of tiles goes round
            float r = max(length(at), 0.02), k = size * step_ / kTurn;
            w = vec2(atan(at.y, at.x) + 0.35 * sin(log(r) * 1.3 + flow * 0.17), log(r / 0.62)) * k;
            grow *= k / r;
        } else {
            w = (way < 1.5 ? vec2(at.y, -at.x) : vec2(at.x, at.y * 1.15)) * size;
            w.y += 0.10 * sin(w.x * 1.4 + flow * 0.21);
            grow *= size;
        }
        w.x -= phase * step_;
        w.x = mod(w.x + step_ * 0.5, step_) - step_ * 0.5;
        z = bandToDisk(w, grow);
    }
    z = hyperFold(z, p, q, 9, grow);
    float t = flow * 0.9 + (way < 0.5 ? phase * 4.0 : 0.0), pixel = grow * pixelSize.y * 3.0;  // (soft: nothing smooths this pass, and it should be half seen)
    Pattern e;
    if (how.w > 0.5) e = paintGeometric(z, p, q, t, pixel); else e = paintStarfish(z, p, q, t, pixel);
    line = e.line * how.z;
    // its colours: the effect's own two, with a little of the whole rainbow
    vec3 own = mix(fxLayer[slot * 4].rgb, fxLayer[slot * 4 + 1].rgb, 0.5 - 0.5 * cos(kTurn * (e.hue + 0.15 * waveOf(e.wave))));
    return vec4(mix(rainbow(e.hue + 0.2), own, 0.72), waveOf(e.wave));
}

vec3 tranceOver(vec3 c, vec2 uv, float quiet) {
    vec2 mid = (uv - 0.5) * vec2(resolution.x / resolution.y, 1.0);
    float edge = dot(uv - 0.5, uv - 0.5);
    for (int i = 0; i < 2; ++i) {
        float k = fxSlot[i].y * fxLayer[i * 4 + 3].y * quiet;
        if (k < 0.004) continue;
        // it surfaces in places and sinks again; always more where you don't look
        float tide = smoothNoise(mid * 2.3 + vec2(flow * 0.11, -flow * 0.07) + float(i) * 19.0) * 0.7 + smoothNoise(mid * 5.1 - flow * 0.09) * 0.3;
        k *= (0.12 + 0.88 * smoothstep(0.015, 0.33, edge)) * (0.35 + 0.95 * smoothstep(0.25, 0.75, tide));
        float line, dark = fxLayer[i * 4 + 1].a;
        vec4 e = tranceAt(i, mid, line);
        float w = e.a - 0.5, l = luminance(c);
        c = turnHue(c, w * 1.5 * k);                                             // the picture's colours turn along it
        c *= 1.0 + w * 0.80 * k;                                                 // its light swells along it
        c = mix(c, luminance(c) * e.rgb / max(luminance(e.rgb), 0.12), clamp(k * (0.16 + 0.34 * e.a), 0.0, 0.6));
        c *= 1.0 - dark * min(k, 1.0) * 0.80 * smoothstep(0.75, 0.15, e.a);      // (the dark ones eat light instead)
        c += e.rgb * line * k * (0.16 * min(l, 1.0) + 0.018) * (1.0 - 0.5 * dark);
    }
    return c;
}

// The effects' colours wash through the picture in slow tides: light and dark take different ones, and they wander
vec3 tideOver(vec3 c, vec2 uv) {
    vec2 p = squareUv(uv);
    float l = luminance(c), h = log2(l + 0.03) * 0.17 + 0.20 * sin(p.x * 2.3 + flow * 0.21 + 1.5 * sin(p.y * 2.9 - flow * 0.16)) + 0.12 * sin(p.y * 5.0 - flow * 0.29 + p.x * 1.7) + flow * 0.035;
    vec3 ink = mix(fxInk, fxInk2, 0.5 - 0.5 * cos(kTurn * h));
    float much = fxDye * (0.45 + 0.55 * smoothstep(0.2, 0.8, smoothNoise(p * 1.7 + vec2(-flow * 0.06, flow * 0.08))));
    c = mix(c, l * ink / max(luminance(ink), 0.10), much);
    return adjustVibrance(c, 0.9 * much * (1.0 + min(fxSat, 0.0)));  // (halfway between two colours lies grey: not here)
}
