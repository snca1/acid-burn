// program/exposure.glsl (compute): how bright the picture is, and the exposure that follows it, as
// eyes adapt: quicker into bright light than into darkness. What you look at counts most. And how much of the sun shows.
#define STATE_ACCESS
#include "/lib/uniforms.glsl"
#include "/lib/space.glsl"
#include "/lib/sky.glsl"
layout(local_size_x = 32, local_size_y = 32) in;
const ivec3 workGroups = ivec3(1, 1, 1);
shared uint bins[64];
shared uint sunSeen, glare;
void main() {
    uint me = gl_LocalInvocationIndex;
    if (me < 64u) bins[me] = 0u;
    if (me == 0u) { sunSeen = 0u; glare = 0u; }
    memoryBarrierShared();
    barrier();
    for (int i = 0; i < 4; ++i) {
        vec2 at = (vec2(gl_LocalInvocationID.xy) + vec2(i & 1, i >> 1) * 0.5 + 0.25) / 32.0;
        if (isSky(at)) continue;  // the land's own brightness, not the sky's
        vec3 c = textureLod(colortex0, at, 0.0).rgb;
        vec2 off = (at - 0.5) * vec2(1.5, 1.0);
        uint counts = 4u + uint(12.0 * exp(-dot(off, off) * 9.0) + 0.5);
        atomicAdd(bins[int(clamp((log2(max(luminance(c), 1e-5)) + 10.0) / 16.0, 0.0, 0.999) * 64.0)], counts);
        // (by its strongest colour: lava is mostly red, and still blinds you)
        atomicAdd(glare, uint(min(max(c.r, max(c.g, c.b)), 8.0) * 64.0) * counts);
    }
#ifdef DIM_OVERWORLD
    vec3 to = viewDirectionOf(sunDirection) * 1000.0;
    vec2 g = (vec2(gl_LocalInvocationID.xy) + 0.5) / 16.0 - 1.0, p = screenOf(to).xy + g * 0.025 * vec2(viewHeight / viewWidth, 1.0);
    if (to.z < 0.0 && onScreen(p) && dot(g, g) < 1.0 && isSky(p)) atomicAdd(sunSeen, 1u);
#endif
    memoryBarrierShared();
    barrier();
    if (me != 0u) return;
    float dt = clamp(frameTime, 0.0, 0.25), seen = min(float(sunSeen) / (1024.0 * 0.785), 1.0);
    if (sunDirection.y > 0.0) seen *= cloudGate(cameraPosition).a;
    seen *= (1.0 - rainAmount) * smoothstep(-0.05, 0.05, sunHeight);
    sunVisible = mix(sunVisible, seen, 1.0 - exp(-dt * 12.0));

    // the middle brightness, with the darkest 40% and the brightest 5% left out
    float total = 0.0, wanted = 1.0;
    for (int i = 0; i < 64; ++i) total += float(bins[i]);
    if (total > 8.0) {
        float lo = total * 0.4, hi = total * 0.95, past = 0.0, sum = 0.0, n = 0.0;
        for (int i = 0; i < 64; ++i) {
            float k = float(bins[i]), use = max(min(past + k, hi) - max(past, lo), 0.0);
            sum += use * ((float(i) + 0.5) / 64.0 * 16.0 - 10.0);
            n += use;
            past += k;
        }
        // (half way toward a middle grey: a full correction flattens a sunset and a night)
        float stops = clamp((log2(0.18) - (n > 0.0 ? sum / n : -2.5)) * 0.5 * autoExposure, -1.5, 1.5);
        // a bright thing in a dark place: the middle brightness hardly knows about it, but the mean does, and the
        // pupils close for it, more the more of the view it fills
        float shut = log2(0.45 / max(float(glare) / 64.0 / total, 1e-4));
        wanted = exp2(max(stops - max(stops - shut, 0.0) * 0.6 * eyeAdapt, -4.0));
    }
    if (!(exposureNow > 0.0)) exposureNow = wanted;
    exposureNow = mix(exposureNow, wanted, 1.0 - exp(-dt * (wanted < exposureNow ? 2.5 : 0.7) * adaptSpeed));
}
