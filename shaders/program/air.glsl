// program/air.glsl (compute) -> airMap: the air of the whole sky, 256 x 256 (from MXB Acid's
// sky/air.glsl; lib/sky.glsl says how it is laid out). Real scattering: along each line of sight, how
// much sunlight reaches each height, and how much of that the air (blue), the dust (white, around
// the sun) and the ozone (which keeps dusk blue) send on to the camera. The Nether's air is its fog,
// the End's a violet dusk.
#include "/lib/uniforms.glsl"
#include "/lib/sky.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const ivec3 workGroups = ivec3(32, 32, 1);
layout(rgba16f) uniform writeonly image2D airImg;

const float kGround = 6360e3, kAir = 6460e3;
const vec3 kBlue = vec3(5.8e-6, 13.5e-6, 33.1e-6), kOzone = vec3(0.65e-6, 1.88e-6, 0.085e-6);
const float kDust = 2.6e-6;

float outOf(vec3 p, vec3 d, float radius) {
    float b = dot(p, d), c = dot(p, p) - radius * radius, k = b * b - c;
    return k < 0.0 ? -1.0 : -b + sqrt(k);
}
vec3 airIn(float h) { return vec3(exp(-h / 8000.0), exp(-h / 1200.0), max(0.0, 1.0 - abs(h - 25000.0) / 15000.0)); }
vec3 lossOf(vec3 a) { return exp(-(kBlue * a.x + kDust * 1.1 * a.y + kOzone * a.z)); }

vec3 scatter(vec3 dir, vec3 light) {
    vec3 p = vec3(0.0, kGround + 300.0, 0.0);
    float len = outOf(p, dir, kAir), last = 0.0;
    float c = dot(dir, light);
    float pr = 0.0597 * (1.0 + c * c), pm = min(phaseOf(c, 0.76), 0.9);
    vec3 passed = vec3(0.0), sum = vec3(0.0), soft = vec3(0.0);
    for (int i = 0; i < 18; ++i) {
        float f = (float(i) + 0.5) / 18.0, t = len * f * f, dt = len * (float(i + 1) * float(i + 1) / 324.0) - last;
        last += dt;
        vec3 q = p + dir * t;
        vec3 a = airIn(max(length(q) - kGround, 0.0)) * dt;
        passed += a;
        // the sunlight's own way down to here
        float up = outOf(q, light, kAir), dl = up / 6.0;
        vec3 sun = vec3(0.0);
        for (int k = 0; k < 6; ++k) sun += airIn(max(length(q + light * dl * (float(k) + 0.5)) - kGround, 0.0)) * dl;
        float lit = smoothstep(-0.02, 0.02, dot(normalize(q), light) + sqrt(max(1.0 - pow(kGround / length(q), 2.0), 0.0)));
        vec3 l = lossOf(passed + sun) * lit;
        sum += l * (kBlue * a.x * pr + kDust * a.y * pm);
        soft += lossOf(passed) * lossOf(sun * 0.35) * lit * (kBlue * a.x + kDust * a.y);  // (scattered more than once)
    }
    return sum + soft * 0.022;
}

vec3 airOf(vec2 uv) {
#ifdef DIM_NETHER
    vec3 dir = skyMapDir(uv), f = pow(max(fogColor, 0.0), vec3(2.2));
    f = mix(vec3(luminance(f)), f, 1.2) * 0.9 + vec3(0.085, 0.034, 0.026);
    return max(f, 0.0) * mix(1.25, 0.7, dir.y);
#elif defined DIM_END
    vec3 dir = skyMapDir(uv);
    float cloud = smoothNoise(uv * 9.0 + 3.0) * 0.6 + smoothNoise(uv * 23.0) * 0.3 + smoothNoise(uv * 51.0) * 0.1;
    return mix(vec3(0.105, 0.050, 0.150), vec3(0.018, 0.008, 0.040), sqrt(dir.y)) + vec3(0.10, 0.03, 0.16) * smoothstep(0.45, 0.85, cloud) * 0.6;
#else
    vec3 dir = skyMapDir(uv);
    dir = normalize(vec3(dir.x, max(dir.y, 0.035), dir.z));
    vec3 c = scatter(dir, sunDirection) * 6.0;
    c = max(mix(vec3(luminance(c)), c, 1.45), 0.0);  // (a little bluer than it is: the tone curve pales it)
    // night: a little light of the moon's and the stars' own
    float night = 1.0 - dayAmount();
    c += mix(vec3(0.026, 0.040, 0.078), vec3(0.007, 0.013, 0.040), sqrt(dir.y)) * night;
    c = mix(c, vec3(luminance(c)) * vec3(0.62, 0.66, 0.72), rainAmount * 0.85);
    return max(c, 0.0);
#endif
}
// (and the place's own mist colours it all: sky, far land, and the light they give)
void main() {
    ivec2 i = ivec2(gl_GlobalInvocationID.xy);
    vec3 c = airOf((vec2(i) + 0.5) / 256.0);
    c = mix(c, luminance(c) * vibeMist / max(luminance(vibeMist), 0.05), vibeDye * 0.52);
    imageStore(airImg, i, vec4(c, 1.0));
}
