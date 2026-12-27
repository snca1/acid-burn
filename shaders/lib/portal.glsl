// lib/portal.glsl: the inside of a nether portal: the game's own texture, animated as always, laid out on the hyperbolic plane.
// The whole opening is that plane: a conformal map (an elliptic sine, by its theta series) takes the rectangle to it, so nothing
// is stretched, and its edges are infinitely far away. Texture squares are about their usual size in the middle and get
// smaller and denser toward every edge. They meet eight to a corner ({4, 8}): the fewest, above the flat four, for which
// each one's right side always meets the next one's left, and its top the next one's bottom, as in the plain tiling.
// The colours are the place's in the Nether (portalHue, from program/state.glsl), the texture's own elsewhere.
#define PORTAL_LAYERS 24  // how many layers the depth has
const float squareHalf = 0.76428;             // from a square's middle to its side; next, what one square's step does
const float stepCh = 2.41421356, stepSh = 2.19736823, sideTanh = 0.64359425;

vec2 sinC(vec2 z) { float a = exp(z.y), b = 1.0 / a; return 0.5 * vec2(sin(z.x) * (a + b), cos(z.x) * (a - b)); }
vec2 cosC(vec2 z) { float a = exp(z.y), b = 1.0 / a; return 0.5 * vec2(cos(z.x) * (a + b), -sin(z.x) * (a - b)); }
// at: from the opening's middle; size: half the opening, the short way first. Where that is in the upper half plane; the middle is (0, 1)
vec2 halfPlaneOf(vec2 at, vec2 size) {
    const float pi = 3.14159265;
    float q = exp(-2.0 * pi * size.y / size.x);
    vec2 z = 0.5 * pi * vec2(at.x, at.y + size.y) / size.x;
    vec2 over = 2.0 * pow(q, 0.25) * (sinC(z) - q * q * sinC(3.0 * z));
    vec2 under = vec2(1.0, 0.0) - 2.0 * q * cosC(2.0 * z);
    return vec2(dot(over, under), over.y * under.x - over.x * under.y) / dot(under, under);
}
// a place of the half plane, moved by a step of the plane, as a place in the texture (0..1 both ways, copies times)
vec2 squareAt(vec2 u, vec2 by, bool turned, float copies) {
    float d = dot(u, u);
    vec3 x = vec3(2.0 * u.x, d - 1.0, d + 1.0) / (2.0 * max(u.y, 1e-5));
    if (turned) x = x.yxz;
    float len = length(by);
    if (len > 1e-5) {
        vec2 way = by / len;
        float along = dot(x.xy, way), s = sinh(len), c = cosh(len);
        x = vec3(x.xy + way * (along * (c - 1.0) + x.z * s), x.z * c + along * s);
    }
    for (int i = 0; i < 16; ++i) {
        vec2 a = abs(x.xy);
        if (max(a.x, a.y) <= x.z * sideTanh) break;
        if (a.x > a.y) x.xz = vec2(x.x * stepCh - sign(x.x) * x.z * stepSh, x.z * stepCh - a.x * stepSh);
        else x.yz = vec2(x.y * stepCh - sign(x.y) * x.z * stepSh, x.z * stepCh - a.y * stepSh);
    }
    // (even steps along its middle lines, and the same along both of two sides that meet)
    vec2 k = clamp(x.xy / x.z, -sideTanh, sideTanh);
    return fract((0.5 + vec2(0.5, -0.5) * atanh(k) / squareHalf) * copies);
}
// the texture there. sprite: its middle and half its size in the atlas
vec4 portalTexel(vec2 at, vec4 sprite, float lod) {
    vec2 edge = 0.5 * exp2(max(lod, 0.0)) / (2.0 * abs(sprite.zw) * vec2(textureSize(gtexture, 0)));
    edge = min(edge, 0.5);
    vec4 c = textureLod(gtexture, sprite.xy + (clamp(at, edge, 1.0 - edge) * 2.0 - 1.0) * sprite.zw, max(lod, 0.0));
    return vec4(toLinear(c.rgb), c.a);
}
// its colour. c: the texel, bright: how bright it is, 1 on average. In the Nether the swirls take the biome's colours:
// the darker in the dark parts, the other in the light ones, the accent in the lightest
vec3 portalColour(vec3 c, float bright) {
    const vec3 seen = vec3(0.3, 0.5, 0.2);
    bool other = dot(portalHue[0].rgb, seen) > dot(portalHue[1].rgb, seen);
    vec3 own = mix(portalHue[other ? 1 : 0].rgb, portalHue[other ? 0 : 1].rgb, smoothstep(0.6, 2.2, bright));
    own = mix(own, portalHue[2].rgb, 0.7 * smoothstep(2.0, 4.0, bright)) * 0.42 * bright;
    return mix(c * 1.5, own, portalHue[1].a);
}
// at: across the opening from its middle, in blocks. size: half of it. lean: how far the look goes sideways for each step inward
vec4 portalAt(vec2 at, vec2 size, vec2 lean, vec4 sprite) {
    bool turned = size.x > size.y;
    vec2 u = turned ? halfPlaneOf(at.yx, size.yx) : halfPlaneOf(at, size);
    vec2 ux = dFdx(u), uy = dFdy(u);
    float copies = max(floor(min(size.x, size.y) * 0.6 + 0.5), 1.0), texels = 2.0 * abs(sprite.z) * float(textureSize(gtexture, 0).x);
    // a pixel's width there, in texels
    float wide = max(length(ux), length(uy)) / max(u.y, 1e-5) * texels * copies / (2.0 * squareHalf);
    float lod = min(log2(max(wide, 1e-4)) - 0.5, log2(texels));
    vec2 drift = vec2(0.0, mod(flow * 0.10 * portalDrift, 2.0 * squareHalf));
    const vec2 taps[4] = vec2[4](vec2(-0.125, -0.375), vec2(0.375, -0.125), vec2(0.125, 0.375), vec2(-0.375, 0.125));
    const vec3 seen = vec3(0.3, 0.5, 0.2);
    vec3 whole = portalTexel(vec2(0.5), sprite, log2(texels)).rgb;
    float mean = max(dot(whole, seen), 1e-3);
    // --- the front
    vec4 front = vec4(0.0);
    float raised = 0.0;
    for (int i = 0; i < 4; ++i) {
        vec2 v = u + ux * taps[i].x + uy * taps[i].y;
        v.y = max(v.y, 1e-5);
        vec2 p = squareAt(v, drift, turned, copies);
        vec4 c = portalTexel(p, sprite, lod);
        front += c * 0.25;
        // lit from above: a texel's upper edge catches the light, its lower edge is in shade
        raised += 0.25 * (dot(c.rgb, seen) - dot(portalTexel(fract(p - vec2(0.35, 0.6) / texels), sprite, lod).rgb, seen));
    }
    float bright = dot(front.rgb, seen) / mean, light = smoothstep(0.6, 2.2, bright), top = smoothstep(0.60, 1.7, bright);
    // --- behind it: the look goes on inward, layer by layer. The swirls stand out of the depth, the brighter the further, so
    // each has walls that show from the side. Every layer is moved along the plane itself, so toward the edges the depth
    // gets finer with the swirls and nothing ever leaves the opening
    vec3 deep = vec3(0.0);
    float open = 1.0;
#if PORTAL_LAYERS > 0
    lean = lean / (1.0 + 0.75 * length(lean)) * portalDepth * 1.15 / min(size.x, size.y);  // (about 0.65 blocks deep)
    for (int i = 1; i <= PORTAL_LAYERS && open > 0.03; ++i) {
        float down = float(i) / float(PORTAL_LAYERS);
        vec2 v = u + ux * taps[i & 3].x + uy * taps[i & 3].y;
        v.y = max(v.y, 1e-5);
        vec3 c = portalTexel(squareAt(v, drift + lean * down, turned, copies), sprite, lod + 0.3).rgb;
        float b = dot(c, seen) / mean, need = mix(2.1, 0.45, down);
        float there = smoothstep(need - 0.25, need + 0.25, b) * (i == PORTAL_LAYERS ? 1.0 : 0.75);
        // darker further in, with light that wells up from the bottom
        deep += open * there * portalColour(c, b) * (0.85 * exp(-3.2 * down) + 0.07);
        open *= 1.0 - there;
    }
#endif
    vec3 col = portalColour(front.rgb, bright);
    col = mix(deep + col * 0.06, col, top);
    col *= 1.0 + clamp(raised / mean, -1.0, 1.0) * 0.45;
    col += col * light * 0.5;  // the swirls glow
    return vec4(max(col, vec3(0.0)) * portalGlow, mix(0.80, 0.97, max(top, 1.0 - open)));
}
