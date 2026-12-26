// program/dome.glsl (compute) -> dome: the sky as the land sees it: air, clouds in a few steps, and
// the pattern's colours. It lights the shadows, so when the sky turns green the shade does too.
#include "/lib/uniforms.glsl"
#include "/lib/hyper.glsl"
#include "/lib/sky.glsl"
#include "/lib/cloudlight.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const ivec3 workGroups = ivec3(32, 32, 1);
layout(rgba16f) uniform writeonly image2D domeImg;
void main() {
    ivec2 i = ivec2(gl_GlobalInvocationID.xy);
    // (a quarter of it each frame, every other pixel both ways: it changes slowly)
    if (frameCounter > 8 && ((i.x & 1) | (i.y & 1) << 1) != (frameCounter & 3)) return;
    vec3 dir = skyMapDir((vec2(i) + 0.5) / 256.0), c = airAt(dir);
    float k = intensity * vibePattern * skyPattern;
    if (k > 0.0) {
        Pattern p = hyperSky(dir, 0.012, flow);
        c *= mix(vec3(1.0), rainbow(p.hue) * 2.0, clamp(k * (0.25 + 0.4 * p.line), 0.0, 0.9));
    }
    vec4 cl = cloudsAlong(dir, 8, 0.5, 0.0, false);
    imageStore(domeImg, i, vec4(min(c * cl.a + cl.rgb, vec3(1000.0)), 1.0));
}
