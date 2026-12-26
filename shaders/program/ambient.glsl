// program/ambient.glsl (compute): the dome's light gathered up: skyAll and skySide (lib/sky.glsl,
// ambientAt), and domeSoft, a blurred copy for rough mirrors.
#define STATE_ACCESS
#include "/lib/uniforms.glsl"
#include "/lib/sky.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const ivec3 workGroups = ivec3(8, 8, 1);
layout(rgba16f) uniform writeonly image2D domeSoftImg;
void main() {
    ivec2 i = ivec2(gl_GlobalInvocationID.xy);
    vec3 n = skyMapDir((vec2(i) + 0.5) / 64.0), sum = vec3(0.0);
    vec3 x = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))), y = cross(n, x);
    for (int k = 0; k < 24; ++k) {
        float r = sqrt((float(k) + 0.5) / 24.0) * 0.5, a = float(k) * 2.39996;
        vec3 d = normalize(n + (x * cos(a) + y * sin(a)) * r);
        sum += min(textureLod(dome, skyMapUv(vec3(d.x, abs(d.y), d.z)), 0.0).rgb, vec3(20.0));
    }
    imageStore(domeSoftImg, i, vec4(sum / 24.0, 1.0));
    if (gl_GlobalInvocationID.x + gl_GlobalInvocationID.y > 0u) return;
    vec3 all_ = vec3(0.0), side[5] = vec3[5](vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    float w[5] = float[5](0.0, 0.0, 0.0, 0.0, 0.0);
    for (int k = 0; k < 256; ++k) {
        float h = (float(k) + 0.5) / 256.0, a = float(k) * 2.39996, r = sqrt(1.0 - h * h);
        vec3 d = vec3(cos(a) * r, h, sin(a) * r), c = min(textureLod(dome, skyMapUv(d), 0.0).rgb, vec3(20.0));
        all_ += c;
        float f[5] = float[5](max(d.x, 0.0), max(-d.x, 0.0), d.y, max(d.z, 0.0), max(-d.z, 0.0));
        for (int j = 0; j < 5; ++j) { side[j] += c * f[j]; w[j] += f[j]; }
    }
    skyAll = vec4(all_ / 256.0, 1.0);
    for (int j = 0; j < 5; ++j) skySide[j] = vec4(side[j] / w[j], 1.0);
}
