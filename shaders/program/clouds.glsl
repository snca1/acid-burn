// program/clouds.glsl -> colortex8 (from MXB Acid's sky/clouds.glsl): the volumetric clouds, at half
// size. Each frame walks the cloud layer from a different start and blends into what the frames
// before found for that direction, so few steps come out smooth.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
#include "/lib/hyper.glsl"
#include "/lib/sky.glsl"
#include "/lib/cloudlight.glsl"
uniform sampler2D colortex8;
/* RENDERTARGETS: 8 */
layout(location = 0) out vec4 outClouds;

vec4 cloudsNow(vec2 uv) {
    // nothing to see behind the track (but a little past its edges, for the blending)
    bool seen = false;
    for (int i = 0; i < 5; ++i) seen = seen || isSky(uv + vec2(i == 1 ? 1 : i == 2 ? -1 : 0, i == 3 ? 1 : i == 4 ? -1 : 0) * pixelSize * 2.0 * float(cloudScale));
    if (!seen) return vec4(0.0, 0.0, 0.0, -1.0);
    vec3 dir = directionAt(uv);
    float extra = 0.0;
    if (intensity * vibePattern * skyPattern > 0.0) {
        Pattern p = hyperSky(dir, 2.0 / (projectionMatrix[1][1] * resolution.y), flow);
        extra = (waveOf(p.wave) - 0.5) * (0.28 + 0.14 * cloudTrip) * min(intensity * vibePattern * skyPattern, 1.5) * p.fine;
        cloudHue = p.hue;
        cloudWave = mix(0.5, waveOf(p.wave), min(vibePattern * skyPattern, 1.0) * p.fine);
    }
    float start = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))) + float(frameCounter % 64) * 0.618034);
    vec4 now = cloudsAlong(dir, cloudSteps, start, extra, true);

    // where this direction was on the last frame's screen (clouds are far: only turning counts)
    vec4 q = gbufferPreviousProjection * vec4(mat3(gbufferPreviousModelView) * dir, 1.0);
    vec2 was = q.xy / q.w * 0.5 + 0.5;
    if (q.w <= 0.0 || was.x < 0.0 || was.y < 0.0 || was.x > 1.0 || was.y > 1.0) return now;
    // the four values around it, leaving out those that had no sky
    vec2 size = vec2(textureSize(colortex8, 0)), g = was * size - 0.5, f = fract(g);
    vec4 old = vec4(0.0);
    float n = 0.0;
    for (int i = 0; i < 4; ++i) {
        ivec2 o = ivec2(i & 1, i >> 1);
        vec4 v = texelFetch(colortex8, clamp(ivec2(floor(g)) + o, ivec2(0), ivec2(size) - 1), 0);
        float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
        if (v.a < 0.0 || v == vec4(0.0)) continue;
        old += v * w;
        n += w;
    }
    return n > 0.05 ? mix(old / n, now, 0.10) : now;
}

void main() {
#ifdef DIM_OVERWORLD
    outClouds = cloudsNow(uv);
    if (any(isnan(outClouds))) outClouds = vec4(0.0, 0.0, 0.0, 1.0);
#else
    outClouds = vec4(0.0, 0.0, 0.0, 1.0);
#endif
}
#endif
