// lib/surface.glsl: the pattern on a surface (from MXB Acid's world/world.glsl).
// pos: from the camera, before anything moved; n: the block's own normal; on: texture coordinates,
// for what moves and carries its pattern along
Pattern patternOn(vec3 pos, vec3 n, vec2 on, bool plant, bool still, float amount, out vec2 push) {
    push = vec2(0.0);
    if (amount <= 0.0) return Pattern(0.0, 0.0, 0.5, 0.0);
    vec3 place = pos + cameraPosition, m = abs(n), you = -normalize(pos);
    float dist = length(pos), pixel = 2.0 / (gbufferProjection[1][1] * viewHeight);
    float facing = max(abs(dot(n, you)), 0.12);
    bool flat_ = m.y > 0.55;
    vec2 at = flat_ ? place.xz : m.x > m.z ? place.zy : place.xy;
    push = breathAt(at, flow) * 0.16 * intensity * textureBreath;
    if (plant) at = vec2(place.x + place.z, place.y * 1.3);
    gaze = plant ? vec2((you.x + you.z) * 0.7071, you.y) : flat_ ? you.xz : m.x > m.z ? you.zy : you.xy;
    Pattern p = hyperGround(still ? at + push * 1.5 : on * 9.0, still ? dist : 1.0, dist * pixel / sqrt(facing), flow);
    p.hue += dot(place.xz, vec2(0.013, 0.009)) + breath * 0.06;
    return p;
}

// An ore's own light: its colour, and (a) whether this pixel of the texture is ore or the stone around it.
// which: coal iron copper gold redstone emerald lapis diamond quartz debris (block.properties)
vec4 oreGlowAt(int which, vec3 t) {
    float hi = max(t.r, max(t.g, t.b)), lo = min(t.r, min(t.g, t.b)), is;
    if (which == 0) is = 1.0 - smoothstep(0.17, 0.24, hi);
    else if (which == 1) is = smoothstep(0.07, 0.16, t.r - t.b);
    else if (which == 3) is = smoothstep(0.12, 0.28, min(t.r, t.g) - t.b);
    else if (which == 8) is = smoothstep(0.30, 0.45, lo);
    else if (which == 9) is = smoothstep(0.30, 0.50, hi) * 0.6;
    else is = smoothstep(0.12, 0.28, hi - lo);
    return vec4(oreColour(which), is);
}
