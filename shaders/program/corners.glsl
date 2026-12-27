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

// (the middle of the pixel a place falls in: its depth is right only there)
vec2 middleOf(vec2 at) { return (floor(at * resolution) + 0.5) * pixelSize; }
// 16 turns in squares of 4 x 4: light.glsl takes the mean of 4 x 4, so that nothing of them is left to see,
// in stripes or flickering. From frame to frame they move by less than one of the 16, for taa.glsl to smooth
float turnAt(ivec2 i) {
    i &= 3;
    int x = i.x ^ i.y;
    float f = float((x & 1) << 3 | (i.y & 1) << 2 | (x & 2) | (i.y & 2) >> 1);
#ifdef TAA
    f += fract(float(frameCounter % 64) * 0.618034);
#endif
    return f / 16.0;
}
vec4 cornersAt(vec2 uv) {
    if (depthAt(uv) > 1.0) return  // (the sky, and land too far to see its creases)
        vec4(0.0, 0.0, 0.0, 1.0);
    vec3 p = viewOf(uv, depthAt(uv)), n = viewDirectionOf(seenAt(uv).normal);
    // two sizes: a tight one for creases and where things touch, a wide one for the shade that
    // gathers under a tree or beside a wall
    vec2 aspect = vec2(resolution.y / resolution.x, 1.0), moved = uv - wasAt(uv, depthAt(uv));
    float turn = turnAt(ivec2(gl_FragCoord.xy)) * 6.2832, step_ = turnAt(ivec2(gl_FragCoord.yx) + ivec2(1, 2)) * 0.96 + 0.02, open = 1.0;
    vec3 sum = vec3(0.0);
    for (int size = 0; size < 2; ++size) {
        float reach = size == 0 ? 0.45 : 2.4, shut = 0.0;
        float r = min(reach * 0.6 / max(length(p), 0.5), size == 0 ? 0.07 : 0.20);
        for (int i = 0; i < cornerSamples; ++i) {
            float a = turn + float(i) * 2.39996 + float(size) * 1.3;
            vec2 at = middleOf(uv + vec2(cos(a), sin(a)) * r * sqrt((float(i) + step_) / float(cornerSamples)) * aspect);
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

void main() { outCorners = cornersAt((floor(gl_FragCoord.xy) * 2.0 + 0.5) * pixelSize); if (any(isnan(outCorners))) outCorners = vec4(0.0, 0.0, 0.0, 1.0); }
#endif
