// program/fractal.glsl (compute 3072x192): draws the fractal's sheets (lib/hyper.glsl,
// "paintFractal", says what they are): one row of blocks in 32 each frame.
#define DRAWS_FRACTAL
#include "/lib/uniforms.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
// (said once, outside the #if: Iris reads this line without looking at conditions)
const ivec3 workGroups = ivec3(384, 24, 1);
#if patternStyle == 3
#include "/lib/hyper.glsl"
layout(rgba32f) uniform readonly image2D fractalClock;
layout(rgba16f) uniform writeonly image2D fractalSheet;
void drawAt(ivec2 at, float side, float when) {
    int sheet = at.y / 2048, row = at.y % 2048, level = 0;
    if (at.x >= 2048) {
        level = 11 - findMSB(max(2047 - row, 0));  // (each size takes half of what the one before left)
        if (level > 5 || at.x - 2048 >= (2048 >> level)) return;
    }
    ivec3 p = sheetPlace(sheet, level);
    float pixel = 2.0 * kSheetReach / float(p.z), t = when + sheetTime(sheet), deep = deepAt(t);
    vec2 v = ((vec2(at - p.xy) + 0.5) / float(p.z) * 2.0 - 1.0) * kSheetReach;
    // (round the loop, the end of the zoom fades into its beginning)
    const float fade = 0.05;
    Pattern o = mandelAt(v, deep, t, pixel);
    if (deep < fade) o = mixPattern(mandelAt(v, deep + 1.0, t, pixel), o, smoothstep(0.0, fade, deep));
    imageStore(fractalSheet, at + ivec2(int(side) * 3072, 0), vec4(o.hue, o.line, o.wave, o.fine));
}
void main() {
    ivec2 id = ivec2(gl_GlobalInvocationID.xy);
    vec4 c = imageLoad(fractalClock, ivec2(0));
    bool all_ = c.y > 99.0;
    int first = all_ ? 0 : int(c.y) - 1, last = all_ ? 31 : first;
    for (int i = first; i <= last; ++i)
        drawAt(ivec2(id.x, id.y / 8 * 256 + i * 8 + id.y % 8), all_ ? c.x : 1.0 - c.x, c.w);
}
#else
void main() {}
#endif
