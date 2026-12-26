// program/fractalclock.glsl (compute 1): which side of the fractal's sheets is read, which is
// drawn, and how far that is. The image fractalClock holds: x the side read (0 or 1), y the step of
// the other side to draw now, z when the side read was drawn, w when the other is.
#define DRAWS_FRACTAL
#include "/lib/uniforms.glsl"
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
#if patternStyle == 3
#include "/lib/hyper.glsl"
layout(rgba32f) uniform image2D fractalClock;
void main() {
    vec4 c = imageLoad(fractalClock, ivec2(0));
    float age = flow - c.z;
    bool lost = !(c.y >= 0.5) || age < 0.0 || age > 8.0;  // the first frame, or the clock jumped: all at once
    if (lost) c = vec4(c.x > 0.5 ? 1.0 : 0.0, 100.0, flow, flow);
    else if (c.y > kSheetSteps - 0.5) c = vec4(c.y > 99.0 ? c.x : 1.0 - c.x, 1.0, c.w, flow);
    else c.y += 1.0;
    imageStore(fractalClock, ivec2(0), c);
}
#else
void main() {}
#endif
