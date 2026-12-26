// program/focus.glsl: depth of field: sharp at the distance of what is in the middle of the view.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;
float blurOf(vec2 uv) {
    float z = depthAt(uv + jitter);
    if (handDepth(z)) return 0.0;
    float d = skyDepth(z) ? 1000.0 : linearOf(z), f = clamp(linearOf(centerDepthSmooth), 2.0, 1000.0);
    return clamp(abs(d - f) / d * focusBlur * 1.2, 0.0, 1.0);
}
void main() {
    vec3 c = texture(colortex0, uv).rgb;
    float own = blurOf(uv), n = 1.0, turn = pixelNoise() * 6.2832;
    if (own >= 0.02) {
        vec2 r = own * 10.0 * pixelSize * viewHeight / 1080.0;
        for (int i = 0; i < 24; ++i) {
            float a = turn + float(i) * 2.39996;
            vec2 at = uv + vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / 24.0) * r;
            float w = step(0.02, blurOf(at));  // what is in focus does not smear into the blur
            c += texture(colortex0, at).rgb * w;
            n += w;
        }
    }
    outColour = vec4(c / n, 1.0);
}
#endif
