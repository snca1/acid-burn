// program/taa.glsl: temporal anti-aliasing, and the picture kept for the next frame (colortex5).
// The scene is drawn a part of a pixel aside each frame. This looks up where each surface was a
// frame ago and blends: most of the past, a little of the new, and of the past only as much as fits
// the colours around the pixel now.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
uniform sampler2D colortex5;
/* RENDERTARGETS: 0,5 */
layout(location = 0) out vec4 outColour;
layout(location = 1) out vec4 outHistory;
vec3 squeeze(vec3 c) { return c / (1.0 + luminance(c)); }  // (or one bright glint outvotes every other frame)
vec3 stretch(vec3 c) { return c / max(1.0 - luminance(c), 1e-3); }
vec3 sharpHistory(vec2 at) {
#ifdef FAST_TAA
    return max(texture(colortex5, at).rgb, 0.0);
#endif
    vec2 s = at * resolution, m = floor(s - 0.5) + 0.5, f = s - m;
    vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f)), w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
    vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f)), w3 = f * f * (-0.5 + 0.5 * f), w12 = w1 + w2;
    vec2 t0 = (m - 1.0) * pixelSize, t3 = (m + 2.0) * pixelSize, t12 = (m + w2 / w12) * pixelSize;
    vec4 c = vec4(texture(colortex5, vec2(t12.x, t0.y)).rgb, 1.0) * w12.x * w0.y + vec4(texture(colortex5, vec2(t0.x, t12.y)).rgb, 1.0) * w0.x * w12.y
           + vec4(texture(colortex5, t12).rgb, 1.0) * w12.x * w12.y + vec4(texture(colortex5, vec2(t3.x, t12.y)).rgb, 1.0) * w3.x * w12.y
           + vec4(texture(colortex5, vec2(t12.x, t3.y)).rgb, 1.0) * w12.x * w3.y;
    return max(c.rgb / c.a, 0.0);
}
// How far things stand out from what is behind them, for the auras of program/melt.glsl. It is found here
// and blended from frame to frame like the picture (alpha of colortex5), or the outlines of far trees and
// hills, about a pixel wide, would shiver.
float standsOut(vec2 at) {
    float z = depthAt(clamp(at, 0.0, 0.9999)), here = skyDepth(z) ? 900.0 : linearOf(z), jump = 0.0;
#ifdef FAST_TAA
    const int step_ = 2;
#else
    const int step_ = 1;
#endif
    for (int i = 0; i < 8; i += step_) {
        float a = float(i) * 0.7854, r = i % 2 == 0 ? 2.0 : 4.5;
        z = depthAt(clamp(at + vec2(cos(a), sin(a)) * r * pixelSize * resolution.y / 1080.0, 0.0, 0.9999));
        float o = skyDepth(z) ? 900.0 : linearOf(z);
        jump += smoothstep(0.12, 0.6, (here - o) / max(o, 1.0)) / (1.0 + 0.4 * float(i % 2));  // (outside the nearer thing)
    }
    return clamp(jump * float(step_) / (step_ == 2 ? 6.0 : 5.0), 0.0, 1.0);
}
void main() {
    float rim = 0.0;
#ifdef TAA
    vec2 at = uv + jitter;
    if (aura + fxAura > 0.0) rim = standsOut(at);
    vec3 c = squeeze(texture(colortex0, at).rgb), lo = c, hi = c, mean = c, square = c * c;
    float z = depthAt(at);
    vec2 nearest = at;
    for (int i = 0; i < 9; ++i) {
        if (i == 4) continue;
#ifdef FAST_TAA
        if ((i & 1) == 0) continue;  // (only the four beside it)
#endif
        vec2 o = at + vec2(i % 3 - 1, i / 3 - 1) * pixelSize;
        vec3 x = squeeze(texture(colortex0, o).rgb);
        mean += x; square += x * x;
#ifndef FAST_TAA
        float zo = depthAt(o);
        if (zo < z) { z = zo; nearest = o; }  // (an edge moves with the nearer thing)
#endif
    }
#ifdef FAST_TAA
    ivec2 first = ivec2(frameCounter & 1, frameCounter >> 1 & 1) - 1;  // (another corner each frame)
    vec4 four = depthsAt(ivec2(at * resolution) + first);
    for (int k = 0; k < 4; ++k) if (four[k] < z) { z = four[k]; nearest = at + vec2(first + ivec2(k & 1, k >> 1)) * pixelSize; }
    const float n = 5.0;
#else
    const float n = 9.0;
#endif
    mean /= n;
    vec3 wide = sqrt(max(square / n - mean * mean, 0.0)) * 1.25;
    vec2 was = uv + wasAt(nearest, z) - (nearest - jitter);
    if (handDepth(z)) was = uv;
    vec3 now = c;
    if (onScreen(was)) {
        vec3 before = squeeze(sharpHistory(was)), d = before - mean, a = abs(d) / max(wide, 1e-5);
        float over = max(a.x, max(a.y, a.z));
        if (over > 1.0) before = mean + d / over;
        float fresh = mix(0.08, 0.25, clamp(length((was - uv) * resolution) / 40.0, 0.0, 1.0));
        now = mix(before, c, fresh);
        rim = mix(clamp(texture(colortex5, was).a, 0.0, 1.0), rim, fresh);
    }
    now = max(stretch(now), 0.0);
    if (any(isnan(now))) now = vec3(0.0);
#else
    vec3 now = texture(colortex0, uv).rgb;
    if (aura + fxAura > 0.0) rim = standsOut(uv);
#endif
    outColour = vec4(now, 1.0);
    outHistory = vec4(now, rim);
}
#endif
