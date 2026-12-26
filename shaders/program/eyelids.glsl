// program/eyelids.glsl -> colortex10, small (the fog that was in it has been used): eyelid patterns, a disk as big as the
// view, faint, and strongest where you don't look. rgb: light to add, a: how much brighter or darker it gets there.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/hyper.glsl"
/* RENDERTARGETS: 10 */
layout(location = 0) out vec4 outLids;
void main() {
    vec2 mid = uv - 0.5;
    float edge = dot(mid, mid), small = pixelSize.y * float(fogScale);
    outLids = vec4(0.0);
    float lids = eyelids * intensity * (0.35 + 1.2 * airLift + 0.8 * jolt) * smoothstep(0.03, 0.40, edge);
    if (lids <= 0.002) return;
    float grow = 1.0;
    look = -mid * 1.6;  // (they look at what you look at)
    vec2 z = hyperMove(mid * vec2(resolution.x / resolution.y, 1.0) * 1.05, 0.25 * vec2(cos(flow * 0.11), sin(flow * 0.13)), grow);
    Pattern e;
    if (fractal_) {
        z = squareFold(z, 6.0, 9, grow);
        e = paintFractal(z, 6.0, 1, grow * small * 6.0);  // (faint: no need for its finest threads)
    } else if (eyes_) e = eyesOn(z, 6.0, 9, flow * 1.3, grow * small, false, vec2(0.0), 0.0);
    else {
        float q = 4.0 + sin(flow * 0.12);
        z = hyperFold(z, 6.0, q, 8, grow);
        e = hyperPaint(z, 6.0, q, flow * 1.3, grow * small);
    }
    outLids = vec4(rainbow(e.hue + 0.2) * e.line * 0.055 * lids, (waveOf(e.wave) + 0.6 * whiteOf(e.wave) - blackOf(e.wave) - 0.5) * 0.35 * min(lids, 1.5));
}
#endif
