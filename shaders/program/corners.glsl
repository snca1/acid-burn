// program/corners.glsl -> colortex9, half size (from MXB Acid's light/corners.glsl): what stands
// around each point.
//   a    how open it is to the sky (creases and the ground under things are darker)
//   rgb  the light that what stands there sends over: the last frame's picture at the points that
//        face this one. Red wool reddens the wall beside it.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
uniform sampler2D colortex5;
/* RENDERTARGETS: 9 */
layout(location = 0) out vec4 outCorners;

vec4 cornersAt(vec2 uv) {
    if (depthAt(uv) > 1.0) return  // (the sky, and land too far to see its creases)
        vec4(0.0, 0.0, 0.0, 1.0);
    vec3 p = viewOf(uv, depthAt(uv)), n = viewDirectionOf(seenAt(uv).normal);
    // two sizes: a tight one for creases and where things touch, a wide one for the shade that
    // gathers under a tree or beside a wall
    vec2 aspect = vec2(resolution.y / resolution.x, 1.0), moved = uv - wasAt(uv, depthAt(uv));
    float turn = pixelNoise() * 6.2832, open = 1.0;
    vec3 sum = vec3(0.0);
    for (int size = 0; size < 2; ++size) {
        float reach = size == 0 ? 0.45 : 2.4, shut = 0.0;
        float r = min(reach * 0.6 / max(length(p), 0.5), size == 0 ? 0.07 : 0.20);
        for (int i = 0; i < cornerSamples; ++i) {
            float a = turn + float(i) * 2.39996 + float(size) * 1.3;
            vec2 at = uv + vec2(cos(a), sin(a)) * r * sqrt((float(i) + 0.5) / float(cornerSamples)) * aspect;
            if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0 || isSky(at)) continue;
            vec3 v = viewOf(at, depthAt(at)) - p;
            float l = length(v), near = 1.0 - smoothstep(reach * 0.5, reach * 1.5, l);
            float over = max(dot(v / max(l, 1e-4), n) - 0.10, 0.0) * near;
            shut += over;
            if (over > 0.0) sum += min(texture(colortex5, at - moved).rgb, vec3(4.0)) * over;
        }
        open *= clamp(1.0 - shut / float(cornerSamples) * (size == 0 ? 2.2 : 2.0) * cornerShading, 0.05, 1.0);
    }
    return vec4(sum / float(2 * cornerSamples) * 2.2, open);
}

void main() { outCorners = cornersAt(uv); if (any(isnan(outCorners))) outCorners = vec4(0.0, 0.0, 0.0, 1.0); }
#endif
