// program/cloudmap.glsl (compute) -> cloudMap: the sunlight that gets through the clouds, on the 2 km around you,
// 8 blocks to a pixel, seen along the light (cloudGate in lib/sky.glsl reads it). It walks the very clouds you see
// overhead. The land's shadows, the shafts in the air and in the water, the halo and the glitter all read this.
// rgb: the light, in the colours thin cloud splits it into; a: how much of it
#include "/lib/uniforms.glsl"
#include "/lib/hyper.glsl"
#include "/lib/sky.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const ivec3 workGroups = ivec3(32, 32, 1);
layout(rgba16f) uniform writeonly image2D cloudMapImg;
void main() {
    ivec2 i = ivec2(gl_GlobalInvocationID.xy);
    vec4 o = vec4(1.0);
#ifdef DIM_OVERWORLD
    vec2 g = cloudMapMiddle() + (vec2(i) + 0.5 - 128.0) * 8.0;
    vec3 L = vec3(lightDirection.x, max(lightDirection.y, 0.12), lightDirection.z);
    float sum = 0.0, h = (cloudTop - cloudHeight) / 6.0;
    for (int k = 0; k < 6; ++k) sum += cloudThick(vec3(g.x, 0.0, g.y) + L / L.y * (cloudHeight + (float(k) + 0.5) * h), 0.0, false);
    float t = exp(-sum * h * 0.045);
    // (where the cloud is thin the light comes apart, like at the rims of the clouds themselves)
    float rim = 4.0 * t * (1.0 - t);
    o = vec4(t * mix(vec3(1.0), rainbow(t * 1.3 + g.x * 0.0007 - flow * 0.03) * 1.8, clamp(rim * 0.5 * intensity * cloudColour * cloudTrip, 0.0, 0.75)), t);
#endif
    imageStore(cloudMapImg, i, o);
}
