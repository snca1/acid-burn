// lib/endportal.glsl: the End's portals: the game's dark field of drifting specks, layer behind layer, laid out on the
// hyperbolic plane like the nether portal (lib/openings.glsl): the void gets finer and denser toward the frame, and a
// faint galaxy turns in every square. Each layer goes its own way, as in the game.
#include "/lib/openings.glsl"
#define END_LAYERS 15
const vec3 endInk[5] = vec3[5](vec3(0.10, 0.62, 0.58), vec3(0.14, 0.75, 0.42), vec3(0.16, 0.42, 0.80), vec3(0.45, 0.85, 0.80), vec3(0.42, 0.24, 0.80));

// The opening a portal's block belongs to (across: its middle from the camera, half its size). The voxels know where the
// frame stands; without them, or far away, each block is an opening of its own
vec4 endOpening(vec3 inside, bool gateway, bool level, bool alongX) {
    vec3 cell = floor(inside + cameraPosition) + 0.5 - cameraPosition;
    vec4 one = vec4(level ? cell.xz : vec2(alongX ? cell.x : cell.z, cell.y), 0.5, 0.5);
    if (gateway || !level) return one;
#ifdef DIM_END
    // (the way home stands round a pillar, always in the same place)
    if (all(lessThan(abs(cell.xz + cameraPosition.xz - 0.5), vec2(2.6)))) return vec4(0.5 - cameraPosition.xz, 2.5, 2.5);
#endif
#ifdef COLOURED_LIGHT
    ivec3 v = ivec3(floor(boxOf(inside)));
    ivec4 n = ivec4(0);
    for (int k = 0; k < 4; ++k) {
        ivec3 go = k < 2 ? ivec3(1 - 2 * k, 0, 0) : ivec3(0, 0, 5 - 2 * k);
        for (int i = 1; i < 12; ++i) { if (kindOf(voxelAt(v + go * i)) != 0u) break; ++n[k]; }
        if (n[k] == 11) return one;
    }
    return vec4(one.xy + vec2(n.x - n.y, n.z - n.w) * 0.5, vec2(n.x + n.y + 1, n.z + n.w + 1) * 0.5);
#endif
    return one;
}
// The specks of one layer: small squares, as in the game's texture. p: in its square; many: how many cells across; wide: a
// pixel there, in squares. Where they are finer than a pixel only their mean light is left
float specksAt(vec2 p, float many, float wide, float layer, float thick) {
    vec2 q = p * many, cell = floor(q);
    vec3 h = hash3Of(vec3(cell, layer * 7.0 + 3.0));
    float w = max(wide * many, 0.02), size = 0.10 + 0.10 * h.z * h.z;
    vec2 off = abs(q - cell - 0.25 - 0.5 * h.yz), in_ = clamp((size + w * 0.5 - off) / w, 0.0, min(1.0, 2.0 * size / w));
    float twinkle = 0.65 + 0.35 * sin(flow * (0.7 + h.y) + h.z * 40.0);
    return mix(h.x < thick ? in_.x * in_.y * twinkle : 0.0, thick * 0.055 * 0.65, smoothstep(0.6, 1.6, w));
}
// The galaxy in a square, in the texture's own coarse pixels (smooth where those are finer than the screen's)
float galaxyAt(vec2 p, float wide, float spin) {
    vec2 q = mix((floor(p * 20.0) + 0.5) / 20.0, p, smoothstep(0.35, 0.9, wide * 20.0)), c = q - 0.5;
    float r = length(c), arm = 0.5 + 0.5 * cos(2.0 * atan(c.y, c.x) + 6.0 * log(r + 0.05) + spin);
    float grain = mix(0.55 + 0.9 * hash3Of(vec3(floor(p * 20.0), 5.0)).x, 1.0, smoothstep(0.3, 0.8, wide * 20.0));
    return (arm * arm * arm * smoothstep(0.52, 0.16, r) + 0.9 * smoothstep(0.13, 0.02, r)) * grain;
}
// at: across the opening from its middle, in blocks; size: half of it; lean: how far the look goes sideways for each step inward
vec3 endPortalAt(vec2 at, vec2 size, vec2 lean) {
    bool turned = size.x > size.y;
    vec2 u = turned ? halfPlaneOf(at.yx, size.yx) : halfPlaneOf(at, size);
    float wide = max(length(dFdx(u)), length(dFdy(u))) / max(u.y, 1e-5) / (2.0 * squareHalf);
    u.y = max(u.y, 1e-5);
    vec3 x = planeOf(u, turned), sum = vec3(0.0007, 0.0030, 0.0042);
    lean = lean / (1.0 + 0.6 * length(lean)) * portalDepth * 1.9 / min(max(min(size.x, size.y), 0.8), 2.0);
    const float around = 2.0 * squareHalf;  // (one step from square to square, over and over)
    // --- the galaxies, at three depths: they show how the plane is laid out
    for (int i = 0; i < 3; ++i) {
        float k = float(i);
        vec3 y = stepped(stepped(x, lean * (0.12 + 0.24 * k)), i == 1 ? vec2(mod(flow * 0.045, around), 0.0) : vec2(0.0, mod(flow * (0.030 + 0.02 * k) + k * 0.7, around)));
        float g = galaxyAt(squareOf(y, 1.0), wide, flow * (0.35 - 0.1 * k) + k * 2.0);
        vec3 ink = mix(i == 2 ? vec3(0.16, 0.10, 0.52) : vec3(0.02, 0.26, 0.30), i == 1 ? vec3(0.10, 0.62, 0.30) : vec3(0.16, 0.66, 0.62), min(g, 1.0));
        sum += ink * g * (i == 0 ? 0.20 : i == 1 ? 0.10 : 0.07);
    }
    // --- the specks, layer behind layer, each turned its own way
    for (int i = 0; i < END_LAYERS; ++i) {
        float k = float(i), far_ = (k + 0.4) / (k + 5.0), turn = k * 2.399 + flow * 0.035 * (float(i % 3) - 1.0);
        vec3 y = stepped(x, lean * far_);
        y.xy = mat2(cos(turn), sin(turn), -sin(turn), cos(turn)) * y.xy;
        y = stepped(y, vec2(0.0, mod(flow * (0.030 + 0.012 * float(i % 4)) + k * 0.37, around)));
        sum += endInk[(i * 2) % 5] * specksAt(squareOf(y, 1.0), 5.0 + 0.8 * k, wide, k, 0.10) * (i < 3 ? 1.6 : 0.9) / (1.0 + 0.14 * k);
    }
    // (toward the frame it sinks into the dark)
    return sum * mix(1.0, 0.10, smoothstep(0.02, 0.22, wide));
}
