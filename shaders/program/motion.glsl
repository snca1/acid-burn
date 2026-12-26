// program/motion.glsl: motion blur: the picture smeared along the way each pixel moved. Your hand
// stays sharp.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;
void main() {
    vec3 c = texture(colortex0, uv).rgb;
    float z = depthAt(uv), n = 1.0;
    vec2 m = (uv - jitter - wasAt(uv, z)) * motionBlurStrength * clamp(1.0 / (60.0 * max(deltaTime, 1e-3)), 0.25, 2.0);
    float len = length(m);
    if (!handDepth(z) && len > pixelSize.y) {
        m *= min(len, 0.05) / len;
        float start = pixelNoise();
        for (int i = 0; i < 8; ++i) {
            vec2 at = uv - m * ((float(i) + start) / 8.0);
            float w = isHand(at) ? 0.0 : 1.0;
            c += texture(colortex0, at).rgb * w;
            n += w;
        }
    }
    outColour = vec4(c / n, 1.0);
}
#endif
