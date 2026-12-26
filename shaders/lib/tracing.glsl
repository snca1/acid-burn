// lib/tracing.glsl (from MXB Acid): the filter that says what is frozen into the tracers, and how
// frozen frames move.
// are dark things kept in a map of their own (colortex7)
#ifdef TRACER_DETAIL
const bool darkOnes = tracerFilter != tracerFilter_high;
#else
const bool darkOnes = tracerFilter == tracerFilter_low || tracerFilter == tracerFilter_both || tracerBlend == tracerBlend_solid && tracerFilter != tracerFilter_high;
#endif
float tracerExposure() {
    return (autoExposure > 0.0 && exposureNow > 0.0 ? exposureNow : 1.0) * exp2(exposureBias);
}
float peakOf(vec3 c) { return max(c.r, max(c.g, c.b)); }

// 0..1: how much of something this bright is below a position, over the soft edge
float belowOf(float b, float at) {
    if (at <= 0.0) return 0.0;
    return 1.0 - smoothstep(at * (1.0 - 0.95 * tracerEdge), at * (1.0 + tracerEdge), b);
}
// the dark end (Low pass, Both ends), and the middle (Band, Everything)
float darkShare(float b) {
    if (tracerFilter == tracerFilter_low || tracerFilter == tracerFilter_both) return belowOf(b, tracerLow);
    if (tracerFilter == tracerFilter_band) return (1.0 - belowOf(b, min(tracerLow, tracerThreshold))) * belowOf(b, max(tracerLow, tracerThreshold));
    return tracerFilter == tracerFilter_all ? 1.0 : 0.0;
}

// turns a colour round the grey axis (in turns), as bright as it was. (red, green and blue swapped into each other
// bit by bit, frame after frame, would end in grey)
vec3 hueTurned(vec3 c, float turns) {
    float a = turns * 6.2831853, s = sin(a), o = cos(a), l = luminance(c);
    const vec3 k = vec3(0.57735);
    vec3 r = max(c * o + cross(k, c) * s + k * dot(k, c) * (1.0 - o), 0.0);
    return r * (l / max(luminance(r), 1e-5));
}
#ifdef READS_PICTURE
// Outlines: 1 where the picture's brightness jumps. (Taken when a frame is frozen: a fresh frame
// still holds nothing but the picture's own colours, so freezing it doesn't show.)
float outlineAt(vec2 uv) {
    vec2 r = pixelSize * max(resolution.y / 1080.0, 1.0) * 1.3;
    float a = luminance(texture(colortex0, uv + vec2(r.x, 0.0)).rgb), b = luminance(texture(colortex0, uv - vec2(r.x, 0.0)).rgb);
    float c = luminance(texture(colortex0, uv + vec2(0.0, r.y)).rgb), d = luminance(texture(colortex0, uv - vec2(0.0, r.y)).rgb);
    return smoothstep(0.12, 0.45, length(vec2(a - b, c - d)) / (0.25 * (a + b + c + d) + 0.02));
}

#endif

// where a frozen pixel was dt ago
vec2 movedFrom(vec2 uv, float dt) {
    if (tracerMove == tracerMove_still) return uv;
    float k = dt * tracerMoveSpeed, wide = resolution.x / resolution.y;
    vec2 p = (uv - 0.5) * vec2(wide, 1.0);
    if (tracerMove == tracerMove_zoom) p *= 1.0 - 0.45 * k;
    else if (tracerMove == tracerMove_fall) p *= 1.0 + 0.45 * k;
    else if (tracerMove == tracerMove_spiral) {
        float a = 0.55 * k;
        p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)) * (1.0 - 0.25 * k);
    } else if (tracerMove == tracerMove_swirl) {
        vec2 q = p * 5.0;
        q += 0.7 * vec2(sin(q.y * 1.3 + flow * 0.4), sin(q.x * 1.1 - flow * 0.3));
        p += vec2(sin(q.y + flow * 0.35), -sin(q.x - flow * 0.28)) * 0.09 * k;  // (round and round, nothing piles up)
    } else {
        // (runs down in strands, some faster than others)
        float strand = 0.5 + 0.5 * sin(p.x * 38.0 + 2.5 * sin(p.x * 11.0));
        p.y += (0.03 + 0.20 * strand * strand) * k;
    }
    return p / vec2(wide, 1.0) + 0.5;
}
// 0 where nothing can have come from: beyond the edge of the screen
float inView(vec2 at) { return all(greaterThanEqual(at, vec2(0.0))) && all(lessThanEqual(at, vec2(1.0))) ? 1.0 : 0.0; }

// A frozen map a moment ago. Sharp (Catmull-Rom): it is read back from itself every frame, and a
// plain blend between pixels would blur it away. Kept within the pixels around, or it would ring.
vec4 frozenAt(sampler2D map, vec2 at) {
    vec2 s = at * resolution, m = floor(s - 0.5) + 0.5, f = s - m;
    vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f)), w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
    vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f)), w3 = f * f * (-0.5 + 0.5 * f), w12 = w1 + w2;
    vec2 t0 = (m - 1.0) * pixelSize, t3 = (m + 2.0) * pixelSize, t12 = (m + w2 / w12) * pixelSize;
    vec4 c = texture(map, vec2(t12.x, t0.y)) * w12.x * w0.y + texture(map, vec2(t0.x, t12.y)) * w0.x * w12.y +
             texture(map, t12) * w12.x * w12.y + texture(map, vec2(t3.x, t12.y)) * w3.x * w12.y + texture(map, vec2(t12.x, t3.y)) * w12.x * w3.y;
    c /= w12.x * w0.y + w0.x * w12.y + w12.x * w12.y + w3.x * w12.y + w12.x * w3.y;
    ivec2 i = ivec2(m - 0.5), top = ivec2(resolution) - 1;
    vec4 a = texelFetch(map, clamp(i, ivec2(0), top), 0), b = texelFetch(map, clamp(i + ivec2(1, 0), ivec2(0), top), 0);
    vec4 d = texelFetch(map, clamp(i + ivec2(0, 1), ivec2(0), top), 0), e = texelFetch(map, clamp(i + 1, ivec2(0), top), 0);
    return clamp(c, min(min(a, b), min(d, e)), max(max(a, b), max(d, e)));
}
