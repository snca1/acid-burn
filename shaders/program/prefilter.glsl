// program/prefilter.glsl -> colortex11: the first step of the bloom: the picture at half size,
// keeping only what is bright enough to glow, as you will see it: after the exposure.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
uniform sampler2D colortex0;
/* RENDERTARGETS: 11 */
layout(location = 0) out vec4 outGlow;
void main() {
#ifdef BLOOM
    float exposure = (autoExposure > 0.0 && exposureNow > 0.0 ? exposureNow : 1.0) * exp2(exposureBias), n = 0.0;
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 4; ++i) {
        vec3 c = texture(colortex0, uv + vec2((i & 1) == 0 ? -1.0 : 1.0, i < 2 ? -1.0 : 1.0) * pixelSize).rgb;
        float w = 1.0 / (1.0 + luminance(c) * exposure);  // (one lone bright pixel must not flicker)
        sum += c * w;
        n += w;
    }
    vec3 c = sum / n * exposure;
    float peak = max(c.r, max(c.g, c.b)), knee = bloomThreshold * 0.5 + 1e-4;
    float soft = clamp(peak - bloomThreshold + knee, 0.0, 2.0 * knee);
    outGlow = vec4(c * max(soft * soft / (4.0 * knee), peak - bloomThreshold) / max(peak, 1e-4) / exposure, 1.0);
#else
    outGlow = vec4(0.0);
#endif
}
#endif
